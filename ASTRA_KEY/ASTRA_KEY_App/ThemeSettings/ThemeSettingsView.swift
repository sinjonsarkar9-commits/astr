import SwiftUI

struct ThemeSettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        let palette = appState.palette

        ScrollView {
            VStack(spacing: 16) {
                ForEach(AstraThemePreset.allCases) { preset in
                    let previewPalette = AstraThemePalette.palette(for: preset)
                    let isSelected = appState.settings.themePreset == preset

                    Button {
                        appState.settings.themePreset = preset
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.displayName)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(previewPalette.primaryText)
                                    Text(preset.subtitle)
                                        .font(.system(size: 12.5))
                                        .foregroundColor(previewPalette.secondaryText)
                                }
                                Spacer()
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundColor(isSelected ? previewPalette.accentPrimary : previewPalette.secondaryText)
                            }

                            // Mini keycap strip preview
                            HStack(spacing: 6) {
                                ForEach(["Q", "W", "E", "ক", "খ"], id: \.self) { label in
                                    Text(label)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(previewPalette.primaryText)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 30)
                                        .background(previewPalette.keySurface)
                                        .clipShape(RoundedRectangle(cornerRadius: CGFloat(appState.settings.keyCornerRadius), style: .continuous))
                                }
                                Text("AI")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 30)
                                    .background(
                                        LinearGradient(
                                            colors: [previewPalette.accentPrimary, previewPalette.accentSecondary],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: CGFloat(appState.settings.keyCornerRadius), style: .continuous))
                            }
                            .padding(8)
                            .background(previewPalette.keyboardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .padding(14)
                        .background(previewPalette.cardSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isSelected ? previewPalette.accentPrimary : previewPalette.keyBorder, lineWidth: isSelected ? 2 : 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Key Corner Roundness")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(palette.primaryText)
                        Spacer()
                        Text("\(Int(appState.settings.keyCornerRadius)) pt")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(palette.accentPrimary)
                    }
                    Slider(value: $appState.settings.keyCornerRadius, in: 4...14, step: 1)
                }
                .astraCard(palette: palette)
            }
            .padding(16)
        }
        .background(palette.canvasBackground.ignoresSafeArea())
        .navigationTitle("Theme Settings")
    }
}
