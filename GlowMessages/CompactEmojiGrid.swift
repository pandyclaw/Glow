import GlowShared
import SwiftUI

// MARK: - CompactEmojiGrid
// Shows in keyboard drawer (compact mode ~200pt tall)
// Quick-tap → expands to customizer

struct CompactEmojiGrid: View {
    @Binding var selectedEmoji: String
    let onSelect: (String) -> Void

    // Popular emoji in ~5 categories, 16 total for grid
    private let recentEmoji: [String] = ["😂","❤️","😍","🔥","💀","⭐","💎","🌙","😎","🥺","🤩","😅","🐶","🦋","🇺🇸","🌸","☁️","🌈","⚡","❄️","🎵","🍕","🎉","✨","💪","👀","🥳","🫶","🧠","💯","🏠","🎮"]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("GLOW")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                    .tracking(3)
                Spacer()
                Text("Tap to customize →")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 6)

            // Emoji grid — 2 rows × 8 cols
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                ForEach(recentEmoji, id: \.self) { emoji in
                    Button {
                        selectedEmoji = emoji
                        onSelect(emoji)
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(selectedEmoji == emoji
                                      ? Color.white.opacity(0.15)
                                      : Color.white.opacity(0.05))
                            Text(emoji)
                                .font(.system(size: 24))
                                .minimumScaleFactor(0.7)
                        }
                        .frame(height: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .background(Color.black.opacity(0.95))
    }
}
