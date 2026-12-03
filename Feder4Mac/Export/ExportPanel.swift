import AppKit
import UniformTypeIdentifiers

/// Save panel for exports. With `format == nil` it shows a format pop-up (⇧⌘E, like
/// "Export" in Pages or Preview) and remembers the last choice.
@MainActor
final class ExportPanel: NSObject {
    private static let lastFormatKey = "exportFormat"

    private let panel = NSSavePanel()
    private let source: ExportSource
    private var format: ExportFormat
    private var popUp: NSPopUpButton?
    private var hint: NSTextField?

    static var lastFormat: ExportFormat {
        UserDefaults.standard.string(forKey: lastFormatKey).flatMap(ExportFormat.init(rawValue:)) ?? .pdf
    }

    init(source: ExportSource, format: ExportFormat?) {
        self.source = source
        let initial = format ?? Self.lastFormat
        self.format = initial.isAvailable ? initial : .pdf
        super.init()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.directoryURL = source.folder
        // The panel starts with a placeholder name ("Untitled"); use the document's name instead.
        panel.nameFieldStringValue = source.suggestedName
        if format == nil {
            panel.title = String(localized: "Export")
            panel.accessoryView = makeAccessoryView()
        } else {
            panel.title = String(localized: "Export as \(self.format.title)")
        }
        panel.prompt = String(localized: "Export")
        apply(self.format)
    }

    /// Shows the panel as a sheet; calls `completion` with the chosen format and file.
    func begin(for window: NSWindow, completion: @escaping (ExportFormat, URL) -> Void) {
        panel.beginSheetModal(for: window) { [self] response in
            guard response == .OK, let url = panel.url else { return }
            if popUp != nil { UserDefaults.standard.set(format.rawValue, forKey: Self.lastFormatKey) }
            completion(format, url)
        }
    }

    private func apply(_ format: ExportFormat) {
        self.format = format
        panel.allowedContentTypes = [format.contentType]
        let base = (panel.nameFieldStringValue as NSString).deletingPathExtension
        panel.nameFieldStringValue = (base.isEmpty ? source.suggestedName : base) + "." + format.fileExtension
    }

    private func makeAccessoryView() -> NSView {
        let label = NSTextField(labelWithString: String(localized: "Format:"))
        let popUp = NSPopUpButton(frame: .zero, pullsDown: false)
        popUp.autoenablesItems = false
        for format in ExportFormat.allCases {
            let title = format.isAvailable ? format.menuTitle
                : String(localized: "\(format.menuTitle) – requires pandoc")
            popUp.addItem(withTitle: title)
            popUp.lastItem?.representedObject = format.rawValue
            popUp.lastItem?.isEnabled = format.isAvailable
        }
        popUp.selectItem(at: ExportFormat.allCases.firstIndex(of: format) ?? 0)
        popUp.target = self
        popUp.action = #selector(formatChanged(_:))
        self.popUp = popUp

        let row = NSStackView(views: [label, popUp])
        row.orientation = .horizontal
        row.spacing = 8

        let stack = NSStackView(views: [row])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 20, bottom: 12, right: 20)
        if Pandoc.executable == nil {
            let hint = NSTextField(wrappingLabelWithString:
                String(localized: "Word and OpenDocument need pandoc. Install it with: \(Pandoc.installCommand)"))
            hint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            hint.textColor = .secondaryLabelColor
            hint.alignment = .center
            hint.preferredMaxLayoutWidth = 360
            stack.addArrangedSubview(hint)
            self.hint = hint
        }
        stack.layoutSubtreeIfNeeded()
        stack.frame.size = stack.fittingSize
        return stack
    }

    @objc private func formatChanged(_ sender: NSPopUpButton) {
        guard let raw = sender.selectedItem?.representedObject as? String,
              let format = ExportFormat(rawValue: raw) else { return }
        apply(format)
    }
}
