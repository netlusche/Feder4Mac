import AppKit

/// Text logic for focus mode, ported from `sentence_bounds` in Feder for Linux.
enum FocusText {
    /// The sentence around `offset`. Headings, list items, table rows and code fences count
    /// as one whole line; otherwise sentences end at `.`, `!`, `?` or `…` (plus closing quotes).
    /// Only the current paragraph is searched, so the cost does not grow with the document.
    static func sentenceRange(in text: NSString, at offset: Int) -> NSRange {
        let length = text.length
        let offset = min(max(0, offset), length)

        let paragraphBreakBefore = text.range(of: "\n\n", options: .backwards,
                                              range: NSRange(location: 0, length: offset))
        let paragraphStart = paragraphBreakBefore.location == NSNotFound ? 0 : paragraphBreakBefore.location + 2
        let paragraphBreakAfter = text.range(of: "\n\n", range: NSRange(location: offset, length: length - offset))
        let paragraphEnd = paragraphBreakAfter.location == NSNotFound ? length : paragraphBreakAfter.location

        let newlineBefore = text.range(of: "\n", options: .backwards, range: NSRange(location: 0, length: offset))
        let lineStart = newlineBefore.location == NSNotFound ? 0 : newlineBefore.location + 1
        let newlineAfter = text.range(of: "\n", range: NSRange(location: offset, length: length - offset))
        let lineEnd = newlineAfter.location == NSNotFound ? length : newlineAfter.location
        let line = NSRange(location: lineStart, length: lineEnd - lineStart)
        if lineMarker.firstMatch(in: text as String, range: line) != nil {
            return line
        }

        guard paragraphEnd > paragraphStart else { return NSRange(location: offset, length: 0) }
        var start = paragraphStart
        for match in sentenceBreak.matches(in: text as String,
                                           range: NSRange(location: paragraphStart, length: paragraphEnd - paragraphStart)) {
            guard NSMaxRange(match.range) <= offset else { break }
            start = NSMaxRange(match.range)
        }
        var end = paragraphEnd
        let searchFrom = max(offset, start)
        if let match = sentenceEnd.firstMatch(in: text as String,
                                              range: NSRange(location: searchFrom, length: paragraphEnd - searchFrom)) {
            end = NSMaxRange(match.range)
        }
        return NSRange(location: start, length: max(0, end - start))
    }

    private static let lineMarker = try! NSRegularExpression(pattern: #"^\s*(#{1,6}\s|[-*+]\s|\d+[.)]\s|\||```)"#)
    private static let sentenceBreak = try! NSRegularExpression(pattern: #"[.!?…]+["”»)']*\s+"#)
    private static let sentenceEnd = try! NSRegularExpression(pattern: #"[.!?…]+["”»)']*(?=\s|$)"#)
}

extension NSColor {
    /// Colour for dimmed text in focus mode (same strength as Feder for Linux).
    static let focusDimmed = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(white: 1, alpha: 0.28)
            : NSColor(white: 0, alpha: 0.25)
    }
}
