import AppKit
import SwiftUI

/// Markdown syntax highlighting for the editor, applied as text storage attributes.
///
/// After an edit only the touched paragraph is restyled. Fenced code blocks are tracked
/// for the whole document; when they change, the whole document is restyled.
final class MarkdownHighlighter: NSObject, NSTextStorageDelegate {
    private(set) var baseFont: NSFont
    private var boldFont: NSFont
    private var paragraphStyle: NSParagraphStyle

    /// Ranges of fenced code blocks (``` or ~~~), including the fence lines.
    private(set) var fenceRanges: [NSRange] = []

    init(fontSize: CGFloat) {
        baseFont = Self.font(size: fontSize)
        boldFont = NSFontManager.shared.convert(baseFont, toHaveTrait: .boldFontMask)
        paragraphStyle = Self.paragraphStyle()
        super.init()
    }

    static func font(size: CGFloat) -> NSFont {
        NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
    }

    private static func paragraphStyle() -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3
        style.paragraphSpacing = 3
        return style
    }

    var baseAttributes: [NSAttributedString.Key: Any] {
        [.font: baseFont, .foregroundColor: NSColor.textColor, .paragraphStyle: paragraphStyle]
    }

    func setFontSize(_ size: CGFloat, in storage: NSTextStorage) {
        baseFont = Self.font(size: size)
        boldFont = NSFontManager.shared.convert(baseFont, toHaveTrait: .boldFontMask)
        highlightAll(storage)
    }

    func highlightAll(_ storage: NSTextStorage) {
        fenceRanges = Self.findFences(in: storage.string as NSString)
        storage.beginEditing()
        highlight(storage, in: NSRange(location: 0, length: storage.length))
        storage.endEditing()
    }

    // MARK: NSTextStorageDelegate

    func textStorage(_ storage: NSTextStorage, didProcessEditing editedMask: NSTextStorageEditActions,
                     range editedRange: NSRange, changeInLength delta: Int) {
        guard editedMask.contains(.editedCharacters) else { return }
        let string = storage.string as NSString
        let oldCount = fenceRanges.count
        fenceRanges = Self.findFences(in: string)

        var target = string.paragraphRange(for: editedRange)
        let touchesFence = Self.fenceLine.firstMatch(in: string as String, range: target) != nil
        if fenceRanges.count != oldCount || touchesFence {
            target = NSRange(location: 0, length: string.length)
        } else {
            for fence in fenceRanges where NSIntersectionRange(fence, target).length > 0 {
                target = NSUnionRange(target, fence)
            }
        }
        highlight(storage, in: target)
    }

    // MARK: Styling

    private func highlight(_ storage: NSTextStorage, in range: NSRange) {
        guard range.length > 0 else { return }
        storage.setAttributes(baseAttributes, range: range)
        let string = storage.string as NSString

        let fences = fenceRanges.filter { NSIntersectionRange($0, range).length > 0 }
        for fence in fences {
            let r = NSIntersectionRange(fence, range)
            storage.addAttribute(.foregroundColor, value: Palette.code, range: r)
            // Fence lines themselves are dimmed.
            let first = string.lineRange(for: NSRange(location: fence.location, length: 0))
            storage.addAttribute(.foregroundColor, value: Palette.marker, range: NSIntersectionRange(first, range))
            let lastStart = max(fence.location, NSMaxRange(fence) - 1)
            let last = string.lineRange(for: NSRange(location: lastStart, length: 0))
            if Self.fenceLine.firstMatch(in: string as String, range: last) != nil, last.location != first.location {
                storage.addAttribute(.foregroundColor, value: Palette.marker, range: NSIntersectionRange(last, range))
            }
        }

        string.enumerateSubstrings(in: range, options: [.byLines, .substringNotRequired]) { _, lineRange, _, _ in
            if fences.contains(where: { NSIntersectionRange($0, lineRange).length > 0 || NSLocationInRange(lineRange.location, $0) }) {
                return
            }
            self.styleLine(storage, string: string, line: lineRange)
        }
    }

    private func styleLine(_ storage: NSTextStorage, string: NSString, line: NSRange) {
        guard line.length > 0 else { return }
        let text = string as String

        // Block-level elements
        if let m = Self.heading.firstMatch(in: text, range: line) {
            storage.addAttribute(.font, value: boldFont, range: line)
            storage.addAttribute(.foregroundColor, value: Palette.heading, range: line)
            storage.addAttribute(.foregroundColor, value: Palette.accent, range: m.range(at: 1))
        } else if Self.rule.firstMatch(in: text, range: line) != nil {
            storage.addAttribute(.foregroundColor, value: Palette.marker, range: line)
            return
        } else if let m = Self.quote.firstMatch(in: text, range: line) {
            storage.addAttribute(.foregroundColor, value: Palette.quote, range: line)
            storage.addAttribute(.foregroundColor, value: Palette.accent, range: m.range)
        } else if let m = Self.listMarker.firstMatch(in: text, range: line) {
            storage.addAttribute(.foregroundColor, value: Palette.accent, range: m.range(at: 2))
            let box = m.range(at: 4)
            if box.location != NSNotFound {
                storage.addAttribute(.foregroundColor, value: Palette.accent, range: box)
                if (text as NSString).substring(with: box).lowercased().contains("x") {
                    let rest = NSRange(location: NSMaxRange(box), length: NSMaxRange(line) - NSMaxRange(box))
                    storage.addAttribute(.foregroundColor, value: Palette.quote, range: rest)
                }
            }
        } else if Self.tableSeparator.firstMatch(in: text, range: line) != nil {
            storage.addAttribute(.foregroundColor, value: Palette.marker, range: line)
            return
        } else if Self.tableRow.firstMatch(in: text, range: line) != nil {
            for m in Self.pipe.matches(in: text, range: line) {
                storage.addAttribute(.foregroundColor, value: Palette.marker, range: m.range)
            }
        }

        // Inline elements. Code spans first; nothing else is styled inside them.
        var code: [NSRange] = []
        for m in Self.inlineCode.matches(in: text, range: line) {
            code.append(m.range)
            storage.addAttribute(.foregroundColor, value: Palette.code, range: m.range)
            storage.addAttribute(.backgroundColor, value: Palette.codeBackground, range: m.range)
        }
        func free(_ r: NSRange) -> Bool { !code.contains { NSIntersectionRange($0, r).length > 0 } }

        for m in Self.bold.matches(in: text, range: line) where free(m.range) {
            addTrait(.boldFontMask, storage, m.range)
            dimMarkers(storage, m.range, width: 2)
        }
        for regex in [Self.italicStar, Self.italicUnderscore] {
            for m in regex.matches(in: text, range: line) where free(m.range) {
                addTrait(.italicFontMask, storage, m.range)
                dimMarkers(storage, m.range, width: 1)
            }
        }
        for m in Self.strike.matches(in: text, range: line) where free(m.range) {
            storage.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: m.range)
            dimMarkers(storage, m.range, width: 2)
        }
        for m in Self.link.matches(in: text, range: line) where free(m.range) {
            storage.addAttribute(.foregroundColor, value: Palette.marker, range: m.range)
            storage.addAttribute(.foregroundColor, value: Palette.accent, range: m.range(at: 1))
        }
        for regex in [Self.autolink, Self.footnote] {
            for m in regex.matches(in: text, range: line) where free(m.range) {
                storage.addAttribute(.foregroundColor, value: Palette.accent, range: m.range)
            }
        }
    }

    private func addTrait(_ trait: NSFontTraitMask, _ storage: NSTextStorage, _ range: NSRange) {
        storage.enumerateAttribute(.font, in: range) { value, r, _ in
            guard let font = value as? NSFont else { return }
            storage.addAttribute(.font, value: NSFontManager.shared.convert(font, toHaveTrait: trait), range: r)
        }
    }

    private func dimMarkers(_ storage: NSTextStorage, _ range: NSRange, width: Int) {
        guard range.length >= width * 2 else { return }
        storage.addAttribute(.foregroundColor, value: Palette.marker, range: NSRange(location: range.location, length: width))
        storage.addAttribute(.foregroundColor, value: Palette.marker,
                             range: NSRange(location: NSMaxRange(range) - width, length: width))
    }

    // MARK: Fences

    /// Finds fenced code blocks with one regular expression pass over the whole text
    /// (no per-line string objects), so it stays fast for documents of 100+ pages.
    /// A fence opens with ``` or ~~~ (up to three spaces indented) and closes with a line of
    /// the same character and nothing else; an unclosed fence runs to the end.
    static func findFences(in string: NSString) -> [NSRange] {
        var result: [NSRange] = []
        var openStart: Int?
        var openCharacter: unichar = 0
        let text = string as String
        for match in fenceCandidate.matches(in: text, range: NSRange(location: 0, length: string.length)) {
            let marker = match.range(at: 1)
            let character = string.character(at: marker.location)
            if let start = openStart {
                let rest = string.substring(with: match.range(at: 2))
                guard character == openCharacter, rest.allSatisfy({ $0 == " " }) else { continue }
                var end = NSMaxRange(match.range)
                if end < string.length, string.character(at: end) == 0x0A { end += 1 }
                result.append(NSRange(location: start, length: end - start))
                openStart = nil
            } else {
                openStart = match.range.location
                openCharacter = character
            }
        }
        if let start = openStart {
            result.append(NSRange(location: start, length: string.length - start))
        }
        return result
    }

    private static let fenceCandidate = try! NSRegularExpression(pattern: #"^ {0,3}(`{3,}|~{3,})([^\n]*)$"#,
                                                                 options: [.anchorsMatchLines])

    // MARK: Patterns

    private static func rx(_ pattern: String) -> NSRegularExpression {
        try! NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines])
    }

    private static let fenceLine = rx(#"^ {0,3}(```|~~~)"#)
    private static let heading = rx(#"^ {0,3}(#{1,6})(?:[ \t]|$)"#)
    private static let rule = rx(#"^ {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*$"#)
    private static let quote = rx(#"^[ \t]*(?:>[ \t]?)+"#)
    private static let listMarker = rx(#"^(\s*)([-*+]|\d+[.)])(\s+)(\[[ xX]\]\s+)?"#)
    private static let tableSeparator = rx(#"^[ \t]*\|?[ \t]*:?-{3,}:?[ \t]*(\|[ \t]*:?-{3,}:?[ \t]*)*\|?[ \t]*$"#)
    private static let tableRow = rx(#"^[ \t]*\|.*\|[ \t]*$"#)
    private static let pipe = rx(#"\|"#)
    private static let inlineCode = rx(#"(`+)(?!`)(.+?)(?<!`)\1(?!`)"#)
    private static let bold = rx(#"(\*\*|__)(?=\S)(.+?)(?<=\S)\1"#)
    private static let italicStar = rx(#"(?<![*\w])\*(?![\s*])(.+?)(?<![\s*])\*(?!\*)"#)
    private static let italicUnderscore = rx(#"(?<![_\w])_(?![\s_])(.+?)(?<![\s_])_(?![_\w])"#)
    private static let strike = rx(#"~~(?=\S)(.+?)(?<=\S)~~"#)
    private static let link = rx(#"!?\[([^\]\n]*)\]\(([^)\n]*)\)"#)
    private static let autolink = rx(#"<https?://[^>\s]+>|(?<![(<\w])https?://[^\s)>\]]+"#)
    private static let footnote = rx(#"\[\^[^\]\s]+\]"#)
}

/// Editor colours. All are dynamic and follow light and dark mode.
enum Palette {
    static let accent = NSColor(named: "AccentColor") ?? .controlAccentColor
    static let accentColor = Color(nsColor: accent)
    static let heading = NSColor.labelColor
    static let quote = NSColor.secondaryLabelColor
    static let marker = NSColor.tertiaryLabelColor
    static let code = NSColor.secondaryLabelColor
    static let codeBackground = NSColor.quaternarySystemFill
}
