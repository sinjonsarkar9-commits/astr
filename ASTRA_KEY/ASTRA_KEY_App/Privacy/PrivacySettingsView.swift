import SwiftUI

struct PrivacySettingsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showClearAlert = false

    var body: some View {
        let palette = appState.palette

        List {
            Section("Core Privacy Guarantees") {
                privacyRow(
                    icon: "hand.raised.slash.fill",
                    title: "Zero Keystroke Logging",
                    detail: "ASTRA KEY never records, stores, or transmits raw keystrokes.",
                    palette: palette
                )
                privacyRow(
                    icon: "person.crop.circle.badge.checkmark",
                    title: "Explicit AI Action Only",
                    detail: "Text is sent to Gemini or Groq ONLY when you explicitly tap an AI button.",
                    palette: palette
                )
                privacyRow(
                    icon: "lock.shield.fill",
                    title: "Secure Field Protection",
                    detail: "AI features automatically disable in password, OTP, and payment fields.",
                    palette: palette
                )
            }

            Section("Optional Local AI History") {
                Toggle("Save AI Transformation History Locally", isOn: $appState.settings.saveAIHistory)

                if !appState.history.isEmpty {
                    ForEach(appState.history.prefix(10)) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(item.action.shortTitle)
                                    .font(.caption.bold())
                                    .foregroundColor(palette.accentPrimary)
                                Spacer()
                                Text(item.provider.shortName)
                                    .font(.caption2)
                                    .foregroundColor(palette.secondaryText)
                            }
                            Text(item.outputText)
                                .font(.subheadline)
                                .foregroundColor(palette.primaryText)
                                .lineLimit(2)
                        }
                        .padding(.vertical, 2)
                    }

                    Button(role: .destructive) {
                        showClearAlert = true
                    } label: {
                        Label("Delete All Saved AI History (\(appState.history.count))", systemImage: "trash")
                    }
                } else {
                    Text("No saved AI history on this device.")
                        .font(.caption)
                        .foregroundColor(palette.secondaryText)
                }
            }

            Section("API Key Security Notice") {
                Text("Your Gemini and Groq API keys are stored in the iOS Keychain and never logged. Note that any personal API key stored inside a client-side iOS app is not completely resistant to extraction on a compromised or jailbroken device. Set spending limits and monitor key usage in Google AI Studio and Groq Console.")
                    .font(.caption)
                    .foregroundColor(palette.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.canvasBackground)
        .navigationTitle("Privacy & Security")
        .alert("Delete AI History?", isPresented: $showClearAlert) {
            Button("Delete All", role: .destructive) {
                appState.clearHistory()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes all locally saved AI rewrites from this iPhone.")
        }
    }

    private func privacyRow(icon: String, title: String, detail: String, palette: AstraThemePalette) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(palette.accentPrimary)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.primaryText)
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundColor(palette.secondaryText)
            }
        }
        .padding(.vertical, 2)
    }
}
