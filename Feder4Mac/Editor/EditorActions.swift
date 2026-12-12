import AppKit

/// Formatting commands on the editor, matching the behaviour of Feder for Linux.
///
/// Every command is a single undo step: changes go through `shouldChangeText` /
/// `didChangeText`, which register undo and notify the document.
struct EditorActions {
    let textView: NSTextView

    init(_ textView: NSTextView) {
        self.textView = textView
    }

    private var string: NSString { textView.string as NSString }

    @discardableResult
    private func replace(_ range: NSRange, with text: String, select selection: NSRange? = nil) -> Bool {
        guard textView.shouldChangeText(in: range, replacementString: text) else { return false }
        textView.textStorage?.replaceCharacters(in: range, with: text)
        textView.didChangeText()
        textView.setSelectedRange(selection ?? NSRange(location: range.location + text.utf16.count, length: 0))
        textView.scrollRangeToVisible(textView.selectedRange())
        return true
    }

    private func edit(_ body: () -> Void) {
        textView.breakUndoCoalescing()
        if let markdownView = textView as? MarkdownTextView {
            // Formatting may rewrite existing text, also in Hemingway mode (as in Feder for Linux).
            markdownView.performProgrammaticEdit(body)
        } else {
            body()
        }
        textView.breakUndoCoalescing()
    }

    // MARK: Inline formatting

    /// Wraps the selection in `before`/`after`. Without a selection a placeholder is inserted and selected.
    func wrap(_ before: String, _ after: String, placeholder: String = String(localized: "text")) {
        edit {
            let sel = textView.selectedRange()
            if sel.length > 0 {
                replace(sel, with: before + string.substring(with: sel) + after)
            } else {
                let start = sel.location + before.utf16.count
                replace(sel, with: before + placeholder + after,
                        select: NSRange(location: start, length: placeholder.utf16.count))
            }
        }
    }

    /// Inserts `[text](https://)` and selects the URL part.
    func insertLink() {
        edit {
            let sel = textView.selectedRange()
            let text = sel.length > 0 ? string.substring(with: sel) : String(localized: "link text")
            let insert = "[\(text)](https://)"
            let urlStart = sel.location + "[\(text)](".utf16.count
            replace(sel, with: insert, select: NSRange(location: urlStart, length: "https://".utf16.count))
        }
    }

    /// Inserts an image reference and selects the description.
    func insertImage(path: String) {
        edit {
            let sel = textView.selectedRange()
            let selected = sel.length > 0 ? string.substring(with: sel) : ""
            let alt = selected.isEmpty ? String(localized: "image description") : selected
            let target = path.replacingOccurrences(of: " ", with: "%20")
            replace(sel, with: "![\(alt)](\(target))",
                    select: NSRange(location: sel.location + 2, length: alt.utf16.count))
        }
    }

    // MARK: Headings

    /// Sets heading level 1–3 on the current line. Applying the same level again removes it.
    func setHeading(_ level: Int) {
        edit {
            let cursor = textView.selectedRange().location
            let lineRange = contentRange(ofLineAt: cursor)
            let line = string.substring(with: lineRange)
            var body = line
            var currentLevel = 0
            if let m = Self.headingPrefix.firstMatch(in: line, range: NSRange(location: 0, length: line.utf16.count)) {
                currentLevel = (line as NSString).substring(with: m.range(at: 1)).count
                body = (line as NSString).substring(from: m.range.length)
            }
            let newLine = currentLevel == level ? body : String(repeating: "#", count: level) + " " + body
            let delta = newLine.utf16.count - line.utf16.count
            let newCursor = max(lineRange.location, min(cursor + delta, lineRange.location + newLine.utf16.count))
            replace(lineRange, with: newLine, select: NSRange(location: newCursor, length: 0))
        }
    }

    // MARK: Line prefixes

    enum LinePrefix {
        case bullet, number, task, quote

        fileprivate var pattern: NSRegularExpression {
            switch self {
            case .bullet: EditorActions.rx(#"^(\s*)[-*+]\s+(?!\[[ xX]\])"#)
            case .number: EditorActions.rx(#"^(\s*)\d+[.)]\s+"#)
            case .task: EditorActions.rx(#"^(\s*)[-*+]\s+\[[ xX]\]\s+"#)
            case .quote: EditorActions.rx(#"^(\s*)>\s?"#)
            }
        }

        fileprivate func marker(_ counter: Int) -> String {
            switch self {
            case .bullet: "- "
            case .number: "\(counter). "
            case .task: "- [ ] "
            case .quote: "> "
            }
        }
    }

    /// Toggles a list, task or quote prefix on all selected lines.
    /// If every non-empty line already has it, the prefix is removed instead.
    func toggle(_ kind: LinePrefix) {
        edit {
            let block = string.lineRange(for: textView.selectedRange())
            var text = string.substring(with: block)
            let trailingNewline = text.hasSuffix("\n")
            if trailingNewline { text.removeLast() }
            let lines = text.components(separatedBy: "\n")

            let content = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            let remove = !content.isEmpty && content.allSatisfy { kind.pattern.matches($0) }

            var counter = 1
            let newLines = lines.map { line -> String in
                if line.trimmingCharacters(in: .whitespaces).isEmpty && lines.count > 1 { return line }
                let ns = line as NSString
                let full = NSRange(location: 0, length: ns.length)
                if remove {
                    return Self.anyPrefix.stringByReplacingMatches(in: line, range: full, withTemplate: "$1")
                }
                let indent: String
                let body: String
                if let m = Self.anyPrefix.firstMatch(in: line, range: full) {
                    indent = ns.substring(with: m.range(at: 1))
                    body = ns.substring(from: NSMaxRange(m.range))
                } else {
                    let ws = Self.leadingSpace.firstMatch(in: line, range: full)?.range.length ?? 0
                    indent = ns.substring(to: ws)
                    body = ns.substring(from: ws)
                }
                defer { counter += 1 }
                return indent + kind.marker(counter) + body
            }

            let newText = newLines.joined(separator: "\n") + (trailingNewline ? "\n" : "")
            let length = newLines.joined(separator: "\n").utf16.count
            let selection = lines.count == 1
                ? NSRange(location: block.location + length, length: 0)
                : NSRange(location: block.location, length: length)
            replace(block, with: newText, select: selection)
        }
    }

    // MARK: Blocks

    func insertTable() {
        edit {
            var sel = textView.selectedRange()
            if sel.length > 0 { sel = NSRange(location: NSMaxRange(sel), length: 0) }
            let lead = blockLead(at: sel.location)
            let columns = (1...3).map { String(localized: "Column \($0)") }
            let table = "| " + columns.joined(separator: " | ") + " |\n|---|---|---|\n|  |  |  |\n"
            let start = sel.location + lead.utf16.count + 2
            replace(sel, with: lead + table, select: NSRange(location: start, length: columns[0].utf16.count))
        }
    }

    func insertCodeBlock() {
        edit {
            let sel = textView.selectedRange()
            let code = sel.length > 0 ? string.substring(with: sel) : ""
            // Leading break depends on the text before the selection, which stays in place.
            let lead = blockLead(at: sel.location)
            let opening = lead + "```\n"
            let inner = code.isEmpty ? "\n" : code.trimmingTrailingNewlines() + "\n"
            let insert = opening + inner + "```\n"
            let cursor = code.isEmpty
                ? NSRange(location: sel.location + opening.utf16.count, length: 0)
                : NSRange(location: sel.location + insert.utf16.count, length: 0)
            replace(sel, with: insert, select: cursor)
        }
    }

    /// Inserts a Mermaid block. A selection becomes the diagram source, otherwise an example
    /// flowchart is inserted. The first line (the diagram type) is selected, as in Feder for Linux.
    func insertDiagram() {
        edit {
            let sel = textView.selectedRange()
            var code = sel.length > 0 ? string.substring(with: sel) : ""
            if code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                code = """
                flowchart LR
                    A[\(String(localized: "Idea"))] --> B{\(String(localized: "Worth it?"))}
                    B -->|\(String(localized: "Yes"))| C[\(String(localized: "Write"))]
                    B -->|\(String(localized: "No"))| D[\(String(localized: "Coffee"))]
                    D --> B
                """
            }
            let lead = blockLead(at: sel.location)
            let opening = lead + "```mermaid\n"
            let inner = code.trimmingTrailingNewlines()
            let insert = opening + inner + "\n```\n"
            let firstLine = (inner as NSString).lineRange(for: NSRange(location: 0, length: 0))
            let firstLength = (inner as NSString).substring(with: firstLine).trimmingTrailingNewlines().utf16.count
            replace(sel, with: insert,
                    select: NSRange(location: sel.location + opening.utf16.count, length: firstLength))
        }
    }

    /// Text needed in front of a new block so that it starts its own paragraph.
    private func blockLead(at location: Int) -> String {
        let lineStart = string.lineRange(for: NSRange(location: location, length: 0)).location
        if location != lineStart { return "\n\n" }
        guard lineStart > 0 else { return "" }
        let previous = contentRange(ofLineAt: lineStart - 1)
        return string.substring(with: previous).trimmingCharacters(in: .whitespaces).isEmpty ? "" : "\n"
    }

    // MARK: List continuation

    /// Continues a list or quote on Return. Returns false if Return should behave normally.
    func continueList() -> Bool {
        let sel = textView.selectedRange()
        guard sel.length == 0 else { return false }
        let lineStart = string.lineRange(for: NSRange(location: sel.location, length: 0)).location
        let beforeRange = NSRange(location: lineStart, length: sel.location - lineStart)
        let before = string.substring(with: beforeRange)
        let full = NSRange(location: 0, length: (before as NSString).length)

        let list = Self.smartList.firstMatch(in: before, range: full)
        let quote = list == nil ? Self.quotePrefix.firstMatch(in: before, range: full) : nil
        guard let match = list ?? quote else { return false }

        let rest = (before as NSString).substring(from: match.range.length)
        if rest.trimmingCharacters(in: .whitespaces).isEmpty {
            // Ending the list deletes the marker, which Hemingway mode does not allow.
            if (textView as? MarkdownTextView)?.hemingwayMode == true { return false }
            // Empty item: end the list.
            edit { replace(beforeRange, with: "") }
            return true
        }

        let ns = before as NSString
        let prefix: String
        if let m = list {
            var mark = ns.substring(with: m.range(at: 2))
            if let number = Int(mark.dropLast()), mark.first?.isNumber == true {
                mark = "\(number + 1)\(mark.last!)"
            }
            let box = m.range(at: 4).location != NSNotFound ? "[ ] " : ""
            prefix = ns.substring(with: m.range(at: 1)) + mark + ns.substring(with: m.range(at: 3)) + box
        } else {
            prefix = ns.substring(with: match.range(at: 1))
        }
        edit { replace(sel, with: "\n" + prefix) }
        return true
    }

    // MARK: Helpers

    /// The line containing `location`, without its line break.
    private func contentRange(ofLineAt location: Int) -> NSRange {
        var start = 0, contentsEnd = 0
        string.getLineStart(&start, end: nil, contentsEnd: &contentsEnd,
                            for: NSRange(location: min(location, string.length), length: 0))
        return NSRange(location: start, length: contentsEnd - start)
    }

    fileprivate static func rx(_ pattern: String) -> NSRegularExpression {
        try! NSRegularExpression(pattern: pattern)
    }

    private static let headingPrefix = rx(#"^(#{1,6})\s*"#)
    private static let anyPrefix = rx(#"^(\s*)(?:[-*+]\s+\[[ xX]\]\s+|[-*+]\s+|\d+[.)]\s+|>\s?)"#)
    private static let leadingSpace = rx(#"^\s*"#)
    private static let smartList = rx(#"^(\s*)([-*+]|\d+[.)])(\s+)(\[[ xX]\]\s+)?"#)
    private static let quotePrefix = rx(#"^(\s*>\s?)"#)
}

private extension NSRegularExpression {
    func matches(_ string: String) -> Bool {
        firstMatch(in: string, range: NSRange(location: 0, length: (string as NSString).length)) != nil
    }
}

private extension String {
    func trimmingTrailingNewlines() -> String {
        var s = self
        while s.hasSuffix("\n") { s.removeLast() }
        return s
    }
}
