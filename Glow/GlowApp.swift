import SwiftUI

@main
struct GlowApp: App {
    @StateObject private var settings = GlowSettings()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var settings: GlowSettings
    @State private var showAnimation = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            settings.theme.gradient
                .ignoresSafeArea()

            if showAnimation {
                AnimationView(showSettings: $showSettings, onBack: {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            showAnimation = false
                        }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 1.1)))
            } else {
                WelcomeView(onStart: {
                    withAnimation(.easeInOut(duration: 0.8)) {
                        showAnimation = true
                    }
                })
                .transition(.opacity)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(onDismiss: {
                showSettings = false
            }, onReset: {
                withAnimation(.easeInOut(duration: 0.5)) {
                    showAnimation = false
                    showSettings = false
                }
            })
        }
    }
}
