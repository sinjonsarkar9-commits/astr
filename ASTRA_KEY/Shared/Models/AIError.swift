import Foundation

/// Comprehensive, user-actionable error types for ASTRA KEY AI operations.
public enum AIError: Error, LocalizedError, Equatable, Sendable {
    case emptyInput
    case missingAPIKey(AIProviderType)
    case providerDisabled(AIProviderType)
    case noEnabledProvider
    case invalidAPIKey(AIProviderType)
    case rateLimited(AIProviderType, retryAfterSeconds: Int?)
    case quotaExhausted(AIProviderType)
    case unsupportedModel(AIProviderType, modelID: String)
    case networkFailure(String)
    case timeout(AIProviderType)
    case invalidResponse(AIProviderType, detail: String)
    case offlineModeEnabled
    case noInternetConnection
    case secureFieldBlocked
    case fullAccessRequired
    case serverError(AIProviderType, statusCode: Int, message: String)

    public var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "Type or select some text before running an AI action."
        case .missingAPIKey(let provider):
            return "No API key saved for \(provider.displayName). Add one in ASTRA KEY → API Settings."
        case .providerDisabled(let provider):
            return "\(provider.displayName) is currently disabled in API Settings."
        case .noEnabledProvider:
            return "No AI provider is enabled. Enable Gemini or Groq in ASTRA KEY."
        case .invalidAPIKey(let provider):
            return "Your \(provider.displayName) API key was rejected. Check the key in API Settings."
        case .rateLimited(let provider, let retry):
            if let retry {
                return "\(provider.displayName) rate limit reached. Try again in \(retry)s."
            }
            return "\(provider.displayName) rate limit reached. Wait a moment and retry."
        case .quotaExhausted(let provider):
            return "\(provider.displayName) quota exhausted. Check billing or switch providers."
        case .unsupportedModel(let provider, let modelID):
            return "Model '\(modelID)' is not supported or unavailable on \(provider.displayName)."
        case .networkFailure(let detail):
            return "Network error: \(detail)"
        case .timeout(let provider):
            return "\(provider.displayName) request timed out. Check your connection and retry."
        case .invalidResponse(let provider, let detail):
            return "Unexpected response from \(provider.displayName): \(detail)"
        case .offlineModeEnabled:
            return "Offline typing mode is active. Disable Offline Mode in Settings to use AI."
        case .noInternetConnection:
            return "No internet connection. Standard typing works offline; AI requires network access."
        case .secureFieldBlocked:
            return "AI is disabled in password and secure input fields for your privacy."
        case .fullAccessRequired:
            return "Allow Full Access in iOS Settings → Keyboards → ASTRA KEY to use AI features."
        case .serverError(let provider, let statusCode, let message):
            return "\(provider.displayName) error (\(statusCode)): \(message)"
        }
    }

    /// Indicates whether the orchestrator should attempt fallback to the secondary provider.
    public var isEligibleForFallback: Bool {
        switch self {
        case .rateLimited, .quotaExhausted, .timeout, .networkFailure, .serverError, .unsupportedModel, .invalidAPIKey, .missingAPIKey, .providerDisabled, .invalidResponse:
            // invalidResponse included: an empty or unreadable reply from one provider
            // should still let the other provider answer.
            return true
        case .emptyInput, .offlineModeEnabled, .noInternetConnection, .secureFieldBlocked, .fullAccessRequired, .noEnabledProvider:
            return false
        }
    }
}
