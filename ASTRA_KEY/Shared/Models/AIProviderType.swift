import Foundation

/// Supported AI inference providers.
public enum AIProviderType: String, CaseIterable, Codable, Identifiable, Sendable {
    case gemini = "gemini"
    case groq = "groq"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gemini: return "Google Gemini"
        case .groq: return "Groq"
        }
    }

    public var shortName: String {
        switch self {
        case .gemini: return "Gemini"
        case .groq: return "Groq"
        }
    }

    public var keyPrefixHint: String {
        switch self {
        case .gemini: return "AIza..."
        case .groq: return "gsk_..."
        }
    }

    public var docsURLString: String {
        switch self {
        case .gemini: return "https://aistudio.google.com/apikey"
        case .groq: return "https://console.groq.com/keys"
        }
    }

    public var alternate: AIProviderType {
        switch self {
        case .gemini: return .groq
        case .groq: return .gemini
        }
    }
}

/// Controls how ASTRA KEY routes requests between Gemini and Groq.
public enum ProviderRoutingMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case geminiOnly = "gemini_only"
    case groqOnly = "groq_only"
    case manual = "manual"
    case primaryWithFallback = "primary_with_fallback"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .geminiOnly: return "Gemini Only"
        case .groqOnly: return "Groq Only"
        case .manual: return "Manual Selection"
        case .primaryWithFallback: return "Primary + Fallback"
        }
    }

    public var description: String {
        switch self {
        case .geminiOnly:
            return "Always route AI actions exclusively through Google Gemini."
        case .groqOnly:
            return "Always route AI actions exclusively through Groq."
        case .manual:
            return "Switch providers directly from the keyboard AI toolbar."
        case .primaryWithFallback:
            return "Use your primary provider first and automatically fall back if it fails or rate-limits."
        }
    }
}
