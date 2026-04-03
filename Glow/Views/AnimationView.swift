import SwiftUI

struct AnimationView: View {
    @EnvironmentObject var settings: GlowSettings
    @Binding var showSettings: Bool

    private let engine = BlobEngine()

    @State private var startTime: Date?
    @State private var touchPoint: CGPoint?
    @State private var ripples: [TimedRipple] = []
    @State private var particles: [TimedParticle] = []
    @State private var manualRevealTime: Double?
    @State private var shimmerPhase: CGFloat = -0.5
    @State private var shimmerRunning = false
    @State private var initialized = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                settings.theme.gradient
                    .ignoresSafeArea()

                // Animation canvas — pure function of time, no state mutation
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let elapsed = startTime.map { timeline.date.timeIntervalSince($0) } ?? 0
                    let manualElapsed = manualRevealTime.map { elapsed - $0 }
                    let frame = engine.computeFrame(
                        at: elapsed,
                        shape: settings.shape,
                        speed: settings.speed.multiplier,
                        touchPoint: touchPoint,
                        manualRevealElapsed: manualElapsed
                    )

                    let renderedRipples = ripples.compactMap { engine.renderRipple($0, at: elapsed) }
                    let renderedParticles = settings.particlesEnabled
                        ? particles.compactMap { engine.renderParticle($0, at: elapsed) }
                        : []

                    ZStack {
                        // Metaball canvas
                        Canvas { context, size in
                            // Blobs with radial gradients
                            for blob in frame.blobs {
                                let r = blob.radius * 1.5
                                let rect = CGRect(
                                    x: blob.position.x - r, y: blob.position.y - r,
                                    width: r * 2, height: r * 2
                                )
                                context.fill(
                                    Circle().path(in: rect),
                                    with: .radialGradient(
                                        Gradient(stops: [
                                            .init(color: blob.color.opacity(0.9), location: 0),
                                            .init(color: blob.color.opacity(0.6), location: 0.4),
                                            .init(color: blob.color.opacity(0.1), location: 0.8),
                                            .init(color: blob.color.opacity(0), location: 1.0),
                                        ]),
                                        center: blob.position,
                                        startRadius: 0,
                                        endRadius: r
                                    )
                                )

                                // Glass highlight
                                let hlRect = CGRect(
                                    x: blob.position.x - blob.radius * 0.4,
                                    y: blob.position.y - blob.radius * 0.6,
                                    width: blob.radius * 0.8,
                                    height: blob.radius * 0.4
                                )
                                context.fill(
                                    Ellipse().path(in: hlRect),
                                    with: .color(.white.opacity(0.12))
                                )

                                // Edge glow
                                let edgeRect = CGRect(
                                    x: blob.position.x - blob.radius,
                                    y: blob.position.y - blob.radius,
                                    width: blob.radius * 2,
                                    height: blob.radius * 2
                                )
                                context.stroke(
                                    Circle().path(in: edgeRect),
                                    with: .color(.white.opacity(0.06)),
                                    lineWidth: 1.5
                                )
                            }

                            // Ripples
                            for ripple in renderedRipples {
                                let rect = CGRect(
                                    x: ripple.center.x - ripple.radius,
                                    y: ripple.center.y - ripple.radius,
                                    width: ripple.radius * 2,
                                    height: ripple.radius * 2
                                )
                                context.stroke(
                                    Circle().path(in: rect),
                                    with: .color(ripple.color.opacity(ripple.opacity)),
                                    lineWidth: 2
                                )
                            }

                            // Particles
                            if settings.particlesEnabled {
                                for particle in renderedParticles {
                                    var ctx = context
                                    ctx.opacity = particle.life
                                    let rect = CGRect(
                                        x: particle.position.x - particle.size / 2,
                                        y: particle.position.y - particle.size / 2,
                                        width: particle.size,
                                        height: particle.size
                                    )
                                    ctx.rotate(by: .radians(particle.rotation))
                                    ctx.fill(
                                        Circle().path(in: rect),
                                        with: .color(particle.color)
                                    )
                                }
                            }
                        }
                        .blur(radius: 18)
                        .contrast(2.2)
                        .brightness(0.02)
                        .drawingGroup()

                        // Name reveal
                        if frame.showName {
                            ZStack {
                                Text(settings.name)
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundColor(settings.theme.primaryColor)
                                    .blur(radius: 20)
                                    .opacity(frame.nameOpacity * 0.7)

                                Text(settings.name)
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [settings.theme.primaryColor, .white, settings.theme.primaryColor],
                                            startPoint: UnitPoint(x: shimmerPhase - 0.3, y: 0),
                                            endPoint: UnitPoint(x: shimmerPhase + 0.3, y: 1)
                                        )
                                    )
                                    .shadow(color: settings.theme.primaryColor.opacity(0.5), radius: 10)
                                    .opacity(frame.nameOpacity)
                                    .scaleEffect(frame.nameScale)
                            }
                        }

                        // Phase indicator (top-right)
                        VStack {
                            HStack {
                                Spacer()
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(phaseColor(frame.phase))
                                        .frame(width: 6, height: 6)
                                    Text(phaseText(frame.phase))
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.white.opacity(0.4))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            Spacer()
                        }
                    }
                }

                // Static UI overlay (outside TimelineView — doesn't redraw at 60fps)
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
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                    Spacer()

                    Text("Tap anywhere \u{00B7} Double-tap for name")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.3))
                        .padding(.bottom, 30)
                }
            }
            .onAppear {
                if !initialized {
                    engine.setup(size: geo.size, colors: settings.theme.blobColors, count: settings.blobCount)
                    startTime = Date()
                    initialized = true
                    withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
                        shimmerPhase = 1.5
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                let elapsed = startTime.map { Date().timeIntervalSince($0) } ?? 0
                manualRevealTime = elapsed

                // Spawn particles around center
                if settings.particlesEnabled {
                    let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                    let newParticles = (0..<30).map { _ -> TimedParticle in
                        let angle = Double.random(in: 0...(.pi * 2))
                        let speed = Double.random(in: 20...80)
                        return TimedParticle(
                            origin: center,
                            velocity: CGPoint(x: cos(angle) * speed, y: sin(angle) * speed),
                            size: CGFloat.random(in: 3...8),
                            color: engine.configs.randomElement()?.color ?? .white,
                            rotationSpeed: Double.random(in: -3...3),
                            createdAt: elapsed
                        )
                    }
                    particles.append(contentsOf: newParticles)
                    particles = particles.filter { elapsed - $0.createdAt < 2.0 }
                }

                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            }
            .onTapGesture(count: 1) { location in
                let elapsed = startTime.map { Date().timeIntervalSince($0) } ?? 0
                ripples.append(TimedRipple(
                    center: location,
                    color: settings.theme.primaryColor,
                    createdAt: elapsed
                ))
                ripples = ripples.filter { elapsed - $0.createdAt < 0.5 }

                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
            }
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { _ in
                        // Pinch reserved for future use
                    }
            )
        }
        .ignoresSafeArea()
    }

    // MARK: - Phase display

    private func phaseText(_ phase: AnimationPhase) -> String {
        switch phase {
        case .freeFloat:    return "Flowing"
        case .converging:   return "Forming"
        case .holdingShape: return settings.shape.displayName
        case .nameReveal:   return settings.name
        case .scattering:   return "Drifting"
        }
    }

    private func phaseColor(_ phase: AnimationPhase) -> Color {
        switch phase {
        case .freeFloat:    return .blue
        case .converging:   return .orange
        case .holdingShape: return .green
        case .nameReveal:   return settings.theme.primaryColor
        case .scattering:   return .purple
        }
    }
}
