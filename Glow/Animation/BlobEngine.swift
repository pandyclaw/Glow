import SwiftUI

enum AnimationPhase {
    case freeFloat
    case converging
    case holdingShape
    case nameReveal
    case scattering
}

struct RenderState {
    var blobs: [Blob] = []
    var ripples: [Ripple] = []
    var particles: [Particle] = []
    var showName: Bool = false
    var nameOpacity: Double = 0
    var nameScale: Double = 0.5
    var phase: AnimationPhase = .freeFloat
}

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

class BlobEngine: ObservableObject {
    // Single published state — one SwiftUI diff per frame
    @Published var state = RenderState()

    private var time: Double = 0
    private var phaseTimer: Double = 0
    private var cycleCount: Int = 0
    private var touchAttractPoint: CGPoint?
    private var screenSize: CGSize = .zero

    // Phase durations
    private let freeFloatDuration: Double = 2.0  // Start forming quickly
    private let convergeDuration: Double = 3.0
    private let holdDuration: Double = 2.5
    private let nameRevealDuration: Double = 4.0
    private let scatterDuration: Double = 2.0

    private var speedMultiplier: Double = 1.0
    private var particlesEnabled: Bool = true

    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size
        state.blobs = (0..<count).map { i in
            Blob(id: i, in: size, color: colors[i % colors.count])
        }
        state.phase = .freeFloat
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
        switch state.phase {
        case .freeFloat:
            if phaseTimer >= freeFloatDuration {
                state.phase = .converging
                phaseTimer = 0
                setFormationTargets(shape: shape)
                // Zero velocities for clean spring start
                for i in state.blobs.indices {
                    state.blobs[i].velocity = .zero
                }
            }

        case .converging:
            if phaseTimer >= convergeDuration {
                state.phase = .holdingShape
                phaseTimer = 0
            }

        case .holdingShape:
            if phaseTimer >= holdDuration {
                cycleCount += 1
                if cycleCount >= 2 && cycleCount % 2 == 0 {
                    state.phase = .nameReveal
                    phaseTimer = 0
                    state.showName = true
                    withAnimation(.easeIn(duration: 0.8)) {
                        state.nameOpacity = 1.0
                        state.nameScale = 1.0
                    }
                    spawnNameParticles()
                } else {
                    state.phase = .scattering
                    phaseTimer = 0
                    clearTargets()
                    // Zero velocities when scattering
                    for i in state.blobs.indices {
                        state.blobs[i].velocity = .zero
                    }
                }
            }

        case .nameReveal:
            if phaseTimer >= nameRevealDuration {
                withAnimation(.easeOut(duration: 0.6)) {
                    state.nameOpacity = 0
                    state.nameScale = 0.5
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                    self?.state.showName = false
                }
                state.phase = .scattering
                phaseTimer = 0
                clearTargets()
                for i in state.blobs.indices {
                    state.blobs[i].velocity = .zero
                }
            }

        case .scattering:
            if phaseTimer >= scatterDuration {
                state.phase = .freeFloat
                phaseTimer = 0
            }
        }
    }

    private func setFormationTargets(shape: ShapeType) {
        let points = shape.formationPoints(count: state.blobs.count)
        for i in state.blobs.indices {
            let p = points[i]
            state.blobs[i].targetPosition = CGPoint(
                x: p.x * screenSize.width,
                y: p.y * screenSize.height
            )
        }
    }

    private func clearTargets() {
        for i in state.blobs.indices {
            state.blobs[i].targetPosition = nil
        }
    }

    private func updateBlobPositions(dt: Double) {
        let sw = screenSize.width
        let sh = screenSize.height

        for i in state.blobs.indices {
            // Breathing effect on radius
            state.blobs[i].radius = state.blobs[i].baseRadius + CGFloat(sin(time * 2 + Double(i)) * 5)

            switch state.phase {
            case .freeFloat, .scattering:
                let baseX = sw * 0.5
                let baseY = sh * 0.5
                let ampX = state.blobs[i].amplitudeX(for: sw)
                let ampY = state.blobs[i].amplitudeY(for: sh)

                let targetX = baseX + CGFloat(sin(time * state.blobs[i].frequencyX + state.blobs[i].phaseX) * ampX)
                let targetY = baseY + CGFloat(cos(time * state.blobs[i].frequencyY + state.blobs[i].phaseY) * ampY)

                // Secondary wave for organic feel
                let secondaryX = CGFloat(sin(time * state.blobs[i].frequencyX * 0.7 + state.blobs[i].phaseY) * ampX * 0.5)
                let secondaryY = CGFloat(cos(time * state.blobs[i].frequencyY * 0.6 + state.blobs[i].phaseX) * ampY * 0.5)

                let finalTarget = CGPoint(x: targetX + secondaryX, y: targetY + secondaryY)
                let lerp: CGFloat = state.phase == .scattering ? 0.03 : 0.02
                state.blobs[i].position.x += (finalTarget.x - state.blobs[i].position.x) * lerp
                state.blobs[i].position.y += (finalTarget.y - state.blobs[i].position.y) * lerp

            case .converging, .holdingShape, .nameReveal:
                if let target = state.blobs[i].targetPosition {
                    let springStrength: CGFloat = state.phase == .holdingShape || state.phase == .nameReveal ? 0.08 : 0.04
                    let dx = target.x - state.blobs[i].position.x
                    let dy = target.y - state.blobs[i].position.y

                    // Proper spring: force * dt for velocity, velocity * dt for position
                    state.blobs[i].velocity.x += dx * springStrength * CGFloat(dt) * 60  // scale to ~60fps equivalent
                    state.blobs[i].velocity.y += dy * springStrength * CGFloat(dt) * 60
                    state.blobs[i].velocity.x *= 0.85
                    state.blobs[i].velocity.y *= 0.85

                    state.blobs[i].position.x += state.blobs[i].velocity.x * CGFloat(dt)
                    state.blobs[i].position.y += state.blobs[i].velocity.y * CGFloat(dt)

                    // Gentle wobble even when holding
                    if state.phase == .holdingShape || state.phase == .nameReveal {
                        state.blobs[i].position.x += CGFloat(sin(time * 3 + Double(i) * 1.5) * 2)
                        state.blobs[i].position.y += CGFloat(cos(time * 2.5 + Double(i) * 1.2) * 2)
                    }
                }
            }

            // Touch attraction
            if let attract = touchAttractPoint {
                let dx = attract.x - state.blobs[i].position.x
                let dy = attract.y - state.blobs[i].position.y
                let dist = sqrt(dx * dx + dy * dy)
                if dist < 300 {
                    let strength: CGFloat = (300 - dist) / 300 * 0.05
                    state.blobs[i].position.x += dx * strength
                    state.blobs[i].position.y += dy * strength
                }
            }

            // Keep blobs on screen
            let margin: CGFloat = state.blobs[i].radius
            state.blobs[i].position.x = max(margin, min(sw - margin, state.blobs[i].position.x))
            state.blobs[i].position.y = max(margin, min(sh - margin, state.blobs[i].position.y))
        }
    }

    // MARK: - Interactions

    func handleTap(at point: CGPoint, theme: ColorTheme) {
        state.ripples.append(Ripple(center: point, color: theme.primaryColor))

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    func handleDrag(at point: CGPoint?) {
        touchAttractPoint = point
    }

    func triggerNameReveal() {
        guard state.phase == .freeFloat || state.phase == .scattering else { return }
        state.phase = .nameReveal
        phaseTimer = 0
        state.showName = true

        let center = CGPoint(x: screenSize.width / 2, y: screenSize.height / 2)
        for i in state.blobs.indices {
            let angle = Double(i) / Double(state.blobs.count) * .pi * 2
            state.blobs[i].targetPosition = CGPoint(
                x: center.x + CGFloat(cos(angle)) * 60,
                y: center.y + CGFloat(sin(angle)) * 60
            )
            state.blobs[i].velocity = .zero
        }

        withAnimation(.easeIn(duration: 0.8)) {
            state.nameOpacity = 1.0
            state.nameScale = 1.0
        }
        spawnNameParticles()

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    func scaleBlobRadii(by scale: CGFloat) {
        for i in state.blobs.indices {
            let newBase = state.blobs[i].baseRadius * scale
            state.blobs[i].baseRadius = max(20, min(100, newBase))
        }
    }

    // MARK: - Effects

    private func updateRipples(dt: Double) {
        for i in state.ripples.indices {
            state.ripples[i].radius += CGFloat(dt) * 200
            state.ripples[i].opacity -= dt * 1.5
        }
        state.ripples = state.ripples.filter { $0.opacity > 0 }
    }

    private func spawnNameParticles() {
        guard particlesEnabled else { return }
        let center = CGPoint(x: screenSize.width / 2, y: screenSize.height / 2)
        for _ in 0..<30 {
            let angle = Double.random(in: 0...(.pi * 2))
            let speed = Double.random(in: 20...80)
            state.particles.append(Particle(
                position: center,
                velocity: CGPoint(x: cos(angle) * speed, y: sin(angle) * speed),
                size: CGFloat.random(in: 3...8),
                color: state.blobs.randomElement()?.color ?? .white,
                rotationSpeed: Double.random(in: -3...3)
            ))
        }
    }

    private func updateParticles(dt: Double) {
        for i in state.particles.indices {
            state.particles[i].position.x += state.particles[i].velocity.x * CGFloat(dt)
            state.particles[i].position.y += state.particles[i].velocity.y * CGFloat(dt)
            state.particles[i].velocity.y += CGFloat(dt) * 20
            state.particles[i].life -= dt * 0.5
            state.particles[i].rotation += state.particles[i].rotationSpeed * dt
        }
        state.particles = state.particles.filter { $0.life > 0 }
    }
}
