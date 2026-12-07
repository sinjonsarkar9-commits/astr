import SwiftUI

/// Mode A: Complete English QWERTY Keyboard with Shift/Caps Lock, Numbers, Symbols,
/// Emoji panel, Suggestion bar, Globe switching, Backspace repeat, Space, and Return.
public struct EnglishKeyboardView: View {
    @ObservedObject private var viewModel: KeyboardViewModel

    private let row1Letters = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let row2Letters = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    private let row3Letters = ["z", "x", "c", "v", "b", "n", "m"]

    private let row1Numbers = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let row2Numbers = ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""]
    private let row3Numbers = [".", ",", "?", "!", "'"]

    private let row1Symbols = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    private let row2Symbols = ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"]
    private let row3Symbols = [".", ",", "?", "!", "'"]

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let palette = viewModel.palette
        let radius = CGFloat(viewModel.settings.keyCornerRadius)

        VStack(spacing: 6) {
            if viewModel.settings.showSuggestionBar && viewModel.englishLayer != .emoji {
                suggestionStrip(palette: palette)
            }

            if viewModel.englishLayer == .emoji {
                EmojiPickerView(
                    palette: palette,
                    onSelectEmoji: { emoji in
                        viewModel.insertCharacter(emoji)
                    },
                    onClose: {
                        viewModel.englishLayer = .letters
                    },
                    onBackspace: {
                        viewModel.handleBackspace()
                    }
                )
            } else {
                VStack(spacing: 7) {
                    // Row 1
                    HStack(spacing: 5) {
                        ForEach(currentRow1, id: \.self) { key in
                            let label = displayTitle(for: key)
                            KeyButtonView(title: label, palette: palette, cornerRadius: radius) {
                                viewModel.insertCharacter(key)
                            }
                            .frame(height: 43)
                        }
                    }

                    // Row 2
                    HStack(spacing: 5) {
                        ForEach(currentRow2, id: \.self) { key in
                            let label = displayTitle(for: key)
                            KeyButtonView(title: label, palette: palette, cornerRadius: radius) {
                                viewModel.insertCharacter(key)
                            }
                            .frame(height: 43)
                        }
                    }
                    .padding(.horizontal, viewModel.englishLayer == .letters ? 14 : 0)

                    // Row 3
                    HStack(spacing: 5) {
                        leftModifierKey(palette: palette, radius: radius)
                            .frame(width: 44, height: 43)

                        ForEach(currentRow3, id: \.self) { key in
                            let label = displayTitle(for: key)
                            KeyButtonView(title: label, palette: palette, cornerRadius: radius) {
                                viewModel.insertCharacter(key)
                            }
                            .frame(height: 43)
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
                        .frame(width: 44, height: 43)
                    }

                    // Row 4: 123/ABC, Globe, Emoji, Space, Return
                    HStack(spacing: 5) {
                        KeyButtonView(
                            title: viewModel.englishLayer == .letters ? "123" : "ABC",
                            style: .special,
                            palette: palette,
                            cornerRadius: radius,
                            fontSize: 15
                        ) {
                            viewModel.englishLayer = (viewModel.englishLayer == .letters) ? .numbers : .letters
                        }
                        .frame(width: 48, height: 43)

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
                            .frame(width: 38, height: 43)
                        }

                        KeyButtonView(
                            systemImage: "face.smiling",
                            style: .special,
                            palette: palette,
                            cornerRadius: radius,
                            fontSize: 18
                        ) {
                            viewModel.englishLayer = .emoji
                        }
                        .frame(width: 38, height: 43)

                        KeyButtonView(
                            title: "ASTRA KEY",
                            style: .standard,
                            palette: palette,
                            cornerRadius: radius,
                            fontSize: 13
                        ) {
                            viewModel.insertSpace()
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 43)

                        KeyButtonView(
                            title: "return",
                            style: .accent,
                            palette: palette,
                            cornerRadius: radius,
                            fontSize: 14
                        ) {
                            viewModel.insertReturn()
                        }
                        .frame(width: 78, height: 43)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 5)
            }
        }
    }

    private func suggestionStrip(palette: AstraThemePalette) -> some View {
        HStack(spacing: 4) {
            ForEach(viewModel.suggestions, id: \.self) { suggestion in
                Button {
                    viewModel.applySuggestion(suggestion)
                } label: {
                    Text(suggestion)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(palette.primaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(palette.specialKeySurface.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 6)
    }

    @ViewBuilder
    private func leftModifierKey(palette: AstraThemePalette, radius: CGFloat) -> some View {
        switch viewModel.englishLayer {
        case .letters:
            let iconName: String = {
                switch viewModel.shiftState {
                case .lowercase: return "shift"
                case .shifted: return "shift.fill"
                case .capsLock: return "capslock.fill"
                }
            }()
            KeyButtonView(
                systemImage: iconName,
                style: viewModel.shiftState == .lowercase ? .special : .accent,
                palette: palette,
                cornerRadius: radius,
                fontSize: 18
            ) {
                viewModel.handleShiftTap()
            }
        case .numbers:
            KeyButtonView(title: "#+=", style: .special, palette: palette, cornerRadius: radius, fontSize: 14) {
                viewModel.englishLayer = .symbols
            }
        case .symbols:
            KeyButtonView(title: "123", style: .special, palette: palette, cornerRadius: radius, fontSize: 14) {
                viewModel.englishLayer = .numbers
            }
        case .emoji:
            EmptyView()
        }
    }

    private var currentRow1: [String] {
        switch viewModel.englishLayer {
        case .letters: return row1Letters
        case .numbers: return row1Numbers
        case .symbols: return row1Symbols
        case .emoji: return []
        }
    }

    private var currentRow2: [String] {
        switch viewModel.englishLayer {
        case .letters: return row2Letters
        case .numbers: return row2Numbers
        case .symbols: return row2Symbols
        case .emoji: return []
        }
    }

    private var currentRow3: [String] {
        switch viewModel.englishLayer {
        case .letters: return row3Letters
        case .numbers: return row3Numbers
        case .symbols: return row3Symbols
        case .emoji: return []
        }
    }

    private func displayTitle(for key: String) -> String {
        guard viewModel.englishLayer == .letters else { return key }
        return viewModel.shiftState == .lowercase ? key.lowercased() : key.uppercased()
    }
}
