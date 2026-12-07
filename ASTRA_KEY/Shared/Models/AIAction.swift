import Foundation

/// All dedicated AI transformation actions available across the keyboard modes.
public enum AIAction: String, CaseIterable, Codable, Identifiable, Sendable {
    case tiktokSlang = "tiktok_slang"
    case grammarCorrect = "grammar_correct"
    /// BN-AI: Bangla / Banglish → simple, natural B2-level English.
    case normalTranslate = "normal_translate"
    /// BN-AI: Bangla / Banglish → advanced, idiomatic native-level English.
    case hardTranslate = "hard_translate"

    public var id: String { rawValue }

    public var buttonTitle: String {
        switch self {
        case .tiktokSlang: return "TikTok Slang"
        case .grammarCorrect: return "Grammar Correct"
        case .normalTranslate: return "Normal Translate"
        case .hardTranslate: return "Hard Translate"
        }
    }

    public var shortTitle: String {
        switch self {
        case .tiktokSlang: return "TikTok Slang"
        case .grammarCorrect: return "Grammar Fix"
        case .normalTranslate: return "Normal Translate"
        case .hardTranslate: return "Hard Translate"
        }
    }

    public var systemIcon: String {
        switch self {
        case .tiktokSlang: return "sparkles"
        case .grammarCorrect: return "checkmark.seal.fill"
        case .normalTranslate: return "text.bubble.fill"
        case .hardTranslate: return "flame.fill"
        }
    }

    public var mode: KeyboardMode {
        switch self {
        case .tiktokSlang, .grammarCorrect:
            return .english
        case .normalTranslate, .hardTranslate:
            return .banglish
        }
    }

    /// True for the BN-AI Bangla/Banglish → English translation actions.
    public var isTranslation: Bool {
        mode == .banglish
    }

    public var recommendedTemperature: Double {
        switch self {
        case .grammarCorrect:
            return 0.25
        case .normalTranslate:
            return 0.3
        case .tiktokSlang, .hardTranslate:
            return 0.6
        }
    }

    /// Tolerant decoding so locally saved AI history from older builds
    /// (which had Bangla-output actions) still loads.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if let action = AIAction(rawValue: raw) {
            self = action
            return
        }
        switch raw {
        case "normal_bengali", "banglish_to_bengali":
            self = .normalTranslate
        case "slangish_bengali":
            self = .hardTranslate
        default:
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown AIAction raw value: \(raw)"
            )
        }
    }
}
