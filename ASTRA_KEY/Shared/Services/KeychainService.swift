import Foundation
import Security

public enum KeychainError: Error, LocalizedError, Equatable {
    case invalidData
    case unhandledError(status: OSStatus)

    public var errorDescription: String? {
        switch self {
        case .invalidData:
            return "Unable to encode API key for Keychain storage."
        case .unhandledError(let status):
            return "Keychain operation failed (OSStatus \(status))."
        }
    }
}

/// Secure Keychain storage shared between the ASTRA KEY app and keyboard extension.
/// Never logs or prints stored credentials.
public final class KeychainService: KeychainStoring, @unchecked Sendable {
    public static let shared = KeychainService()

    private let service: String
    private let accessGroup: String?

    public init(
        service: String = AstraConstants.keychainService,
        accessGroup: String? = nil
    ) {
        self.service = service
        self.accessGroup = accessGroup
    }

    public func saveAPIKey(_ key: String, for provider: AIProviderType) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else {
            throw KeychainError.invalidData
        }

        // Delete existing item first to avoid duplicate conflicts across attributes.
        try? deleteAPIKey(for: provider)

        var query = baseQuery(for: provider, includeAccessGroup: accessGroup != nil)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        var status = SecItemAdd(query as CFDictionary, nil)

        // Fallback gracefully in unsigned Simulator / CI environments where access group entitlements are absent.
        if status == errSecMissingEntitlement, accessGroup != nil {
            var fallbackQuery = baseQuery(for: provider, includeAccessGroup: false)
            fallbackQuery[kSecValueData as String] = data
            fallbackQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            status = SecItemAdd(fallbackQuery as CFDictionary, nil)
        }

        guard status == errSecSuccess else {
            throw KeychainError.unhandledError(status: status)
        }
    }

    public func loadAPIKey(for provider: AIProviderType) -> String? {
        if let key = queryKey(for: provider, includeAccessGroup: accessGroup != nil) {
            return key
        }
        if accessGroup != nil {
            return queryKey(for: provider, includeAccessGroup: false)
        }
        return nil
    }

    public func deleteAPIKey(for provider: AIProviderType) throws {
        let primaryQuery = baseQuery(for: provider, includeAccessGroup: accessGroup != nil)
        var status = SecItemDelete(primaryQuery as CFDictionary)

        if status == errSecMissingEntitlement, accessGroup != nil {
            let fallbackQuery = baseQuery(for: provider, includeAccessGroup: false)
            status = SecItemDelete(fallbackQuery as CFDictionary)
        }

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unhandledError(status: status)
        }
    }

    public func hasAPIKey(for provider: AIProviderType) -> Bool {
        guard let key = loadAPIKey(for: provider) else { return false }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func accountName(for provider: AIProviderType) -> String {
        "api_key_\(provider.rawValue)"
    }

    private func baseQuery(for provider: AIProviderType, includeAccessGroup: Bool) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountName(for: provider)
        ]
        if includeAccessGroup, let accessGroup, !accessGroup.isEmpty {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        return query
    }

    private func queryKey(for provider: AIProviderType, includeAccessGroup: Bool) -> String? {
        var query = baseQuery(for: provider, includeAccessGroup: includeAccessGroup)
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8),
              !value.isEmpty else {
            return nil
        }
        return value
    }
}
