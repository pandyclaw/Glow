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
    var pulseRings: [(radius: CGFloat, opacity: Double, color: Color)]
    var pulseCenter: CGPoint
}

class BlobEngine {
    var screenSize: CGSize = .zero
    private var blobColors: [Color] = []
    private var blobCount: Int = 0
    
    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size
        blobColors = colors
        blobCount = count
    }
    
    func computeFrame(at time: Double, shape: ShapeType, speed: Double, touchPoint: CGPoint?, manualRevealElapsed: Double? = nil) -> FrameData {
        let t = time * speed
        let center = CGPoint(x: screenSize.width * 0.5, y: screenSize.height * 0.5)
        let shapeScale = min(screenSize.width, screenSize.height) * 0.18
        
        // Phase durations
        let ff = 3.0, conv = 2.5, hold = 1.5, pDur = 0.8, pp = 0.5, nr = 3.5, scat = 2.5
        let cA = ff + conv + hold + pDur + pp + scat
        let cB = ff + conv + hold + pDur + pp + nr + scat
        let pair = cA + cB
        let pt = t.truncatingRemainder(dividingBy: pair)
        
        var phase: AnimationPhase
        var prog = 0.0
        
        if pt < cA {
            let c = pt
            if c < ff { phase = .freeFloat; prog = c/ff }
            else if c < ff+conv { phase = .converging; prog = (c-ff)/conv }
            else if c < ff+conv+hold { phase = .holdingShape; prog = (c-ff-conv)/hold }
            else if c < ff+conv+hold+pDur { phase = .pulse; prog = (c-ff-conv-hold)/pDur }
            else if c < ff+conv+hold+pDur+pp { phase = .holdingShape; prog = (c-ff-conv-hold-pDur)/pp }
            else { phase = .scattering; prog = (c-ff-conv-hold-pDur-pp)/scat }
        } else {
            let c = pt - cA
            if c < ff { phase = .freeFloat; prog = c/ff }
            else if c < ff+conv { phase = .converging; prog = (c-ff)/conv }
            else if c < ff+conv+hold { phase = .holdingShape; prog = (c-ff-conv)/hold }
            else if c < ff+conv+hold+pDur { phase = .pulse; prog = (c-ff-conv-hold)/pDur }
            else if c < ff+conv+hold+pDur+pp { phase = .holdingShape; prog = (c-ff-conv-hold-pDur)/pp }
            else if c < ff+conv+hold+pDur+pp+nr { phase = .nameReveal; prog = (c-ff-conv-hold-pDur-pp)/nr }
            else { phase = .scattering; prog = (c-ff-conv-hold-pDur-pp-nr)/scat }
        }
        
        let cycIdx = Int(t / (pair / 2))
        let tgts = shape.formationPoints(count: blobCount)
        var res: [(position: CGPoint, radius: CGFloat, color: Color)] = []
        
        for i in 0..<blobCount {
            let col = blobColors[i % blobColors.count]
            let br = CGFloat(55 + (i * 7) % 20)
            
            // Per-cycle randomized motion
            let s = Double(cycIdx * 100 + i)
            let px = sin(s * 0.7) * .pi * 2
            let py = cos(s * 1.3) * .pi * 2
            let fm = 0.8 + sin(s * 0.3) * 0.4
            
            // Free float position (3-layer sine waves)
            let ax = screenSize.width * 0.15
            let ay = screenSize.height * 0.12
            let fx = center.x + CGFloat(sin(t*0.5*fm+px)*Double(ax) + sin(t*1.7*fm+px*0.6)*Double(ax)*0.4 + sin(t*3.9+py)*Double(ax)*0.15)
            let fy = center.y + CGFloat(cos(t*0.4*fm+py)*Double(ay) + cos(t*1.4*fm+py*0.7)*Double(ay)*0.45 + cos(t*3.5+px)*Double(ay)*0.15)
            let fp = CGPoint(x: fx, y: fy)
            
            // Target: center + offset * shapeScale
            let tp = CGPoint(x: center.x + tgts[i].x * shapeScale, y: center.y + tgts[i].y * shapeScale)
            
            var pos: CGPoint
            switch phase {
            case .freeFloat:
                pos = fp
            case .converging:
                let e = eio(prog)
                pos = lp(fp, tp, t: e)
                pos.x += CGFloat(sin(t*3+Double(i)*1.5) * 3 * (1-Double(e)))
                pos.y += CGFloat(cos(t*2.5+Double(i)*1.2) * 3 * (1-Double(e)))
            case .holdingShape:
                pos = CGPoint(x: tp.x + CGFloat(sin(t*2.5+Double(i)*1.3)*4), y: tp.y + CGFloat(cos(t*2+Double(i)*1.6)*4))
            case .pulse:
                // Blobs stay at shape position, slight outward push
                let pushAmt = sin(prog * .pi) * 0.15
                let dx = tp.x - center.x, dy = tp.y - center.y
                pos = CGPoint(x: tp.x + dx * CGFloat(pushAmt), y: tp.y + dy * CGFloat(pushAmt))
            case .nameReveal:
                pos = CGPoint(x: tp.x + CGFloat(sin(t*2.5+Double(i)*1.3)*4), y: tp.y + CGFloat(cos(t*2+Double(i)*1.6)*4))
            case .scattering:
                pos = lp(tp, fp, t: eoc(prog))
            }
            
            // Touch attraction
            if let touch = touchPoint {
                let dx = touch.x-pos.x, dy = touch.y-pos.y
                let dist = sqrt(dx*dx+dy*dy)
                if dist < 200 && dist > 1 {
                    let str = (200-dist)/200*18
                    pos.x += dx/dist*str; pos.y += dy/dist*str
                }
            }
            
            let breath = CGFloat(sin(t*1.5+Double(i)*0.7)*5)
            let pBoost: CGFloat = phase == .pulse ? CGFloat(sin(prog * .pi)*10) : 0
            res.append((position: pos, radius: br+breath+pBoost, color: col))
        }
        
        // Ocean wave pulse rings (concentric expanding rings from center)
        var pulseRings: [(radius: CGFloat, opacity: Double, color: Color)] = []
        if phase == .pulse {
            let maxRadius = min(screenSize.width, screenSize.height) * 0.6
            // 3 concentric rings staggered
            for ring in 0..<3 {
                let delay = Double(ring) * 0.15
                let ringProg = max(0, min(1, (prog - delay) / (1 - delay)))
                if ringProg > 0 {
                    let r = CGFloat(eoc(ringProg)) * maxRadius
                    let fade = 1.0 - ringProg
                    pulseRings.append((radius: r, opacity: fade * 0.5, color: blobColors.first ?? .white))
                }
            }
        }
        
        // Name
        var nOp = 0.0, nSc = 0.5
        let sn = phase == .nameReveal
        if sn {
            if prog < 0.15 { nOp = prog/0.15; nSc = 0.5 + 0.5*Double(eoc(prog/0.15)) }
            else if prog > 0.85 { nOp = (1-prog)/0.15; nSc = 1 }
            else { nOp = 1; nSc = 1 }
        }
        
        return FrameData(blobs: res, phase: phase, showName: sn, nameOpacity: nOp, nameScale: nSc, pulseRings: pulseRings, pulseCenter: center)
    }
    
    private func eio(_ t: Double) -> CGFloat { let x = min(max(t,0),1); return x<0.5 ? CGFloat(4*x*x*x) : CGFloat(1-pow(-2*x+2,3)/2) }
    private func eoc(_ t: Double) -> CGFloat { CGFloat(1-pow(1-min(max(t,0),1),3)) }
    private func lp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint { CGPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t) }
}
