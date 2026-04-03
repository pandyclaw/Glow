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

class BlobEngine {
    var configs: [BlobConfig] = []
    var screenSize: CGSize = .zero
    
    // Cycle timing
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
    
    func computeFrame(at time: Double, shape: ShapeType, speed: Double, touchPoint: CGPoint?) -> FrameData {
        let t = time * speed
        
        // Determine phase from time
        // Every other cycle shows the name
        let cycleA = cycleDuration  // no name
        let cycleB = cycleWithNameDuration  // with name
        let pairDuration = cycleA + cycleB
        let pairTime = t.truncatingRemainder(dividingBy: pairDuration)
        
        let (phase, phaseProgress): (AnimationPhase, Double)
        
        if pairTime < cycleA {
            // Cycle A (no name reveal)
            let ct = pairTime
            if ct < freeFloatDur {
                phase = .freeFloat; phaseProgress = ct / freeFloatDur
            } else if ct < freeFloatDur + convergeDur {
                phase = .converging; phaseProgress = (ct - freeFloatDur) / convergeDur
            } else if ct < freeFloatDur + convergeDur + holdDur {
                phase = .holdingShape; phaseProgress = (ct - freeFloatDur - convergeDur) / holdDur
            } else {
                phase = .scattering; phaseProgress = (ct - freeFloatDur - convergeDur - holdDur) / scatterDur
            }
        } else {
            // Cycle B (with name reveal)
            let ct = pairTime - cycleA
            if ct < freeFloatDur {
                phase = .freeFloat; phaseProgress = ct / freeFloatDur
            } else if ct < freeFloatDur + convergeDur {
                phase = .converging; phaseProgress = (ct - freeFloatDur) / convergeDur
            } else if ct < freeFloatDur + convergeDur + holdDur {
                phase = .holdingShape; phaseProgress = (ct - freeFloatDur - convergeDur) / holdDur
            } else if ct < freeFloatDur + convergeDur + holdDur + nameRevealDur {
                phase = .nameReveal; phaseProgress = (ct - freeFloatDur - convergeDur - holdDur) / nameRevealDur
            } else {
                phase = .scattering; phaseProgress = (ct - freeFloatDur - convergeDur - holdDur - nameRevealDur) / scatterDur
            }
        }
        
        // Compute blob positions
        let targets = shape.formationPoints(count: configs.count)
        var blobs: [(position: CGPoint, radius: CGFloat, color: Color)] = []
        
        for (i, config) in configs.enumerated() {
            // Free-floating position (always computed from time)
            let cx = screenSize.width * 0.5
            let cy = screenSize.height * 0.5
            let freeX = cx + CGFloat(sin(t * config.frequencyX + config.phaseX) * config.amplitudeX)
                + CGFloat(sin(t * config.frequencyX * 0.6 + config.phaseY) * config.amplitudeX * 0.4)
            let freeY = cy + CGFloat(cos(t * config.frequencyY + config.phaseY) * config.amplitudeY)
                + CGFloat(cos(t * config.frequencyY * 0.7 + config.phaseX) * config.amplitudeY * 0.3)
            
            let freePos = CGPoint(x: freeX, y: freeY)
            
            // Target position for shape formation
            let targetPos = CGPoint(
                x: targets[i].x * screenSize.width,
                y: targets[i].y * screenSize.height
            )
            
            // Interpolate based on phase
            var pos: CGPoint
            switch phase {
            case .freeFloat:
                pos = freePos
            case .converging:
                // Smooth ease-in from free to target
                let ease = smoothstep(phaseProgress)
                pos = lerp(freePos, targetPos, t: ease)
            case .holdingShape, .nameReveal:
                // At target with gentle wobble
                let wobbleX = CGFloat(sin(t * 3 + Double(i) * 1.5) * 3)
                let wobbleY = CGFloat(cos(t * 2.5 + Double(i) * 1.2) * 3)
                pos = CGPoint(x: targetPos.x + wobbleX, y: targetPos.y + wobbleY)
            case .scattering:
                // Smooth ease-out from target to free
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
            
            blobs.append((position: pos, radius: radius, color: config.color))
        }
        
        // Name visibility
        let showName = phase == .nameReveal
        var nameOpacity = 0.0
        var nameScale = 0.5
        if phase == .nameReveal {
            if phaseProgress < 0.2 {
                // Fade in
                nameOpacity = phaseProgress / 0.2
                nameScale = 0.5 + 0.5 * (phaseProgress / 0.2)
            } else if phaseProgress > 0.8 {
                // Fade out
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
    
    // Smooth interpolation
    private func smoothstep(_ t: Double) -> CGFloat {
        let x = min(max(t, 0), 1)
        return CGFloat(x * x * (3 - 2 * x))
    }
    
    private func lerp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint {
        CGPoint(
            x: a.x + (b.x - a.x) * t,
            y: a.y + (b.y - a.y) * t
        )
    }
}
