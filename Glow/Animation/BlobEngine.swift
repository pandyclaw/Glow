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

struct BlobState {
    var position: CGPoint
    var velocity: CGPoint = .zero
    var radius: CGFloat
    var color: Color
    var phaseX: Double
    var phaseY: Double
}

class BlobEngine {
    var blobs: [BlobState] = []
    var screenSize: CGSize = .zero
    var speedMultiplier: Double = 1.0
    
    // Timing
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
        blobs = (0..<count).map { i in
            BlobState(
                position: CGPoint(x: size.width / 2, y: size.height / 2),
                radius: CGFloat.random(in: 50...75),
                color: colors[i % colors.count],
                phaseX: Double.random(in: 0...(.pi * 2)),
                phaseY: Double.random(in: 0...(.pi * 2))
            )
        }
    }
    
    func computeFrame(
        at time: Double,
        shape: ShapeType,
        speed: Double,
        touchPoint: CGPoint?,
        manualRevealElapsed: Double? = nil
    ) -> FrameData {
        let t = time * speed
        speedMultiplier = speed
        
        // Determine phase
        let cycleA = cycleDuration  // no name
        let cycleB = cycleWithNameDuration  // with name
        let pairDuration = cycleA + cycleB
        let pairTime = t.truncatingRemainder(dividingBy: pairDuration)
        
        let (phase, phaseProgress): (AnimationPhase, Double)
        
        if pairTime < cycleA {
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
        
        // Target positions for shape formation
        let targets = shape.formationPoints(count: blobs.count)
        var resultBlobs: [(position: CGPoint, radius: CGFloat, color: Color)] = []
        
        let center = CGPoint(x: screenSize.width * 0.5, y: screenSize.height * 0.5)
        
        for (i, blob) in blobs.enumerated() {
            var pos = blob.position
            
            // Free-float position (multi-layer sine + noise)
            let ampX = screenSize.width * 0.12
            let ampY = screenSize.height * 0.10
            
            let freeX = center.x
                + CGFloat(sin(t * 0.6 + blob.phaseX) * Double(ampX))  // slow base
                + CGFloat(sin(t * 1.8 + blob.phaseX * 0.7) * Double(ampX) * 0.5)  // faster mid
                + CGFloat(sin(t * 4.2 + blob.phaseY) * Double(ampX) * 0.2)  // high freq jitter
            
            let freeY = center.y
                + CGFloat(cos(t * 0.5 + blob.phaseY) * Double(ampY))
                + CGFloat(cos(t * 1.5 + blob.phaseY * 0.8) * Double(ampY) * 0.5)
                + CGFloat(cos(t * 3.8 + blob.phaseX) * Double(ampY) * 0.2)
            
            let freePos = CGPoint(x: freeX, y: freeY)
            
            // Target position for shape formation
            let targetPos = CGPoint(
                x: center.x + targets[i].x * screenSize.width * 0.25,
                y: center.y + targets[i].y * screenSize.height * 0.25
            )
            
            // Phase-specific positioning with spring physics
            switch phase {
            case .freeFloat:
                pos = freePos
                
            case .converging:
                // Spring toward target with eased pull strength
                let pullEase = easeInOutCubic(phaseProgress)
                let springStrength = 1.2 * pullEase
                
                // Spring force
                let dx = targetPos.x - pos.x
                let dy = targetPos.y - pos.y
                let force = CGPoint(x: dx * springStrength * 0.01, y: dy * springStrength * 0.01)
                
                // Apply damped spring
                let damping = 0.75
                var vel = CGPoint(
                    x: (force.x * 0.01 - (blobs[i].velocity.x * damping)),
                    y: (force.y * 0.01 - (blobs[i].velocity.y * damping))
                )
                
                // Update position with velocity
                pos = CGPoint(
                    x: pos.x + vel.x * 0.016,  // 16ms frame
                    y: pos.y + vel.y * 0.016
                )
                
                // Maintain small wobble during convergence
                pos.x += CGFloat(sin(t * 3 + Double(i)) * 2)
                pos.y += CGFloat(cos(t * 2.5 + Double(i)) * 2)
                
            case .holdingShape:
                // Gently wobble around target (breathing effect)
                let wobbleX = CGFloat(sin(t * 2.5 + Double(i) * 1.2) * 5)
                let wobbleY = CGFloat(cos(t * 2 + Double(i) * 1.5) * 5)
                pos = CGPoint(x: targetPos.x + wobbleX, y: targetPos.y + wobbleY)
                
            case .nameReveal:
                // Same as hold but may transition out
                let wobbleX = CGFloat(sin(t * 2.5 + Double(i) * 1.2) * 5)
                let wobbleY = CGFloat(cos(t * 2 + Double(i) * 1.5) * 5)
                pos = CGPoint(x: targetPos.x + wobbleX, y: targetPos.y + wobbleY)
                
            case .scattering:
                // Spring push away + return to free float
                let pushEase = easeOutCubic(phaseProgress)
                let target = lerp(targetPos, freePos, t: pushEase)
                let distX = target.x - pos.x
                let distY = target.y - pos.y
                pos = CGPoint(
                    x: pos.x + distX * 0.1 * (1 - phaseProgress),
                    y: pos.y + distY * 0.1 * (1 - phaseProgress)
                )
            }
            
            // Touch attraction (weak, organic pull)
            if let touch = touchPoint {
                let dx = touch.x - pos.x
                let dy = touch.y - pos.y
                let dist = sqrt(dx * dx + dy * dy)
                if dist < 200 && dist > 1 {
                    let strength = (200 - dist) / 200 * 15
                    pos.x += dx / dist * strength
                    pos.y += dy / dist * strength
                }
            }
            
            // Breathing radius
            let radiusVariation = CGFloat(sin(t * 1.5 + Double(i) * 0.5) * 4)
            let radius = blob.radius + radiusVariation
            
            resultBlobs.append((position: pos, radius: radius, color: blob.color))
        }
        
        // Name visibility
        let showName = phase == .nameReveal
        var nameOpacity = 0.0
        var nameScale = 0.5
        if phase == .nameReveal {
            if phaseProgress < 0.15 {
                nameOpacity = phaseProgress / 0.15
                nameScale = 0.5 + 0.5 * (phaseProgress / 0.15)
            } else if phaseProgress > 0.85 {
                nameOpacity = (1.0 - phaseProgress) / 0.15
                nameScale = 1.0
            } else {
                nameOpacity = 1.0
                nameScale = 1.0
            }
        }
        
        return FrameData(
            blobs: resultBlobs,
            phase: phase,
            showName: showName,
            nameOpacity: nameOpacity,
            nameScale: nameScale
        )
    }
    
    // Easing functions
    private func easeInOutCubic(_ t: Double) -> CGFloat {
        let x = min(max(t, 0), 1)
        return x < 0.5
            ? CGFloat(4 * x * x * x)
            : CGFloat(1 - pow(-2 * x + 2, 3) / 2)
    }
    
    private func easeOutCubic(_ t: Double) -> CGFloat {
        let x = min(max(t, 0), 1)
        return CGFloat(1 - pow(1 - x, 3))
    }
    
    private func lerp(_ a: CGPoint, _ b: CGPoint, t: Double) -> CGPoint {
        CGPoint(
            x: a.x + (b.x - a.x) * CGFloat(t),
            y: a.y + (b.y - a.y) * CGFloat(t)
        )
    }
}
