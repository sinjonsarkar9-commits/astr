import Foundation

/// Shared non-sensitive settings & optional local AI history storage backed by App Group UserDefaults.
public final class AppGroupStorage: @unchecked Sendable {
    public static let shared = AppGroupStorage()

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(suiteName: String = AstraConstants.appGroupID) {
        self.defaults = UserDefaults(suiteName: suiteName) ?? .standard
    }

    public init(userDefaults: UserDefaults) {
        self.defaults = userDefaults
    }

    // MARK: - Settings

    public func loadSettings() -> AppSettings {
        guard let data = defaults.data(forKey: AstraConstants.settingsKey),
              let decoded = try? decoder.decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return decoded
    }

    public func saveSettings(_ settings: AppSettings) {
        guard let data = try? encoder.encode(settings) else { return }
        defaults.set(data, forKey: AstraConstants.settingsKey)
    }

    // MARK: - Onboarding

    public var isOnboardingCompleted: Bool {
        get { defaults.bool(forKey: AstraConstants.onboardingCompletedKey) }
        set { defaults.set(newValue, forKey: AstraConstants.onboardingCompletedKey) }
    }

    // MARK: - Opt-in AI History (Never stores raw keystrokes)

    public func loadHistory() -> [AIHistoryItem] {
        guard let data = defaults.data(forKey: AstraConstants.historyKey),
              let items = try? decoder.decode([LossyHistoryItem].self, from: data) else {
            return []
        }
        // One unreadable entry no longer discards the user's whole history.
        return items.compactMap(\.item)
    }

    public func appendHistoryItem(_ item: AIHistoryItem, maxItems: Int) {
        var current = loadHistory()
        current.insert(item, at: 0)
        if current.count > maxItems {
            current = Array(current.prefix(maxItems))
        }
        if let data = try? encoder.encode(current) {
            defaults.set(data, forKey: AstraConstants.historyKey)
        }
    }

    public func clearHistory() {
        defaults.removeObject(forKey: AstraConstants.historyKey)
    }
}

/// Decodes a history entry without failing the surrounding array.
private struct LossyHistoryItem: Decodable {
    let item: AIHistoryItem?

    init(from decoder: Decoder) throws {
        item = try? AIHistoryItem(from: decoder)
    }
}
