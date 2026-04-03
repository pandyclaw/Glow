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
    var shapeOpacity: Double
    var nameBlur: CGFloat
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
        let shapeScale = min(screenSize.width, screenSize.height) * 0.22
        
        let ff = 3.0, conv = 2.5, hold = 1.5, pDur = 0.8, pp = 0.5, nr = 4.0, scat = 2.5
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
        
        // Shape outline opacity
        var shapeOpacity = 0.0
        switch phase {
        case .converging: shapeOpacity = Double(eio(prog)) * 0.8
        case .holdingShape: shapeOpacity = 0.8
        case .pulse: shapeOpacity = 0.8 * (1 - prog * 0.3)
        case .nameReveal: shapeOpacity = max(0, 0.8 - prog * 0.5)
        case .scattering: shapeOpacity = max(0, 0.6 * (1 - prog))
        default: shapeOpacity = 0
        }
        
        // Name: emerges from blur, scales from small
        var nameOp = 0.0
        var nameSc = 0.3
        var nameBlur: CGFloat = 20
        let showName = phase == .nameReveal
        if showName {
            // First 30%: emerge (blur clears, scale grows, opacity rises)
            if prog < 0.3 {
                let p = prog / 0.3
                nameOp = Double(eoc(p))
                nameSc = 0.3 + 0.7 * Double(eoc(p))
                nameBlur = CGFloat(20 * (1 - eoc(p)))
            }
            // Middle: fully visible
            else if prog < 0.75 {
                nameOp = 1.0; nameSc = 1.0; nameBlur = 0
            }
            // Last 25%: fade out
            else {
                let p = (prog - 0.75) / 0.25
                nameOp = 1.0 - Double(eoc(p))
                nameSc = 1.0 + 0.1 * Double(p)
                nameBlur = CGFloat(10 * eoc(p))
            }
        }
        
        for i in 0..<blobCount {
            let col = blobColors[i % blobColors.count]
            let br: CGFloat = blobCount > 8 ? CGFloat(35 + (i * 5) % 15) : CGFloat(55 + (i * 7) % 20)
            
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
                let w = CGFloat(sin(t*2.5+Double(i)*1.3)*3)
                let h = CGFloat(cos(t*2+Double(i)*1.6)*3)
                pos = CGPoint(x: tp.x + w, y: tp.y + h)
            case .pulse:
                let pushAmt = sin(prog * .pi) * 0.12
                let dx = tp.x - center.x, dy = tp.y - center.y
                pos = CGPoint(x: tp.x + dx * CGFloat(pushAmt), y: tp.y + dy * CGFloat(pushAmt))
            case .nameReveal:
                // Blobs orbit outward slightly as name emerges
                let expand = 1.0 + prog * 0.3
                let w = CGFloat(sin(t*2+Double(i)*0.5) * 5)
                let h = CGFloat(cos(t*1.8+Double(i)*0.7) * 5)
                let dx = tp.x - center.x, dy = tp.y - center.y
                pos = CGPoint(
                    x: center.x + dx * CGFloat(expand) + w,
                    y: center.y + dy * CGFloat(expand) + h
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
            
            let breath = CGFloat(sin(t*1.5+Double(i)*0.7)*4)
            let pBoost: CGFloat = phase == .pulse ? CGFloat(sin(prog * .pi)*8) : 0
            res.append((position: pos, radius: br+breath+pBoost, color: col))
        }
        
        // Pulse rings
        var rings: [(radius: CGFloat, opacity: Double, color: Color)] = []
        if phase == .pulse {
            let maxR = min(screenSize.width, screenSize.height) * 0.55
            for ring in 0..<3 {
                let delay = Double(ring) * 0.12
                let rp = max(0, min(1, (prog - delay) / (1 - delay)))
                if rp > 0 {
                    rings.append((radius: CGFloat(eoc(rp)) * maxR, opacity: (1-rp) * 0.45, color: blobColors.first ?? .white))
                }
            }
        }
        
        return FrameData(
            blobs: res, phase: phase, showName: showName,
            nameOpacity: nameOp, nameScale: nameSc,
            pulseRings: rings, pulseCenter: center,
            shapeOpacity: shapeOpacity, nameBlur: nameBlur
        )
    }
    
    private func eio(_ t: Double) -> CGFloat { let x = min(max(t,0),1); return x<0.5 ? CGFloat(4*x*x*x) : CGFloat(1-pow(-2*x+2,3)/2) }
    private func eoc(_ t: Double) -> CGFloat { CGFloat(1-pow(1-min(max(t,0),1),3)) }
    private func lp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint { CGPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t) }
}
