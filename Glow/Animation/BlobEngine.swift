import SwiftUI

enum AnimationPhase {
    case freeFloat
    case converging
    case holdingShape
    case nameReveal
    case scattering
}

class BlobEngine: ObservableObject {
    @Published var blobs: [Blob] = []
    @Published var phase: AnimationPhase = .freeFloat
    @Published var showName: Bool = false
    @Published var nameOpacity: Double = 0
    @Published var nameScale: Double = 0.5
    @Published var ripples: [Ripple] = []
    @Published var particles: [Particle] = []

    private var time: Double = 0
    private var phaseTimer: Double = 0
    private var cycleCount: Int = 0
    private var touchAttractPoint: CGPoint?
    private var screenSize: CGSize = .zero

    // Phase durations
    private let freeFloatDuration: Double = 6.0
    private let convergeDuration: Double = 3.0
    private let holdDuration: Double = 2.5
    private let nameRevealDuration: Double = 4.0
    private let scatterDuration: Double = 2.0

    private var speedMultiplier: Double = 1.0
    private var particlesEnabled: Bool = true

    struct Ripple: Identifiable {
        let id = UUID()
        var center: CGPoint
        var radius: CGFloat = 0
        var opacity: Double = 0.6
        var color: Color
    }

    struct Particle: Identifiable {
        let id = UUID()
        var position: CGPoint
        var velocity: CGPoint
        var life: Double = 1.0
        var size: CGFloat
        var color: Color
        var rotation: Double = 0
        var rotationSpeed: Double
    }

    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size
        blobs = (0..<count).map { i in
            Blob(id: i, in: size, color: colors[i % colors.count])
        }
        phase = .freeFloat
        phaseTimer = 0
        cycleCount = 0
    }

    func updateSettings(speed: Double, particles: Bool) {
        speedMultiplier = speed
        particlesEnabled = particles
    }

    func update(dt: Double, shape: ShapeType) {
        let scaledDt = dt * speedMultiplier
        time += scaledDt
        phaseTimer += scaledDt

        updatePhaseTransitions(shape: shape)
        updateBlobPositions(dt: scaledDt)
        updateRipples(dt: scaledDt)
        updateParticles(dt: scaledDt)
    }

    private func updatePhaseTransitions(shape: ShapeType) {
        switch phase {
        case .freeFloat:
            if phaseTimer >= freeFloatDuration {
                phase = .converging
                phaseTimer = 0
                setFormationTargets(shape: shape)
            }

        case .converging:
            if phaseTimer >= convergeDuration {
                phase = .holdingShape
                phaseTimer = 0
            }

        case .holdingShape:
            if phaseTimer >= holdDuration {
                cycleCount += 1
                if cycleCount >= 2 && cycleCount % 2 == 0 {
                    phase = .nameReveal
                    phaseTimer = 0
                    showName = true
                    withAnimation(.easeIn(duration: 0.8)) {
                        nameOpacity = 1.0
                        nameScale = 1.0
                    }
                    spawnNameParticles()
                } else {
                    phase = .scattering
                    phaseTimer = 0
                    clearTargets()
                }
            }

        case .nameReveal:
            if phaseTimer >= nameRevealDuration {
                withAnimation(.easeOut(duration: 0.6)) {
                    nameOpacity = 0
                    nameScale = 0.5
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                    self?.showName = false
                }
                phase = .scattering
                phaseTimer = 0
                clearTargets()
            }

        case .scattering:
            if phaseTimer >= scatterDuration {
                phase = .freeFloat
                phaseTimer = 0
            }
        }
    }

    private func setFormationTargets(shape: ShapeType) {
        let points = shape.formationPoints(count: blobs.count)
        for i in blobs.indices {
            let p = points[i]
            blobs[i].targetPosition = CGPoint(
                x: p.x * screenSize.width,
                y: p.y * screenSize.height
            )
        }
    }

    private func clearTargets() {
        for i in blobs.indices {
            blobs[i].targetPosition = nil
        }
    }

    private func updateBlobPositions(dt: Double) {
        for i in blobs.indices {
            // Breathing effect on radius
            blobs[i].radius = blobs[i].baseRadius + CGFloat(sin(time * 2 + Double(i)) * 5)

            switch phase {
            case .freeFloat, .scattering:
                // Organic sine-wave movement
                let baseX = screenSize.width * 0.5
                let baseY = screenSize.height * 0.5
                let targetX = baseX + CGFloat(sin(time * blobs[i].frequencyX + blobs[i].phaseX) * blobs[i].amplitudeX)
                let targetY = baseY + CGFloat(cos(time * blobs[i].frequencyY + blobs[i].phaseY) * blobs[i].amplitudeY)

                // Add secondary wave for more organic feel
                let secondaryX = CGFloat(sin(time * blobs[i].frequencyX * 0.7 + blobs[i].phaseY) * blobs[i].amplitudeX * 0.5)
                let secondaryY = CGFloat(cos(time * blobs[i].frequencyY * 0.6 + blobs[i].phaseX) * blobs[i].amplitudeY * 0.5)

                let finalTarget = CGPoint(x: targetX + secondaryX, y: targetY + secondaryY)
                let lerp: CGFloat = phase == .scattering ? 0.03 : 0.02
                blobs[i].position.x += (finalTarget.x - blobs[i].position.x) * lerp
                blobs[i].position.y += (finalTarget.y - blobs[i].position.y) * lerp

            case .converging, .holdingShape, .nameReveal:
                if let target = blobs[i].targetPosition {
                    // Spring-like interpolation toward target
                    let springStrength: CGFloat = phase == .holdingShape || phase == .nameReveal ? 0.08 : 0.04
                    let dx = target.x - blobs[i].position.x
                    let dy = target.y - blobs[i].position.y

                    blobs[i].velocity.x += dx * springStrength
                    blobs[i].velocity.y += dy * springStrength
                    blobs[i].velocity.x *= 0.85 // damping
                    blobs[i].velocity.y *= 0.85

                    blobs[i].position.x += blobs[i].velocity.x * CGFloat(dt)
                    blobs[i].position.y += blobs[i].velocity.y * CGFloat(dt)

                    // Gentle wobble even when holding
                    if phase == .holdingShape || phase == .nameReveal {
                        blobs[i].position.x += CGFloat(sin(time * 3 + Double(i) * 1.5) * 2)
                        blobs[i].position.y += CGFloat(cos(time * 2.5 + Double(i) * 1.2) * 2)
                    }
                }
            }

            // Touch attraction
            if let attract = touchAttractPoint {
                let dx = attract.x - blobs[i].position.x
                let dy = attract.y - blobs[i].position.y
                let dist = sqrt(dx * dx + dy * dy)
                if dist < 300 {
                    let strength: CGFloat = (300 - dist) / 300 * 0.05
                    blobs[i].position.x += dx * strength
                    blobs[i].position.y += dy * strength
                }
            }

            // Keep blobs on screen
            let margin: CGFloat = blobs[i].radius
            blobs[i].position.x = max(margin, min(screenSize.width - margin, blobs[i].position.x))
            blobs[i].position.y = max(margin, min(screenSize.height - margin, blobs[i].position.y))
        }
    }

    // MARK: - Interactions

    func handleTap(at point: CGPoint, theme: ColorTheme) {
        // Add ripple
        ripples.append(Ripple(center: point, color: theme.primaryColor))

        // Haptic
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    func handleDrag(at point: CGPoint?) {
        touchAttractPoint = point
    }

    func triggerNameReveal() {
        guard phase == .freeFloat || phase == .scattering else { return }
        phase = .nameReveal
        phaseTimer = 0
        showName = true

        // Move blobs to center cluster
        let center = CGPoint(x: screenSize.width / 2, y: screenSize.height / 2)
        for i in blobs.indices {
            let angle = Double(i) / Double(blobs.count) * .pi * 2
            blobs[i].targetPosition = CGPoint(
                x: center.x + CGFloat(cos(angle)) * 60,
                y: center.y + CGFloat(sin(angle)) * 60
            )
        }

        withAnimation(.easeIn(duration: 0.8)) {
            nameOpacity = 1.0
            nameScale = 1.0
        }
        spawnNameParticles()

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    func scaleBlobRadii(by scale: CGFloat) {
        for i in blobs.indices {
            let newBase = blobs[i].baseRadius * scale
            blobs[i].baseRadius = max(20, min(100, newBase))
        }
    }

    // MARK: - Effects

    private func updateRipples(dt: Double) {
        for i in ripples.indices.reversed() {
            ripples[i].radius += CGFloat(dt) * 200
            ripples[i].opacity -= dt * 1.5
            if ripples[i].opacity <= 0 {
                ripples.remove(at: i)
            }
        }
    }

    private func spawnNameParticles() {
        guard particlesEnabled else { return }
        let center = CGPoint(x: screenSize.width / 2, y: screenSize.height / 2)
        for _ in 0..<30 {
            let angle = Double.random(in: 0...(.pi * 2))
            let speed = Double.random(in: 20...80)
            particles.append(Particle(
                position: center,
                velocity: CGPoint(x: cos(angle) * speed, y: sin(angle) * speed),
                size: CGFloat.random(in: 3...8),
                color: blobs.randomElement()?.color ?? .white,
                rotationSpeed: Double.random(in: -3...3)
            ))
        }
    }

    private func updateParticles(dt: Double) {
        for i in particles.indices.reversed() {
            particles[i].position.x += particles[i].velocity.x * CGFloat(dt)
            particles[i].position.y += particles[i].velocity.y * CGFloat(dt)
            particles[i].velocity.y += CGFloat(dt) * 20 // gentle gravity
            particles[i].life -= dt * 0.5
            particles[i].rotation += particles[i].rotationSpeed * dt
            if particles[i].life <= 0 {
                particles.remove(at: i)
            }
        }
    }
}
