import XCTest
import UIKit
@testable import ASTRA_KEY

final class OfflineAndSecurityTests: XCTestCase {
    func testSensitiveFieldGuardDetectsSecureAndOTPFields() {
        let proxy = MockTextDocumentProxy()
        XCTAssertFalse(SensitiveFieldGuard.isSensitive(proxy: proxy))

        proxy.isSecureTextEntry = true
        XCTAssertTrue(SensitiveFieldGuard.isSensitive(proxy: proxy))

        proxy.isSecureTextEntry = false
        proxy.textContentType = .oneTimeCode
        XCTAssertTrue(SensitiveFieldGuard.isSensitive(proxy: proxy))

        proxy.textContentType = .creditCardNumber
        XCTAssertTrue(SensitiveFieldGuard.isSensitive(proxy: proxy))
    }

    func testOrchestratorBlocksOfflineAndSecureFields() async {
        let keychain = InMemoryKeychainStore()
        try? keychain.saveAPIKey("k", for: .gemini)
        let stub = StubAIProvider(
            providerType: .gemini,
            result: .success(AIResponse(outputText: "ok", provider: .gemini, modelID: "gemini-3.5-flash-lite", latencyMs: 50))
        )
        let suite = UserDefaults(suiteName: "com.astrakey.tests.security")!
        let orchestrator = AIOrchestrator(geminiClient: stub, groqClient: stub, keychain: keychain, storage: AppGroupStorage(userDefaults: suite))

        var settings = AppSettings()
        settings.offlineModeOnly = true

        do {
            _ = try await orchestrator.process(text: "hello", action: .grammarCorrect, settings: settings)
            XCTFail("Should block when offlineModeOnly is enabled")
        } catch let error as AIError {
            XCTAssertEqual(error, .offlineModeEnabled)
        } catch {
            XCTFail("Unexpected error")
        }

        settings.offlineModeOnly = false
        do {
            _ = try await orchestrator.process(text: "secret123", action: .grammarCorrect, settings: settings, isSecureField: true)
            XCTFail("Should block secure field")
        } catch let error as AIError {
            XCTAssertEqual(error, .secureFieldBlocked)
        } catch {
            XCTFail("Unexpected error")
        }
    }

    func testAppGroupStoragePersistsSettingsAndHistoryAcrossInstances() {
        let suiteName = "com.astrakey.tests.appgroup.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let writer = AppGroupStorage(userDefaults: defaults)
        let reader = AppGroupStorage(userDefaults: defaults)

        var settings = AppSettings()
        settings.themePreset = .oledMinimal
        settings.defaultMode = .banglish
        settings.saveAIHistory = true
        writer.saveSettings(settings)

        let loaded = reader.loadSettings()
        XCTAssertEqual(loaded.themePreset, .oledMinimal)
        XCTAssertEqual(loaded.defaultMode, .banglish)
        XCTAssertTrue(loaded.saveAIHistory)

        let item = AIHistoryItem(
            action: .normalTranslate,
            provider: .gemini,
            modelID: "gemini-3.5-flash-lite",
            inputText: "Kemon acho",
            outputText: "How are you?"
        )
        writer.appendHistoryItem(item, maxItems: 10)
        XCTAssertEqual(reader.loadHistory().count, 1)

        writer.clearHistory()
        XCTAssertTrue(reader.loadHistory().isEmpty)

        defaults.removePersistentDomain(forName: suiteName)
    }

    func testSettingsFromOlderBuildMigrateInsteadOfResetting() {
        let suiteName = "com.astrakey.tests.migration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        // Saved by a build that still had the Bangla keyboard and extra Bangla settings,
        // and that predates some current fields (groqModelID is missing).
        let legacyJSON = """
        {"defaultMode":"bangla","enabledModes":["english","bangla","banglish"],
         "showBanglaConjunctStrip":true,"preserveEnglishWordsInBanglish":false,
         "themePreset":"oled_minimal","geminiModelID":"my-custom-model","offlineModeOnly":true}
        """
        defaults.set(Data(legacyJSON.utf8), forKey: AstraConstants.settingsKey)

        let loaded = AppGroupStorage(userDefaults: defaults).loadSettings()
        XCTAssertEqual(loaded.defaultMode, .banglish)
        XCTAssertEqual(loaded.enabledModes, [.english, .banglish])
        XCTAssertEqual(loaded.themePreset, .oledMinimal, "Other settings must survive the migration.")
        XCTAssertEqual(loaded.geminiModelID, "my-custom-model")
        XCTAssertTrue(loaded.offlineModeOnly)
        XCTAssertEqual(loaded.groqModelID, AIModelCatalog.defaultGroqModelID)

        defaults.removePersistentDomain(forName: suiteName)
    }

    func testRetiredGroqModelsMigrateAndHapticStrengthDefaults() {
        let suiteName = "com.astrakey.tests.groqmigration.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.set(Data(#"{"groqModelID":"llama-3.3-70b-versatile","hapticFeedbackEnabled":true}"#.utf8), forKey: AstraConstants.settingsKey)

        let loaded = AppGroupStorage(userDefaults: defaults).loadSettings()
        XCTAssertEqual(loaded.groqModelID, "openai/gpt-oss-120b", "Shut-down Groq models move to their replacement.")
        XCTAssertEqual(loaded.hapticStrength, .medium)

        var changed = loaded
        changed.hapticStrength = .strong
        let storage = AppGroupStorage(userDefaults: defaults)
        storage.saveSettings(changed)
        XCTAssertEqual(storage.loadSettings().hapticStrength, .strong)

        defaults.removePersistentDomain(forName: suiteName)
    }

    func testHistoryFromOlderBuildLoadsAndSkipsUnreadableEntries() {
        let suiteName = "com.astrakey.tests.history.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let legacyJSON = """
        [{"id":"7D1F2F0A-1D5B-4E8A-9C2B-1A2B3C4D5E6F","timestamp":0,"action":"banglish_to_bengali",
          "provider":"gemini","modelID":"m","inputText":"kemon acho","outputText":"কেমন আছো"},
         {"id":"8D1F2F0A-1D5B-4E8A-9C2B-1A2B3C4D5E6F","timestamp":0,"action":"removed_action",
          "provider":"gemini","modelID":"m","inputText":"x","outputText":"y"}]
        """
        defaults.set(Data(legacyJSON.utf8), forKey: AstraConstants.historyKey)

        let history = AppGroupStorage(userDefaults: defaults).loadHistory()
        XCTAssertEqual(history.count, 1)
        XCTAssertEqual(history.first?.action, .normalTranslate)

        defaults.removePersistentDomain(forName: suiteName)
    }
}
