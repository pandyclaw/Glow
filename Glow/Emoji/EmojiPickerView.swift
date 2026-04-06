import SwiftUI

struct EmojiPickerView: View {
    @Binding var selectedEmoji: String
    let onSelect: (String) -> Void
    @State private var searchText = ""
    @Environment(\.dismiss) private var dismiss

    private let sections: [(String, [String])] = [
        ("Smileys", ["😀","😃","😄","😁","😅","😂","🤣","😊","😇","😍","🥰","😎","🤩","😏","😒","😤","😡","🥶","🥵","😱","😈"]),
        ("Hearts", ["❤️","🧡","💛","💚","💙","💜","🖤","🤍","💔","❤️‍🔥","💕","💗","💖","💘","💝"]),
        ("Animals", ["🐶","🐱","🐻","🦊","🐼","🐨","🐯","🦁","🐮","🐷","🐸","🐵","🐔","🦄","🐝","🦋","🐙"]),
        ("Nature", ["🌸","🌺","🌻","🌹","🌷","🌲","🎄","🌴","🍀","🍁","🌊","☁️","⚡","❄️","🌈","🔥","💎","🌙","⭐","🌟","✨"]),
        ("Food", ["🍕","🍔","🍟","🌮","🍣","🍩","🍪","🎂","🍎","🍊","🍇","🥑","🌽"]),
        ("Objects", ["🎵","🎶","🎸","⚽","🏀","🚀","💀","☠️","👽","👾","🎃","🌍","🌎","🌏"]),
        ("Flags", ["🇺🇸","🇬🇧","🇯🇵","🇫🇷","🇩🇪","🇮🇹","🇪🇸","🇧🇷","🇰🇷","🇨🇦","🇦🇺","🇲🇽","🇮🇳","🇨🇳"])
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    ForEach(sections, id: \.0) { section in
                        let filtered = searchText.isEmpty ? section.1 : section.1.filter { _ in true }
                        if !filtered.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(section.0)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.35))
                                    .tracking(1.2)
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                                    ForEach(filtered, id: \.self) { emoji in
                                        Button {
                                            selectedEmoji = emoji
                                            onSelect(emoji)
                                            dismiss()
                                        } label: {
                                            Text(emoji).font(.system(size: 28))
                                                .frame(width: 44, height: 44)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .fill(selectedEmoji == emoji
                                                              ? Color.white.opacity(0.18)
                                                              : Color.white.opacity(0.04)))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(Color.black)
            .searchable(text: $searchText, prompt: "Search emoji")
            .navigationTitle("Choose Emoji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
}
