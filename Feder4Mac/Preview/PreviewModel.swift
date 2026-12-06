import AppKit
import SwiftUI
import WebKit

/// Where the editor is scrolled to: top visible source line (1-based) and how far into it.
nonisolated struct EditorScrollPosition: Equatable, Sendable {
    var line: Int
    var fraction: Double
    var atTop: Bool
    var atBottom: Bool
}

/// Owns the preview's web view for one window and keeps it in sync with the editor.
///
/// Like Feder for Linux, the page shell (CSS, theme) is loaded once and only the content
/// is replaced on each change. Page JavaScript is disabled; the app updates the page from
/// its own isolated script world.
final class PreviewModel: NSObject, WKNavigationDelegate {
    let webView: WKWebView

    private var baseURL = DocumentFileHandler.baseURL(for: nil)
    private var isReady = false
    private var isDark = false
    private var isVisible = true
    private var markdown = ""
    private var renderedMarkdown: String?
    private var body = ""
    private var lastPosition: EditorScrollPosition?
    private var renderTask: Task<Void, Never>?
    /// Mermaid is loaded into the page only once the document contains a diagram.
    private var mermaidLoaded = false

    private static let darkBackground = NSColor(srgbRed: 0x1d / 255, green: 0x1d / 255, blue: 0x20 / 255, alpha: 1)

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(DocumentFileHandler(), forURLScheme: DocumentFileHandler.scheme)
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.underPageBackgroundColor = .white
        loadShell()
    }

    // MARK: Inputs

    func setDocumentURL(_ url: URL?) {
        let newBase = DocumentFileHandler.baseURL(for: url)
        guard newBase != baseURL else { return }
        baseURL = newBase
        loadShell()
    }

    func setDark(_ dark: Bool) {
        let changed = dark != isDark
        isDark = dark
        webView.underPageBackgroundColor = dark ? Self.darkBackground : .white
        run("document.documentElement.className = dark ? 'dark' : '';", ["dark": dark])
        // Diagrams have their own light and dark theme.
        if changed, mermaidLoaded, Mermaid.contains(body) { applyBody() }
    }

    func setVisible(_ visible: Bool) {
        isVisible = visible
        if visible { update(markdown: markdown, immediately: true) }
    }

    func update(markdown: String, immediately: Bool = false) {
        self.markdown = markdown
        guard isVisible, markdown != renderedMarkdown else { return }
        renderTask?.cancel()
        renderTask = Task { [weak self] in
            if !immediately {
                try? await Task.sleep(for: .milliseconds(120))
                if Task.isCancelled { return }
            }
            self?.render()
        }
    }

    func sync(_ position: EditorScrollPosition) {
        lastPosition = position
        guard isReady else { return }
        run(Self.syncScript, ["line": position.line, "fraction": position.fraction,
                              "top": position.atTop, "bottom": position.atBottom])
    }

    // MARK: Rendering

    private func render() {
        renderedMarkdown = markdown
        let html = MarkdownRenderer.html(from: markdown)
        body = html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "<p class=\"empty\">\(HTMLPage.escape(String(localized: "The preview appears here as soon as you start writing.")))</p>"
            : html
        applyBody()
    }

    private func applyBody() {
        guard isReady else { return }
        guard Mermaid.contains(body) else {
            run("document.getElementById('content').innerHTML = body;", ["body": body])
            if let lastPosition { sync(lastPosition) }
            return
        }
        if !mermaidLoaded {
            // Show the text right away; loading Mermaid takes a moment the first time.
            mermaidLoaded = true
            run("document.getElementById('content').innerHTML = body;", ["body": body])
            webView.evaluateJavaScript(Mermaid.script, in: nil, in: .defaultClient, completionHandler: nil)
        }
        // One call, so cached diagrams replace their code blocks before the page is painted.
        run(Self.bodyWithDiagramsScript, ["body": body, "dark": isDark]) { [weak self] result in
            // Diagrams change the page height: follow the editor again once they are in.
            if case .success(let current as Bool) = result, current, let self, let position = self.lastPosition {
                self.sync(position)
            }
        }
        if let lastPosition { sync(lastPosition) }
    }

    private static let bodyWithDiagramsScript = """
    const content = document.getElementById('content');
    content.innerHTML = body;
    return globalThis.federMermaid ? await federMermaid.apply(dark, content) : false;
    """

    private func loadShell() {
        isReady = false
        mermaidLoaded = false
        webView.loadHTMLString(Self.page(dark: isDark), baseURL: baseURL)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isReady = true
        setDark(isDark)
        applyBody()
    }

    /// Runs a script in the app's own content world, isolated from the page.
    private func run(_ script: String, _ arguments: [String: Any] = [:],
                     completion: (@MainActor @Sendable (Result<Any, any Error>) -> Void)? = nil) {
        guard isReady else { return }
        webView.callAsyncJavaScript(script, arguments: arguments, in: nil, in: .defaultClient, completionHandler: completion)
    }

    // MARK: Links

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url else {
            return .allow
        }
        if url.scheme == DocumentFileHandler.scheme {
            let withoutFragment = url.absoluteString.components(separatedBy: "#")[0]
            if let fragment = url.fragment(percentEncoded: false), withoutFragment == baseURL.absoluteString {
                // Footnotes and other in-page anchors.
                run("const e = document.getElementById(id); if (e) e.scrollIntoView({behavior: 'smooth'});",
                    ["id": fragment])
            } else {
                // A link to a local file, relative to the document.
                NSWorkspace.shared.open(DocumentFileHandler.fileURL(for: url))
            }
        } else {
            NSWorkspace.shared.open(url)
        }
        return .cancel
    }

    // MARK: Page

    private static func page(dark: Bool) -> String {
        HTMLPage.make(title: String(localized: "Preview"), body: "", dark: dark, restricted: true)
    }

    /// Scrolls so that the block containing the editor's top line is at the top,
    /// interpolating inside the block by source line.
    private static let syncScript = """
    const max = document.documentElement.scrollHeight - window.innerHeight;
    if (top) { window.scrollTo(0, 0); return; }
    if (bottom) { window.scrollTo(0, max); return; }
    let best = null;
    for (const el of document.querySelectorAll('#content [data-sourcepos]')) {
      const m = /^(\\d+):\\d+-(\\d+):/.exec(el.getAttribute('data-sourcepos'));
      if (!m) continue;
      const s = +m[1], e = +m[2];
      if (s <= line) { best = { el, s, e }; } else { break; }
    }
    if (!best) { window.scrollTo(0, 0); return; }
    const r = best.el.getBoundingClientRect();
    const span = Math.max(1, best.e - best.s + 1);
    const within = Math.min(1, (line - best.s + fraction) / span);
    const y = window.scrollY + r.top + within * r.height;
    window.scrollTo(0, Math.max(0, Math.min(max, y)));
    """
}

/// Hosts the preview's web view. The web view itself lives in `PreviewModel`, so it
/// survives switching between view modes.
struct PreviewView: NSViewRepresentable {
    let model: PreviewModel

    func makeNSView(context: Context) -> WKWebView { model.webView }
    func updateNSView(_ webView: WKWebView, context: Context) {}
}
