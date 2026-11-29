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

    // MARK: Scroll position

    /// The top visible source line and how far into it the view is scrolled.
    func scrollPosition() -> EditorScrollPosition? {
        guard let layoutManager, let textContainer else { return nil }
        // Visible part of the text, in the text view's own coordinates.
        let visible = visibleRect
        let atTop = visible.minY <= 1
        let atBottom = visible.maxY >= bounds.height - 1
        let y = max(0, visible.minY - textContainerOrigin.y)

        let string = self.string as NSString
        let glyph = layoutManager.glyphIndex(for: NSPoint(x: 0, y: y), in: textContainer)
        let character = min(layoutManager.characterIndexForGlyph(at: glyph), string.length)
        let lineRange = string.lineRange(for: NSRange(location: character, length: 0))
        let glyphs = layoutManager.glyphRange(forCharacterRange: lineRange, actualCharacterRange: nil)
        let rect = layoutManager.boundingRect(forGlyphRange: glyphs, in: textContainer)
        let fraction = rect.height > 0 ? min(1, max(0, (y - rect.minY) / rect.height)) : 0
        let line = string.substring(to: lineRange.location).utf8.reduce(1) { $1 == 0x0A ? $0 + 1 : $0 }
        return EditorScrollPosition(line: line, fraction: Double(fraction), atTop: atTop, atBottom: atBottom && !atTop)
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
