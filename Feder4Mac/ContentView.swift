import SwiftUI

struct ContentView: View {
    @Binding var document: MarkdownDocument
    let fileURL: URL?
    @State private var model = EditorModel()
    @State private var preview = PreviewModel()
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            SplitLayout(mode: model.viewMode) {
                EditorView(text: $document.text, model: model)
            } trailing: {
                PreviewView(model: preview)
            }
            Divider()
            BottomBar(model: model, showFormatting: model.viewMode != .preview && !model.focusMode)
        }
        .overlay(alignment: .bottom) {
            if let toast = model.toast {
                ToastView(toast: toast)
                    .padding(.bottom, 48)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Toggle(isOn: Binding(get: { model.focusMode }, set: { model.setFocusMode($0) })) {
                    Label(String(localized: "Focus Mode"), systemImage: "scope")
                }
                .help(String(localized: "Focus mode (⌘D)"))
                Toggle(isOn: Binding(get: { model.hemingwayMode }, set: { model.setHemingwayMode($0) })) {
                    Label(String(localized: "Hemingway Mode"), systemImage: "pencil.line")
                }
                .help(String(localized: "Hemingway mode: no deleting (⇧⌘H)"))
                ViewModePicker(mode: $model.viewMode)
                ExportMenu(model: model)
            }
        }
        .frame(minWidth: 480, minHeight: 320)
        .focusedSceneValue(\.editorModel, model)
        .onAppear {
            model.onScroll = { [preview] position in preview.sync(position) }
        }
        .onChange(of: fileURL, initial: true) { _, url in
            model.documentURL = url
            preview.setDocumentURL(url)
        }
        .onChange(of: colorScheme, initial: true) { _, scheme in
            preview.setDark(scheme == .dark)
        }
        .onChange(of: document.text, initial: true) { _, text in
            preview.update(markdown: text)
        }
        .onChange(of: model.viewMode, initial: true) { _, mode in
            preview.setVisible(mode != .editor)
            model.scheduleScrollSync()
            DispatchQueue.main.async {
                if mode == .preview {
                    preview.webView.window?.makeFirstResponder(preview.webView)
                } else {
                    model.focusEditor()
                }
            }
        }
    }
}

private struct ToastView: View {
    let toast: Toast

    var body: some View {
        HStack(spacing: 14) {
            Text(toast.message)
                .multilineTextAlignment(.center)
            ForEach(toast.actions) { action in
                Button(action.title, action: action.perform)
                    .buttonStyle(.link)
                    .fontWeight(.medium)
            }
        }
            .font(.callout)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.separator))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
            .padding(.horizontal, 24)
    }
}

/// Toolbar menu with the export formats (as the export button in Feder for Linux).
private struct ExportMenu: View {
    let model: EditorModel

    var body: some View {
        Menu {
            Button(String(localized: "Export…")) { model.export(nil) }
            Divider()
            ForEach(ExportFormat.allCases) { format in
                Button(format.isAvailable ? format.menuTitle
                       : String(localized: "\(format.menuTitle) – requires pandoc")) { model.export(format) }
                    .disabled(!format.isAvailable)
            }
        } label: {
            Label(String(localized: "Export"), systemImage: "doc.badge.arrow.up")
        }
        .help(String(localized: "Export (⇧⌘E)"))
    }
}
