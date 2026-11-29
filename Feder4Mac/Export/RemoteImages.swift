import Foundation

/// Replaces images from the internet with their alternative text before a document goes to
/// pandoc, which would otherwise download them. Feder4Mac never loads anything from the
/// network on its own; the preview and the PDF show the alternative text the same way.
///
/// Covers inline images `![alt](https://…)`, reference images `![alt][ref]` whose definition
/// points to the web, and HTML `<img src="https://…">`. Code (fenced blocks and inline code)
/// is left untouched. Local images stay as they are.
enum RemoteImages {
    static func strip(_ markdown: String) -> String {
        let text = markdown as NSString
        let full = NSRange(location: 0, length: text.length)

        // Code is never changed.
        var protected = MarkdownHighlighter.findFences(in: text)
        protected += inlineCode.matches(in: markdown, range: full).map(\.range)
        func isProtected(_ range: NSRange) -> Bool {
            protected.contains { NSIntersectionRange($0, range).length > 0 }
        }

        // Reference definitions that point to the web: [ref]: https://…
        var remoteReferences = Set<String>()
        for match in remoteDefinition.matches(in: markdown, range: full) where !isProtected(match.range) {
            remoteReferences.insert(normalize(text.substring(with: match.range(at: 1))))
        }

        var replacements: [(NSRange, String)] = []
        for match in inlineImage.matches(in: markdown, range: full) where !isProtected(match.range) {
            replacements.append((match.range, text.substring(with: match.range(at: 1))))
        }
        for match in referenceImage.matches(in: markdown, range: full) where !isProtected(match.range) {
            let alt = text.substring(with: match.range(at: 1))
            let label = match.range(at: 2).location != NSNotFound ? text.substring(with: match.range(at: 2)) : ""
            if remoteReferences.contains(normalize(label.isEmpty ? alt : label)) {
                replacements.append((match.range, alt))
            }
        }
        for match in htmlImage.matches(in: markdown, range: full) where !isProtected(match.range) {
            let tag = text.substring(with: match.range)
            let alt = altAttribute.firstMatch(in: tag, range: NSRange(location: 0, length: (tag as NSString).length))
                .map { (tag as NSString).substring(with: $0.range(at: 2)) } ?? ""
            replacements.append((match.range, alt))
        }

        // Apply from the end so earlier ranges stay valid; skip overlaps.
        let result = NSMutableString(string: markdown)
        var lastStart = Int.max
        for (range, replacement) in replacements.sorted(by: { $0.0.location > $1.0.location })
        where NSMaxRange(range) <= lastStart {
            result.replaceCharacters(in: range, with: replacement)
            lastStart = range.location
        }
        return result as String
    }

    private static func normalize(_ label: String) -> String {
        label.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static let web = #"(?:https?:)?//"#
    private static let inlineCode = try! NSRegularExpression(pattern: #"(`+)(?!`)[\s\S]+?(?<!`)\1(?!`)"#)
    private static let inlineImage = try! NSRegularExpression(
        pattern: #"!\[([^\]\n]*)\]\(\s*<?"# + web + #"[^)\n]*\)"#, options: [.caseInsensitive])
    private static let referenceImage = try! NSRegularExpression(pattern: #"!\[([^\]\n]*)\](?:\[([^\]\n]*)\])?(?![(:])"#)
    private static let remoteDefinition = try! NSRegularExpression(
        pattern: #"^ {0,3}\[([^\]\n]+)\]:\s*<?"# + web, options: [.anchorsMatchLines, .caseInsensitive])
    private static let htmlImage = try! NSRegularExpression(
        pattern: #"<img\b[^>]*\bsrc\s*=\s*["']?"# + web + #"[^>]*>"#, options: [.caseInsensitive])
    private static let altAttribute = try! NSRegularExpression(
        pattern: #"\balt\s*=\s*(["'])(.*?)\1"#, options: [.caseInsensitive])
}
