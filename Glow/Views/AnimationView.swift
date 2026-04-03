import SwiftUI

struct AnimationView: View {
    @EnvironmentObject var settings: GlowSettings
    @StateObject private var engine = BlobEngine()
    @Binding var showSettings: Bool

    @State private var initialized = false
    @State private var shimmerPhase: CGFloat = 0
    @GestureState private var pinchScale: CGFloat = 1.0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background gradient
                settings.theme.gradient
                    .ignoresSafeArea()

                // Metaball renderer
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let dt = 1.0 / 60.0 // fixed timestep for consistency
                    let _ = updateEngine(dt: dt)

                    ZStack {
                        MetaballRenderer(
                            blobs: engine.blobs,
                            ripples: engine.ripples,
                            particles: engine.particles,
                            theme: settings.theme,
                            particlesEnabled: settings.particlesEnabled
                        )

                        GlassOverlay(blobs: engine.blobs)

                        // Name reveal overlay
                        if engine.showName {
                            nameRevealView
                        }
                    }
                }

                // UI Overlay
                VStack {
                    HStack {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.white.opacity(0.6))
                                .frame(width: 44, height: 44)
                                .background(.ultraThinMaterial, in: Circle())
                        }

                        Spacer()

                        // Phase indicator
                        phaseIndicator
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                    Spacer()

                    // Hint text
                    Text("Tap anywhere \u{00B7} Double-tap for name")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.3))
                        .padding(.bottom, 30)
                }
            }
            .onAppear {
                if !initialized {
                    engine.setup(
                        size: geo.size,
                        colors: settings.theme.blobColors,
                        count: settings.blobCount
                    )
                    engine.updateSettings(
                        speed: settings.speed.multiplier,
                        particles: settings.particlesEnabled
                    )
                    initialized = true
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { location in
                engine.handleTap(at: location, theme: settings.theme)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        engine.handleDrag(at: value.location)
                    }
                    .onEnded { _ in
                        engine.handleDrag(at: nil)
                    }
            )
            .simultaneousGesture(
                TapGesture(count: 2).onEnded {
                    engine.triggerNameReveal()
                }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        engine.scaleBlobRadii(by: value.magnification > 1 ? 1.005 : 0.995)
                    }
            )
        }
        .ignoresSafeArea()
    }

    private func updateEngine(dt: Double) {
        engine.updateSettings(speed: settings.speed.multiplier, particles: settings.particlesEnabled)
        engine.update(dt: dt, shape: settings.shape)
    }

    private var nameRevealView: some View {
        ZStack {
            // Glow behind name
            Text(settings.name)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundColor(settings.theme.primaryColor)
                .blur(radius: 20)
                .opacity(engine.nameOpacity * 0.8)

            // Main name text with shimmer
            Text(settings.name)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            settings.theme.primaryColor,
                            .white,
                            settings.theme.primaryColor
                        ],
                        startPoint: UnitPoint(x: shimmerPhase - 0.3, y: 0),
                        endPoint: UnitPoint(x: shimmerPhase + 0.3, y: 1)
                    )
                )
                .shadow(color: settings.theme.primaryColor.opacity(0.5), radius: 10)
                .opacity(engine.nameOpacity)
                .scaleEffect(engine.nameScale)
                .onAppear {
                    withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                        shimmerPhase = 1.5
                    }
                }
                .onDisappear {
                    shimmerPhase = 0
                }
        }
    }

    private var phaseIndicator: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(phaseColor)
                .frame(width: 6, height: 6)

            Text(phaseText)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var phaseText: String {
        switch engine.phase {
        case .freeFloat:    return "Flowing"
        case .converging:   return "Forming"
        case .holdingShape: return settings.shape.displayName
        case .nameReveal:   return settings.name
        case .scattering:   return "Drifting"
        }
    }

    private var phaseColor: Color {
        switch engine.phase {
        case .freeFloat:    return .blue
        case .converging:   return .orange
        case .holdingShape: return .green
        case .nameReveal:   return settings.theme.primaryColor
        case .scattering:   return .purple
        }
    }
}
