import AppKit
import WebKit

/// Mermaid diagrams: ```mermaid code blocks become SVG.
///
/// Mermaid ships with the app (`mermaid.min.js`, pinned version) and only ever runs in the
/// app's own isolated script world. JavaScript from the document itself stays disabled,
/// and nothing is loaded from the network.
enum Mermaid {
    /// Whether rendered HTML contains at least one Mermaid block.
    static func contains(_ html: String) -> Bool {
        html.contains(codeMarker)
    }

    private static let codeMarker = "<code class=\"language-mermaid\">"

    /// pandoc writes diagrams as ```` ```{.mermaid} ````; cmark turns that into
    /// `language-{.mermaid}`. Make it a normal Mermaid block, as Feder for Linux does.
    static func normalizingPandocSyntax(_ html: String) -> String {
        guard html.contains("<code class=\"language-{") else { return html }
        let range = NSRange(html.startIndex..., in: html)
        return pandocClass.stringByReplacingMatches(in: html, range: range, withTemplate: codeMarker)
    }

    private static let pandocClass = try! NSRegularExpression(
        pattern: #"<code class="language-\{[^"]*?\.mermaid\b[^"]*">"#)

    /// Mermaid itself (12.4.1, the same file as Feder for Linux) plus `federMermaid`, the small helper the preview and the exports call.
    /// Ends with `true` so evaluating it returns a plain value.
    static let script: String = {
        let library = Bundle.main.url(forResource: "mermaid.min", withExtension: "js")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        return library + "\n" + helper + "\ntrue;"
    }()

    /// `federMermaid.apply(dark, root)` replaces every `<pre><code class="language-mermaid">`
    /// in `root` with `<div class="mermaid-diagram">` holding the SVG (or the error), keeping
    /// `data-sourcepos` for scroll sync. Results are cached by theme and source, so unchanged
    /// diagrams come back synchronously and the preview does not flicker while typing.
    private static let helper = """
    globalThis.federMermaid = (() => {
      const cache = new Map();
      const lastGood = [];
      let settings = null, counter = 0, generation = 0, queue = Promise.resolve();

      // Pie charts in the GNOME palette, the same colours as Feder for Linux (Mermaid's own are
      // pastel in light and almost black in dark mode). Mind map branches get calm mid tones in dark mode.
      const lightVariables = {
        pie1: '#62a0ea', pie2: '#ffa348', pie3: '#57e389', pie4: '#c061cb', pie5: '#f8e45c', pie6: '#f66151',
        pie7: '#cdab8f', pie8: '#9a9996', pie9: '#99c1f1', pie10: '#ffbe6f', pie11: '#8ff0a4', pie12: '#dc8add',
        pieStrokeColor: '#ffffff', pieOuterStrokeColor: '#deddda', pieSectionTextColor: '#1e1e1e',
        pieTitleTextColor: '#1e1e1e', pieLegendTextColor: '#1e1e1e', pieOpacity: '1'
      };
      const darkVariables = {
        pie1: '#3584e4', pie2: '#e66100', pie3: '#2ec27e', pie4: '#9141ac', pie5: '#e5a50a', pie6: '#e01b24',
        pie7: '#986a44', pie8: '#5e5c64', pie9: '#62a0ea', pie10: '#ffa348', pie11: '#57e389', pie12: '#c061cb',
        pieStrokeColor: '#1d1d20', pieOuterStrokeColor: '#5e5c64', pieSectionTextColor: '#ffffff',
        pieTitleTextColor: '#f0f0f0', pieLegendTextColor: '#f0f0f0', pieOpacity: '1',
        background: '#1d1d20', edgeLabelBackground: '#2a2a2e'
      };
      ['#4a7fc1', '#8a63b5', '#3d9480', '#c08a3e', '#b4566a', '#5f7186', '#7a9a4a', '#9a6a50'].forEach((tone, i) => {
        darkVariables['cScale' + i] = tone;
        darkVariables['cScaleLabel' + i] = '#ffffff';
      });

      function configure(t, width) {
        const next = t + ' ' + width;
        if (next === settings) return;
        settings = next;
        mermaid.initialize({
          startOnLoad: false, securityLevel: 'strict', suppressErrorRendering: true,
          theme: t, themeVariables: t === 'dark' ? darkVariables : lightVariables,
          fontFamily: getComputedStyle(document.body).fontFamily,
          // Gantt charts are laid out for a fixed width: use the text column.
          gantt: { useWidth: width }
        });
      }

      function columnWidth(root) {
        const style = getComputedStyle(root);
        return Math.round(root.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight)) || 640;
      }

      function render(source, t, width) {
        const key = t + '\\n' + source;
        const job = queue.then(async () => {
          if (cache.has(key)) return cache.get(key);
          configure(t, width);
          const id = 'feder-mermaid-' + (++counter);
          let result;
          try {
            result = { svg: (await mermaid.render(id, source)).svg };
          } catch (e) {
            result = { error: String((e && e.message) || e).trim() };
          } finally {
            for (const leftover of [id, 'd' + id]) document.getElementById(leftover)?.remove();
          }
          cache.set(key, result);
          if (cache.size > 200) cache.delete(cache.keys().next().value);
          return result;
        });
        queue = job.catch(() => {});
        return job;
      }

      function make(pre, result, fallback) {
        const wrapper = document.createElement('div');
        wrapper.className = 'mermaid-diagram';
        const pos = pre.getAttribute('data-sourcepos');
        if (pos) wrapper.setAttribute('data-sourcepos', pos);
        if (result.svg) {
          wrapper.innerHTML = result.svg;
        } else {
          wrapper.classList.add('mermaid-failed');
          // While a diagram is being edited, keep the last working version visible (faded).
          if (fallback) {
            const stale = document.createElement('div');
            stale.className = 'mermaid-stale';
            stale.innerHTML = fallback.svg;
            wrapper.append(stale);
          }
          const message = document.createElement('pre');
          message.className = 'mermaid-error';
          message.textContent = result.error;
          wrapper.append(message);
        }
        return wrapper;
      }

      async function apply(dark, root) {
        const t = dark ? 'dark' : 'default';
        const gen = ++generation;
        const width = columnWidth(root);
        const codes = [...root.querySelectorAll('pre > code.language-mermaid')];
        await Promise.all(codes.map(async (code, i) => {
          const pre = code.parentElement, source = code.textContent;
          const previous = lastGood[i] && lastGood[i].theme === t ? lastGood[i].result : null;
          let node = pre;
          let result = cache.get(t + '\\n' + source);
          if (!result) {
            // Show the previous diagram at this position until the new one is ready.
            if (previous) { node = make(pre, previous); pre.replaceWith(node); }
            result = await render(source, t, width);
            if (gen !== generation) return;
          }
          node.replaceWith(make(pre, result, previous));
          if (result.svg) lastGood[i] = { theme: t, result };
        }));
        return gen === generation;
      }

      return { apply };
    })();
    """

    // MARK: Blocks in the source

    /// A Mermaid code block as cmark found it: source lines (1-based, fences included),
    /// the byte column where the fence starts, and the diagram text (HTML-escaped).
    struct Block {
        let firstLine: Int
        let lastLine: Int
        let column: Int
        let escapedSource: String
    }

    private static let blockPattern = try! NSRegularExpression(
        pattern: #"<pre data-sourcepos="(\d+):(\d+)-(\d+):\d+"><code class="language-mermaid">(.*?)</code></pre>"#,
        options: [.dotMatchesLineSeparators])

    static func blocks(in html: String) -> [Block] {
        let range = NSRange(html.startIndex..., in: html)
        return blockPattern.matches(in: html, range: range).compactMap { match in
            func group(_ i: Int) -> String? { Range(match.range(at: i), in: html).map { String(html[$0]) } }
            guard let first = group(1).flatMap(Int.init), let column = group(2).flatMap(Int.init),
                  let last = group(3).flatMap(Int.init), let source = group(4) else { return nil }
            return Block(firstLine: first, lastLine: last, column: column, escapedSource: source)
        }
    }

    /// Replaces the given blocks in the Markdown source with image lines (for pandoc).
    /// Keeps the prefix before the fence (list indentation, `> `) so the structure stays.
    static func replacing(_ replacements: [(block: Block, image: String)], in markdown: String) -> String {
        var lines = markdown.components(separatedBy: "\n")
        for (block, image) in replacements.sorted(by: { $0.block.firstLine > $1.block.firstLine }) {
            let first = block.firstLine - 1, last = min(block.lastLine, lines.count) - 1
            guard first >= 0, first <= last else { continue }
            let prefix = String(decoding: lines[first].utf8.prefix(max(0, block.column - 1)), as: UTF8.self)
            let blank = prefix.replacingOccurrences(of: #"\s+$"#, with: "", options: .regularExpression)
            lines.replaceSubrange(first...last, with: [blank, prefix + image, blank])
        }
        return lines.joined(separator: "\n")
    }
}

/// Renders Mermaid diagrams for the exports in an off-screen web view (always light).
final class MermaidRenderer: NSObject, WKNavigationDelegate {
    private let webView: WKWebView
    private let window: NSWindow
    private var loading: CheckedContinuation<Void, Error>?

    private init(width: CGFloat) {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        let frame = NSRect(x: 0, y: 0, width: width, height: 800)
        webView = WKWebView(frame: frame, configuration: configuration)
        // Layout and snapshots need the web view in a window; this one stays off screen.
        window = NSWindow(contentRect: NSRect(x: -10_000, y: -10_000, width: width, height: frame.height),
                          styleMask: [.borderless], backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.contentView = webView
        webView.navigationDelegate = self
    }

    /// The HTML body with every Mermaid block replaced by its SVG (for HTML and PDF).
    /// `width` is the layout width of the target page.
    static func inlineDiagrams(in body: String, width: CGFloat) async throws -> String {
        guard Mermaid.contains(body) else { return body }
        let renderer = MermaidRenderer(width: width)
        defer { renderer.close() }
        try await renderer.load(body: body)
        let result = try await renderer.webView.callAsyncJavaScript(
            "const c = document.getElementById('content'); await federMermaid.apply(false, c); return c.innerHTML;",
            arguments: [:], in: nil, contentWorld: .defaultClient)
        return result as? String ?? body
    }

    /// One PNG per block (twice the layout resolution) with its width in CSS pixels,
    /// or nil where the diagram has an error.
    static func pngs(for blocks: [Mermaid.Block], width: CGFloat) async throws -> [(data: Data, width: CGFloat)?] {
        guard !blocks.isEmpty else { return [] }
        let renderer = MermaidRenderer(width: width)
        defer { renderer.close() }
        let body = blocks.map { "<pre><code class=\"language-mermaid\">\($0.escapedSource)</code></pre>" }.joined()
        try await renderer.load(body: body)
        let measured = try await renderer.webView.callAsyncJavaScript("""
            const c = document.getElementById('content');
            await federMermaid.apply(false, c);
            const rects = [...c.children].map(w => {
              const svg = w.classList.contains('mermaid-failed') ? null : w.querySelector('svg');
              if (!svg) return null;
              const r = svg.getBoundingClientRect();
              return [r.left + scrollX, r.top + scrollY, r.width, r.height];
            });
            return { height: document.documentElement.scrollHeight, rects };
            """, arguments: [:], in: nil, contentWorld: .defaultClient) as? [String: Any]
        guard let measured, let height = measured["height"] as? Double,
              let rects = measured["rects"] as? [Any] else { return blocks.map { _ in nil } }

        // Make the whole page visible so every diagram can be captured.
        renderer.window.setContentSize(NSSize(width: width, height: height))
        renderer.webView.frame = NSRect(x: 0, y: 0, width: width, height: height)

        var images: [(data: Data, width: CGFloat)?] = []
        for rect in rects {
            guard let values = rect as? [Double], values.count == 4, values[2] > 0, values[3] > 0 else {
                images.append(nil)
                continue
            }
            let configuration = WKSnapshotConfiguration()
            configuration.rect = CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
            // snapshotWidth is in points and the image gets the window's backing scale on top:
            // aim for exactly twice the layout size in pixels on any screen.
            configuration.snapshotWidth = NSNumber(value: values[2] * 2 / renderer.window.backingScaleFactor)
            let image = try await renderer.webView.takeSnapshot(configuration: configuration)
            guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
                  let png = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:]) else {
                images.append(nil)
                continue
            }
            images.append((png, CGFloat(values[2])))
        }
        return images
    }

    private func load(body: String) async throws {
        let page = HTMLPage.make(title: "Mermaid", body: body, dark: false, restricted: true)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            loading = continuation
            webView.loadHTMLString(page, baseURL: nil)
        }
        _ = try await webView.evaluateJavaScript(Mermaid.script, in: nil, contentWorld: .defaultClient)
    }

    private func close() {
        window.close()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loading?.resume()
        loading = nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        loading?.resume(throwing: error)
        loading = nil
    }
}
