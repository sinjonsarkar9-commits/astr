import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var appState: AppState
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)

            KeyboardPreviewView()
                .tabItem {
                    Label("Preview", systemImage: "keyboard.fill")
                }
                .tag(1)

            NavigationStack {
                APIConfigurationView()
            }
            .tabItem {
                Label("AI & API", systemImage: "cpu.fill")
            }
            .tag(2)

            SettingsHubView()
                .tabItem {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
                .tag(3)
        }
        .onAppear {
            appState.refreshStatus()
        }
    }
}

struct SettingsHubView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        let palette = appState.palette
        NavigationStack {
            List {
                Section("Typing & Languages") {
                    NavigationLink {
                        KeyboardSettingsView()
                    } label: {
                        Label("Keyboard Settings", systemImage: "keyboard")
                    }
                    NavigationLink {
                        LanguageSettingsView()
                    } label: {
                        Label("Language & Modes", systemImage: "globe")
                    }
                    NavigationLink {
                        ThemeSettingsView()
                    } label: {
                        Label("Theme & Appearance", systemImage: "paintpalette.fill")
                    }
                }

                Section("AI & Privacy") {
                    NavigationLink {
                        APIConfigurationView()
                    } label: {
                        Label("AI Providers & API Keys", systemImage: "key.fill")
                    }
                    NavigationLink {
                        PrivacySettingsView()
                    } label: {
                        Label("Privacy & Data", systemImage: "hand.raised.fill")
                    }
                }

                Section("Information") {
                    NavigationLink {
                        AboutView()
                    } label: {
                        Label("About ASTRA KEY", systemImage: "info.circle.fill")
                    }
                    Button {
                        appState.isOnboardingCompleted = false
                    } label: {
                        Label("Replay Setup Guide", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(palette.canvasBackground)
            .navigationTitle("Settings")
        }
    }
}
