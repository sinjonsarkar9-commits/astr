import SwiftUI

@main
struct AstraKeyApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            Group {
                if appState.isOnboardingCompleted {
                    RootTabView()
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(appState)
            .preferredColorScheme(.dark)
            .tint(appState.palette.accentPrimary)
        }
    }
}
