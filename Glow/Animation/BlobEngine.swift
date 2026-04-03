import SwiftUI

enum AnimationPhase: String {
    case freeFloat, converging, holdingShape, pulse, nameReveal, scattering
}

struct Particle {
    var position: CGPoint
    var color: Color
    var radius: CGFloat
    var brightness: Double
}

struct FrameData {
    var particles: [Particle]
    var phase: AnimationPhase
    var showName: Bool
    var nameOpacity: Double
    var nameScale: Double
    var pulseWaves: [(scale: Double, opacity: Double)]
    var pulseCenter: CGPoint
    var heartGlowOpacity: Double
}

class BlobEngine {
    var screenSize: CGSize = .zero
    private var colors: [Color] = []
    private var count: Int = 0
    
    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size; self.colors = colors; self.count = max(count, 500)
    }
    
    func computeFrame(at time: Double, shape: ShapeType, speed: Double, touchPoint: CGPoint?, manualRevealElapsed: Double? = nil) -> FrameData {
        let t = time * speed
        let cx = screenSize.width * 0.5, cy = screenSize.height * 0.5
        let center = CGPoint(x: cx, y: cy)
        let shapeScale = min(screenSize.width, screenSize.height) * 0.22
        
        let ff=4.0, conv=2.5, hold=2.0, pDur=3.0, nr=4.5, scat=3.0
        let cA = ff+conv+hold+pDur+scat
        let cB = ff+conv+hold+pDur+nr+scat
        let pair = cA+cB
        let pt = t.truncatingRemainder(dividingBy: pair)
        var phase: AnimationPhase; var prog = 0.0
        if pt < cA {
            let c=pt
            if c<ff{phase = .freeFloat;prog=c/ff}
            else if c<ff+conv{phase = .converging;prog=(c-ff)/conv}
            else if c<ff+conv+hold{phase = .holdingShape;prog=(c-ff-conv)/hold}
            else if c<ff+conv+hold+pDur{phase = .pulse;prog=(c-ff-conv-hold)/pDur}
            else{phase = .scattering;prog=(c-ff-conv-hold-pDur)/scat}
        } else {
            let c=pt-cA
            if c<ff{phase = .freeFloat;prog=c/ff}
            else if c<ff+conv{phase = .converging;prog=(c-ff)/conv}
            else if c<ff+conv+hold{phase = .holdingShape;prog=(c-ff-conv)/hold}
            else if c<ff+conv+hold+pDur{phase = .pulse;prog=(c-ff-conv-hold)/pDur}
            else if c<ff+conv+hold+pDur+nr{phase = .nameReveal;prog=(c-ff-conv-hold-pDur)/nr}
            else{phase = .scattering;prog=(c-ff-conv-hold-pDur-nr)/scat}
        }
        
        let heartPts = shape.formationPoints(count: count)
        var particles: [Particle] = []
        var heartGlow = 0.0
        var nameOp = 0.0, nameSc = 0.0
        
        // Heart glow
        switch phase {
        case .converging: heartGlow = Double(eio(prog)) * 0.4
        case .holdingShape: heartGlow = 0.4 + sin(t * 1.5) * 0.1
        case .pulse: heartGlow = max(0, 0.4 - prog * 0.3)
        case .nameReveal: if prog < 0.3 { heartGlow = max(0, 0.3 - prog) }
        default: heartGlow = 0
        }
        
        for i in 0..<count {
            let col = colors[i % colors.count]
            let seed = Double(i) * 0.73 + Double(Int(t * 1000) % 1000) * 0.0001
            let px = sin(seed * 0.37) * .pi * 2
            let py = cos(seed * 0.73) * .pi * 2
            let baseR: CGFloat = CGFloat(0.5 + sin(seed * 0.53) * 0.5)
            
            // Free position: wide drifting field
            let ax = screenSize.width * 0.5, ay = screenSize.height * 0.45
            let freeX = cx + CGFloat(sin(t * 0.2 * 0.8 + px) * Double(ax) + sin(t * 0.6 * 0.8 + py * 0.5) * Double(ax) * 0.25)
            let freeY = cy + CGFloat(cos(t * 0.15 * 0.8 + py) * Double(ay) + cos(t * 0.5 * 0.8 + px * 0.6) * Double(ay) * 0.25)
            let fp = CGPoint(x: freeX, y: freeY)
            
            // Target: filled heart/shape points
            let tp = CGPoint(x: cx + heartPts[i].x * shapeScale, y: cy + heartPts[i].y * shapeScale)
            
            var pos: CGPoint
            var brightness = 0.5 + sin(t * 2 + seed) * 0.3
            var r = baseR
            
            // WIND/NOISE: continuous drift so particles never snap to static spots
            let windX = sin(t * 0.7 + Double(i) * 0.01) * 15 + sin(t * 0.3 + Double(i) * 0.02) * 8
            let windY = cos(t * 0.5 + Double(i) * 0.015) * 12 + cos(t * 0.25 + Double(i) * 0.025) * 10
            let wind = CGPoint(x: windX, y: windY)
            
            switch phase {
            case .freeFloat:
                pos = CGPoint(x: fp.x + windX, y: fp.y + windY)
                r = baseR * (0.8 + CGFloat(sin(t * 1.5 + seed * 0.2) * 0.3))
                
            case .converging:
                let e = eio(prog)
                let target = CGPoint(x: tp.x + windX * CGFloat(1 - e), y: tp.y + windY * CGFloat(1 - e))
                pos = lp(fp, target, t: e)
                brightness = 0.4 + Double(e) * 0.6
                r = baseR * (1 + CGFloat(e) * 0.2)
                
            case .holdingShape:
                // Particles orbit around target with wind, never static
                let angle = t * 0.8 + Double(i) * 0.01 + seed
                let drift = 5 + CGFloat(sin(t * 1.2 + seed) * 3)
                let orbitX = sin(angle) * drift
                let orbitY = cos(angle) * drift
                pos = CGPoint(x: tp.x + orbitX + windX * 0.3, y: tp.y + orbitY + windY * 0.3)
                brightness = 0.65 + sin(t * 3 + seed) * 0.2
                r = baseR * 1.2
                
            case .pulse:
                let pushAmt = sin(prog * .pi * 0.5) * 0.12
                let dx = tp.x - cx, dy = tp.y - cy
                pos = CGPoint(x: tp.x + dx * CGFloat(pushAmt) + windX * 0.2, y: tp.y + dy * CGFloat(pushAmt) + windY * 0.2)
                brightness = 0.75
                
            case .nameReveal:
                if prog < 0.6 {
                    let p = min(1, prog / 0.6)
                    let e = eio(Double(p))
                    let inward = CGFloat(e) * 0.4
                    pos = CGPoint(
                        x: tp.x + (cx - tp.x) * inward + windX * CGFloat(1 - e) * 0.5,
                        y: tp.y + (cy - tp.y) * inward + windY * CGFloat(1 - e) * 0.5
                    )
                    brightness = max(0, 0.7 - Double(p) * 0.7)
                    r = baseR * CGFloat(max(0.2, 1 - p * 0.6))
                } else {
                    brightness = max(0, 0.15 * (1 - (prog - 0.6) / 0.4))
                    r = baseR * 0.3
                    pos = CGPoint(x: tp.x + (cx - tp.x) * 0.3 + windX * 0.1, y: tp.y + (cy - tp.y) * 0.3 + windY * 0.1)
                }
                nameOp = prog < 0.35 ? 0 : min(1, Double(eoc((prog - 0.35) / 0.65)))
                nameSc = prog < 0.35 ? 0.3 : 0.3 + 0.8 * Double(eoc((prog - 0.35) / 0.65))
                
            case .scattering:
                let e = eoc(prog)
                pos = lp(tp, CGPoint(x: fp.x + windX, y: fp.y + windY), t: e)
                brightness = 0.3 + Double(1 - e) * 0.5
                r = baseR * CGFloat(0.5 + e * 0.5)
            }
            
            // Touch
            if let touch = touchPoint {
                let dx = touch.x - pos.x, dy = touch.y - pos.y
                let dist = sqrt(dx*dx + dy*dy)
                if dist < 150 && dist > 1 {
                    let str = (150 - dist) / 150 * 12
                    pos.x += dx / dist * str
                    pos.y += dy / dist * str
                    brightness = min(1, brightness + 0.3)
                }
            }
            
            particles.append(Particle(position: pos, color: col, radius: max(0.3, r), brightness: min(1, max(0, brightness))))
        }
        
        // Pulse
        var waves: [(scale: Double, opacity: Double)] = []
        if phase == .pulse {
            for w in 0..<8 {
                let delay = Double(w) * 0.3
                let wp = max(0, min(1, (prog * pDur - delay) / (pDur - delay)))
                if wp > 0 && wp < 1 { waves.append((scale: 1 + Double(eoc(wp)) * 5, opacity: max(0, (1 - wp) * 0.6))) }
            }
        }
        
        return FrameData(
            particles: particles, phase: phase, showName: phase == .nameReveal && prog > 0.35,
            nameOpacity: nameOp, nameScale: nameSc,
            pulseWaves: waves, pulseCenter: center,
            heartGlowOpacity: heartGlow
        )
    }
    
    private func eio(_ t: Double) -> CGFloat { let x=min(max(t,0),1); return x<0.5 ? CGFloat(4*x*x*x) : CGFloat(1-pow(-2*x+2,3)/2) }
    private func eoc(_ t: Double) -> CGFloat { CGFloat(1-pow(1-min(max(t,0),1),3)) }
    private func lp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint { CGPoint(x:a.x+(b.x-a.x)*t, y:a.y+(b.y-a.y)*t) }
}
