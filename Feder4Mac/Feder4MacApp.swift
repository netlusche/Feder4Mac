import SwiftUI

@main
struct Feder4MacApp: App {
    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document)
        }
        .defaultSize(width: 960, height: 720)
        .commands {
            FederCommands()
        }
    }
}
