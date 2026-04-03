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
        let shapeScale = min(screenSize.width, screenSize.height) * 0.24
        
        let ff = 3.0, conv = 2.5, hold = 1.5, pDur = 2.0, nr = 3.5, scat = 2.5
        let cA = ff + conv + hold + pDur + scat
        let cB = ff + conv + hold + pDur + nr + scat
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
        
        // Name transition: blobs shrink to invisible while name grows
        var blobShrinkFactor = 1.0
        var nameOp = 0.0
        var nameSc = 0.0
        let showName = phase == .nameReveal
        
        if showName {
            // Smooth transition: blobs shrink as name grows
            blobShrinkFactor = 1.0 - prog
            nameOp = Double(eoc(prog))
            nameSc = 1.2 * Double(eoc(prog))
        }
        
        for i in 0..<blobCount {
            let col = blobColors[i % blobColors.count]
            let br: CGFloat = CGFloat(40 + (i * 4) % 12)
            
            let s = Double(cycIdx * 100 + i)
            let px = sin(s * 0.7) * .pi * 2
            let py = cos(s * 1.3) * .pi * 2
            let fm = 0.8 + sin(s * 0.3) * 0.4
            
            let ax = screenSize.width * 0.18
            let ay = screenSize.height * 0.15
            let fx = center.x + CGFloat(sin(t*0.5*fm+px)*Double(ax) + sin(t*1.7*fm+px*0.6)*Double(ax)*0.35 + sin(t*3.9+py)*Double(ax)*0.12)
            let fy = center.y + CGFloat(cos(t*0.4*fm+py)*Double(ay) + cos(t*1.4*fm+py*0.7)*Double(ay)*0.35 + cos(t*3.5+px)*Double(ay)*0.12)
            let fp = CGPoint(x: fx, y: fy)
            
            let tp = CGPoint(x: center.x + tgts[i].x * shapeScale, y: center.y + tgts[i].y * shapeScale)
            
            var pos: CGPoint
            switch phase {
            case .freeFloat:
                pos = fp
            case .converging:
                let e = eio(prog)
                pos = lp(fp, tp, t: e)
            case .holdingShape:
                let w = CGFloat(sin(t*2.5+Double(i)*1.3)*2.5)
                let h = CGFloat(cos(t*2+Double(i)*1.6)*2.5)
                pos = CGPoint(x: tp.x + w, y: tp.y + h)
            case .pulse:
                let pushAmt = sin(prog * .pi * 0.5) * 0.08
                let dx = tp.x - center.x, dy = tp.y - center.y
                pos = CGPoint(x: tp.x + dx * CGFloat(pushAmt), y: tp.y + dy * CGFloat(pushAmt))
            case .nameReveal:
                // Blobs collapse toward center as name grows
                let pull = prog
                let dx = tp.x - center.x, dy = tp.y - center.y
                pos = CGPoint(
                    x: center.x + dx * CGFloat(1 - pull * 0.8),
                    y: center.y + dy * CGFloat(1 - pull * 0.8)
                )
            case .scattering:
                pos = lp(tp, fp, t: eoc(prog))
            }
            
            if let touch = touchPoint {
                let dx = touch.x-pos.x, dy = touch.y-pos.y
                let dist = sqrt(dx*dx+dy*dy)
                if dist < 200 && dist > 1 {
                    let str = (200-dist)/200*18
                    pos.x += dx/dist*str; pos.y += dy/dist*str
                }
            }
            
            let breath = CGFloat(sin(t*1.5+Double(i)*0.7)*3)
            let finalRadius = (br + breath) * CGFloat(blobShrinkFactor)
            res.append((position: pos, radius: finalRadius, color: col))
        }
        
        // Pulse: 6+ rings expanding continuously
        var rings: [(radius: CGFloat, opacity: Double, color: Color)] = []
        if phase == .pulse {
            let maxR = min(screenSize.width, screenSize.height) * 0.7
            for ring in 0..<6 {
                let delay = Double(ring) * 0.25
                let rp = max(0, min(1, (prog - delay) / (1 - delay * 0.3)))
                if rp > 0.01 {
                    let r = CGFloat(eoc(rp)) * maxR * 1.2
                    let fade = max(0, 1.0 - rp * 1.3)
                    rings.append((radius: r, opacity: fade * 0.6, color: blobColors.first ?? .white))
                }
            }
        }
        
        return FrameData(
            blobs: res, phase: phase, showName: showName,
            nameOpacity: nameOp, nameScale: nameSc,
            pulseRings: rings, pulseCenter: center
        )
    }
    
    private func eio(_ t: Double) -> CGFloat { let x = min(max(t,0),1); return x<0.5 ? CGFloat(4*x*x*x) : CGFloat(1-pow(-2*x+2,3)/2) }
    private func eoc(_ t: Double) -> CGFloat { CGFloat(1-pow(1-min(max(t,0),1),3)) }
    private func lp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint { CGPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t) }
}
