import Foundation

/// The HTML page around rendered Markdown, shared by the preview and the exports
/// (same structure as TEMPLATE in Feder for Linux).
enum HTMLPage {
    /// The shared preview.css plus the small macOS addition.
    static let css: String = ["preview", "preview-mac"].compactMap { name in
        Bundle.main.url(forResource: name, withExtension: "css").flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }.joined(separator: "\n")

    static var language: String {
        Locale.preferredLanguages.first?.hasPrefix("de") == true ? "de" : "en"
    }

    /// - Parameters:
    ///   - restricted: adds a Content-Security-Policy that allows only local images
    ///     (`feder-doc:`) and inline data. Used whenever the app itself renders the page,
    ///     so it never loads anything from the network. Exported HTML files leave it out.
    static func make(title: String, body: String, dark: Bool, restricted: Bool) -> String {
        let csp = "default-src 'none'; img-src \(DocumentFileHandler.scheme): data:; style-src 'unsafe-inline'"
        let policy = restricted ? "<meta http-equiv=\"Content-Security-Policy\" content=\"\(csp)\">\n" : ""
        return """
        <!DOCTYPE html>
        <html lang="\(language)" class="\(dark ? "dark" : "")"><head><meta charset="utf-8">
        \(policy)<meta name="viewport" content="width=device-width, initial-scale=1">
        <title>\(escape(title))</title>
        <style>\(css)</style>
        </head><body><main id="content">\(body)</main></body></html>
        """
    }

    static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
