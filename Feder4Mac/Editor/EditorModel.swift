import AppKit
import Observation
import SwiftUI
import UniformTypeIdentifiers

/// Per-window editor state: the text view, cursor position, statistics, zoom and toasts.
/// Menu commands reach it through `FocusedValues.editorModel`.
@Observable
final class EditorModel {
    static let defaultFontSize: CGFloat = 15
    static let fontSizeRange: ClosedRange<CGFloat> = 9...32
    static let wordsPerMinute = 200
    private static let fontSizeKey = "editorFontSize"

    @ObservationIgnored weak var textView: MarkdownTextView?
    @ObservationIgnored var documentURL: URL?
    /// Called when the editor scrolls; the preview follows.
    @ObservationIgnored var onScroll: ((EditorScrollPosition) -> Void)?

    /// Editor only, split or preview only. Remembered for new windows (not while in focus mode).
    var viewMode: ViewMode = ViewMode.stored {
        didSet {
            if !focusMode { UserDefaults.standard.set(viewMode.rawValue, forKey: ViewMode.storageKey) }
        }
    }

    // MARK: Focus and Hemingway mode (per window, not remembered, as in Feder for Linux)

    private(set) var focusMode = false
    private(set) var hemingwayMode = false
    @ObservationIgnored private var viewModeBeforeFocus: ViewMode = .split
    @ObservationIgnored private var lastBlockedHint = Date.distantPast

    func setFocusMode(_ on: Bool) {
        guard on != focusMode else { return }
        if on {
            viewModeBeforeFocus = viewMode
            focusMode = true
            viewMode = .editor
        } else {
            focusMode = false
            viewMode = viewModeBeforeFocus
        }
        textView?.focusMode = on
        focusEditor()
    }

    func setHemingwayMode(_ on: Bool) {
        guard on != hemingwayMode else { return }
        hemingwayMode = on
        textView?.hemingwayMode = on
        showToast(on ? String(localized: "Hemingway mode on: deleting is disabled. Only forward!")
                     : String(localized: "Hemingway mode off: you can delete again."))
        focusEditor()
    }

    /// A delete, cut or undo was refused in Hemingway mode: beep, and remind at most every 8 s.
    func hemingwayBlocked() {
        NSSound.beep()
        guard Date().timeIntervalSince(lastBlockedHint) > 8 else { return }
        lastBlockedHint = Date()
        showToast(String(localized: "Hemingway mode: deleting is disabled. Just keep writing."))
    }

    func cycleViewMode() {
        viewMode = viewMode.next
    }

    func focusEditor() {
        guard let textView else { return }
        textView.window?.makeFirstResponder(textView)
    }

    @ObservationIgnored private var syncTask: Task<Void, Never>?

    /// Syncs the preview once layout has settled (after resizes and view mode changes).
    func scheduleScrollSync() {
        syncTask?.cancel()
        syncTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            self?.editorDidScroll()
        }
    }

    func editorDidScroll() {
        guard let position = textView?.scrollPosition() else { return }
        onScroll?(position)
    }

    private(set) var line = 1
    private(set) var column = 1
    private(set) var words = 0
    private(set) var characters = 0
    private(set) var readingMinutes = 0
    private(set) var toast: Toast?

    @ObservationIgnored private var statsTask: Task<Void, Never>?
    @ObservationIgnored private var toastTask: Task<Void, Never>?

    var fontSize: CGFloat {
        let stored = UserDefaults.standard.double(forKey: Self.fontSizeKey)
        return stored > 0 ? CGFloat(stored) : Self.defaultFontSize
    }

    // MARK: Text view callbacks

    func attach(_ textView: MarkdownTextView) {
        self.textView = textView
        textView.focusMode = focusMode
        textView.hemingwayMode = hemingwayMode
        textView.onHemingwayBlocked = { [weak self] in self?.hemingwayBlocked() }
        updateStatistics(immediately: true)
        selectionDidChange()
    }

    func textDidChange() {
        updateStatistics(immediately: false)
    }

    func selectionDidChange() {
        guard let textView else { return }
        let string = textView.string as NSString
        let location = min(textView.selectedRange().location, string.length)
        let lineStart = string.lineRange(for: NSRange(location: location, length: 0)).location
        line = string.substring(to: lineStart).utf8.reduce(1) { $1 == 0x0A ? $0 + 1 : $0 }
        column = string.substring(with: NSRange(location: lineStart, length: location - lineStart)).count + 1
    }

    private func updateStatistics(immediately: Bool) {
        statsTask?.cancel()
        statsTask = Task { [weak self] in
            if !immediately {
                try? await Task.sleep(for: .milliseconds(150))
                if Task.isCancelled { return }
            }
            guard let self, let text = self.textView?.string else { return }
            let count = TextStatistics.wordCount(text)
            self.words = count
            self.characters = text.count
            self.readingMinutes = count == 0 ? 0 : max(1, Int((Double(count) / Double(Self.wordsPerMinute)).rounded()))
        }
    }

    // MARK: Formatting

    private func perform(_ action: (EditorActions) -> Void) {
        guard let textView else { return }
        textView.window?.makeFirstResponder(textView)
        action(EditorActions(textView))
    }

    func bold() { perform { $0.wrap("**", "**") } }
    func italic() { perform { $0.wrap("*", "*") } }
    func strikethrough() { perform { $0.wrap("~~", "~~") } }
    func inlineCode() { perform { $0.wrap("`", "`", placeholder: String(localized: "code")) } }
    func heading(_ level: Int) { perform { $0.setHeading(level) } }
    func bulletList() { perform { $0.toggle(.bullet) } }
    func numberedList() { perform { $0.toggle(.number) } }
    func taskList() { perform { $0.toggle(.task) } }
    func quote() { perform { $0.toggle(.quote) } }
    func link() { perform { $0.insertLink() } }
    func table() { perform { $0.insertTable() } }
    func codeBlock() { perform { $0.insertCodeBlock() } }

    func chooseImage() {
        guard let textView, let window = textView.window else { return }
        let panel = NSOpenPanel()
        panel.title = String(localized: "Insert Image")
        panel.prompt = String(localized: "Insert")
        panel.allowedContentTypes = [.png, .jpeg, .gif, .svg, .webP, .heic, .tiff]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if let folder = documentURL?.deletingLastPathComponent() {
            panel.directoryURL = folder
        }
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let url = panel.url, let self else { return }
            let path: String
            if let folder = self.documentURL?.deletingLastPathComponent() {
                path = Self.relativePath(to: url, from: folder)
            } else {
                path = url.path
                self.showToast(String(localized: "Tip: Save the document first, then the image path becomes relative and portable."))
            }
            self.perform { $0.insertImage(path: path) }
        }
    }

    /// Path of `file` relative to `folder`; absolute if it would climb three or more levels.
    static func relativePath(to file: URL, from folder: URL) -> String {
        let target = file.standardizedFileURL.resolvingSymlinksInPath().pathComponents
        let base = folder.standardizedFileURL.resolvingSymlinksInPath().pathComponents
        var common = 0
        while common < min(target.count, base.count), target[common] == base[common] { common += 1 }
        let ups = base.count - common
        guard ups < 3 else { return file.path }
        return (Array(repeating: "..", count: ups) + target[common...]).joined(separator: "/")
    }

    // MARK: Zoom

    func zoom(_ step: Int) {
        let size = step == 0
            ? Self.defaultFontSize
            : min(Self.fontSizeRange.upperBound, max(Self.fontSizeRange.lowerBound, fontSize + CGFloat(step)))
        UserDefaults.standard.set(Double(size), forKey: Self.fontSizeKey)
        textView?.setFontSize(size)
    }

    // MARK: Export

    @ObservationIgnored private var exportPanel: ExportPanel?

    /// Exports the current text. With `format == nil` the panel offers a format choice (⇧⌘E).
    func export(_ format: ExportFormat?) {
        guard let textView, let window = textView.window else { return }
        if let format, !format.isAvailable {
            showToast(ExportError.pandocMissing.localizedDescription, seconds: 6)
            return
        }
        let source = ExportSource(markdown: textView.string, documentURL: documentURL)
        let panel = ExportPanel(source: source, format: format)
        exportPanel = panel
        panel.begin(for: window) { [weak self] format, url in
            self?.exportPanel = nil
            self?.runExport(source, as: format, to: url)
        }
    }

    private func runExport(_ source: ExportSource, as format: ExportFormat, to url: URL) {
        if format == .pdf { showToast(String(localized: "Creating PDF …"), seconds: 60) }
        Task { [weak self] in
            do {
                try await Exporter.export(source, as: format, to: url)
                self?.showToast(String(localized: "Exported: \(url.lastPathComponent)"), actions: [
                    Toast.Action(title: String(localized: "Open")) { NSWorkspace.shared.open(url) },
                    Toast.Action(title: String(localized: "Show in Finder")) {
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                    },
                ], seconds: 8)
            } catch {
                self?.showToast(String(localized: "Export failed: \(error.localizedDescription)"), seconds: 8)
            }
        }
    }

    // MARK: Toast

    func showToast(_ message: String, actions: [Toast.Action] = [], seconds: Double = 3.5) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = Toast(message: message, actions: actions) }
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { self?.toast = nil }
        }
    }
}

/// A short message above the bottom bar, optionally with buttons (e.g. "Open" after an export).
struct Toast: Identifiable {
    struct Action: Identifiable {
        let id = UUID()
        let title: String
        let perform: () -> Void
    }

    let id = UUID()
    let message: String
    var actions: [Action] = []
}

enum TextStatistics {
    private static let fencedCode = try! NSRegularExpression(pattern: "```.*?```", options: [.dotMatchesLineSeparators])
    private static let link = try! NSRegularExpression(pattern: #"!?\[([^\]]*)\]\([^)]*\)"#)
    private static let word = try! NSRegularExpression(pattern: #"\w[\w'’-]*"#)

    /// Counts words like Feder for Linux: without fenced code and link targets.
    static func wordCount(_ text: String) -> Int {
        var s = text
        s = fencedCode.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length), withTemplate: " ")
        s = link.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length), withTemplate: "$1")
        return word.numberOfMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length))
    }
}

struct EditorModelKey: FocusedValueKey {
    typealias Value = EditorModel
}

extension FocusedValues {
    var editorModel: EditorModel? {
        get { self[EditorModelKey.self] }
        set { self[EditorModelKey.self] = newValue }
    }
}
