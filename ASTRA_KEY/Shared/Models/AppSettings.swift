import Foundation

/// Constants shared across the main app, keyboard extension, and tests.
public enum AstraConstants {
    public static let appGroupID = "group.com.astrakey.shared"
    public static let keychainService = "com.astrakey.ios.apikeys"
    public static let keychainAccessGroup = "com.astrakey.shared"
    public static let settingsKey = "astra_key_shared_settings_v1"
    public static let historyKey = "astra_key_ai_history_v1"
    public static let onboardingCompletedKey = "astra_key_onboarding_completed_v1"
    public static let appVersion = "1.0.0"
    public static let buildNumber = "1"
}

/// How strong the key-press tap feels.
public enum HapticStrength: String, Codable, CaseIterable, Sendable, Identifiable {
    case light
    case medium
    case strong

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .light: return "Light"
        case .medium: return "Medium"
        case .strong: return "Strong"
        }
    }
}

/// Non-sensitive preferences shared between the Host App and Keyboard Extension via App Group UserDefaults.
public struct AppSettings: Codable, Equatable, Sendable {
    // Language & Mode
    public var defaultMode: KeyboardMode
    public var enabledModes: [KeyboardMode]

    // Typing Experience
    public var hapticFeedbackEnabled: Bool
    public var hapticStrength: HapticStrength
    public var autoCapitalizationEnabled: Bool
    public var doubleSpacePeriodEnabled: Bool
    public var showSuggestionBar: Bool
    public var keyCornerRadius: Double

    // Theme
    public var themePreset: AstraThemePreset

    // AI Provider Configuration (non-sensitive; API keys live strictly in Keychain)
    public var geminiEnabled: Bool
    public var geminiModelID: String
    public var groqEnabled: Bool
    public var groqModelID: String
    public var routingMode: ProviderRoutingMode
    public var primaryProvider: AIProviderType
    public var manualSelectedProvider: AIProviderType
    public var enableSecondaryFallback: Bool
    public var requestTimeoutSeconds: Double

    // Privacy & Offline
    public var offlineModeOnly: Bool
    public var saveAIHistory: Bool
    public var maxHistoryCount: Int

    public init(
        defaultMode: KeyboardMode = .english,
        enabledModes: [KeyboardMode] = KeyboardMode.allCases,
        hapticFeedbackEnabled: Bool = true,
        hapticStrength: HapticStrength = .medium,
        autoCapitalizationEnabled: Bool = true,
        doubleSpacePeriodEnabled: Bool = true,
        showSuggestionBar: Bool = true,
        keyCornerRadius: Double = 8.0,
        themePreset: AstraThemePreset = .graphiteViolet,
        geminiEnabled: Bool = true,
        geminiModelID: String = AIModelCatalog.defaultGeminiModelID,
        groqEnabled: Bool = true,
        groqModelID: String = AIModelCatalog.defaultGroqModelID,
        routingMode: ProviderRoutingMode = .primaryWithFallback,
        primaryProvider: AIProviderType = .gemini,
        manualSelectedProvider: AIProviderType = .gemini,
        enableSecondaryFallback: Bool = true,
        requestTimeoutSeconds: Double = 20.0,
        offlineModeOnly: Bool = false,
        saveAIHistory: Bool = false,
        maxHistoryCount: Int = 50
    ) {
        self.defaultMode = defaultMode
        self.enabledModes = enabledModes
        self.hapticFeedbackEnabled = hapticFeedbackEnabled
        self.hapticStrength = hapticStrength
        self.autoCapitalizationEnabled = autoCapitalizationEnabled
        self.doubleSpacePeriodEnabled = doubleSpacePeriodEnabled
        self.showSuggestionBar = showSuggestionBar
        self.keyCornerRadius = keyCornerRadius
        self.themePreset = themePreset
        self.geminiEnabled = geminiEnabled
        self.geminiModelID = geminiModelID
        self.groqEnabled = groqEnabled
        self.groqModelID = groqModelID
        self.routingMode = routingMode
        self.primaryProvider = primaryProvider
        self.manualSelectedProvider = manualSelectedProvider
        self.enableSecondaryFallback = enableSecondaryFallback
        self.requestTimeoutSeconds = requestTimeoutSeconds
        self.offlineModeOnly = offlineModeOnly
        self.saveAIHistory = saveAIHistory
        self.maxHistoryCount = maxHistoryCount
        normalizeModes()
    }

    /// Tolerant decoding: every field falls back to its default when missing or unreadable,
    /// so adding/removing a setting in an app update never wipes the user's other settings
    /// (previously any schema change made decoding fail and silently reset everything).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()

        func value<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback
        }

        self.defaultMode = value(.defaultMode, d.defaultMode)
        self.enabledModes = value(.enabledModes, d.enabledModes)
        self.hapticFeedbackEnabled = value(.hapticFeedbackEnabled, d.hapticFeedbackEnabled)
        self.hapticStrength = value(.hapticStrength, d.hapticStrength)
        self.autoCapitalizationEnabled = value(.autoCapitalizationEnabled, d.autoCapitalizationEnabled)
        self.doubleSpacePeriodEnabled = value(.doubleSpacePeriodEnabled, d.doubleSpacePeriodEnabled)
        self.showSuggestionBar = value(.showSuggestionBar, d.showSuggestionBar)
        self.keyCornerRadius = value(.keyCornerRadius, d.keyCornerRadius)
        self.themePreset = value(.themePreset, d.themePreset)
        self.geminiEnabled = value(.geminiEnabled, d.geminiEnabled)
        self.geminiModelID = value(.geminiModelID, d.geminiModelID)
        self.groqEnabled = value(.groqEnabled, d.groqEnabled)
        let savedGroqModel = value(.groqModelID, d.groqModelID)
        self.groqModelID = AIModelCatalog.retiredGroqModelReplacements[savedGroqModel] ?? savedGroqModel
        self.routingMode = value(.routingMode, d.routingMode)
        self.primaryProvider = value(.primaryProvider, d.primaryProvider)
        self.manualSelectedProvider = value(.manualSelectedProvider, d.manualSelectedProvider)
        self.enableSecondaryFallback = value(.enableSecondaryFallback, d.enableSecondaryFallback)
        self.requestTimeoutSeconds = value(.requestTimeoutSeconds, d.requestTimeoutSeconds)
        self.offlineModeOnly = value(.offlineModeOnly, d.offlineModeOnly)
        self.saveAIHistory = value(.saveAIHistory, d.saveAIHistory)
        self.maxHistoryCount = value(.maxHistoryCount, d.maxHistoryCount)
        normalizeModes()
    }

    /// Removes duplicate modes (e.g. after migrating the old Bangla mode to BN-AI), keeps a
    /// stable display order, and guarantees the default mode is one of the enabled modes.
    private mutating func normalizeModes() {
        var ordered = KeyboardMode.allCases.filter { enabledModes.contains($0) }
        if ordered.isEmpty {
            ordered = KeyboardMode.allCases
        }
        enabledModes = ordered
        if !ordered.contains(defaultMode), let first = ordered.first {
            defaultMode = first
        }
        if !(1...200).contains(maxHistoryCount) {
            maxHistoryCount = 50
        }
        if !(5...120).contains(requestTimeoutSeconds) {
            requestTimeoutSeconds = 20.0
        }
    }

    public func isProviderEnabled(_ provider: AIProviderType) -> Bool {
        switch provider {
        case .gemini: return geminiEnabled
        case .groq: return groqEnabled
        }
    }

    public func modelID(for provider: AIProviderType) -> String {
        switch provider {
        case .gemini:
            let trimmed = geminiModelID.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? AIModelCatalog.defaultGeminiModelID : trimmed
        case .groq:
            let trimmed = groqModelID.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? AIModelCatalog.defaultGroqModelID : trimmed
        }
    }
}
