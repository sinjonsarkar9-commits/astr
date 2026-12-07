import Foundation

/// Protocol abstracting secure credential storage for API keys.
public protocol KeychainStoring: Sendable {
    func saveAPIKey(_ key: String, for provider: AIProviderType) throws
    func loadAPIKey(for provider: AIProviderType) -> String?
    func deleteAPIKey(for provider: AIProviderType) throws
    func hasAPIKey(for provider: AIProviderType) -> Bool
}
