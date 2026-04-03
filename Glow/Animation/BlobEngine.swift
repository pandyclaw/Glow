import SwiftUI

enum AnimationPhase: String {
    case freeFloat, converging, holdingShape, nameReveal, scattering
}

struct FrameData {
    var blobs: [(position: CGPoint, radius: CGFloat, color: Color)]
    var phase: AnimationPhase
    var showName: Bool
    var nameOpacity: Double
    var nameScale: Double
}

struct BlobConfig {
    let id: Int
    let color: Color
    let baseRadius: CGFloat
    let phaseX: Double
    let phaseY: Double
    let frequencyX: Double
    let frequencyY: Double
    let amplitudeX: Double
    let amplitudeY: Double
}

struct TimedRipple: Identifiable {
    let id = UUID()
    let center: CGPoint
    let color: Color
    let createdAt: TimeInterval
}

struct TimedParticle: Identifiable {
    let id = UUID()
    let origin: CGPoint
    let velocity: CGPoint
    let size: CGFloat
    let color: Color
    let rotationSpeed: Double
    let createdAt: TimeInterval
}

class BlobEngine {
    var configs: [BlobConfig] = []
    var screenSize: CGSize = .zero

    let freeFloatDur = 3.0
    let convergeDur = 2.5
    let holdDur = 2.0
    let nameRevealDur = 3.5
    let scatterDur = 2.0

    var cycleDuration: Double {
        freeFloatDur + convergeDur + holdDur + scatterDur
    }
    var cycleWithNameDuration: Double {
        freeFloatDur + convergeDur + holdDur + nameRevealDur + scatterDur
    }

    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size
        configs = (0..<count).map { i in
            BlobConfig(
                id: i,
                color: colors[i % colors.count],
                baseRadius: CGFloat.random(in: 45...70),
                phaseX: Double.random(in: 0...(.pi * 2)),
                phaseY: Double.random(in: 0...(.pi * 2)),
                frequencyX: Double.random(in: 0.3...0.7),
                frequencyY: Double.random(in: 0.3...0.7),
                amplitudeX: Double(size.width) * Double.random(in: 0.15...0.3),
                amplitudeY: Double(size.height) * Double.random(in: 0.1...0.25)
            )
        }
    }

    func computeFrame(
        at time: Double,
        shape: ShapeType,
        speed: Double,
        touchPoint: CGPoint?,
        manualRevealElapsed: Double?
    ) -> FrameData {
        guard !configs.isEmpty, screenSize.width > 0 else {
            return FrameData(blobs: [], phase: .freeFloat, showName: false, nameOpacity: 0, nameScale: 0.5)
        }

        let t = time * speed

        // Determine phase — manual reveal overrides normal cycle
        var phase: AnimationPhase
        var phaseProgress: Double
        var isManualReveal = false

        if let manualElapsed = manualRevealElapsed,
           manualElapsed >= 0, manualElapsed < nameRevealDur + scatterDur {
            isManualReveal = true
            if manualElapsed < nameRevealDur {
                phase = .nameReveal
                phaseProgress = manualElapsed / nameRevealDur
            } else {
                phase = .scattering
                phaseProgress = (manualElapsed - nameRevealDur) / scatterDur
            }
        } else {
            let cycleA = cycleDuration
            let cycleB = cycleWithNameDuration
            let pairDuration = cycleA + cycleB
            let pairTime = t.truncatingRemainder(dividingBy: pairDuration)

            if pairTime < cycleA {
                (phase, phaseProgress) = phaseInCycle(ct: pairTime, hasName: false)
            } else {
                (phase, phaseProgress) = phaseInCycle(ct: pairTime - cycleA, hasName: true)
            }
        }

        // Formation targets
        let formationPts = shape.formationPoints(count: configs.count)
        let formationTargets = formationPts.map { p in
            CGPoint(x: p.x * screenSize.width, y: p.y * screenSize.height)
        }

        // Manual reveal targets — circle around center
        let center = CGPoint(x: screenSize.width / 2, y: screenSize.height / 2)
        let manualTargets = configs.indices.map { i -> CGPoint in
            let angle = Double(i) / Double(configs.count) * .pi * 2
            return CGPoint(x: center.x + CGFloat(cos(angle)) * 60, y: center.y + CGFloat(sin(angle)) * 60)
        }

        let targets = isManualReveal ? manualTargets : formationTargets

        // Compute blob positions
        var blobs: [(position: CGPoint, radius: CGFloat, color: Color)] = []

        for (i, config) in configs.enumerated() {
            let freePos = freePosition(config: config, time: t)
            let targetPos = targets[i]

            var pos: CGPoint
            switch phase {
            case .freeFloat:
                pos = freePos
            case .converging:
                let ease = smoothstep(phaseProgress)
                pos = lerp(freePos, targetPos, t: ease)
            case .holdingShape, .nameReveal:
                let wobbleX = CGFloat(sin(t * 3 + Double(i) * 1.5) * 3)
                let wobbleY = CGFloat(cos(t * 2.5 + Double(i) * 1.2) * 3)
                pos = CGPoint(x: targetPos.x + wobbleX, y: targetPos.y + wobbleY)
            case .scattering:
                let ease = smoothstep(phaseProgress)
                pos = lerp(targetPos, freePos, t: ease)
            }

            // Touch attraction
            if let touch = touchPoint {
                let dx = touch.x - pos.x
                let dy = touch.y - pos.y
                let dist = sqrt(dx * dx + dy * dy)
                if dist < 300 && dist > 1 {
                    let strength: CGFloat = (300 - dist) / 300 * 30
                    pos.x += dx / dist * strength
                    pos.y += dy / dist * strength
                }
            }

            // Breathing radius
            let radius = config.baseRadius + CGFloat(sin(t * 2 + Double(i)) * 5)

            // Clamp to screen
            pos.x = max(radius, min(screenSize.width - radius, pos.x))
            pos.y = max(radius, min(screenSize.height - radius, pos.y))

            blobs.append((position: pos, radius: radius, color: config.color))
        }

        // Name visibility
        let showName = phase == .nameReveal
        var nameOpacity = 0.0
        var nameScale = 0.5
        if phase == .nameReveal {
            if phaseProgress < 0.2 {
                nameOpacity = phaseProgress / 0.2
                nameScale = 0.5 + 0.5 * (phaseProgress / 0.2)
            } else if phaseProgress > 0.8 {
                nameOpacity = (1.0 - phaseProgress) / 0.2
                nameScale = 1.0
            } else {
                nameOpacity = 1.0
                nameScale = 1.0
            }
        }

        return FrameData(
            blobs: blobs,
            phase: phase,
            showName: showName,
            nameOpacity: nameOpacity,
            nameScale: nameScale
        )
    }

    // MARK: - Effect rendering (pure functions)

    func renderRipple(_ ripple: TimedRipple, at elapsed: TimeInterval) -> (center: CGPoint, radius: CGFloat, opacity: Double, color: Color)? {
        let age = elapsed - ripple.createdAt
        let opacity = 0.6 - age * 1.5
        guard opacity > 0 else { return nil }
        return (center: ripple.center, radius: CGFloat(age * 200), opacity: opacity, color: ripple.color)
    }

    func renderParticle(_ particle: TimedParticle, at elapsed: TimeInterval) -> (position: CGPoint, size: CGFloat, color: Color, life: Double, rotation: Double)? {
        let age = elapsed - particle.createdAt
        let life = 1.0 - age * 0.5
        guard life > 0 else { return nil }
        let pos = CGPoint(
            x: particle.origin.x + particle.velocity.x * CGFloat(age),
            y: particle.origin.y + particle.velocity.y * CGFloat(age) + CGFloat(age * age * 10)
        )
        return (position: pos, size: particle.size, color: particle.color, life: life, rotation: particle.rotationSpeed * age)
    }

    // MARK: - Private

    private func freePosition(config: BlobConfig, time t: Double) -> CGPoint {
        let cx = screenSize.width * 0.5
        let cy = screenSize.height * 0.5
        let x = cx + CGFloat(sin(t * config.frequencyX + config.phaseX) * config.amplitudeX)
            + CGFloat(sin(t * config.frequencyX * 0.6 + config.phaseY) * config.amplitudeX * 0.4)
        let y = cy + CGFloat(cos(t * config.frequencyY + config.phaseY) * config.amplitudeY)
            + CGFloat(cos(t * config.frequencyY * 0.7 + config.phaseX) * config.amplitudeY * 0.3)
        return CGPoint(x: x, y: y)
    }

    private func phaseInCycle(ct: Double, hasName: Bool) -> (AnimationPhase, Double) {
        if ct < freeFloatDur {
            return (.freeFloat, ct / freeFloatDur)
        }
        var rem = ct - freeFloatDur
        if rem < convergeDur {
            return (.converging, rem / convergeDur)
        }
        rem -= convergeDur
        if rem < holdDur {
            return (.holdingShape, rem / holdDur)
        }
        rem -= holdDur
        if hasName {
            if rem < nameRevealDur {
                return (.nameReveal, rem / nameRevealDur)
            }
            rem -= nameRevealDur
        }
        return (.scattering, min(rem / scatterDur, 1))
    }

    private func smoothstep(_ t: Double) -> CGFloat {
        let x = min(max(t, 0), 1)
        return CGFloat(x * x * (3 - 2 * x))
    }

    private func lerp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}
