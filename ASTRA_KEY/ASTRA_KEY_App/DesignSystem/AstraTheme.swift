import SwiftUI

struct AstraCardModifier: ViewModifier {
    let palette: AstraThemePalette

    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(palette.cardSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(palette.keyBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func astraCard(palette: AstraThemePalette) -> some View {
        modifier(AstraCardModifier(palette: palette))
    }
}

struct AstraPrimaryButtonStyle: ButtonStyle {
    let palette: AstraThemePalette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                LinearGradient(
                    colors: [palette.accentPrimary, palette.accentSecondary],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
