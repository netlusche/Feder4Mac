import Foundation
import cmark_gfm
import cmark_gfm_extensions

/// Markdown → HTML with cmark-gfm: tables, task lists, strikethrough, autolinks and footnotes.
///
/// Block elements carry `data-sourcepos` (source line range), which the preview uses to
/// follow the editor's scroll position. Raw HTML is passed through like pandoc does;
/// scripts in it never run (JavaScript is disabled for page content).
enum MarkdownRenderer {
    private static let extensions = ["table", "strikethrough", "autolink", "tasklist"]

    static func html(from markdown: String) -> String {
        cmark_gfm_core_extensions_ensure_registered()
        let options = CMARK_OPT_SOURCEPOS | CMARK_OPT_UNSAFE | CMARK_OPT_FOOTNOTES
            | CMARK_OPT_STRIKETHROUGH_DOUBLE_TILDE

        guard let parser = cmark_parser_new(options) else { return "" }
        defer { cmark_parser_free(parser) }
        for name in extensions {
            if let ext = cmark_find_syntax_extension(name) {
                cmark_parser_attach_syntax_extension(parser, ext)
            }
        }

        markdown.withCString { cmark_parser_feed(parser, $0, strlen($0)) }
        guard let document = cmark_parser_finish(parser) else { return "" }
        defer { cmark_node_free(document) }

        guard let html = cmark_render_html(document, options, cmark_parser_get_syntax_extensions(parser)) else {
            return ""
        }
        defer { free(html) }
        return Mermaid.normalizingPandocSyntax(String(cString: html))
    }
}
