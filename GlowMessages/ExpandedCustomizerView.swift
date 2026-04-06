import GlowShared
import SwiftUI

// MARK: - ExpandedCustomizerView
// Full-screen customizer with live preview

struct ExpandedCustomizerView: View {
    @ObservedObject var vm: GlowMessagesViewModel
    let onSend: (URL) -> Void
    let onDismiss: () -> Void

    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        // Live preview placeholder (replaced by actual renderer)
                        livePreview
                        // Emoji selector row
                        emojiSelectorRow
                        // Controls
                        controlsSection
                        // Send button
                        sendSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Glow")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { onDismiss() }
                        .foregroundStyle(.white.opacity(0.7))
                }
                ToolbarItem(placement: .primaryAction) {
                    if !vm.isPro {
                        Button("Pro ✦") { showPaywall = true }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 0.9, green: 0.7, blue: 0.2))
                    }
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(isPresented: $showPaywall) {
                GlowPaywallView(onPurchase: {
                    vm.isPro = true
                    showPaywall = false
                })
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Preview
    private var livePreview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.black.opacity(0.6))
                .frame(height: 280)
            if vm.isRendering {
                VStack(spacing: 12) {
                    ProgressView(value: vm.renderProgress)
                        .tint(Color(red: 0.9, green: 0.7, blue: 0.2))
                        .frame(width: 160)
                    Text("Rendering \(Int(vm.renderProgress * 100))%")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                }
            } else {
                EmojiParticlePreview(emoji: vm.selectedEmoji, rotationSpeed: vm.rotationSpeed)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    // MARK: - Emoji Row
    private var emojiSelectorRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("EMOJI")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    let emojis = ["😂","😍","😎","🤣","😅","🥰","🤩","🥺","😭","😘","😩","🤦","🤷","🙏","😈",
                                  "❤️","💜","💚","💛","🧡","🖤","🤍","💔","💕","🫶","💖",
                                  "⭐","🌟","✨","💫","🔥","💎","💀","🌙","🐶","🐱","🦋","🦁",
                                  "🇺🇸","🇯🇵","🇬🇧","☁️","🌈","⚡","❄️","🎵","🎶","🌸","🌊","🎃",
                                  "🍕","🎉","💪","👀","🥳","🧠","💯","🏠","🎮","🚀","🌍","🎂"]
                    ForEach(emojis, id: \.self) { e in
                        Button {
                            vm.selectedEmoji = e
                        } label: {
                            Text(e).font(.system(size: 30))
                                .frame(width: 48, height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(vm.selectedEmoji == e
                                              ? Color.white.opacity(0.18)
                                              : Color.white.opacity(0.06))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    // MARK: - Controls
    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            label("CUSTOMIZE")
            controlRow(title: "Speed", value: $vm.rotationSpeed, range: 0.1...2.0, isPro: false)
            controlRow(title: "Glow", value: $vm.glowIntensity, range: 0...1, isPro: false)
            // Pro-gated: custom colors
            proControlRow
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.05)))
    }

    private func controlRow(title: String, value: Binding<Double>, range: ClosedRange<Double>, isPro: Bool) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.8))
                .frame(width: 56, alignment: .leading)
            Slider(value: value, in: range)
                .tint(Color(red: 0.9, green: 0.7, blue: 0.2))
        }
    }

    private var proControlRow: some View {
        HStack {
            Text("Colors")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(vm.isPro ? 0.8 : 0.3))
                .frame(width: 56, alignment: .leading)
            if vm.isPro {
                Toggle("Use emoji colors", isOn: $vm.useEmojiColors)
                    .toggleStyle(.switch)
                    .tint(Color(red: 0.9, green: 0.7, blue: 0.2))
            } else {
                HStack {
                    Text("Custom colors")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.3))
                    Spacer()
                    Button("Pro ✦") { showPaywall = true }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(red: 0.9, green: 0.7, blue: 0.2))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color(red: 0.9, green: 0.7, blue: 0.2).opacity(0.15)))
                }
            }
        }
    }

    // MARK: - Send
    private var sendSection: some View {
        VStack(spacing: 12) {
            if !vm.isPro {
                HStack(spacing: 6) {
                    ForEach(0..<vm.dailyFreeLimit, id: \.self) { i in
                        Circle()
                            .fill(i < vm.sendsRemaining
                                  ? Color(red: 0.9, green: 0.7, blue: 0.2)
                                  : Color.white.opacity(0.15))
                            .frame(width: 8, height: 8)
                    }
                    Text(vm.sendsRemaining > 0
                         ? "\(vm.sendsRemaining) free send\(vm.sendsRemaining == 1 ? "" : "s") left today"
                         : "Get Pro for unlimited")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }

            Button {
                handleSend()
            } label: {
                HStack(spacing: 8) {
                    if vm.isRendering {
                        ProgressView().tint(.black).scaleEffect(0.8)
                    } else {
                        Image(systemName: "paperplane.fill")
                    }
                    Text(vm.isRendering ? "Rendering..." : "Send to Chat")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(sendButtonColor)
                .foregroundStyle(.black)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(vm.isRendering || (!vm.isPro && !vm.canSendFree))
            .buttonStyle(.plain)

            if !vm.isPro && vm.sendsRemaining == 0 {
                Button("Unlock Pro — $2.99/mo") { showPaywall = true }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(red: 0.9, green: 0.7, blue: 0.2))
            }
        }
    }

    private var sendButtonColor: Color {
        if vm.isRendering || (!vm.isPro && !vm.canSendFree) {
            return Color.white.opacity(0.15)
        }
        return Color(red: 0.9, green: 0.7, blue: 0.2)
    }

    private func handleSend() {
        guard !vm.isRendering else { return }
        if !vm.isPro && !vm.canSendFree {
            showPaywall = true
            return
        }
        vm.isRendering = true
        vm.renderProgress = 0
        Task {
            do {
                let mapping = EmojiMapper.map(vm.selectedEmoji)
                var config = AnimationRenderer.Config()
                config.showWatermark = !vm.isPro
                config.particleCount = vm.isPro ? 800 : 400
                let renderer = AnimationRenderer(mapping: mapping, config: config)
                let url = try await renderer.render { @Sendable progress in
                    Task { @MainActor in vm.renderProgress = progress }
                }
                await MainActor.run {
                    vm.isRendering = false
                    vm.incrementSendCount()
                    onSend(url)
                }
            } catch {
                await MainActor.run {
                    vm.isRendering = false
                    print("Render failed: \(error)")
                }
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white.opacity(0.35))
            .tracking(1.5)
    }
}
