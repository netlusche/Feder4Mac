import SwiftUI

/// The three window layouts, as in Feder for Linux.
enum ViewMode: String, CaseIterable, Identifiable {
    case editor, split, preview

    static let storageKey = "viewMode"

    static var stored: ViewMode {
        UserDefaults.standard.string(forKey: storageKey).flatMap(ViewMode.init(rawValue:)) ?? .split
    }

    var id: String { rawValue }

    /// Order of ⌥⌘P: split → editor → preview → split.
    var next: ViewMode {
        switch self {
        case .split: .editor
        case .editor: .preview
        case .preview: .split
        }
    }

    var title: String {
        switch self {
        case .editor: String(localized: "Editor Only")
        case .split: String(localized: "Split View")
        case .preview: String(localized: "Preview Only")
        }
    }

    var symbol: String {
        switch self {
        case .editor: "doc.plaintext"
        case .split: "rectangle.split.2x1"
        case .preview: "eye"
        }
    }
}

/// Toolbar control for the view mode.
struct ViewModePicker: View {
    @Binding var mode: ViewMode

    var body: some View {
        Picker(String(localized: "View"), selection: $mode) {
            ForEach(ViewMode.allCases) { mode in
                Label(mode.title, systemImage: mode.symbol)
                    .help(mode.title)
                    .tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .labelStyle(.iconOnly)
        .help(String(localized: "View (⌥⌘P)"))
    }
}

/// Editor and preview side by side with a draggable divider. Both views stay alive in every
/// mode (hidden ones get zero width), so undo history, selection and the loaded preview survive.
struct SplitLayout<Leading: View, Trailing: View>: View {
    let mode: ViewMode
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    @State private var ratio: CGFloat = 0.5
    @State private var hoveringDivider = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let divider: CGFloat = mode == .split ? SplitDivider.width : 0
            let leadingWidth: CGFloat = switch mode {
            case .editor: width
            case .preview: 0
            case .split: ((width - divider) * ratio).rounded()
            }
            HStack(spacing: 0) {
                leading
                    .frame(width: max(0, leadingWidth))
                    .opacity(mode == .preview ? 0 : 1)
                    .allowsHitTesting(mode != .preview)
                if mode == .split {
                    SplitDivider { delta in
                        ratio = min(0.8, max(0.2, ratio + delta / max(width - divider, 1)))
                    }
                    .frame(width: divider)
                }
                trailing
                    .frame(width: max(0, width - leadingWidth - divider))
                    .opacity(mode == .editor ? 0 : 1)
                    .allowsHitTesting(mode != .editor)
            }
        }
    }
}

/// The divider between editor and preview: a thin line in its own narrow strip.
///
/// It is an AppKit view so that macOS shows the resize cursor through a cursor rect;
/// the strip does not overlap the editor or the web view, which set their own cursors.
private struct SplitDivider: NSViewRepresentable {
    static let width: CGFloat = 7
    let onDrag: (CGFloat) -> Void

    func makeNSView(context: Context) -> DividerView {
        let view = DividerView()
        view.onDrag = onDrag
        return view
    }

    func updateNSView(_ view: DividerView, context: Context) {
        view.onDrag = onDrag
    }

    final class DividerView: NSView {
        var onDrag: ((CGFloat) -> Void)?

        override func resetCursorRects() {
            addCursorRect(bounds, cursor: .resizeLeftRight)
        }

        override func draw(_ dirtyRect: NSRect) {
            NSColor.textBackgroundColor.setFill()
            bounds.fill()
            NSColor.separatorColor.setFill()
            NSRect(x: floor(bounds.midX), y: bounds.minY, width: 1, height: bounds.height).fill()
        }

        override func viewDidChangeEffectiveAppearance() {
            super.viewDidChangeEffectiveAppearance()
            needsDisplay = true
        }

        /// Where inside the divider the drag started, so the line stays under the pointer.
        private var grabOffset: CGFloat = 0

        // Keep the resize cursor while dragging, even when the pointer runs ahead of the divider.
        override func mouseDown(with event: NSEvent) {
            NSCursor.resizeLeftRight.push()
            grabOffset = convert(event.locationInWindow, from: nil).x - bounds.midX
        }

        override func mouseDragged(with event: NSEvent) {
            // Distance from the divider's current position to the pointer, from absolute
            // positions (event deltas are unreliable for jumps).
            let x = convert(event.locationInWindow, from: nil).x
            onDrag?(x - bounds.midX - grabOffset)
        }

        override func mouseUp(with event: NSEvent) {
            NSCursor.pop()
            window?.invalidateCursorRects(for: self)
        }
    }
}
