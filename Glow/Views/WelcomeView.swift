import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var settings: GlowSettings
    var onStart: () -> Void
    @FocusState private var nameFieldFocused: Bool
    @State private var glowPulse = false
    @State private var appeared = false
    private var canStart: Bool { !settings.name.trimmingCharacters(in: .whitespaces).isEmpty }
    var body: some View {
        ZStack {
            settings.theme.gradient.ignoresSafeArea()
            GeometryReader { geo in
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .fill(settings.theme.primaryColor.opacity(0.05 + Double(i)*0.02))
                        .frame(width: 100 + Double(i)*80)
                        .blur(radius: 40)
                        .offset(x: orbX(i, geo), y: orbY(i, geo))
                        .animation(.easeInOut(duration: 4+Double(i)).repeatForever(autoreverses: true), value: glowPulse)
                }
            }.allowsHitTesting(false)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer().frame(height: 60)
                    // Hero
                    VStack(spacing: 8) {
                        Text("✦").font(.system(size: 36))
                            .foregroundStyle(settings.theme.primaryColor)
                            .shadow(color: settings.theme.primaryColor.opacity(0.8), radius: 20)
                            .scaleEffect(glowPulse ? 1.1 : 0.92)
                            .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: glowPulse)
                        Text("Glow").font(.system(size: 54, weight: .heavy, design: .rounded))
                            .foregroundStyle(LinearGradient(
                                colors: [settings.theme.primaryColor, .white, settings.theme.secondaryColor],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                            .shadow(color: settings.theme.primaryColor.opacity(0.5), radius: 20)
                        Text("Send your name in 3D")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                    .opacity(appeared ? 1 : 0).offset(y: appeared ? 0 : 24)
                    .animation(.easeOut(duration: 0.7), value: appeared)
                    Spacer().frame(height: 44)
                    // Name input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("YOUR NAME")
                            .font(.system(size: 10, weight: .bold)).tracking(2)
                            .foregroundStyle(settings.theme.primaryColor.opacity(0.7))
                            .padding(.horizontal, 20)
                        ZStack {
                            RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial)
                                .overlay(RoundedRectangle(cornerRadius: 16)
                                    .stroke(nameFieldFocused ? settings.theme.primaryColor.opacity(0.6) : .white.opacity(0.08), lineWidth: 1.5))
                            HStack(spacing: 12) {
                                Image(systemName: "sparkles").font(.system(size: 18))
                                    .foregroundStyle(settings.theme.primaryColor)
                                TextField("Enter your name", text: $settings.name)
                                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .focused($nameFieldFocused)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .submitLabel(.go)
                                    .onSubmit { if canStart { onStart() } }
                                .accessibilityLabel("Your name")
                                if !settings.name.isEmpty {
                                    Button { settings.name = "" } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(.white.opacity(0.25))
                                    }
                                }
                            }.padding(.horizontal, 20).padding(.vertical, 18)
                        }
                        .frame(height: 64).padding(.horizontal, 20)
                    }
                    .opacity(appeared ? 1 : 0).offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.7).delay(0.1), value: appeared)
                    Spacer().frame(height: 28)
                    // Theme picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("THEME").font(.system(size: 10, weight: .bold)).tracking(2)
                            .foregroundStyle(.white.opacity(0.25)).padding(.horizontal, 20)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                    ForEach(ColorTheme.allCases) { theme in
                                    Button { withAnimation(.spring(duration: 0.3)) { settings.theme = theme } } label: {
                                        VStack(spacing: 5) {
                                            Circle()
                                                .fill(LinearGradient(colors: [theme.primaryColor, theme.secondaryColor],
                                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .frame(width: 34, height: 34)
                                                .shadow(color: theme.primaryColor.opacity(0.5), radius: 8)
                                                .overlay(Circle().stroke(.white, lineWidth: settings.theme == theme ? 2.5 : 0).padding(3))
                                                .scaleEffect(settings.theme == theme ? 1.0 : 0.92)
                                                .animation(.spring(duration: 0.3), value: settings.theme == theme)
                                            Text(theme.displayName).font(.system(size: 9, weight: .medium))
                                                .foregroundStyle(.white.opacity(settings.theme == theme ? 0.9 : 0.3))
                                        }
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                        .contentMargins(.horizontal, 20, for: .scrollContent)
                        .scrollClipDisabled()
                    }
                    .padding(.vertical, 6)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.7).delay(0.2), value: appeared)
                    Spacer().frame(height: 16)
                    // Shape picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SHAPE").font(.system(size: 10, weight: .bold)).tracking(2)
                            .foregroundStyle(.white.opacity(0.25)).padding(.horizontal, 20)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ShapeType.allCases) { shape in
                                    Button { withAnimation(.spring(duration: 0.3)) { settings.shape = shape } } label: {
                                        VStack(spacing: 4) {
                                            Image(systemName: shape.iconName).font(.system(size: 18))
                                                .frame(width: 44, height: 44)
                                                .background(RoundedRectangle(cornerRadius: 12)
                                                    .fill(settings.shape == shape ? settings.theme.primaryColor.opacity(0.25) : .white.opacity(0.06))
                                                    .overlay(RoundedRectangle(cornerRadius: 12)
                                                        .stroke(settings.shape == shape ? settings.theme.primaryColor.opacity(0.7) : .clear, lineWidth: 1.5)))
                                                .foregroundStyle(settings.shape == shape ? settings.theme.primaryColor : .white.opacity(0.35))
                                                .animation(.spring(duration: 0.3), value: settings.shape == shape)
                                            Text(shape.displayName).font(.system(size: 9))
                                                .foregroundStyle(.white.opacity(0.3))
                                        }
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                        .contentMargins(.horizontal, 20, for: .scrollContent)
                        .scrollClipDisabled()
                    }
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.7).delay(0.3), value: appeared)
                    Spacer().frame(height: 16)

                    // Mode picker
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("MODE")
                                .font(.system(size: 10, weight: .bold)).tracking(2)
                                .foregroundStyle(.white.opacity(0.25))
                            Spacer()
                        }
                        .padding(.horizontal, 20)

                        HStack(spacing: 8) {
                            ForEach(AnimationMode.allCases) { mode in
                                modeButton(icon: mode.iconName, label: mode.displayName,
                                           active: settings.animationMode == mode) {
                                    settings.animationMode = mode
                                    settings.useEmojiMode = mode == .emojiMode
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        if settings.animationMode == .emojiMode {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(["✨","❤️","😂","🔥","💀","⭐","💎","🌙","😍","🐶","🇺🇸","☁️","🌈","⚡","❄️","🎵","🌸","🥺","🤩","😈","🦋","🎉","💪","🧠"], id: \.self) { emoji in
                                        Button { settings.selectedEmoji = emoji } label: {
                                            Text(emoji).font(.system(size: 28))
                                                .frame(width: 46, height: 46)
                                                .background(RoundedRectangle(cornerRadius: 12)
                                                    .fill(settings.selectedEmoji == emoji
                                                          ? settings.theme.primaryColor.opacity(0.25)
                                                          : .white.opacity(0.06))
                                                    .overlay(RoundedRectangle(cornerRadius: 12)
                                                        .stroke(settings.selectedEmoji == emoji
                                                                ? settings.theme.primaryColor.opacity(0.8)
                                                                : .clear, lineWidth: 1.5)))
                                        }.buttonStyle(.plain)
                                    }
                                }.padding(.horizontal, 16)
                            }
                            .scrollClipDisabled()
                            .padding(.top, 4)
                        }
                    }
                    .padding(.vertical, 6)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.7).delay(0.32), value: appeared)

                    Spacer().frame(height: 20)
                    // Launch button
                    Button { nameFieldFocused = false; onStart() } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill").font(.system(size: 15))
                            Text("Launch Glow").font(.system(size: 19, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity).frame(height: 58)
                        .background(canStart
                            ? LinearGradient(colors: [settings.theme.primaryColor, settings.theme.secondaryColor], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [.white.opacity(0.08), .white.opacity(0.08)], startPoint: .leading, endPoint: .trailing))
                        .foregroundStyle(canStart ? .white : .white.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: canStart ? settings.theme.primaryColor.opacity(0.45) : .clear, radius: 16, y: 6)
                    }
                    .disabled(!canStart).buttonStyle(.plain).padding(.horizontal, 20)
                    .scaleEffect(canStart ? 1.0 : 0.97)
                    .animation(.spring(duration: 0.3), value: canStart)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.7).delay(0.4), value: appeared)
                    .accessibilityLabel(canStart ? "Launch Glow" : "Enter your name to continue")
                    .accessibilityHint("Starts the 3D particle animation")
                    Spacer().frame(height: 60)
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now()+0.1) { appeared = true }
            DispatchQueue.main.asyncAfter(deadline: .now()+0.2) { glowPulse = true }
        }
    }
    @ViewBuilder
    private func modeButton(icon: String, label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 15))
                Text(label).font(.system(size: 14, weight: .semibold))
            }
            .frame(maxWidth: .infinity).frame(height: 42)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(active ? settings.theme.primaryColor.opacity(0.25) : .white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .stroke(active ? settings.theme.primaryColor.opacity(0.8) : .clear, lineWidth: 1.5)))
            .foregroundStyle(active ? settings.theme.primaryColor : .white.opacity(0.4))
        }.buttonStyle(.plain)
    }

    private func orbX(_ i: Int, _ geo: GeometryProxy) -> CGFloat {
        let base: [CGFloat] = [-80, geo.size.width-40, geo.size.width*0.3, -50]
        return base[i] + (glowPulse ? (i%2==0 ? 30 : -25) : 0)
    }
    private func orbY(_ i: Int, _ geo: GeometryProxy) -> CGFloat {
        let base: [CGFloat] = [100, 250, geo.size.height-250, geo.size.height-120]
        return base[i] + (glowPulse ? (i%2==0 ? -35 : 35) : 0)
    }
}
