import SwiftUI

/// Bar below the editor: formatting buttons on the left, position and statistics on the right.
///
/// Three width levels as in Feder for Linux:
/// 0 = everything, 1 = compact statistics (click to cycle), 2 = also without the insert group and position.
struct BottomBar: View {
    let model: EditorModel
    var showFormatting = true
    @State private var width: CGFloat = 1000

    private var level: Int {
        width >= 760 ? 0 : (width >= 560 ? 1 : 2)
    }

    var body: some View {
        HStack(spacing: 0) {
            if showFormatting {
                FormatButtons(model: model, showInsertGroup: level < 2)
            }
            Spacer(minLength: 12)
            ModePills(model: model)
            StatusInfo(model: model, compact: level >= 1, showPosition: level < 2)
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { width = proxy.size.width }
                    .onChange(of: proxy.size.width) { _, new in width = new }
            }
        }
    }
}

private struct FormatButtons: View {
    let model: EditorModel
    let showInsertGroup: Bool

    var body: some View {
        HStack(spacing: 2) {
            BarButton("bold", help: String(localized: "Bold (⌘B)"), action: model.bold)
            BarButton("italic", help: String(localized: "Italic (⌘I)"), action: model.italic)
            BarButton("strikethrough", help: String(localized: "Strikethrough (⇧⌘X)"), action: model.strikethrough)

            BarSeparator()

            Menu {
                Button(String(localized: "Heading 1")) { model.heading(1) }
                Button(String(localized: "Heading 2")) { model.heading(2) }
                Button(String(localized: "Heading 3")) { model.heading(3) }
            } label: {
                Text(verbatim: "H").fontWeight(.bold)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.visible)
            .fixedSize()
            .padding(.horizontal, 4)
            .help(String(localized: "Heading (⌘1, ⌘2, ⌘3)"))

            BarButton("list.bullet", help: String(localized: "Bulleted list (⇧⌘L)"), action: model.bulletList)
            BarButton("list.number", help: String(localized: "Numbered list (⇧⌘N)"), action: model.numberedList)
            BarButton("checklist", help: String(localized: "Task list (⇧⌘O)"), action: model.taskList)
            BarButton("text.quote", help: String(localized: "Quote (⌘')"), action: model.quote)

            if showInsertGroup {
                BarSeparator()
                BarButton("link", help: String(localized: "Link (⌘K)"), action: model.link)
                BarButton("photo", help: String(localized: "Insert image (⇧⌘I)"), action: model.chooseImage)
                BarButton("tablecells", help: String(localized: "Insert table (⇧⌘T)"), action: model.table)
                BarButton("curlybraces", help: String(localized: "Code block (⌥⌘C)"), action: model.codeBlock)
                BarButton("flowchart", help: String(localized: "Insert diagram, Mermaid (⇧⌘M)"), action: model.diagram)
            }
        }
    }
}

private struct BarButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    init(_ symbol: String, help: String, action: @escaping () -> Void) {
        self.symbol = symbol
        self.help = help
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .frame(width: 26, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct BarSeparator: View {
    var body: some View {
        Divider()
            .frame(height: 16)
            .padding(.horizontal, 6)
    }
}

/// "FOCUS" and "HEMINGWAY" labels while those modes are on.
private struct ModePills: View {
    let model: EditorModel

    var body: some View {
        HStack(spacing: 6) {
            if model.focusMode {
                Pill(text: String(localized: "FOCUS"), color: Palette.accentColor)
            }
            if model.hemingwayMode {
                Pill(text: "HEMINGWAY", color: .orange)
            }
        }
        .padding(.trailing, model.focusMode || model.hemingwayMode ? 12 : 0)
    }
}

private struct Pill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(color.opacity(0.16), in: Capsule())
            .fixedSize()
    }
}

private struct StatusInfo: View {
    let model: EditorModel
    let compact: Bool
    let showPosition: Bool
    @State private var index = 0
    @AppStorage(WritingGoal.enabledKey) private var goalEnabled = false
    @AppStorage(WritingGoal.wordsKey) private var goalWordsSetting = WritingGoal.defaultWords
    @AppStorage(WritingGoal.modeKey) private var goalMode = WritingGoal.Mode.document.rawValue

    private var goalWords: Int { WritingGoal.clamped(goalWordsSetting) }

    /// Words counted towards the goal (whole document or this session).
    private var goalProgress: Int {
        goalMode == WritingGoal.Mode.session.rawValue
            ? max(0, model.words - (model.sessionStart ?? model.words))
            : model.words
    }

    private var parts: [String] {
        [goalEnabled ? String(localized: "\(goalProgress) / \(goalWords) words")
                     : String(localized: "\(model.words) words"),
         String(localized: "\(model.characters) characters"),
         String(localized: "\(model.readingMinutes) min read")]
    }

    private func help(_ base: String) -> String {
        guard goalEnabled else { return base }
        let goal = goalMode == WritingGoal.Mode.session.rawValue
            ? String(localized: "Writing goal: \(goalWords) new words in this session")
            : String(localized: "Writing goal: \(goalWords) words in this document")
        return base + "\n" + goal
    }

    var body: some View {
        HStack(spacing: 14) {
            if showPosition {
                Text(String(localized: "Line \(model.line), Column \(model.column)"))
            }
            if compact {
                Button {
                    index = (index + 1) % parts.count
                } label: {
                    Text(parts[index])
                }
                .buttonStyle(.borderless)
                .help(help(String(localized: "Click to switch between words, characters and reading time")))
            } else {
                Text(parts.joined(separator: "  ·  "))
                    .help(help(String(localized: "Words, characters and reading time")))
            }
            // Hidden in the narrowest bar, as in Feder for Linux.
            if goalEnabled && showPosition {
                GoalBar(fraction: Double(goalProgress) / Double(goalWords))
                    .padding(.leading, -6)
            }
        }
        .font(.callout)
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}
