import SwiftUI

enum AnimationPhase: String {
    case freeFloat, converging, holdingShape, pulse, nameReveal, scattering
}

struct FrameData {
    var blobs: [(position: CGPoint, radius: CGFloat, color: Color)]
    var phase: AnimationPhase
    var showName: Bool
    var nameOpacity: Double
    var nameScale: Double
    // Solid heart
    var heartOpacity: Double   // 0 = invisible, 1 = solid
    var heartScale: Double     // 1.0 = normal
    // Pulse: heart-shaped waves
    var pulseWaves: [(scale: Double, opacity: Double)]
    var pulseCenter: CGPoint
}

class BlobEngine {
    var screenSize: CGSize = .zero
    private var blobColors: [Color] = []
    private var blobCount: Int = 0
    
    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size; blobColors = colors; blobCount = count
    }
    
    func computeFrame(at time: Double, shape: ShapeType, speed: Double, touchPoint: CGPoint?, manualRevealElapsed: Double? = nil) -> FrameData {
        let t = time * speed
        let center = CGPoint(x: screenSize.width * 0.5, y: screenSize.height * 0.5)
        let shapeScale = min(screenSize.width, screenSize.height) * 0.24
        
        // Longer pulse duration
        let ff = 3.0, conv = 2.0, hold = 1.5, pDur = 3.5, nr = 3.5, scat = 2.5
        let cA = ff + conv + hold + pDur + scat
        let cB = ff + conv + hold + pDur + nr + scat
        let pair = cA + cB
        let pt = t.truncatingRemainder(dividingBy: pair)
        
        var phase: AnimationPhase; var prog = 0.0
        if pt < cA {
            let c = pt
            if c < ff { phase = .freeFloat; prog = c/ff }
            else if c < ff+conv { phase = .converging; prog = (c-ff)/conv }
            else if c < ff+conv+hold { phase = .holdingShape; prog = (c-ff-conv)/hold }
            else if c < ff+conv+hold+pDur { phase = .pulse; prog = (c-ff-conv-hold)/pDur }
            else { phase = .scattering; prog = (c-ff-conv-hold-pDur)/scat }
        } else {
            let c = pt - cA
            if c < ff { phase = .freeFloat; prog = c/ff }
            else if c < ff+conv { phase = .converging; prog = (c-ff)/conv }
            else if c < ff+conv+hold { phase = .holdingShape; prog = (c-ff-conv)/hold }
            else if c < ff+conv+hold+pDur { phase = .pulse; prog = (c-ff-conv-hold)/pDur }
            else if c < ff+conv+hold+pDur+nr { phase = .nameReveal; prog = (c-ff-conv-hold-pDur)/nr }
            else { phase = .scattering; prog = (c-ff-conv-hold-pDur-nr)/scat }
        }
        
        let cycIdx = Int(t / (pair / 2))
        let tgts = shape.formationPoints(count: blobCount)
        var res: [(position: CGPoint, radius: CGFloat, color: Color)] = []
        
        // Heart solid shape opacity + blob shrink
        var heartOp = 0.0
        var heartSc = 1.0
        var blobScale = 1.0
        
        switch phase {
        case .freeFloat: heartOp = 0; blobScale = 1
        case .converging:
            // Heart fades in as blobs approach
            heartOp = Double(eio(prog)) * 0.9
            // Blobs shrink as they merge into the heart
            blobScale = max(0, 1.0 - Double(eio(prog)) * 0.8)
        case .holdingShape:
            heartOp = 1.0; blobScale = 0.2
            // Heart gently breathes
            heartSc = 1.0 + sin(t * 2) * 0.02
        case .pulse:
            heartOp = max(0, 1.0 - prog * 0.6)
            heartSc = 1.0 + prog * 0.05
            blobScale = 0.2
        case .nameReveal:
            heartOp = max(0, 0.4 - prog * 0.5)
            blobScale = Double(eoc(prog)) * 0.3
        case .scattering:
            heartOp = 0
            blobScale = min(1, Double(eoc(prog)))
        }
        
        for i in 0..<blobCount {
            let col = blobColors[i % blobColors.count]
            let br: CGFloat = CGFloat(40 + (i * 4) % 12)
            let s = Double(cycIdx * 100 + i)
            let px = sin(s*0.7) * .pi * 2, py = cos(s*1.3) * .pi * 2
            let fm = 0.8 + sin(s*0.3)*0.4
            let ax = screenSize.width * 0.18, ay = screenSize.height * 0.15
            let fx = center.x + CGFloat(sin(t*0.5*fm+px)*Double(ax) + sin(t*1.7*fm+px*0.6)*Double(ax)*0.35)
            let fy = center.y + CGFloat(cos(t*0.4*fm+py)*Double(ay) + cos(t*1.4*fm+py*0.7)*Double(ay)*0.35)
            let fp = CGPoint(x: fx, y: fy)
            let tp = CGPoint(x: center.x + tgts[i].x * shapeScale, y: center.y + tgts[i].y * shapeScale)
            
            var pos: CGPoint
            switch phase {
            case .freeFloat: pos = fp
            case .converging:
                // Pull toward center of shape (black hole effect)
                let e = eio(prog)
                let target = lp(tp, center, t: e * 0.5) // pulls past target toward center
                pos = lp(fp, target, t: e)
            case .holdingShape:
                // Orbit slowly around center (absorbed into shape)
                let angle = t * 0.5 + Double(i) * (.pi * 2 / Double(blobCount))
                let orbitR: CGFloat = 10
                pos = CGPoint(x: center.x + cos(angle) * orbitR, y: center.y + sin(angle) * orbitR)
            case .pulse:
                pos = CGPoint(x: center.x, y: center.y)
            case .nameReveal:
                // Blobs emerge back from center
                let e = eoc(prog)
                pos = lp(center, tp, t: e)
            case .scattering:
                pos = lp(center, fp, t: eoc(prog))
            }
            
            if let touch = touchPoint {
                let dx = touch.x-pos.x, dy = touch.y-pos.y
                let dist = sqrt(dx*dx+dy*dy)
                if dist < 200 && dist > 1 { pos.x += dx/dist*(200-dist)/200*18; pos.y += dy/dist*(200-dist)/200*18 }
            }
            
            let breath = CGFloat(sin(t*1.5+Double(i)*0.7)*3)
            res.append((position: pos, radius: (br+breath) * CGFloat(blobScale), color: col))
        }
        
        // Pulse: heart-shaped waves expanding off screen
        var waves: [(scale: Double, opacity: Double)] = []
        if phase == .pulse {
            // 8 waves staggered, each expands from 1x to 6x over their lifetime
            for w in 0..<8 {
                let delay = Double(w) * 0.3
                let wp = (prog * pDur - delay) / (pDur - delay)
                if wp > 0 && wp < 1 {
                    let scale = 1.0 + Double(eoc(wp)) * 5.0
                    let opacity = max(0, (1.0 - wp) * 0.8)
                    waves.append((scale: scale, opacity: opacity))
                }
            }
        }
        
        // Name
        var nameOp = 0.0, nameSc = 0.0
        if phase == .nameReveal {
            nameOp = Double(eoc(prog)); nameSc = 1.2 * Double(eoc(prog))
        }
        
        return FrameData(
            blobs: res, phase: phase, showName: phase == .nameReveal,
            nameOpacity: nameOp, nameScale: nameSc,
            heartOpacity: heartOp, heartScale: heartSc,
            pulseWaves: waves, pulseCenter: center
        )
    }
    
    private func eio(_ t: Double) -> CGFloat { let x = min(max(t,0),1); return x<0.5 ? CGFloat(4*x*x*x) : CGFloat(1-pow(-2*x+2,3)/2) }
    private func eoc(_ t: Double) -> CGFloat { CGFloat(1-pow(1-min(max(t,0),1),3)) }
    private func lp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint { CGPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t) }
}
