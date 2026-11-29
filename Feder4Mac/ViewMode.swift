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
            let divider: CGFloat = mode == .split ? 1 : 0
            let leadingWidth: CGFloat = switch mode {
            case .editor: width
            case .preview: 0
            case .split: (width * ratio).rounded()
            }
            HStack(spacing: 0) {
                leading
                    .frame(width: max(0, leadingWidth))
                    .opacity(mode == .preview ? 0 : 1)
                    .allowsHitTesting(mode != .preview)
                if mode == .split {
                    Rectangle()
                        .fill(Color(nsColor: .separatorColor))
                        .frame(width: 1)
                        .overlay {
                            Color.clear
                                .frame(width: 9)
                                .contentShape(Rectangle())
                                .onHover { inside in
                                    if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() }
                                }
                                .gesture(
                                    DragGesture(minimumDistance: 0, coordinateSpace: .named("split"))
                                        .onChanged { value in
                                            ratio = min(0.8, max(0.2, value.location.x / max(width, 1)))
                                        }
                                )
                        }
                }
                trailing
                    .frame(width: max(0, width - leadingWidth - divider))
                    .opacity(mode == .editor ? 0 : 1)
                    .allowsHitTesting(mode != .editor)
            }
            .coordinateSpace(name: "split")
        }
    }
}
