import UIKit

/// Extension-safe tactile feedback engine for key presses and AI confirmations.
///
/// Feel notes:
/// - Generators are kept `prepare()`d (the Taptic Engine is woken ahead of time). Without this,
///   the first tap after a pause fires late or not at all, which made typing feel mushy.
/// - Every key uses the same short, crisp tap like the system keyboard, instead of a softer
///   tap for letters and a heavier thud for special keys.
/// - Note for keyboard extensions: iOS only plays haptics when "Allow Full Access" is on
///   and System Haptics is enabled in Settings > Sounds & Haptics.
@MainActor
public final class HapticEngine {
    public static let shared = HapticEngine()

    public private(set) var strength: HapticStrength = .medium

    private var keyImpact: UIImpactFeedbackGenerator
    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let notificationGenerator = UINotificationFeedbackGenerator()

    public init() {
        keyImpact = UIImpactFeedbackGenerator(style: HapticStrength.medium.impactStyle)
    }

    /// Applies the user's strength setting and wakes the generators so the next tap is instant.
    public func configure(strength: HapticStrength, enabled: Bool) {
        if strength != self.strength {
            self.strength = strength
            keyImpact = UIImpactFeedbackGenerator(style: strength.impactStyle)
        }
        guard enabled else { return }
        prepare()
    }

    public func prepare() {
        keyImpact.prepare()
        selectionGenerator.prepare()
    }

    public func keyTap(enabled: Bool) {
        guard enabled else { return }
        keyImpact.impactOccurred(intensity: strength.intensity)
        keyImpact.prepare()
    }

    public func specialKeyTap(enabled: Bool) {
        keyTap(enabled: enabled)
    }

    public func modeSwitch(enabled: Bool) {
        guard enabled else { return }
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    public func aiSuccess(enabled: Bool) {
        guard enabled else { return }
        notificationGenerator.notificationOccurred(.success)
    }

    public func aiError(enabled: Bool) {
        guard enabled else { return }
        notificationGenerator.notificationOccurred(.error)
    }
}

public extension HapticStrength {
    var impactStyle: UIImpactFeedbackGenerator.FeedbackStyle {
        switch self {
        case .light: return .light
        case .medium: return .rigid
        case .strong: return .heavy
        }
    }

    var intensity: CGFloat {
        switch self {
        case .light: return 0.75
        case .medium: return 0.9
        case .strong: return 1.0
        }
    }
}
