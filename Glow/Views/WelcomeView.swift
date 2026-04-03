import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var settings: GlowSettings
    var onStart: () -> Void

    @State private var glowPulse = false
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Title
            VStack(spacing: 8) {
                Text("Glow")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [settings.theme.primaryColor, settings.theme.secondaryColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .shadow(color: settings.theme.primaryColor.opacity(0.5), radius: 20)

                Text("Watch your name come alive")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer().frame(height: 10)

            // Name input
            VStack(alignment: .leading, spacing: 8) {
                Text("Enter a name")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))

                TextField("", text: $settings.name, prompt: Text("Someone special...").foregroundColor(.white.opacity(0.3)))
                    .font(.system(size: 22, weight: .medium, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.ultraThinMaterial)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(.white.opacity(0.15), lineWidth: 1)
                            )
                    )
                    .focused($nameFieldFocused)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
            }
            .padding(.horizontal, 32)

            // Shape picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Shape")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .padding(.leading, 32)

                ShapePicker(selected: $settings.shape, theme: settings.theme)
            }

            // Theme picker
            VStack(alignment: .leading, spacing: 12) {
                Text("Color Theme")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .padding(.leading, 32)

                ThemePicker(selected: $settings.theme)
            }

            Spacer()

            // Start button
            Button(action: {
                nameFieldFocused = false
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                onStart()
            }) {
                Text("Start")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 20)
                                .fill(
                                    LinearGradient(
                                        colors: [settings.theme.primaryColor, settings.theme.secondaryColor],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )

                            // Glow effect
                            RoundedRectangle(cornerRadius: 20)
                                .fill(settings.theme.primaryColor)
                                .blur(radius: glowPulse ? 20 : 10)
                                .opacity(glowPulse ? 0.6 : 0.3)
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .disabled(settings.name.trimmingCharacters(in: .whitespaces).isEmpty)
            .opacity(settings.name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.4 : 1)
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
    }
}

struct ShapePicker: View {
    @Binding var selected: ShapeType
    let theme: ColorTheme

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(ShapeType.allCases) { shape in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            selected = shape
                        }
                        let generator = UISelectionFeedbackGenerator()
                        generator.selectionChanged()
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: shape.iconName)
                                .font(.system(size: 24))
                                .foregroundColor(selected == shape ? theme.primaryColor : .white.opacity(0.5))

                            Text(shape.displayName)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(selected == shape ? .white : .white.opacity(0.4))
                        }
                        .frame(width: 64, height: 64)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(selected == shape ?
                                      theme.primaryColor.opacity(0.2) :
                                        Color.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(selected == shape ?
                                                theme.primaryColor.opacity(0.5) :
                                                    Color.clear, lineWidth: 1)
                                )
                        )
                    }
                }
            }
            .padding(.horizontal, 32)
        }
    }
}

struct ThemePicker: View {
    @Binding var selected: ColorTheme

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(ColorTheme.allCases) { theme in
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            selected = theme
                        }
                        let generator = UISelectionFeedbackGenerator()
                        generator.selectionChanged()
                    } label: {
                        VStack(spacing: 6) {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [theme.primaryColor, theme.secondaryColor],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .stroke(.white.opacity(selected == theme ? 0.8 : 0), lineWidth: 2)
                                        .scaleEffect(selected == theme ? 1.2 : 1)
                                )

                            Text(theme.displayName)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(selected == theme ? .white : .white.opacity(0.4))
                        }
                    }
                }
            }
            .padding(.horizontal, 32)
        }
    }
}
