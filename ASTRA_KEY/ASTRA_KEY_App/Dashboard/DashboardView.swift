import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState
    @Binding var selectedTab: Int

    var body: some View {
        let palette = appState.palette

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    heroHeader(palette: palette)
                    statusGrid(palette: palette)
                    quickActionsCard(palette: palette)
                    modesSummaryCard(palette: palette)
                }
                .padding(16)
            }
            .background(palette.canvasBackground.ignoresSafeArea())
            .navigationTitle("ASTRA KEY")
            .onAppear {
                appState.refreshStatus()
            }
        }
    }

    private func heroHeader(palette: AstraThemePalette) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Native iOS AI Keyboard")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.accentPrimary)
                        .textCase(.uppercase)
                    Text("Ready to Type Smarter")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(palette.primaryText)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [palette.accentPrimary, palette.accentSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Text("English QWERTY with AI rewrites, plus BN-AI: translate Bangla or Banglish into natural English (Normal or Hard), powered by your own Gemini or Groq API keys.")
                .font(.system(size: 13.5))
                .foregroundColor(palette.secondaryText)

            if !appState.isKeyboardExtensionEnabled {
                Button {
                    appState.openSystemSettings()
                } label: {
                    Label("Enable ASTRA KEY in iOS Settings", systemImage: "arrow.up.right.square.fill")
                }
                .buttonStyle(AstraPrimaryButtonStyle(palette: palette))
                .padding(.top, 4)
            }
        }
        .astraCard(palette: palette)
    }

    private func statusGrid(palette: AstraThemePalette) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            statusTile(
                title: "System Keyboard",
                value: appState.isKeyboardExtensionEnabled ? "Enabled" : "Not Enabled",
                icon: "keyboard.fill",
                active: appState.isKeyboardExtensionEnabled,
                palette: palette
            )
            statusTile(
                title: "Google Gemini",
                value: appState.hasGeminiKey && appState.settings.geminiEnabled ? "Configured" : "Needs Key",
                icon: "sparkle",
                active: appState.hasGeminiKey && appState.settings.geminiEnabled,
                palette: palette
            )
            statusTile(
                title: "Groq API",
                value: appState.hasGroqKey && appState.settings.groqEnabled ? "Configured" : "Needs Key",
                icon: "bolt.fill",
                active: appState.hasGroqKey && appState.settings.groqEnabled,
                palette: palette
            )
            statusTile(
                title: "AI Routing",
                value: appState.settings.offlineModeOnly ? "Offline Only" : appState.settings.routingMode.displayName,
                icon: "arrow.triangle.branch",
                active: !appState.settings.offlineModeOnly,
                palette: palette
            )
        }
    }

    private func statusTile(title: String, value: String, icon: String, active: Bool, palette: AstraThemePalette) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(active ? palette.accentPrimary : palette.secondaryText)
                Spacer()
                Circle()
                    .fill(active ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
            }
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(palette.secondaryText)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(palette.primaryText)
                .lineLimit(1)
        }
        .astraCard(palette: palette)
    }

    private func quickActionsCard(palette: AstraThemePalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(palette.primaryText)

            HStack(spacing: 10) {
                Button {
                    selectedTab = 1
                } label: {
                    Label("Test Keyboard", systemImage: "keyboard")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(palette.accentPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    selectedTab = 2
                } label: {
                    Label("Configure APIs", systemImage: "key.fill")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(palette.keySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .astraCard(palette: palette)
    }

    private func modesSummaryCard(palette: AstraThemePalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Typing Modes")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(palette.primaryText)

            ForEach(KeyboardMode.allCases) { mode in
                HStack(spacing: 12) {
                    Text(mode.shortLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 28)
                        .background(
                            LinearGradient(
                                colors: [palette.accentPrimary, palette.accentSecondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(mode.displayName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(palette.primaryText)
                        Text(mode.subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(palette.secondaryText)
                    }
                    Spacer()
                }
            }
        }
        .astraCard(palette: palette)
    }
}
