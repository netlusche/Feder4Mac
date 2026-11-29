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

        // Follow scrolling so the preview can keep up.
        scrollView.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.editorScrolled(_:)),
                                               name: NSView.boundsDidChangeNotification, object: scrollView.contentView)
        // Window resizes and view mode changes reflow both sides; sync again afterwards.
        textView.postsFrameChangedNotifications = true
        // In focus mode the vertical inset depends on the visible height.
        scrollView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.scrollViewResized(_:)),
                                               name: NSView.frameDidChangeNotification, object: scrollView)
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.editorResized(_:)),
                                               name: NSView.frameDidChangeNotification, object: textView)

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

        @objc func editorScrolled(_ notification: Notification) {
            parent.model.editorDidScroll()
        }

        @objc func scrollViewResized(_ notification: Notification) {
            ((notification.object as? NSScrollView)?.documentView as? MarkdownTextView)?.updateInsets()
        }

        @objc func editorResized(_ notification: Notification) {
            parent.model.scheduleScrollSync()
        }
    }
}
