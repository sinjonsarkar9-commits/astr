import SwiftUI

/// Displays AI loading state, editable AI result preview with Apply / Retry / Cancel,
/// or actionable error feedback. Ensures text is NEVER replaced without user confirmation.
public struct AIResultPreviewBar: View {
    @ObservedObject private var viewModel: KeyboardViewModel

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let palette = viewModel.palette

        switch viewModel.aiState {
        case .idle:
            EmptyView()

        case .loading(let action):
            HStack(spacing: 10) {
                ProgressView()
                    .tint(palette.accentPrimary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Running \(action.shortTitle)...")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                    Text(action.isTranslation ? "Translating Bangla / Banglish to English" : "Generating contextual result")
                        .font(.system(size: 11))
                        .foregroundColor(palette.secondaryText)
                }
                Spacer()
                Button("Cancel") {
                    viewModel.cancelAIResult()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.secondaryText)
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(palette.cardSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(palette.accentPrimary.opacity(0.35), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.horizontal, 6)
            .padding(.vertical, 4)

        case .preview(let response, let action, _):
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: action.systemIcon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.accentPrimary)
                    Text(action.shortTitle)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.primaryText)

                    Spacer()

                    Text("\(response.provider.shortName)\(response.usedFallback ? " Fallback" : "") • \(response.latencyMs)ms")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(palette.secondaryText)
                }

                // Result preview the user inspects before applying. Long results wrap and scroll
                // vertically (previously a horizontal ScrollView kept them on one clipped line).
                ViewThatFits(in: .vertical) {
                    previewText(palette: palette)
                    ScrollView(.vertical, showsIndicators: true) {
                        previewText(palette: palette)
                    }
                }
                .frame(maxHeight: 64)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.keyboardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                HStack(spacing: 8) {
                    Button {
                        viewModel.applyAIResult()
                    } label: {
                        Label("Apply", systemImage: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background(
                                LinearGradient(
                                    colors: [palette.accentPrimary, palette.accentSecondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.retryLastAIAction()
                    } label: {
                        Label("Retry", systemImage: "arrow.clockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.primaryText)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(palette.keySurface)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        viewModel.cancelAIResult()
                    } label: {
                        Text("Cancel")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.secondaryText)
                            .padding(.horizontal, 10)
                            .frame(height: 30)
                            .background(palette.specialKeySurface)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(palette.cardSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(palette.accentPrimary.opacity(0.45), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .padding(.horizontal, 6)
            .padding(.vertical, 4)

        case .error(let message, _):
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.red.opacity(0.9))
                Text(message)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(palette.primaryText)
                    .lineLimit(2)
                Spacer()
                Button("Retry") {
                    viewModel.retryLastAIAction()
                }
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(palette.accentPrimary)
                .buttonStyle(.plain)

                Button {
                    viewModel.cancelAIResult()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.secondaryText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.red.opacity(0.12))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(Color.red.opacity(0.35), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
        }
    }

    private func previewText(palette: AstraThemePalette) -> some View {
        Text(viewModel.editablePreviewText)
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(palette.primaryText)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
