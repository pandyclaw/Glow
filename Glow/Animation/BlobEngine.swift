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
    var pulseProgress: Double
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
        let ff = 3.0, conv = 2.5, hold = 1.5, pDur = 0.6, pp = 0.4, nr = 3.5, scat = 2.5
        let cA = ff + conv + hold + pDur + pp + scat
        let cB = ff + conv + hold + pDur + pp + nr + scat
        let pair = cA + cB
        let pt = t.truncatingRemainder(dividingBy: pair)
        var phase: AnimationPhase; var prog = 0.0; var pProg = 0.0
        if pt < cA {
            let c = pt; var acc = 0.0
            let d = [ff,conv,hold,pDur,pp,scat]
            acc = d[0]; if c < acc { phase = .freeFloat; prog = c/d[0] }
            else { acc += d[1]; if c < acc { phase = .converging; prog = (c-acc+d[1])/d[1] }
            else { acc += d[2]; if c < acc { phase = .holdingShape; prog = (c-acc+d[2])/d[2] }
            else { acc += d[3]; if c < acc { phase = .pulse; prog = (c-acc+d[3])/d[3] }
            else { acc += d[4]; if c < acc { phase = .holdingShape; prog = (c-acc+d[4])/d[4] }
            else { phase = .scattering; prog = (c-acc)/d[5] }}}}}
        } else {
            let c = pt - cA; var acc = 0.0
            let d = [ff,conv,hold,pDur,pp,nr,scat]
            acc = d[0]; if c < acc { phase = .freeFloat; prog = c/d[0] }
            else { acc += d[1]; if c < acc { phase = .converging; prog = (c-acc+d[1])/d[1] }
            else { acc += d[2]; if c < acc { phase = .holdingShape; prog = (c-acc+d[2])/d[2] }
            else { acc += d[3]; if c < acc { phase = .pulse; prog = (c-acc+d[3])/d[3] }
            else { acc += d[4]; if c < acc { phase = .holdingShape; prog = (c-acc+d[4])/d[4] }
            else { acc += d[5]; if c < acc { phase = .nameReveal; prog = (c-acc+d[5])/d[5] }
            else { phase = .scattering; prog = (c-acc)/d[6] }}}}}}
        }
        let cycIdx = Int(t / (pair / 2))
        let tgts = shape.formationPoints(count: blobCount)
        var res: [(position: CGPoint, radius: CGFloat, color: Color)] = []
        for i in 0..<blobCount {
            let col = blobColors[i % blobColors.count]
            let br = CGFloat(55 + (i * 7) % 20)
            let s = Double(cycIdx * 100 + i)
            let px = sin(s*0.7) * .pi * 2, py = cos(s*1.3) * .pi * 2
            let fm = 0.8 + sin(s*0.3) * 0.4
            let ax = screenSize.width * 0.15, ay = screenSize.height * 0.12
            let fx = center.x + CGFloat(sin(t*0.5*fm+px)*Double(ax)) + CGFloat(sin(t*1.7*fm+px*0.6)*Double(ax)*0.4) + CGFloat(sin(t*3.9+py)*Double(ax)*0.15)
            let fy = center.y + CGFloat(cos(t*0.4*fm+py)*Double(ay)) + CGFloat(cos(t*1.4*fm+py*0.7)*Double(ay)*0.45) + CGFloat(cos(t*3.5+px)*Double(ay)*0.15)
            let fp = CGPoint(x: fx, y: fy)
            let tp = CGPoint(x: center.x + tgts[i].x * screenSize.width * 0.25, y: center.y + tgts[i].y * screenSize.height * 0.25)
            var pos: CGPoint
            switch phase {
            case .freeFloat: pos = fp
            case .converging:
                let e = eio(prog); pos = lp(fp, tp, t: e)
                pos.x += CGFloat(sin(t*3+Double(i)*1.5) * (3*(1-e)))
                pos.y += CGFloat(cos(t*2.5+Double(i)*1.2) * (3*(1-e)))
            case .holdingShape:
                pos = CGPoint(x: tp.x + CGFloat(sin(t*2.5+Double(i)*1.3)*4), y: tp.y + CGFloat(cos(t*2+Double(i)*1.6)*4))
            case .pulse:
                let pt2 = eoc(min(prog*2,1)); let sb = prog > 0.5 ? eic((prog-0.5)*2) : 0.0
                let dx = tp.x - center.x, dy = tp.y - center.y
                let d = sqrt(dx*dx+dy*dy); let nx = d>0 ? dx/d : 0, ny = d>0 ? dy/d : 0
                let pd: CGFloat = 60 * CGFloat(pt2) * (1 - CGFloat(sb))
                pos = CGPoint(x: tp.x + nx*pd, y: tp.y + ny*pd); pProg = prog
            case .nameReveal:
                pos = CGPoint(x: tp.x + CGFloat(sin(t*2.5+Double(i)*1.3)*4), y: tp.y + CGFloat(cos(t*2+Double(i)*1.6)*4))
            case .scattering:
                pos = lp(tp, fp, t: eoc(prog))
            }
            if let touch = touchPoint {
                let dx = touch.x-pos.x, dy = touch.y-pos.y, dist = sqrt(dx*dx+dy*dy)
                if dist < 200 && dist > 1 { let str = (200-dist)/200*18; pos.x += dx/dist*str; pos.y += dy/dist*str }
            }
            let breath = CGFloat(sin(t*1.5+Double(i)*0.7)*5)
            let pBoost: CGFloat = phase == .pulse ? CGFloat(sin(prog * .pi)*15) : 0
            res.append((position: pos, radius: br+breath+pBoost, color: col))
        }
        var nOp = 0.0, nSc = 0.5; let sn = phase == .nameReveal
        if sn { if prog<0.15 { nOp = prog/0.15; nSc = 0.5+0.5*Double(eoc(prog/0.15)) } else if prog>0.85 { nOp = (1-prog)/0.15; nSc = 1 } else { nOp = 1; nSc = 1 } }
        return FrameData(blobs: res, phase: phase, showName: sn, nameOpacity: nOp, nameScale: nSc, pulseProgress: pProg, pulseCenter: center)
    }
    private func eio(_ t: Double) -> CGFloat { let x = min(max(t,0),1); return x<0.5 ? CGFloat(4*x*x*x) : CGFloat(1-pow(-2*x+2,3)/2) }
    private func eoc(_ t: Double) -> CGFloat { CGFloat(1-pow(1-min(max(t,0),1),3)) }
    private func eic(_ t: Double) -> CGFloat { let x = min(max(t,0),1); return CGFloat(x*x*x) }
    private func lp(_ a: CGPoint, _ b: CGPoint, t: CGFloat) -> CGPoint { CGPoint(x: a.x+(b.x-a.x)*t, y: a.y+(b.y-a.y)*t) }
}
