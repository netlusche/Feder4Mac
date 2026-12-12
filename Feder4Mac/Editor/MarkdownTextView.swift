import AppKit

/// The editor's text view: plain text, a narrow centred column, list continuation,
/// focus mode (dimming, typewriter scrolling) and Hemingway mode (no deleting).
final class MarkdownTextView: NSTextView {
    /// Width of the text column in characters of the editor font.
    static let columnCharacters: CGFloat = 72
    static let verticalInset: CGFloat = 36
    static let minimumSideInset: CGFloat = 24

    let highlighter: MarkdownHighlighter

    /// Focus mode: only the current sentence stays bright, the cursor line stays centred.
    var focusMode = false {
        didSet {
            guard focusMode != oldValue else { return }
            updateInsets()
            updateFocus()
        }
    }

    /// Hemingway mode: nothing can be deleted, cut, overwritten or undone.
    var hemingwayMode = false
    /// Called when Hemingway mode blocks a change.
    var onHemingwayBlocked: (() -> Void)?
    /// While > 0, formatting commands may change existing text even in Hemingway mode.
    private var programmaticEdits = 0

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

    /// Side insets keep the narrow column; in focus mode the vertical inset is half the
    /// visible height, so the first and last lines can be scrolled to the middle too.
    func updateInsets() {
        let charWidth = ("M" as NSString).size(withAttributes: [.font: highlighter.baseFont]).width
        let column = charWidth * Self.columnCharacters + 2 * (textContainer?.lineFragmentPadding ?? 0)
        let side = max(Self.minimumSideInset, floor((bounds.width - column) / 2))
        let visibleHeight = enclosingScrollView?.contentSize.height ?? 0
        let vertical = focusMode && visibleHeight > 200 ? floor(visibleHeight / 2) : Self.verticalInset
        let inset = NSSize(width: side, height: vertical)
        if textContainerInset != inset {
            textContainerInset = inset
        }
    }

    // MARK: Scroll position

    /// Scrolls so that the cursor line sits in the middle of the visible area.
    func scrollCursorToCenter() {
        guard let layoutManager, let textContainer else { return }
        let glyphs = layoutManager.glyphRange(forCharacterRange: selectedRange(), actualCharacterRange: nil)
        layoutManager.ensureLayout(forGlyphRange: NSRange(location: 0, length: NSMaxRange(glyphs)))
        let line = layoutManager.boundingRect(forGlyphRange: glyphs, in: textContainer)
        let visibleHeight = visibleRect.height
        // A rect as tall as the visible area, centred on the line: scrolling it into view centres
        // the line (in the text view's own coordinates, whatever the clip view uses).
        let target = NSRect(x: 0, y: line.midY + textContainerOrigin.y - visibleHeight / 2,
                            width: 1, height: visibleHeight)
        scrollToVisible(target)
    }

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

    // MARK: Focus mode

    private var focusUpdatePending = false

    override func setSelectedRanges(_ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting)
        scheduleFocusUpdate()
    }

    override func didChangeText() {
        super.didChangeText()
        scheduleFocusUpdate()
    }

    /// Coalesces updates: one per run loop pass, however many changes happened.
    private func scheduleFocusUpdate() {
        guard focusMode, !focusUpdatePending else { return }
        focusUpdatePending = true
        DispatchQueue.main.async { [weak self] in
            self?.focusUpdatePending = false
            self?.updateFocus()
        }
    }

    /// Dims everything outside the current sentence (as temporary layout attributes, so the
    /// highlighting and the undo history stay untouched) and centres the cursor line.
    private func updateFocus() {
        guard let layoutManager else { return }
        let string = self.string as NSString
        let full = NSRange(location: 0, length: string.length)
        layoutManager.removeTemporaryAttribute(.foregroundColor, forCharacterRange: full)
        guard focusMode else { return }

        let sentence = FocusText.sentenceRange(in: string, at: selectedRange().location)
        let before = NSRange(location: 0, length: sentence.location)
        let after = NSRange(location: NSMaxRange(sentence), length: string.length - NSMaxRange(sentence))
        for range in [before, after] where range.length > 0 {
            layoutManager.addTemporaryAttribute(.foregroundColor, value: NSColor.focusDimmed, forCharacterRange: range)
        }
        centerCursorLine()
    }

    /// Typewriter scrolling: keeps the line with the cursor in the vertical middle.
    private func centerCursorLine() {
        guard let layoutManager, let textContainer, let scrollView = enclosingScrollView else { return }
        let location = selectedRange().location
        var lineRect: NSRect
        if location >= (string as NSString).length, !layoutManager.extraLineFragmentRect.isEmpty {
            lineRect = layoutManager.extraLineFragmentRect
        } else {
            layoutManager.ensureLayout(for: textContainer)
            let glyph = layoutManager.glyphIndexForCharacter(at: max(0, min(location, (string as NSString).length - 1)))
            lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
        }
        lineRect.origin.y += textContainerOrigin.y
        let target = lineRect.midY - scrollView.contentSize.height / 2
        scroll(NSPoint(x: visibleRect.minX, y: max(0, target)))
    }

    // MARK: Hemingway mode

    /// Runs a formatting command; in Hemingway mode it may still change existing text.
    func performProgrammaticEdit(_ body: () -> Void) {
        programmaticEdits += 1
        defer { programmaticEdits -= 1 }
        body()
    }

    /// Every change to the text passes here. In Hemingway mode, anything that would remove or
    /// replace existing text is refused: deleting, cutting, typing over a selection, moving text
    /// by drag and drop, autocorrection. Composing accented letters (marked text) stays allowed.
    override func shouldChangeText(in affectedCharRange: NSRange, replacementString: String?) -> Bool {
        if hemingwayMode, programmaticEdits == 0, affectedCharRange.length > 0, !hasMarkedText() {
            onHemingwayBlocked?()
            return false
        }
        return super.shouldChangeText(in: affectedCharRange, replacementString: replacementString)
    }

    @objc func undo(_ sender: Any?) {
        guard !hemingwayMode else { onHemingwayBlocked?(); return }
        undoManager?.undo()
    }

    @objc func redo(_ sender: Any?) {
        guard !hemingwayMode else { onHemingwayBlocked?(); return }
        undoManager?.redo()
    }

    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(undo(_:)):
            (item as? NSMenuItem)?.title = undoManager?.undoMenuItemTitle ?? String(localized: "Undo")
            return hemingwayMode || undoManager?.canUndo == true
        case #selector(redo(_:)):
            (item as? NSMenuItem)?.title = undoManager?.redoMenuItemTitle ?? String(localized: "Redo")
            return hemingwayMode || undoManager?.canRedo == true
        default:
            return super.validateUserInterfaceItem(item)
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
