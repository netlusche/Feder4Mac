import SwiftUI

@main
struct Feder4MacApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document, fileURL: file.fileURL)
        }
        .defaultSize(width: 960, height: 720)
        .commands {
            FederCommands()
        }
    }
}
