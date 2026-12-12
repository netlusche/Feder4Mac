import SwiftUI

/// Settings (⌘,): the writing goal, plus notes on saving and language, which macOS handles itself.
struct SettingsView: View {
    @AppStorage(WritingGoal.enabledKey) private var goalEnabled = false
    @AppStorage(WritingGoal.wordsKey) private var goalWords = WritingGoal.defaultWords
    @AppStorage(WritingGoal.modeKey) private var goalMode = WritingGoal.Mode.document.rawValue

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $goalEnabled) {
                    Text("Show word goal")
                    Text("Progress appears next to the word count")
                }
                Group {
                    LabeledContent(String(localized: "Goal in words")) {
                        HStack(spacing: 4) {
                            TextField("", value: Binding(
                                get: { WritingGoal.clamped(goalWords) },
                                set: { goalWords = WritingGoal.clamped($0) }
                            ), format: .number)
                                .labelsHidden()
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                            Stepper("", value: Binding(
                                get: { WritingGoal.clamped(goalWords) },
                                set: { goalWords = WritingGoal.clamped($0) }
                            ), in: WritingGoal.range, step: WritingGoal.step)
                                .labelsHidden()
                        }
                    }
                    Picker(selection: $goalMode) {
                        ForEach(WritingGoal.Mode.allCases) { mode in
                            Text(mode.title).tag(mode.rawValue)
                        }
                    } label: {
                        Text("Count")
                        Text("A session starts when you open or create a document")
                    }
                }
                .disabled(!goalEnabled)
            } header: {
                Text("Writing Goal")
            }

            Section {
                Text("macOS saves your documents automatically while you write. Earlier versions are under File → Revert To.")
                    .foregroundStyle(.secondary)
            } header: {
                Text("Saving")
            }

            Section {
                LabeledContent {
                    Button(String(localized: "Open Language & Region…")) {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.Localization-Settings.extension") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                } label: {
                    Text("Feder4Mac follows the system language")
                    Text("Choose a language for Feder4Mac alone under Applications, then restart the app.")
                }
            } header: {
                Text("Language")
            }
        }
        .formStyle(.grouped)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
    }
}
