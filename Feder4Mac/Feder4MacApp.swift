import SwiftUI

@main
struct Feder4MacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // A new document is empty, unless the introduction is being opened.
        DocumentGroup(newDocument: MarkdownDocument(text: Welcome.takePendingText())) { file in
            ContentView(document: file.$document, fileURL: file.fileURL)
        }
        .defaultSize(width: 960, height: 720)
        .commands {
            FederCommands()
        }

        Settings {
            SettingsView()
        }
    }
}
