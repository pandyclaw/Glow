import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: GlowSettings
    @Environment(\.dismiss) private var dismiss
    var onDismiss: () -> Void
    var onReset: () -> Void
    @State private var tempName: String = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        // Name
                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                label("NAME")
                                HStack {
                                    TextField("Your name", text: $tempName)
                                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .autocorrectionDisabled()
                                        .textInputAutocapitalization(.words)
                                    if !tempName.isEmpty {
                                        Button { tempName = "" } label: {
                                            Image(systemName: "xmark.circle.fill").foregroundStyle(.white.opacity(0.25))
                                        }
                                    }
                                }
                                .padding(14)
                                .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.07)))
                            }
                        }

                        // Theme
                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                label("COLOR THEME")
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                                    ForEach(ColorTheme.allCases) { theme in
                                        Button { withAnimation { settings.theme = theme } } label: {
                                            VStack(spacing: 5) {
                                                Circle()
                                                    .fill(LinearGradient(colors: [theme.primaryColor, theme.secondaryColor], startPoint: .topLeading, endPoint: .bottomTrailing))
                                                    .frame(width: 36, height: 36)
                                                    .shadow(color: theme.primaryColor.opacity(0.5), radius: 6)
                                                    .overlay(Circle().stroke(.white, lineWidth: settings.theme == theme ? 2 : 0).padding(3))
                                                    .scaleEffect(settings.theme == theme ? 1.15 : 1)
                                                    .animation(.spring(duration: 0.2), value: settings.theme == theme)
                                                Text(theme.displayName).font(.system(size: 9))
                                                    .foregroundStyle(.white.opacity(settings.theme == theme ? 0.9 : 0.3))
                                            }
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Shape
                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                label("FORMATION SHAPE")
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                                    ForEach(ShapeType.allCases) { shape in
                                        Button { withAnimation { settings.shape = shape } } label: {
                                            VStack(spacing: 4) {
                                                Image(systemName: shape.iconName).font(.system(size: 20))
                                                    .frame(width: 44, height: 44)
                                                    .background(RoundedRectangle(cornerRadius: 12)
                                                        .fill(settings.shape == shape ? settings.theme.primaryColor.opacity(0.25) : .white.opacity(0.06))
                                                        .overlay(RoundedRectangle(cornerRadius: 12)
                                                            .stroke(settings.shape == shape ? settings.theme.primaryColor.opacity(0.8) : .clear, lineWidth: 1.5)))
                                                    .foregroundStyle(settings.shape == shape ? settings.theme.primaryColor : .white.opacity(0.35))
                                                    .scaleEffect(settings.shape == shape ? 1.1 : 1.0)
                                                    .animation(.spring(duration: 0.2), value: settings.shape == shape)
                                                Text(shape.displayName).font(.system(size: 9))
                                                    .foregroundStyle(.white.opacity(0.3))
                                            }
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Speed
                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                label("ANIMATION SPEED")
                                HStack(spacing: 8) {
                                    ForEach(AnimationSpeed.allCases) { speed in
                                        Button { settings.speed = speed } label: {
                                            Text(speed.displayName)
                                                .font(.system(size: 13, weight: .semibold))
                                                .frame(maxWidth: .infinity).frame(height: 38)
                                                .background(RoundedRectangle(cornerRadius: 10)
                                                    .fill(settings.speed == speed ? settings.theme.primaryColor.opacity(0.3) : .white.opacity(0.06))
                                                    .overlay(RoundedRectangle(cornerRadius: 10)
                                                        .stroke(settings.speed == speed ? settings.theme.primaryColor.opacity(0.8) : .clear, lineWidth: 1.5)))
                                                .foregroundStyle(settings.speed == speed ? settings.theme.primaryColor : .white.opacity(0.4))
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Reset
                        Button { onReset() } label: {
                            Text("Start Over")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color.red.opacity(0.7))
                                .frame(maxWidth: .infinity).frame(height: 44)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.red.opacity(0.08)))
                        }.buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 40)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if !tempName.trimmingCharacters(in: .whitespaces).isEmpty {
                            settings.name = tempName
                        }
                        onDismiss()
                    }.foregroundStyle(settings.theme.primaryColor)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { tempName = settings.name }
    }

    @ViewBuilder
    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.05)))
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.system(size: 10, weight: .bold)).tracking(1.5)
            .foregroundStyle(.white.opacity(0.3))
    }
}
