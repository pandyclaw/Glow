import SwiftUI
import Messages

// MARK: - GlowMessagesView
// Root view for the iMessage extension.
// Compact = emoji grid in keyboard height (~200pt)
// Expanded = full-screen customizer + live preview

struct GlowMessagesView: View {
    let presentationStyle: MSMessagesAppPresentationStyle
    let onSendSticker: (URL) -> Void
    let onRequestExpand: () -> Void
    let onRequestCompact: () -> Void

    @StateObject private var vm = GlowMessagesViewModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if presentationStyle == .compact {
                CompactEmojiGrid(
                    selectedEmoji: $vm.selectedEmoji,
                    onSelect: { emoji in
                        vm.selectedEmoji = emoji
                        onRequestExpand()
                    }
                )
            } else {
                ExpandedCustomizerView(
                    vm: vm,
                    onSend: { url in
                        onSendSticker(url)
                        onRequestCompact()
                    },
                    onDismiss: onRequestCompact
                )
            }
        }
    }
}

// MARK: - ViewModel
@MainActor
class GlowMessagesViewModel: ObservableObject {
    @Published var selectedEmoji: String = "😀"
    @Published var rotationSpeed: Double = 0.6
    @Published var glowIntensity: Double = 0.5
    @Published var useEmojiColors: Bool = true
    @Published var isRendering: Bool = false
    @Published var renderProgress: Double = 0
    @Published var dailySendsUsed: Int = 0
    @Published var isPro: Bool = true  // Pro check handled by host app

    let dailyFreeLimit = 3

    var canSendFree: Bool { dailySendsUsed < dailyFreeLimit }
    var sendsRemaining: Int { max(0, dailyFreeLimit - dailySendsUsed) }

    func incrementSendCount() {
        dailySendsUsed += 1
        UserDefaults.standard.set(dailySendsUsed, forKey: "glow_sends_\(todayKey)")
    }

    private var todayKey: String {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd"; return f.string(from: Date())
    }

    init() {
        dailySendsUsed = UserDefaults.standard.integer(forKey: "glow_sends_\(todayKey)")
        isPro = UserDefaults.standard.bool(forKey: "glow_pro_unlocked")
    }
}
