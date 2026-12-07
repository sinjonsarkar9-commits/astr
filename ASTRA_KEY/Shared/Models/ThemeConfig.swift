import Foundation
import SwiftUI

/// Premium dark-first visual presets for ASTRA KEY.
public enum AstraThemePreset: String, CaseIterable, Codable, Identifiable, Sendable {
    case graphiteViolet = "graphite_violet"
    case obsidianBlue = "obsidian_blue"
    case midnightAurora = "midnight_aurora"
    case oledMinimal = "oled_minimal"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .graphiteViolet: return "Graphite Violet"
        case .obsidianBlue: return "Obsidian Blue"
        case .midnightAurora: return "Midnight Aurora"
        case .oledMinimal: return "OLED Stealth"
        }
    }

    public var subtitle: String {
        switch self {
        case .graphiteViolet: return "Signature dark graphite with subtle violet accent"
        case .obsidianBlue: return "Deep carbon surface with electric cobalt accent"
        case .midnightAurora: return "Rich obsidian with violet-to-blue dual accent"
        case .oledMinimal: return "Pure black battery-saving OLED keyboard surface"
        }
    }
}

/// Resolved color tokens for a theme preset (usable in both App and Keyboard Extension).
public struct AstraThemePalette: Sendable {
    public let canvasBackground: Color
    public let keyboardBackground: Color
    public let keySurface: Color
    public let keySurfacePressed: Color
    public let specialKeySurface: Color
    public let keyBorder: Color
    public let primaryText: Color
    public let secondaryText: Color
    public let accentPrimary: Color
    public let accentSecondary: Color
    public let cardSurface: Color
    public let toolbarSurface: Color

    public static func palette(for preset: AstraThemePreset) -> AstraThemePalette {
        switch preset {
        case .graphiteViolet:
            return AstraThemePalette(
                canvasBackground: Color(red: 0.05, green: 0.05, blue: 0.07),
                keyboardBackground: Color(red: 0.08, green: 0.08, blue: 0.10),
                keySurface: Color(red: 0.16, green: 0.16, blue: 0.20),
                keySurfacePressed: Color(red: 0.25, green: 0.24, blue: 0.34),
                specialKeySurface: Color(red: 0.12, green: 0.12, blue: 0.16),
                keyBorder: Color.white.opacity(0.08),
                primaryText: Color(red: 0.96, green: 0.96, blue: 0.98),
                secondaryText: Color(red: 0.62, green: 0.63, blue: 0.70),
                accentPrimary: Color(red: 0.54, green: 0.42, blue: 0.98),
                accentSecondary: Color(red: 0.32, green: 0.58, blue: 0.99),
                cardSurface: Color(red: 0.11, green: 0.11, blue: 0.14),
                toolbarSurface: Color(red: 0.10, green: 0.10, blue: 0.13)
            )
        case .obsidianBlue:
            return AstraThemePalette(
                canvasBackground: Color(red: 0.04, green: 0.05, blue: 0.08),
                keyboardBackground: Color(red: 0.07, green: 0.08, blue: 0.12),
                keySurface: Color(red: 0.14, green: 0.16, blue: 0.22),
                keySurfacePressed: Color(red: 0.20, green: 0.26, blue: 0.38),
                specialKeySurface: Color(red: 0.10, green: 0.12, blue: 0.17),
                keyBorder: Color.white.opacity(0.08),
                primaryText: Color(red: 0.95, green: 0.97, blue: 1.00),
                secondaryText: Color(red: 0.58, green: 0.64, blue: 0.74),
                accentPrimary: Color(red: 0.26, green: 0.56, blue: 1.00),
                accentSecondary: Color(red: 0.46, green: 0.38, blue: 0.96),
                cardSurface: Color(red: 0.09, green: 0.11, blue: 0.16),
                toolbarSurface: Color(red: 0.08, green: 0.10, blue: 0.15)
            )
        case .midnightAurora:
            return AstraThemePalette(
                canvasBackground: Color(red: 0.05, green: 0.04, blue: 0.09),
                keyboardBackground: Color(red: 0.09, green: 0.08, blue: 0.14),
                keySurface: Color(red: 0.17, green: 0.15, blue: 0.24),
                keySurfacePressed: Color(red: 0.28, green: 0.23, blue: 0.40),
                specialKeySurface: Color(red: 0.12, green: 0.11, blue: 0.19),
                keyBorder: Color(red: 0.62, green: 0.50, blue: 1.0).opacity(0.14),
                primaryText: Color.white,
                secondaryText: Color(red: 0.68, green: 0.66, blue: 0.78),
                accentPrimary: Color(red: 0.64, green: 0.38, blue: 1.00),
                accentSecondary: Color(red: 0.24, green: 0.70, blue: 0.98),
                cardSurface: Color(red: 0.11, green: 0.10, blue: 0.17),
                toolbarSurface: Color(red: 0.10, green: 0.09, blue: 0.16)
            )
        case .oledMinimal:
            return AstraThemePalette(
                canvasBackground: Color.black,
                keyboardBackground: Color.black,
                keySurface: Color(red: 0.11, green: 0.11, blue: 0.13),
                keySurfacePressed: Color(red: 0.20, green: 0.20, blue: 0.24),
                specialKeySurface: Color(red: 0.07, green: 0.07, blue: 0.09),
                keyBorder: Color.white.opacity(0.09),
                primaryText: Color.white,
                secondaryText: Color(red: 0.56, green: 0.56, blue: 0.62),
                accentPrimary: Color(red: 0.50, green: 0.44, blue: 0.98),
                accentSecondary: Color(red: 0.30, green: 0.56, blue: 0.98),
                cardSurface: Color(red: 0.07, green: 0.07, blue: 0.09),
                toolbarSurface: Color(red: 0.05, green: 0.05, blue: 0.07)
            )
        }
    }
}
