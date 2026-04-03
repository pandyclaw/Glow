import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var settings: GlowSettings
    var onStart: () -> Void
    @State private var glowPulse = false
    @FocusState private var nameFieldFocused: Bool
    
    private var canStart: Bool {
        !settings.name.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Spacer().frame(height: 80)
                
                // Hero
                VStack(spacing: 12) {
                    Text("Glow")
                        .font(.system(size: 52, weight: .heavy, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [settings.theme.primaryColor, settings.theme.secondaryColor],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .shadow(color: settings.theme.primaryColor.opacity(glowPulse ? 0.6 : 0.2), radius: glowPulse ? 30 : 15)
                    
                    Text("Watch your name come alive")
                        .font(.system(size: 17, weight: .regular, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.bottom, 48)
                
                // Name input
                VStack(alignment: .leading, spacing: 8) {
                    Text("NAME")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                        .tracking(1.5)
                    
                    TextField("", text: $settings.name, prompt: Text("Someone special...").foregroundColor(.white.opacity(0.25)))
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .foregroundColor(.white)
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(nameFieldFocused ? settings.theme.primaryColor.opacity(0.5) : Color.white.opacity(0.1), lineWidth: 1)
                                )
                        )
                        .focused($nameFieldFocused)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .onSubmit { nameFieldFocused = false }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
                
                // Shape picker
                VStack(alignment: .leading, spacing: 10) {
                    Text("SHAPE")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                        .tracking(1.5)
                        .padding(.leading, 24)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(ShapeType.allCases) { shape in
                                Button {
                                    withAnimation(.spring(response: 0.3)) { settings.shape = shape }
                                    UISelectionFeedbackGenerator().selectionChanged()
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: shape.iconName)
                                            .font(.system(size: 22))
                                            .foregroundColor(settings.shape == shape ? settings.theme.primaryColor : .white.opacity(0.4))
                                        Text(shape.displayName)
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundColor(settings.shape == shape ? .white.opacity(0.9) : .white.opacity(0.3))
                                    }
                                    .frame(width: 60, height: 60)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(settings.shape == shape ? settings.theme.primaryColor.opacity(0.15) : Color.white.opacity(0.04))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(settings.shape == shape ? settings.theme.primaryColor.opacity(0.4) : .clear, lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                }
                .padding(.bottom, 28)
                
                // Theme picker
                VStack(alignment: .leading, spacing: 10) {
                    Text("THEME")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                        .tracking(1.5)
                        .padding(.leading, 24)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(ColorTheme.allCases) { theme in
                                Button {
                                    withAnimation(.spring(response: 0.3)) { settings.theme = theme }
                                    UISelectionFeedbackGenerator().selectionChanged()
                                } label: {
                                    VStack(spacing: 8) {
                                        ZStack {
                                            Circle()
                                                .fill(LinearGradient(colors: [theme.primaryColor, theme.secondaryColor], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                .frame(width: 40, height: 40)
                                            
                                            if settings.theme == theme {
                                                Circle()
                                                    .stroke(.white, lineWidth: 2)
                                                    .frame(width: 48, height: 48)
                                            }
                                        }
                                        .frame(width: 50, height: 50)
                                        
                                        Text(theme.displayName)
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundColor(settings.theme == theme ? .white.opacity(0.9) : .white.opacity(0.3))
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                }
                .padding(.bottom, 48)
                
                // Start button
                Button {
                    nameFieldFocused = false
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onStart()
                } label: {
                    HStack(spacing: 8) {
                        Text("Start")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(colors: [settings.theme.primaryColor, settings.theme.secondaryColor], startPoint: .leading, endPoint: .trailing)
                            )
                            .shadow(color: settings.theme.primaryColor.opacity(glowPulse ? 0.5 : 0.2), radius: glowPulse ? 20 : 8, y: 4)
                    )
                }
                .disabled(!canStart)
                .opacity(canStart ? 1 : 0.35)
                .padding(.horizontal, 24)
                .padding(.bottom, 50)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
    }
}
