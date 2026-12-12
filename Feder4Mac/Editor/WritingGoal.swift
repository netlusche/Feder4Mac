import Foundation
import SwiftUI

/// The writing goal, as in Feder for Linux: off by default, 1,000 words unless set otherwise,
/// counted over the whole document or only the words written in this session.
enum WritingGoal {
    static let enabledKey = "goalEnabled"
    static let wordsKey = "goalWords"
    static let modeKey = "goalMode"

    static let defaultWords = 1000
    static let range = 50...100_000
    static let step = 50

    enum Mode: String, CaseIterable, Identifiable {
        case document, session
        var id: String { rawValue }

        var title: String {
            switch self {
            case .document: String(localized: "Whole document")
            case .session: String(localized: "This session")
            }
        }
    }

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    static var words: Int {
        clamped(UserDefaults.standard.object(forKey: wordsKey) as? Int ?? defaultWords)
    }

    static var mode: Mode {
        UserDefaults.standard.string(forKey: modeKey).flatMap(Mode.init(rawValue:)) ?? .document
    }

    static func clamped(_ words: Int) -> Int {
        min(range.upperBound, max(range.lowerBound, words))
    }

    /// Words that count towards the goal: all of them, or those written since the session began.
    static func progress(words: Int, sessionStart: Int) -> Int {
        mode == .session ? max(0, words - sessionStart) : words
    }
}

/// Slim progress bar next to the word count: muted red below 50 %, yellow below 100 %, then green.
struct GoalBar: View {
    let fraction: Double

    private var color: Color {
        fraction >= 1 ? .green : (fraction >= 0.5 ? .yellow : .red.opacity(0.55))
    }

    var body: some View {
        Capsule()
            .fill(.secondary.opacity(0.25))
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(color)
                        .frame(width: proxy.size.width * min(1, max(0, fraction)))
                }
            }
            .frame(width: 60, height: 4)
            .animation(.easeOut(duration: 0.25), value: fraction)
            .accessibilityElement()
            .accessibilityValue(Text(fraction.formatted(.percent.precision(.fractionLength(0)))))
    }
}
