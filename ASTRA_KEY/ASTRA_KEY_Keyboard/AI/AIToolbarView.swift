import SwiftUI

/// Premium top AI toolbar showing the mode switcher (EN | BN-AI)
/// and the prominent mode-specific AI action buttons.
public struct AIToolbarView: View {
    @ObservedObject private var viewModel: KeyboardViewModel

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let palette = viewModel.palette

        VStack(spacing: 6) {
            // Top strip: Mode Switcher + Provider/Status Pill
            HStack(spacing: 6) {
                HStack(spacing: 2) {
                    ForEach(viewModel.visibleModes) { mode in
                        Button {
                            viewModel.selectMode(mode)
                        } label: {
                            Text(mode.shortLabel)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(viewModel.activeMode == mode ? .white : palette.secondaryText)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(
                                    Group {
                                        if viewModel.activeMode == mode {
                                            LinearGradient(
                                                colors: [palette.accentPrimary, palette.accentSecondary],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        } else {
                                            Color.clear
                                        }
                                    }
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(palette.specialKeySurface)
                .clipShape(Capsule())

                Spacer(minLength: 4)

                statusBadge(palette: palette)
            }

            // Prominent Mode-Specific AI Action Buttons
            if !viewModel.isSecureField {
                aiButtonsRow(palette: palette)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 12))
                        .foregroundColor(palette.secondaryText)
                    Text("Secure field detected — AI paused for privacy")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(palette.secondaryText)
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(palette.specialKeySurface)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 6)
        .padding(.bottom, 2)
        .background(palette.toolbarSurface)
    }

    @ViewBuilder
    private func aiButtonsRow(palette: AstraThemePalette) -> some View {
        switch viewModel.activeMode {
        case .english:
            HStack(spacing: 6) {
                largeAIButton(action: .tiktokSlang, palette: palette, isPrimaryGradient: true)
                largeAIButton(action: .grammarCorrect, palette: palette, isPrimaryGradient: false)
            }
        case .banglish:
            HStack(spacing: 6) {
                // The highlighted (gradient) button is the mode the Translate key uses.
                largeAIButton(action: .normalTranslate, palette: palette, isPrimaryGradient: viewModel.preferredTranslateAction == .normalTranslate)
                largeAIButton(action: .hardTranslate, palette: palette, isPrimaryGradient: viewModel.preferredTranslateAction == .hardTranslate)
            }
        }
    }

    private func largeAIButton(action: AIAction, palette: AstraThemePalette, isPrimaryGradient: Bool) -> some View {
        let isLoading: Bool = {
            if case .loading(let activeAction) = viewModel.aiState {
                return activeAction == action
            }
            return false
        }()

        return Button {
            viewModel.triggerAIAction(action)
        } label: {
            HStack(spacing: 6) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(0.7)
                        .tint(.white)
                } else {
                    Image(systemName: action.systemIcon)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(action.buttonTitle)
                    .font(.system(size: 12.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(
                Group {
                    if isPrimaryGradient {
                        LinearGradient(
                            colors: [palette.accentPrimary, palette.accentSecondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    } else {
                        palette.keySurface
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(isPrimaryGradient ? Color.white.opacity(0.18) : palette.accentPrimary.opacity(0.45), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(viewModel.settings.offlineModeOnly)
        .opacity(viewModel.settings.offlineModeOnly ? 0.45 : 1.0)
    }

    @ViewBuilder
    private func statusBadge(palette: AstraThemePalette) -> some View {
        if viewModel.settings.offlineModeOnly {
            Label("Offline", systemImage: "wifi.slash")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(.orange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.14))
                .clipShape(Capsule())
        } else if !viewModel.hasFullAccess {
            Label("No Full Access", systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(.yellow)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.yellow.opacity(0.14))
                .clipShape(Capsule())
        } else if viewModel.settings.routingMode == .manual {
            Button {
                viewModel.toggleManualProvider()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 10, weight: .bold))
                    Text(viewModel.settings.manualSelectedProvider.shortName)
                        .font(.system(size: 10.5, weight: .semibold))
                }
                .foregroundColor(palette.accentPrimary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.accentPrimary.opacity(0.15))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        } else {
            let labelText: String = {
                switch viewModel.settings.routingMode {
                case .geminiOnly: return "Gemini"
                case .groqOnly: return "Groq"
                case .primaryWithFallback: return "\(viewModel.settings.primaryProvider.shortName) • Auto"
                case .manual: return viewModel.settings.manualSelectedProvider.shortName
                }
            }()
            Text(labelText)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(palette.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.specialKeySurface)
                .clipShape(Capsule())
        }
    }
}
