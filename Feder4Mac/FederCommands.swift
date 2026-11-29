import SwiftUI

/// Menu bar layout following macOS conventions.
///
/// In stage 1 the Feder-specific items are visible but disabled, so the menu
/// structure and shortcuts can be reviewed. They get wired up in later stages:
/// Format (stage 2), View (stages 3 and 4), Export (stage 5), Help (stage 6).
/// Full screen (⌃⌘F) comes from the system View menu.
struct FederCommands: Commands {
    var body: some Commands {
        // File ▸ Export
        CommandGroup(after: .saveItem) {
            Menu("Export") {
                Button("Markdown (.md)…") {}
                Button("HTML (.html)…") {}
                Button("PDF (.pdf)…") {}
                Divider()
                Button("Word (.docx)…") {}
                Button("OpenDocument (.odt)…") {}
            }
            .disabled(true)
        }

        // Format
        CommandMenu("Format") {
            FormatMenuItems()
                .disabled(true)
        }

        // View
        CommandGroup(before: .toolbar) {
            ViewMenuItems()
                .disabled(true)
        }

        // Help
        CommandGroup(replacing: .help) {
            Button("Show Introduction") {}
                .disabled(true)
        }
    }
}

private struct FormatMenuItems: View {
    var body: some View {
        Group {
            Button("Bold") {}
                .keyboardShortcut("b")
            Button("Italic") {}
                .keyboardShortcut("i")
            Button("Strikethrough") {}
                .keyboardShortcut("x", modifiers: [.command, .shift])
            Button("Inline Code") {}
                .keyboardShortcut("c", modifiers: [.command, .shift])
        }
        Divider()
        Group {
            Button("Heading 1") {}
                .keyboardShortcut("1")
            Button("Heading 2") {}
                .keyboardShortcut("2")
            Button("Heading 3") {}
                .keyboardShortcut("3")
        }
        Divider()
        Group {
            Button("Bulleted List") {}
                .keyboardShortcut("l", modifiers: [.command, .shift])
            Button("Numbered List") {}
                .keyboardShortcut("n", modifiers: [.command, .shift])
            Button("Task List") {}
                .keyboardShortcut("o", modifiers: [.command, .shift])
            Button("Quote") {}
                .keyboardShortcut("'")
        }
        Divider()
        Group {
            Button("Link") {}
                .keyboardShortcut("k")
            Button("Image…") {}
                .keyboardShortcut("i", modifiers: [.command, .shift])
            Button("Table") {}
                .keyboardShortcut("t", modifiers: [.command, .shift])
            Button("Code Block") {}
                .keyboardShortcut("c", modifiers: [.command, .option])
        }
    }
}

private struct ViewMenuItems: View {
    var body: some View {
        Group {
            Button("Editor Only") {}
            Button("Split View") {}
            Button("Preview Only") {}
            Button("Switch View") {}
                .keyboardShortcut("p", modifiers: [.command, .option])
            Divider()
            Button("Focus Mode") {}
                .keyboardShortcut("d")
            Button("Hemingway Mode") {}
                .keyboardShortcut("h", modifiers: [.command, .shift])
            Divider()
            Button("Zoom In") {}
                .keyboardShortcut("+")
            Button("Zoom Out") {}
                .keyboardShortcut("-")
            Button("Actual Size") {}
                .keyboardShortcut("0")
            Divider()
        }
    }
}
