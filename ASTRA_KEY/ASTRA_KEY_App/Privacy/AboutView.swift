import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        let palette = appState.palette

        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "keyboard.badge.ellipsis")
                        .font(.system(size: 44))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [palette.accentPrimary, palette.accentSecondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text("ASTRA KEY")
                        .font(.title2.bold())
                        .foregroundColor(palette.primaryText)
                    Text("Version \(AstraConstants.appVersion) (\(AstraConstants.buildNumber))")
                        .font(.caption)
                        .foregroundColor(palette.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("Architecture") {
                LabeledContent("Platform", value: "Native iOS 17+")
                LabeledContent("Language", value: "Swift 5.9")
                LabeledContent("UI Frameworks", value: "SwiftUI + UIKit")
                LabeledContent("Extension", value: "UIInputViewController")
                LabeledContent("AI Providers", value: "Google Gemini & Groq")
            }

            Section("iOS Platform Limitations") {
                Text("Apple's keyboard extension sandbox restricts network access unless 'Allow Full Access' is enabled in iOS Settings. Host apps may also limit how much surrounding text is visible via UITextDocumentProxy, and iOS automatically switches to the system keyboard for password fields.")
                    .font(.caption)
                    .foregroundColor(palette.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.canvasBackground)
        .navigationTitle("About")
    }
}
