import SwiftUI

/// Placeholder editor for stage 1. Stage 2 replaces it with an `NSTextView`
/// that adds highlighting, the narrow text column and the formatting bar.
struct ContentView: View {
    @Binding var document: MarkdownDocument

    var body: some View {
        TextEditor(text: $document.text)
            .font(.system(size: 16))
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Color(nsColor: .textBackgroundColor))
            .frame(minWidth: 480, minHeight: 320)
    }
}

#Preview {
    ContentView(document: .constant(MarkdownDocument(text: "# Feder4Mac\n\nHello!")))
}
