import SwiftUI

struct LanguageSettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        let palette = appState.palette

        Form {
            Section("Default Keyboard Mode") {
                Picker("Startup Mode", selection: $appState.settings.defaultMode) {
                    ForEach(KeyboardMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
            }

            Section("Enabled Typing Modes") {
                ForEach(KeyboardMode.allCases) { mode in
                    Toggle(mode.displayName, isOn: Binding(
                        get: { appState.settings.enabledModes.contains(mode) },
                        set: { isOn in
                            var list = appState.settings.enabledModes
                            if isOn {
                                if !list.contains(mode) { list.append(mode) }
                            } else if list.count > 1 {
                                list.removeAll { $0 == mode }
                            }
                            appState.settings.enabledModes = list
                            if !list.contains(appState.settings.defaultMode), let first = list.first {
                                appState.settings.defaultMode = first
                            }
                        }
                    ))
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Normal Translate")
                        .font(.subheadline.bold())
                    Text("Bangla / Banglish → simple, natural B2-level English that is clear and easy to understand.")
                        .font(.caption)
                        .foregroundColor(palette.secondaryText)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hard Translate")
                        .font(.subheadline.bold())
                    Text("Bangla / Banglish → advanced native-level English with idioms, phrasal verbs, and natural expressions.")
                        .font(.caption)
                        .foregroundColor(palette.secondaryText)
                }
            } header: {
                Text("BN-AI Translation Modes")
            } footer: {
                Text("Type Bangla or Banglish in the BN-AI composer, or leave it empty to translate the selected text or current line of the text field.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.canvasBackground)
        .navigationTitle("Language Settings")
    }
}
