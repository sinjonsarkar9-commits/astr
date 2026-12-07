import Foundation

/// The typing modes supported by ASTRA KEY.
/// - `english`: QWERTY with TikTok Slang & Grammar AI.
/// - `banglish`: BN-AI — Bangla / Banglish to English translation (Normal & Hard).
public enum KeyboardMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case english = "english"
    case banglish = "banglish"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .english: return "English"
        case .banglish: return "BN-AI Translate"
        }
    }

    public var shortLabel: String {
        switch self {
        case .english: return "EN"
        case .banglish: return "BN-AI"
        }
    }

    public var subtitle: String {
        switch self {
        case .english: return "QWERTY with TikTok Slang & Grammar AI"
        case .banglish: return "Bangla / Banglish → English (Normal & Hard Translate)"
        }
    }

    public var nextMode: KeyboardMode {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self) else { return .english }
        return all[(index + 1) % all.count]
    }

    /// Tolerant decoding: settings saved by older builds may contain the removed
    /// `"bangla"` keyboard mode. It is migrated to BN-AI instead of failing to decode
    /// (which previously reset every saved setting back to defaults).
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if let mode = KeyboardMode(rawValue: raw) {
            self = mode
        } else if raw == "bangla" {
            self = .banglish
        } else {
            self = .english
        }
    }
}
