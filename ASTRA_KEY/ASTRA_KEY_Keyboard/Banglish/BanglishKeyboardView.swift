import SwiftUI

/// Mode B: BN-AI — Bangla / Banglish to English translation.
/// Text typed here is staged in a composer strip and translated by AI (Normal or Hard Translate)
/// before the user confirms insertion. When the composer is empty, the translate buttons
/// translate the selected text or the current line of the text field instead.
public struct BanglishKeyboardView: View {
    @ObservedObject private var viewModel: KeyboardViewModel

    private let row1Letters = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let row2Letters = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    private let row3Letters = ["z", "x", "c", "v", "b", "n", "m"]

    // Same number / symbol layers as the English keyboard.
    private let row1Numbers = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let row2Numbers = ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""]
    private let row3Numbers = [".", ",", "?", "!", "'"]

    private let row1Symbols = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    private let row2Symbols = ["_", "\\", "|", "~", "<", ">", "€", "£", "৳", "•"]
    private let row3Symbols = [".", ",", "?", "!", "'"]

    private let keyHeight: CGFloat = 41

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let palette = viewModel.palette
        let radius = CGFloat(viewModel.settings.keyCornerRadius)

        VStack(spacing: 6) {
            composerStrip(palette: palette)

            VStack(spacing: 7) {
                // Row 1
                HStack(spacing: 5) {
                    ForEach(currentRow1, id: \.self) { key in
                        KeyButtonView(title: displayTitle(for: key), palette: palette, cornerRadius: radius) {
                            viewModel.insertCharacter(key)
                        }
                        .frame(height: keyHeight)
                    }
                }

                // Row 2
                HStack(spacing: 5) {
                    ForEach(currentRow2, id: \.self) { key in
                        KeyButtonView(title: displayTitle(for: key), palette: palette, cornerRadius: radius) {
                            viewModel.insertCharacter(key)
                        }
                        .frame(height: keyHeight)
                    }
                }
                .padding(.horizontal, viewModel.banglishLayer == .letters ? 14 : 0)

                // Row 3
                HStack(spacing: 5) {
                    leftModifierKey(palette: palette, radius: radius)
                        .frame(width: 44, height: keyHeight)

                    ForEach(currentRow3, id: \.self) { key in
                        KeyButtonView(title: displayTitle(for: key), palette: palette, cornerRadius: radius) {
                            viewModel.insertCharacter(key)
                        }
                        .frame(height: keyHeight)
                    }

                    KeyButtonView(
                        systemImage: "delete.left",
                        style: .special,
                        palette: palette,
                        cornerRadius: radius,
                        repeatsOnHold: true
                    ) {
                        viewModel.handleBackspace()
                    }
                    .frame(width: 44, height: keyHeight)
                }

                // Row 4: 123/ABC, Globe, comma, Space, period, Translate
                HStack(spacing: 5) {
                    // Number indicator key — same corner, size and style as the English keyboard's 123 key.
                    KeyButtonView(
                        title: viewModel.banglishLayer == .letters ? "123" : "ABC",
                        style: .special,
                        palette: palette,
                        cornerRadius: radius,
                        fontSize: 15
                    ) {
                        viewModel.toggleBanglishNumbers()
                    }
                    .frame(width: 48, height: keyHeight)

                    if viewModel.needsInputModeSwitchKey {
                        KeyButtonView(
                            systemImage: "globe",
                            style: .special,
                            palette: palette,
                            cornerRadius: radius,
                            fontSize: 18
                        ) {
                            viewModel.switchToNextKeyboard()
                        }
                        .frame(width: 38, height: keyHeight)
                    }

                    KeyButtonView(title: ",", style: .special, palette: palette, cornerRadius: radius, fontSize: 18) {
                        viewModel.insertCharacter(",")
                    }
                    .frame(width: 30, height: keyHeight)

                    KeyButtonView(title: "BN-AI space", style: .standard, palette: palette, cornerRadius: radius, fontSize: 13) {
                        viewModel.insertSpace()
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: keyHeight)

                    KeyButtonView(title: ".", style: .special, palette: palette, cornerRadius: radius, fontSize: 18) {
                        viewModel.insertCharacter(".")
                    }
                    .frame(width: 30, height: keyHeight)

                    KeyButtonView(
                        title: returnKeyTitle,
                        style: .accent,
                        palette: palette,
                        cornerRadius: radius,
                        fontSize: 13
                    ) {
                        viewModel.insertReturn()
                    }
                    .frame(width: 78, height: keyHeight)
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 5)
        }
    }

    // MARK: - Composer

    private func composerStrip(palette: AstraThemePalette) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "text.bubble.fill")
                .font(.system(size: 12))
                .foregroundColor(palette.accentPrimary)

            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(viewModel.banglishBuffer.isEmpty ? "Type Bangla or Banglish (e.g. Ami ajke onek tired)..." : viewModel.banglishBuffer)
                        .font(.system(size: 13.5, weight: viewModel.banglishBuffer.isEmpty ? .regular : .medium))
                        .foregroundColor(viewModel.banglishBuffer.isEmpty ? palette.secondaryText : palette.primaryText)
                        .lineLimit(1)
                        .id("composerText")
                }
                // Keep the end of long text (where the user is typing) visible.
                .onChange(of: viewModel.banglishBuffer) { _, _ in
                    reader.scrollTo("composerText", anchor: .trailing)
                }
            }

            if !viewModel.banglishBuffer.isEmpty {
                Button {
                    viewModel.clearBanglishBuffer()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(palette.secondaryText)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background(palette.cardSurface)
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(palette.accentPrimary.opacity(0.32), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 6)
    }

    // MARK: - Keys

    /// "Translate" runs the highlighted translation mode (the last one tapped in the toolbar);
    /// it turns into "Apply" once a translation is shown, and is a plain return when empty.
    private var returnKeyTitle: String {
        if viewModel.hasAIPreview { return "Apply" }
        if viewModel.banglishBuffer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "return" }
        return "Translate"
    }

    @ViewBuilder
    private func leftModifierKey(palette: AstraThemePalette, radius: CGFloat) -> some View {
        switch viewModel.banglishLayer {
        case .letters, .emoji:
            KeyButtonView(
                systemImage: shiftIconName,
                style: viewModel.shiftState == .lowercase ? .special : .accent,
                palette: palette,
                cornerRadius: radius,
                fontSize: 17
            ) {
                viewModel.handleShiftTap()
            }
        case .numbers:
            KeyButtonView(title: "#+=", style: .special, palette: palette, cornerRadius: radius, fontSize: 14) {
                viewModel.banglishLayer = .symbols
            }
        case .symbols:
            KeyButtonView(title: "123", style: .special, palette: palette, cornerRadius: radius, fontSize: 14) {
                viewModel.banglishLayer = .numbers
            }
        }
    }

    private var shiftIconName: String {
        switch viewModel.shiftState {
        case .lowercase: return "shift"
        case .shifted: return "shift.fill"
        case .capsLock: return "capslock.fill"
        }
    }

    private var currentRow1: [String] {
        switch viewModel.banglishLayer {
        case .letters, .emoji: return row1Letters
        case .numbers: return row1Numbers
        case .symbols: return row1Symbols
        }
    }

    private var currentRow2: [String] {
        switch viewModel.banglishLayer {
        case .letters, .emoji: return row2Letters
        case .numbers: return row2Numbers
        case .symbols: return row2Symbols
        }
    }

    private var currentRow3: [String] {
        switch viewModel.banglishLayer {
        case .letters, .emoji: return row3Letters
        case .numbers: return row3Numbers
        case .symbols: return row3Symbols
        }
    }

    private func displayTitle(for key: String) -> String {
        guard viewModel.banglishLayer == .letters else { return key }
        return viewModel.shiftState == .lowercase ? key.lowercased() : key.uppercased()
    }
}
