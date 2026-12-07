import Foundation
import SwiftUI
import UIKit

/// Central ObservableObject for the ASTRA KEY companion iOS app.
@MainActor
final class AppState: ObservableObject {
    @Published var settings: AppSettings {
        didSet {
            storage.saveSettings(settings)
        }
    }
    @Published var isOnboardingCompleted: Bool {
        didSet {
            storage.isOnboardingCompleted = isOnboardingCompleted
        }
    }
    @Published var hasGeminiKey: Bool = false
    @Published var hasGroqKey: Bool = false
    @Published var isKeyboardExtensionEnabled: Bool = false
    @Published var history: [AIHistoryItem] = []

    let storage: AppGroupStorage
    let keychain: KeychainStoring
    let orchestrator: AIOrchestrator

    init(
        storage: AppGroupStorage = .shared,
        keychain: KeychainStoring = KeychainService.shared
    ) {
        self.storage = storage
        self.keychain = keychain
        self.orchestrator = AIOrchestrator(keychain: keychain, storage: storage)
        self.settings = storage.loadSettings()
        self.isOnboardingCompleted = storage.isOnboardingCompleted
        refreshStatus()
    }

    var palette: AstraThemePalette {
        AstraThemePalette.palette(for: settings.themePreset)
    }

    func refreshStatus() {
        hasGeminiKey = keychain.hasAPIKey(for: .gemini)
        hasGroqKey = keychain.hasAPIKey(for: .groq)
        history = storage.loadHistory()
        isKeyboardExtensionEnabled = Self.detectKeyboardExtensionEnabled()
    }

    func clearHistory() {
        storage.clearHistory()
        history = []
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    static func detectKeyboardExtensionEnabled() -> Bool {
        guard let keyboards = UserDefaults.standard.object(forKey: "AppleKeyboards") as? [String] else {
            return false
        }
        return keyboards.contains { $0.lowercased().contains("astrakey") }
    }
}
