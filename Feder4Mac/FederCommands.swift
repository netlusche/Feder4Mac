import SwiftUI

/// Menu bar layout following macOS conventions.
///
/// Format, view mode and zoom act on the front window (via `FocusedValues.editorModel`).
/// Full screen (⌃⌘F) comes from the system View menu.
struct FederCommands: Commands {
    var body: some Commands {
        // Edit ▸ Find, Spelling, Substitutions … (standard text editing menus)
        TextEditingCommands()

        // File ▸ Export… (⇧⌘E) and Export As ▸
        // Not ⌘E: on macOS that is Edit ▸ Find ▸ Use Selection for Find, which would take it.
        CommandGroup(replacing: .importExport) {
            ExportMenuItems()
        }

        // Format
        CommandMenu("Format") {
            FormatMenuItems()
        }

        // View
        CommandGroup(before: .toolbar) {
            ViewMenuItems()
        }

        // Help
        CommandGroup(replacing: .help) {
            Button("Show Introduction") { Welcome.open() }
        }
    }
}

private struct ExportMenuItems: View {
    @FocusedValue(\.editorModel) private var editor

    var body: some View {
        Group {
            Button("Export…") { editor?.export(nil) }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            Menu("Export As") {
                ForEach(ExportFormat.allCases) { format in
                    Button(format.isAvailable ? format.menuTitle
                           : String(localized: "\(format.menuTitle) – requires pandoc")) { editor?.export(format) }
                        .disabled(!format.isAvailable)
                }
            }
        }
        .disabled(editor == nil)
    }
}

private struct FormatMenuItems: View {
    @FocusedValue(\.editorModel) private var editor

    var body: some View {
        Group {
            Group {
                Button("Bold") { editor?.bold() }
                    .keyboardShortcut("b")
                Button("Italic") { editor?.italic() }
                    .keyboardShortcut("i")
                Button("Strikethrough") { editor?.strikethrough() }
                    .keyboardShortcut("x", modifiers: [.command, .shift])
                Button("Inline Code") { editor?.inlineCode() }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
            }
            Divider()
            Group {
                Button("Heading 1") { editor?.heading(1) }
                    .keyboardShortcut("1")
                Button("Heading 2") { editor?.heading(2) }
                    .keyboardShortcut("2")
                Button("Heading 3") { editor?.heading(3) }
                    .keyboardShortcut("3")
            }
            Divider()
            Group {
                Button("Bulleted List") { editor?.bulletList() }
                    .keyboardShortcut("l", modifiers: [.command, .shift])
                Button("Numbered List") { editor?.numberedList() }
                    .keyboardShortcut("n", modifiers: [.command, .shift])
                Button("Task List") { editor?.taskList() }
                    .keyboardShortcut("o", modifiers: [.command, .shift])
                Button("Quote") { editor?.quote() }
                    .keyboardShortcut("'")
            }
            Divider()
            Group {
                Button("Link") { editor?.link() }
                    .keyboardShortcut("k")
                Button("Image…") { editor?.chooseImage() }
                    .keyboardShortcut("i", modifiers: [.command, .shift])
                Button("Table") { editor?.table() }
                    .keyboardShortcut("t", modifiers: [.command, .shift])
                Button("Code Block") { editor?.codeBlock() }
                    .keyboardShortcut("c", modifiers: [.command, .option])
                Button("Diagram (Mermaid)") { editor?.diagram() }
                    .keyboardShortcut("m", modifiers: [.command, .shift])
            }
        }
        .disabled(editor == nil || editor?.viewMode == .preview)
    }
}

private struct ViewMenuItems: View {
    @FocusedValue(\.editorModel) private var editor

    var body: some View {
        Group {
            Picker(String(localized: "View"), selection: Binding(
                get: { editor?.viewMode ?? .split },
                set: { editor?.viewMode = $0 }
            )) {
                ForEach(ViewMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Button("Switch View") { editor?.cycleViewMode() }
                .keyboardShortcut("p", modifiers: [.command, .option])
        }
        .disabled(editor == nil)
        Divider()
        Group {
            Toggle("Focus Mode", isOn: Binding(
                get: { editor?.focusMode ?? false },
                set: { editor?.setFocusMode($0) }
            ))
            .keyboardShortcut("d")
            Toggle("Hemingway Mode", isOn: Binding(
                get: { editor?.hemingwayMode ?? false },
                set: { editor?.setHemingwayMode($0) }
            ))
            .keyboardShortcut("h", modifiers: [.command, .shift])
        }
        .disabled(editor == nil)
        Divider()
        Group {
            Button("Zoom In") { editor?.zoom(1) }
                .keyboardShortcut("+")
            Button("Zoom Out") { editor?.zoom(-1) }
                .keyboardShortcut("-")
            Button("Actual Size") { editor?.zoom(0) }
                .keyboardShortcut("0")
        }
        .disabled(editor == nil)
        Divider()
    }
}
