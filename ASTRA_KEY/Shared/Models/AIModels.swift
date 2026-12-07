import Foundation

/// Metadata for an official AI model option.
public struct AIModelOption: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let displayName: String
    public let subtitle: String
    public let provider: AIProviderType

    public init(id: String, displayName: String, subtitle: String, provider: AIProviderType) {
        self.id = id
        self.displayName = displayName
        self.subtitle = subtitle
        self.provider = provider
    }
}

/// Official Gemini and Groq model catalogs aligned with current vendor API documentation.
public enum AIModelCatalog {
    public static let defaultGeminiModelID = "gemini-3.5-flash-lite"
    /// Groq shut down the Llama 3.x models on 16 Aug 2026; GPT-OSS 20B is their recommended replacement.
    public static let defaultGroqModelID = "openai/gpt-oss-20b"

    /// Groq model IDs that were shut down, mapped to Groq's recommended replacements.
    /// Saved settings that still use an old ID are migrated automatically.
    public static let retiredGroqModelReplacements: [String: String] = [
        "llama-3.1-8b-instant": "openai/gpt-oss-20b",
        "llama-3.3-70b-versatile": "openai/gpt-oss-120b",
        "qwen/qwen3-32b": "qwen/qwen3.8-27b",
        "qwen/qwen3.6-27b": "qwen/qwen3.8-27b"
    ]

    public static let geminiModels: [AIModelOption] = [
        AIModelOption(
            id: "gemini-3.5-flash-lite",
            displayName: "Gemini 3.5 Flash-Lite",
            subtitle: "Fastest & lowest latency for real-time typing",
            provider: .gemini
        ),
        AIModelOption(
            id: "gemini-3.8-flash",
            displayName: "Gemini 3.8 Flash",
            subtitle: "High-accuracy Flash model for Bangla & nuanced slang",
            provider: .gemini
        ),
        AIModelOption(
            id: "gemini-3.6-flash",
            displayName: "Gemini 3.6 Flash",
            subtitle: "Stable general-purpose Flash model",
            provider: .gemini
        ),
        AIModelOption(
            id: "gemini-4-hydrogen",
            displayName: "Gemini 4 Hydrogen",
            subtitle: "Next-gen fast everyday model",
            provider: .gemini
        ),
        AIModelOption(
            id: "gemini-4-argon",
            displayName: "Gemini 4 Argon",
            subtitle: "Frontier reasoning & complex multilingual rewrites",
            provider: .gemini
        ),
        AIModelOption(
            id: "gemini-4-carbon",
            displayName: "Gemini 4 Carbon",
            subtitle: "Highest-capability reasoning model",
            provider: .gemini
        )
    ]

    public static let groqModels: [AIModelOption] = [
        AIModelOption(
            id: "openai/gpt-oss-20b",
            displayName: "GPT-OSS 20B",
            subtitle: "Fast reasoning model for instant keyboard responses",
            provider: .groq
        ),
        AIModelOption(
            id: "openai/gpt-oss-120b",
            displayName: "GPT-OSS 120B",
            subtitle: "Flagship model: best Bangla / Banglish understanding and natural English",
            provider: .groq
        ),
        AIModelOption(
            id: "qwen/qwen3.8-27b",
            displayName: "Qwen 3.8 27B (Preview)",
            subtitle: "Strong multilingual preview model",
            provider: .groq
        )
    ]

    public static func models(for provider: AIProviderType) -> [AIModelOption] {
        switch provider {
        case .gemini: return geminiModels
        case .groq: return groqModels
        }
    }
}

/// Request payload passed to an AIProviderProtocol implementation.
public struct AIRequest: Sendable, Equatable {
    public let inputText: String
    public let action: AIAction
    public let systemPrompt: String
    public let userPrompt: String
    public let modelID: String
    public let temperature: Double
    public let maxOutputTokens: Int

    public init(
        inputText: String,
        action: AIAction,
        systemPrompt: String,
        userPrompt: String,
        modelID: String,
        temperature: Double? = nil,
        maxOutputTokens: Int = 512
    ) {
        self.inputText = inputText
        self.action = action
        self.systemPrompt = systemPrompt
        self.userPrompt = userPrompt
        self.modelID = modelID
        self.temperature = temperature ?? action.recommendedTemperature
        self.maxOutputTokens = maxOutputTokens
    }
}

/// Normalized result returned by any AI provider.
public struct AIResponse: Sendable, Equatable {
    public let outputText: String
    public let provider: AIProviderType
    public let modelID: String
    public let latencyMs: Int
    public let usedFallback: Bool

    public init(
        outputText: String,
        provider: AIProviderType,
        modelID: String,
        latencyMs: Int,
        usedFallback: Bool = false
    ) {
        self.outputText = outputText
        self.provider = provider
        self.modelID = modelID
        self.latencyMs = latencyMs
        self.usedFallback = usedFallback
    }
}

/// Optional locally stored AI transformation history item (only saved if user explicitly opts in).
public struct AIHistoryItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let action: AIAction
    public let provider: AIProviderType
    public let modelID: String
    public let inputText: String
    public let outputText: String

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        action: AIAction,
        provider: AIProviderType,
        modelID: String,
        inputText: String,
        outputText: String
    ) {
        self.id = id
        self.timestamp = timestamp
        self.action = action
        self.provider = provider
        self.modelID = modelID
        self.inputText = inputText
        self.outputText = outputText
    }
}
