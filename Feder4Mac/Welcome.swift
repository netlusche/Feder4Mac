import AppKit

/// The introduction: a new, untitled document with the welcome text, shown on the first
/// launch and from Help ▸ Show Introduction (as in Feder for Linux). It counts as unchanged,
/// so closing it does not ask to save.
enum Welcome {
    private static let shownKey = "welcomeShown"

    /// Text for the next new document. Read once by `MarkdownDocument`'s factory.
    /// Only touched on the main thread.
    nonisolated(unsafe) private static var pendingText: String?

    /// The welcome text in the app's language (German or English).
    static var text: String {
        let language = Bundle.main.preferredLocalizations.first == "de" ? "de" : "en"
        let url = Bundle.main.url(forResource: "welcome.\(language)", withExtension: "md")
            ?? Bundle.main.url(forResource: "welcome.en", withExtension: "md")
        return url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "# Feder\n"
    }

    /// Opens the introduction in a new window.
    static func open() {
        pendingText = text
        NSDocumentController.shared.newDocument(nil)
        pendingText = nil
    }

    /// Opens the introduction once, on the very first launch.
    static func openOnFirstLaunch() {
        guard !UserDefaults.standard.bool(forKey: shownKey) else { return }
        UserDefaults.standard.set(true, forKey: shownKey)
        open()
    }

    /// Returns and clears the pending text (empty for a normal new document).
    nonisolated static func takePendingText() -> String {
        defer { pendingText = nil }
        return pendingText ?? ""
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Welcome.openOnFirstLaunch()
    }
}
