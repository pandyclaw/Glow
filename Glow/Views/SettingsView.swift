import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: GlowSettings
    @Environment(\.dismiss) private var dismiss
    var onDismiss: () -> Void
    var onReset: () -> Void

    @State private var tempName: String = ""

    var body: some View {
        NavigationView {
            Form {
                // Name & Shape
                Section {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(settings.theme.primaryColor)
                        TextField("Name", text: $tempName)
                    }

                    Picker(selection: $settings.shape) {
                        ForEach(ShapeType.allCases) { shape in
                            Label(shape.displayName, systemImage: shape.iconName)
                                .tag(shape)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "sparkle")
                                .foregroundColor(settings.theme.primaryColor)
                            Text("Shape")
                        }
                    }

                    Picker(selection: $settings.theme) {
                        ForEach(ColorTheme.allCases) { theme in
                            Label(theme.displayName, systemImage: theme.iconName)
                                .tag(theme)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "paintpalette.fill")
                                .foregroundColor(settings.theme.primaryColor)
                            Text("Color Theme")
                        }
                    }
                } header: {
                    Text("Appearance")
                }

                // Animation
                Section {
                    Picker(selection: $settings.speed) {
                        ForEach(AnimationSpeed.allCases) { speed in
                            Text(speed.displayName).tag(speed)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "hare.fill")
                                .foregroundColor(settings.theme.primaryColor)
                            Text("Speed")
                        }
                    }

                    Toggle(isOn: $settings.particlesEnabled) {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundColor(settings.theme.primaryColor)
                            Text("Particle Effects")
                        }
                    }
                    .tint(settings.theme.primaryColor)

                    Stepper(value: $settings.blobCount, in: 3...8) {
                        HStack {
                            Image(systemName: "circle.hexagongrid.fill")
                                .foregroundColor(settings.theme.primaryColor)
                            Text("Blobs: \(settings.blobCount)")
                        }
                    }
                } header: {
                    Text("Animation")
                }

                // Actions
                Section {
                    Button {
                        shareScreenshot()
                    } label: {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundColor(settings.theme.primaryColor)
                            Text("Share Screenshot")
                                .foregroundColor(.primary)
                        }
                    }

                    Button(role: .destructive) {
                        dismiss()
                        onReset()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Back to Welcome")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        if !tempName.trimmingCharacters(in: .whitespaces).isEmpty {
                            settings.name = tempName
                        }
                        dismiss()
                        onDismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(settings.theme.primaryColor)
                }
            }
            .onAppear {
                tempName = settings.name
            }
        }
    }

    private func shareScreenshot() {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }

        let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
        let image = renderer.image { ctx in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }

        let activityVC = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        window.rootViewController?.present(activityVC, animated: true)
    }
}
