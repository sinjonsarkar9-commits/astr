import SwiftUI

/// Built-in categorized emoji panel for fast emoji insertion without leaving ASTRA KEY.
public struct EmojiPickerView: View {
    private let palette: AstraThemePalette
    private let onSelectEmoji: (String) -> Void
    private let onClose: () -> Void
    private let onBackspace: () -> Void

    @State private var selectedCategory = 0

    private let categories: [(title: String, icon: String, emojis: [String])] = [
        ("Smileys", "face.smiling", [
            "😀", "😂", "🥹", "😊", "😍", "🥰", "😎", "🤩", "😭", "😤",
            "🤔", "🫡", "😴", "🤯", "🥳", "😅", "🙃", "😏", "💀", "🫶",
            "🔥", "✨", "💯", "🎉", "❤️", "💜", "💙", "🤍", "🖤", "👏"
        ]),
        ("Hands", "hand.wave", [
            "👍", "👎", "🙌", "🙏", "🤝", "✌️", "🤞", "🤟", "👌", "🤙",
            "💪", "👀", "🧠", "🗣️", "🤦", "🤷", "🫂", "💃", "🕺", "⚡"
        ]),
        ("Everyday", "cup.and.saucer", [
            "☕", "🍵", "🍕", "🍔", "🍜", "🎂", "🌙", "⭐", "🌧️", "☀️",
            "📱", "💻", "🎧", "🎮", "📚", "✈️", "🚗", "🏠", "🇧🇩", "🌍"
        ])
    ]

    public init(
        palette: AstraThemePalette,
        onSelectEmoji: @escaping (String) -> Void,
        onClose: @escaping () -> Void,
        onBackspace: @escaping () -> Void
    ) {
        self.palette = palette
        self.onSelectEmoji = onSelectEmoji
        self.onClose = onClose
        self.onBackspace = onBackspace
    }

    public var body: some View {
        VStack(spacing: 6) {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 8) {
                    ForEach(categories[selectedCategory].emojis, id: \.self) { emoji in
                        Button {
                            onSelectEmoji(emoji)
                        } label: {
                            Text(emoji)
                                .font(.system(size: 26))
                                .frame(maxWidth: .infinity, minHeight: 34)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.top, 4)
            }
            .frame(height: 158)

            HStack(spacing: 8) {
                Button(action: onClose) {
                    Text("ABC")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(palette.specialKeySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)

                ForEach(categories.indices, id: \.self) { index in
                    Button {
                        selectedCategory = index
                    } label: {
                        Image(systemName: categories[index].icon)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(selectedCategory == index ? palette.accentPrimary : palette.secondaryText)
                            .frame(maxWidth: .infinity, minHeight: 32)
                            .background(selectedCategory == index ? palette.accentPrimary.opacity(0.16) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onBackspace) {
                    Image(systemName: "delete.left")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(palette.primaryText)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(palette.specialKeySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 4)
        }
    }
}
