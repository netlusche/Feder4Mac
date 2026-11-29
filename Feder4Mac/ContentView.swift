import SwiftUI

struct ContentView: View {
    @Binding var document: MarkdownDocument
    let fileURL: URL?
    @State private var model = EditorModel()

    var body: some View {
        VStack(spacing: 0) {
            EditorView(text: $document.text, model: model)
            Divider()
            BottomBar(model: model)
        }
        .overlay(alignment: .bottom) {
            if let message = model.toast {
                ToastView(message: message)
                    .padding(.bottom, 48)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(minWidth: 480, minHeight: 320)
        .focusedSceneValue(\.editorModel, model)
        .onChange(of: fileURL, initial: true) { _, url in
            model.documentURL = url
        }
    }
}

private struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.callout)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.separator))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
            .padding(.horizontal, 24)
    }
}
