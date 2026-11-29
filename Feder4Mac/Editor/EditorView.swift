import AppKit
import SwiftUI

/// Hosts `MarkdownTextView` in SwiftUI and keeps it in sync with the document text.
struct EditorView: NSViewRepresentable {
    @Binding var text: String
    let model: EditorModel

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let textView = MarkdownTextView(fontSize: model.fontSize)
        textView.string = text
        textView.delegate = context.coordinator
        textView.setSelectedRange(NSRange(location: 0, length: 0))

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor
        scrollView.documentView = textView

        model.attach(textView)
        DispatchQueue.main.async {
            textView.window?.makeFirstResponder(textView)
        }
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard !context.coordinator.isPushingText,
              let textView = scrollView.documentView as? MarkdownTextView,
              textView.string != text else { return }
        // The document changed from outside the editor (e.g. Revert To).
        let selection = textView.selectedRange()
        textView.string = text
        let length = (text as NSString).length
        textView.setSelectedRange(NSRange(location: min(selection.location, length), length: 0))
        model.textDidChange()
        model.selectionDidChange()
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: EditorView
        var isPushingText = false

        /// The editor keeps its own undo history. SwiftUI registers an undo step for every
        /// change of the document binding (one per keystroke); keeping the text view on its
        /// own manager gives normal macOS undo (whole words, one step per formatting command).
        let undoManager = UndoManager()

        init(_ parent: EditorView) {
            self.parent = parent
        }

        func undoManager(for view: NSTextView) -> UndoManager? {
            undoManager
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            isPushingText = true
            parent.text = textView.string
            isPushingText = false
            parent.model.textDidChange()
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            parent.model.selectionDidChange()
        }
    }
}
