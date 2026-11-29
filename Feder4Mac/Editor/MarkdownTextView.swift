import AppKit

/// The editor's text view: plain text, a narrow centred column, list continuation.
final class MarkdownTextView: NSTextView {
    /// Width of the text column in characters of the editor font.
    static let columnCharacters: CGFloat = 72
    static let verticalInset: CGFloat = 36
    static let minimumSideInset: CGFloat = 24

    let highlighter: MarkdownHighlighter

    init(fontSize: CGFloat) {
        highlighter = MarkdownHighlighter(fontSize: fontSize)

        // TextKit 1 keeps attribute-based highlighting simple and predictable.
        let storage = NSTextStorage()
        let layoutManager = NSLayoutManager()
        storage.addLayoutManager(layoutManager)
        let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        layoutManager.addTextContainer(container)
        super.init(frame: .zero, textContainer: container)

        storage.delegate = highlighter
        configure()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func configure() {
        isRichText = false
        importsGraphics = false
        allowsUndo = true
        usesFindBar = true
        isIncrementalSearchingEnabled = true
        allowsDocumentBackgroundColorChange = false
        drawsBackground = true
        backgroundColor = .textBackgroundColor
        isAutomaticQuoteSubstitutionEnabled = false
        isAutomaticDashSubstitutionEnabled = false
        isAutomaticTextReplacementEnabled = false
        isAutomaticSpellingCorrectionEnabled = false
        isAutomaticLinkDetectionEnabled = false
        isAutomaticDataDetectionEnabled = false
        isContinuousSpellCheckingEnabled = false
        smartInsertDeleteEnabled = false

        minSize = .zero
        maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        isVerticallyResizable = true
        isHorizontallyResizable = false
        autoresizingMask = [.width]

        applyBaseStyle()
    }

    /// Sets the font and typing attributes from the highlighter and restyles everything.
    func applyBaseStyle() {
        font = highlighter.baseFont
        typingAttributes = highlighter.baseAttributes
        if let storage = textStorage {
            highlighter.highlightAll(storage)
        }
        updateInsets()
    }

    func setFontSize(_ size: CGFloat) {
        guard let storage = textStorage else { return }
        highlighter.setFontSize(size, in: storage)
        font = highlighter.baseFont
        typingAttributes = highlighter.baseAttributes
        updateInsets()
    }

    // MARK: Narrow column

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateInsets()
    }

    private func updateInsets() {
        let charWidth = ("M" as NSString).size(withAttributes: [.font: highlighter.baseFont]).width
        let column = charWidth * Self.columnCharacters + 2 * (textContainer?.lineFragmentPadding ?? 0)
        let side = max(Self.minimumSideInset, floor((bounds.width - column) / 2))
        let inset = NSSize(width: side, height: Self.verticalInset)
        if textContainerInset != inset {
            textContainerInset = inset
        }
    }

    // MARK: Typing

    override func insertNewline(_ sender: Any?) {
        let modifiers = NSApp.currentEvent?.modifierFlags.intersection(.deviceIndependentFlagsMask) ?? []
        if modifiers.isDisjoint(with: [.shift, .option, .control, .command]), EditorActions(self).continueList() {
            return
        }
        super.insertNewline(sender)
    }
}
