import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var appState: AppState
    @State private var currentPage = 0

    var body: some View {
        let palette = appState.palette

        ZStack {
            palette.canvasBackground.ignoresSafeArea()

            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button("Skip") {
                        appState.isOnboardingCompleted = true
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.secondaryText)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                TabView(selection: $currentPage) {
                    welcomeStep(palette: palette).tag(0)
                    enableKeyboardStep(palette: palette).tag(1)
                    aiSetupStep(palette: palette).tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                VStack(spacing: 12) {
                    if currentPage == 1 {
                        Button("Open iOS Settings") {
                            appState.openSystemSettings()
                        }
                        .buttonStyle(AstraPrimaryButtonStyle(palette: palette))
                    }

                    Button(currentPage < 2 ? "Continue" : "Launch ASTRA KEY") {
                        if currentPage < 2 {
                            withAnimation { currentPage += 1 }
                        } else {
                            appState.isOnboardingCompleted = true
                        }
                    }
                    .buttonStyle(AstraPrimaryButtonStyle(palette: palette))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }

    private func welcomeStep(palette: AstraThemePalette) -> some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [palette.accentPrimary.opacity(0.28), palette.accentSecondary.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 112, height: 112)
                Image(systemName: "keyboard.badge.ellipsis")
                    .font(.system(size: 46, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [palette.accentPrimary, palette.accentSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Text("ASTRA KEY")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(palette.primaryText)

            Text("Native iOS AI Keyboard for English, with Bangla & Banglish to English AI translation.")
                .font(.system(size: 16))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(alignment: .leading, spacing: 12) {
                featureRow(icon: "sparkles", title: "English AI", desc: "TikTok Slang & Natural Grammar Fix", palette: palette)
                featureRow(icon: "text.bubble.fill", title: "BN-AI Normal Translate", desc: "Bangla / Banglish → simple, natural English", palette: palette)
                featureRow(icon: "flame.fill", title: "BN-AI Hard Translate", desc: "Native-level English with idioms & expressions", palette: palette)
            }
            .astraCard(palette: palette)
            .padding(.horizontal, 24)
        }
    }

    private func enableKeyboardStep(palette: AstraThemePalette) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "gearshape.2.fill")
                .font(.system(size: 48))
                .foregroundColor(palette.accentPrimary)

            Text("Enable System Keyboard")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(palette.primaryText)

            VStack(alignment: .leading, spacing: 14) {
                stepRow(number: "1", text: "Open iOS Settings → General → Keyboard → Keyboards", palette: palette)
                stepRow(number: "2", text: "Tap Add New Keyboard and choose ASTRA KEY", palette: palette)
                stepRow(number: "3", text: "Tap ASTRA KEY and turn on Allow Full Access for Gemini & Groq API calls", palette: palette)
                stepRow(number: "4", text: "Switch to ASTRA KEY in any app using the Globe key", palette: palette)
            }
            .astraCard(palette: palette)
            .padding(.horizontal, 24)

            Text("Offline typing works even without Full Access. Full Access is only used when you explicitly tap an AI button.")
                .font(.system(size: 12.5))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
        }
    }

    private func aiSetupStep(palette: AstraThemePalette) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "key.viewfinder")
                .font(.system(size: 48))
                .foregroundColor(palette.accentSecondary)

            Text("Bring Your Own AI Keys")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(palette.primaryText)

            Text("Connect Google Gemini, Groq, or both with automatic fallback. Keys are stored locally in iOS Keychain and never logged.")
                .font(.system(size: 15))
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(alignment: .leading, spacing: 12) {
                featureRow(icon: "lock.shield.fill", title: "Zero Keystroke Logging", desc: "Raw typing is never stored or transmitted.", palette: palette)
                featureRow(icon: "checkmark.circle.fill", title: "Always Preview First", desc: "AI never replaces text without your tap on Apply.", palette: palette)
                featureRow(icon: "eye.slash.fill", title: "Secure Field Guard", desc: "AI automatically pauses in password & OTP fields.", palette: palette)
            }
            .astraCard(palette: palette)
            .padding(.horizontal, 24)
        }
    }

    private func featureRow(icon: String, title: String, desc: String, palette: AstraThemePalette) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(palette.accentPrimary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(palette.primaryText)
                Text(desc)
                    .font(.system(size: 13))
                    .foregroundColor(palette.secondaryText)
            }
        }
    }

    private func stepRow(number: String, text: String, palette: AstraThemePalette) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(palette.accentPrimary)
                .clipShape(Circle())
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(palette.primaryText)
        }
    }
}
