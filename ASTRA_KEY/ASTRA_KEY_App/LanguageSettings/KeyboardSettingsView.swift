import SwiftUI

struct KeyboardSettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        let palette = appState.palette

        Form {
            Section("Typing Feedback & Ergonomics") {
                Toggle("Haptic Feedback on Key Press", isOn: $appState.settings.hapticFeedbackEnabled)
                if appState.settings.hapticFeedbackEnabled {
                    Picker("Haptic Strength", selection: $appState.settings.hapticStrength) {
                        ForEach(HapticStrength.allCases) { strength in
                            Text(strength.displayName).tag(strength)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("iOS only plays keyboard haptics when Allow Full Access is on for ASTRA KEY and System Haptics is on in Settings > Sounds & Haptics.")
                        .font(.caption)
                        .foregroundColor(palette.secondaryText)
                }
                Toggle("Auto-Capitalization (English)", isOn: $appState.settings.autoCapitalizationEnabled)
                Toggle("Double-Space Period Shortcut", isOn: $appState.settings.doubleSpacePeriodEnabled)
                Toggle("Show English Suggestion Bar", isOn: $appState.settings.showSuggestionBar)
            }

            Section("Offline Typing") {
                Toggle("Offline Typing Only (Pause All AI)", isOn: $appState.settings.offlineModeOnly)
                Text("Standard typing always works 100% offline. Enabling this option disables all AI network calls.")
                    .font(.caption)
                    .foregroundColor(palette.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.canvasBackground)
        .navigationTitle("Keyboard Settings")
    }
}
