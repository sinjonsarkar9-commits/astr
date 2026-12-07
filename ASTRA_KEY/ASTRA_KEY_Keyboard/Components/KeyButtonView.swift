import SwiftUI

/// Premium dark-first rounded keyboard key with a pressed highlight and optional repeat-on-hold.
public struct KeyButtonView: View {
    public enum Style {
        case standard
        case special
        case accent
    }

    private let title: String
    private let systemImage: String?
    private let style: Style
    private let palette: AstraThemePalette
    private let cornerRadius: CGFloat
    private let fontSize: CGFloat
    private let repeatsOnHold: Bool
    private let action: () -> Void

    @State private var isPressed = false
    @State private var repeatTask: Task<Void, Never>?

    public init(
        title: String = "",
        systemImage: String? = nil,
        style: Style = .standard,
        palette: AstraThemePalette,
        cornerRadius: CGFloat = 8,
        fontSize: CGFloat = 20,
        repeatsOnHold: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.palette = palette
        self.cornerRadius = cornerRadius
        self.fontSize = fontSize
        self.repeatsOnHold = repeatsOnHold
        self.action = action
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(backgroundColor)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(borderColor, lineWidth: 0.75)
                )
                .shadow(color: Color.black.opacity(0.35), radius: 1, x: 0, y: 1)

            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: fontSize * 0.82, weight: .medium))
                    .foregroundColor(foregroundColor)
            } else {
                Text(title)
                    .font(.system(size: fontSize, weight: style == .standard ? .regular : .medium))
                    .foregroundColor(foregroundColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        // No scale or animation on press: the key only darkens while held, like the system
        // keyboard. (A scale bounce here made keys visibly pop on every tap.)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        action()
                        if repeatsOnHold {
                            startRepeating()
                        }
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    stopRepeating()
                }
        )
        .onDisappear {
            stopRepeating()
        }
    }

    private var backgroundColor: Color {
        if isPressed {
            return style == .accent ? palette.accentSecondary : palette.keySurfacePressed
        }
        switch style {
        case .standard: return palette.keySurface
        case .special: return palette.specialKeySurface
        case .accent: return palette.accentPrimary
        }
    }

    private var borderColor: Color {
        style == .accent ? palette.accentPrimary.opacity(0.6) : palette.keyBorder
    }

    private var foregroundColor: Color {
        style == .accent ? Color.white : palette.primaryText
    }

    private func startRepeating() {
        stopRepeating()
        repeatTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 380_000_000)
            while !Task.isCancelled {
                action()
                try? await Task.sleep(nanoseconds: 85_000_000)
            }
        }
    }

    private func stopRepeating() {
        repeatTask?.cancel()
        repeatTask = nil
    }
}
