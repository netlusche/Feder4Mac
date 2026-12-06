import AppKit
import UniformTypeIdentifiers
import WebKit

/// The export formats, as in Feder for Linux. (A Markdown copy is "Save As…" or "Duplicate".)
enum ExportFormat: String, CaseIterable, Identifiable {
    case html, pdf, docx, odt

    var id: String { rawValue }
    var fileExtension: String { rawValue }

    var title: String {
        switch self {
        case .html: String(localized: "HTML page")
        case .pdf: String(localized: "PDF document")
        case .docx: String(localized: "Word document")
        case .odt: String(localized: "OpenDocument text")
        }
    }

    /// Menu title, e.g. "PDF document (.pdf)".
    var menuTitle: String { "\(title) (.\(fileExtension))" }

    var contentType: UTType {
        UTType(filenameExtension: fileExtension) ?? .data
    }

    var needsPandoc: Bool { self == .docx || self == .odt }

    /// Whether the format can be used right now (docx/odt need pandoc).
    var isAvailable: Bool { !needsPandoc || Pandoc.executable != nil }
}

/// The optional pandoc installation used for Word and OpenDocument.
nonisolated enum Pandoc {
    /// Apps started from the Finder do not see the shell's PATH, so look in the usual places.
    private static let candidates = ["/opt/homebrew/bin/pandoc", "/usr/local/bin/pandoc", "/opt/local/bin/pandoc"]

    static var executable: URL? {
        candidates.first { FileManager.default.isExecutableFile(atPath: $0) }.map(URL.init(fileURLWithPath:))
    }

    static let installCommand = "brew install pandoc"
}

/// What an export needs to know about the document.
struct ExportSource {
    let markdown: String
    let documentURL: URL?

    /// Title for the page / metadata: the first `# ` heading, else the file name.
    var title: String {
        for line in markdown.split(separator: "\n", omittingEmptySubsequences: true) {
            if line.hasPrefix("# ") {
                let heading = line.dropFirst(2).trimmingCharacters(in: .whitespaces)
                if !heading.isEmpty { return heading }
            }
        }
        return suggestedName
    }

    /// File name without extension: the document's name, else its first heading, else "Untitled".
    var suggestedName: String {
        if let documentURL { return documentURL.deletingPathExtension().lastPathComponent }
        let heading = markdown.split(separator: "\n").first { $0.hasPrefix("# ") }
            .map { String($0.dropFirst(2)) } ?? ""
        let cleaned = heading.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || " -_".unicodeScalars.contains($0) }
        let name = String(String.UnicodeScalarView(cleaned)).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? String(localized: "Untitled") : String(name.prefix(60))
    }

    var folder: URL? { documentURL?.deletingLastPathComponent() }
}

enum ExportError: LocalizedError {
    case pandocMissing
    case pandocFailed(String)
    case pdfFailed

    var errorDescription: String? {
        switch self {
        case .pandocMissing:
            String(localized: "Word and OpenDocument export needs pandoc: \(Pandoc.installCommand)")
        case .pandocFailed(let message): message
        case .pdfFailed: String(localized: "The PDF could not be created.")
        }
    }
}

/// Runs one export. HTML is written directly, PDF is printed by WebKit (A4, 20 mm margins,
/// like the preview), Word and OpenDocument are converted by pandoc.
enum Exporter {
    static func export(_ source: ExportSource, as format: ExportFormat, to url: URL) async throws {
        switch format {
        case .html:
            // Diagrams are embedded as SVG, so the file needs neither Mermaid nor the internet.
            let body = try await MermaidRenderer.inlineDiagrams(in: MarkdownRenderer.html(from: source.markdown),
                                                                width: htmlColumnWidth)
            let page = HTMLPage.make(title: source.title, body: body, dark: false, restricted: false)
            try page.write(to: url, atomically: true, encoding: .utf8)
        case .pdf:
            let body = try await MermaidRenderer.inlineDiagrams(in: MarkdownRenderer.html(from: source.markdown),
                                                                width: PDFPrinter.contentWidth + 64)
            try await PDFPrinter().print(source, body: body, to: url)
        case .docx, .odt:
            try await runPandoc(source, format: format, to: url)
        }
    }

    /// Page widths for laying out diagrams. The page adds 32 px padding on each side, so the
    /// text column is 704 px in HTML (44em), the printed column in PDF and 576 px (about 15 cm)
    /// in Word/ODT.
    private static let htmlColumnWidth: CGFloat = 704 + 64
    private static let documentColumnWidth: CGFloat = 576 + 64

    // MARK: pandoc

    /// pandoc cannot draw Mermaid diagrams: replace each block with a PNG rendered by WebKit.
    /// Blocks with an error stay as code. Returns the Markdown and the folder to delete afterwards.
    private static func markdownWithDiagramImages(_ markdown: String) async throws -> (String, URL?) {
        let blocks = Mermaid.blocks(in: MarkdownRenderer.html(from: markdown))
        guard !blocks.isEmpty else { return (markdown, nil) }
        let images = try await MermaidRenderer.pngs(for: blocks, width: documentColumnWidth)
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("Feder4Mac-Diagrams-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var replacements: [(block: Mermaid.Block, image: String)] = []
        for (index, (block, image)) in zip(blocks, images).enumerated() {
            guard let image else { continue }
            let file = folder.appendingPathComponent("diagram-\(index + 1).png")
            try image.data.write(to: file)
            replacements.append((block, "![](<\(file.path)>){width=\(Int(image.width.rounded()))px}"))
        }
        return (Mermaid.replacing(replacements, in: markdown), folder)
    }

    private static func runPandoc(_ source: ExportSource, format: ExportFormat, to url: URL) async throws {
        guard let pandoc = Pandoc.executable else { throw ExportError.pandocMissing }
        let process = Process()
        process.executableURL = pandoc
        process.arguments = ["-f", "markdown", "-t", format.rawValue, "-s", "-o", url.path,
                             "--metadata", "pagetitle=\(source.title)"]
        // Relative image paths resolve against the document's folder.
        if let folder = source.folder { process.currentDirectoryURL = folder }
        let input = Pipe(), errors = Pipe()
        process.standardInput = input
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errors

        let (withDiagrams, diagramFolder) = try await markdownWithDiagramImages(source.markdown)
        defer { if let diagramFolder { try? FileManager.default.removeItem(at: diagramFolder) } }
        // pandoc would download images from the web; the app never goes online by itself.
        let markdown = Data(RemoteImages.strip(withDiagrams).utf8)
        let writer = input.fileHandleForWriting
        let status: Int32 = try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(throwing: error)
                return
            }
            // Feed the text from a background queue so a large document cannot block the app.
            DispatchQueue.global().async {
                writer.write(markdown)
                try? writer.close()
            }
        }
        guard status == 0 else {
            let message = String(data: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .split(separator: "\n").last.map(String.init)
            throw ExportError.pandocFailed(message ?? String(localized: "pandoc exit code \(Int(status))"))
        }
    }
}

/// Prints the page to an A4 PDF with an off-screen web view.
final class PDFPrinter: NSObject, WKNavigationDelegate {
    private static let a4 = NSSize(width: 595.28, height: 841.89)
    private static let margin: CGFloat = 20 / 25.4 * 72 // 20 mm in points
    /// Width of the printed text column.
    static let contentWidth = a4.width - 2 * margin

    private var webView: WKWebView?
    private var window: NSWindow?
    private var url: URL?
    private var continuation: CheckedContinuation<Void, Error>?

    /// - Parameter body: the rendered HTML body, diagrams already drawn.
    func print(_ source: ExportSource, body: String, to url: URL) async throws {
        self.url = url
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(DocumentFileHandler(), forURLScheme: DocumentFileHandler.scheme)
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        // Code blocks, table headers and quotes have backgrounds, as in the Linux PDF.
        configuration.preferences.shouldPrintBackgrounds = true
        let frame = NSRect(origin: .zero, size: NSSize(width: Self.a4.width - 2 * Self.margin, height: Self.a4.height))
        let webView = WKWebView(frame: frame, configuration: configuration)
        webView.navigationDelegate = self
        // Printing needs the web view in a window; this one stays off screen.
        let window = NSWindow(contentRect: NSRect(x: -10_000, y: -10_000, width: frame.width, height: frame.height),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = webView
        self.webView = webView
        self.window = window

        let page = HTMLPage.make(title: source.title, body: body, dark: false, restricted: true)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            self.continuation = continuation
            webView.loadHTMLString(page, baseURL: DocumentFileHandler.baseURL(for: source.documentURL))
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url, let window else { return finish(ExportError.pdfFailed) }
        let info = NSPrintInfo(dictionary: [.jobSavingURL: url])
        info.jobDisposition = .save
        info.paperSize = Self.a4
        info.topMargin = Self.margin
        info.bottomMargin = Self.margin
        info.leftMargin = Self.margin
        info.rightMargin = Self.margin
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false

        let operation = webView.printOperation(with: info)
        operation.showsPrintPanel = false
        operation.showsProgressPanel = false
        // Without a frame the web view's print view renders blank pages.
        operation.view?.frame = webView.bounds
        operation.runModal(for: window, delegate: self,
                           didRun: #selector(printOperationDidRun(_:success:contextInfo:)), contextInfo: nil)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        finish(error)
    }

    /// AppKit calls this from its own print thread, so hop back to the main thread.
    @objc nonisolated private func printOperationDidRun(_ operation: NSPrintOperation, success: Bool,
                                                        contextInfo: UnsafeMutableRawPointer?) {
        Task { @MainActor in
            self.finish(success ? nil : ExportError.pdfFailed)
        }
    }

    private func finish(_ error: (any Error)?) {
        window?.close()
        window = nil
        webView = nil
        guard let continuation else { return }
        self.continuation = nil
        if let error { continuation.resume(throwing: error) } else { continuation.resume() }
    }
}
