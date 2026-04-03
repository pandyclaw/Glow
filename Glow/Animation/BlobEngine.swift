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
    var heartOpacity: Double
    var heartScale: Double
    var heartBlur: CGFloat
    var centerBlobRadius: CGFloat
    var centerBlobOpacity: Double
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
        let center = CGPoint(x: screenSize.width*0.5, y: screenSize.height*0.5)
        let shapeScale = min(screenSize.width, screenSize.height) * 0.24
        let ff=3.0, conv=2.0, hold=1.5, pDur=3.5, nr=4.0, scat=2.5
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
        let cycIdx = Int(t/(pair/2))
        let tgts = shape.formationPoints(count: blobCount)
        var res: [(position: CGPoint, radius: CGFloat, color: Color)] = []
        var heartOp=0.0, heartSc=1.0, heartBlur:CGFloat=3, blobSc=1.0
        var centerBlobR:CGFloat=0, centerBlobOp=0.0
        var nameOp=0.0, nameSc=0.0
        switch phase {
        case .freeFloat: heartOp=0; blobSc=1
        case .converging:
            heartOp = Double(eio(prog)); blobSc = max(0,1-Double(eio(prog))*0.8)
            heartBlur = 3 + CGFloat((1-eio(prog))*10)
        case .holdingShape:
            heartOp=1; blobSc=0; heartSc=1+sin(t*2)*0.02; heartBlur=2
        case .pulse:
            heartOp=max(0,1-prog*0.3); blobSc=0; heartBlur=2
        case .nameReveal:
            // 0-40%: heart shrinks to center blob
            // 40-100%: center blob expands into name
            if prog < 0.4 {
                let p = prog/0.4
                heartOp = max(0,1-Double(eoc(p)))
                heartSc = max(0.1, 1-Double(eoc(p))*0.9)
                heartBlur = 2 + CGFloat(eoc(p))*15
                centerBlobR = CGFloat(eoc(p)) * 80
                centerBlobOp = Double(eoc(p))
            } else {
                let p = (prog-0.4)/0.6
                heartOp = 0; heartSc = 0.1
                centerBlobR = max(0, 80 * CGFloat(1-eoc(p)))
                centerBlobOp = max(0, 1-Double(eoc(p)))
                nameOp = Double(eoc(p))
                nameSc = Double(eoc(p)) * 1.1
            }
            blobSc = 0
        case .scattering:
            heartOp=0; blobSc = min(1, Double(eoc(prog)))
        }
        for i in 0..<blobCount {
            let col = blobColors[i % blobColors.count]
            let br:CGFloat = CGFloat(40+(i*4)%12)
            let s = Double(cycIdx*100+i)
            let px = sin(s * 0.7) * .pi * 2; let py = cos(s * 1.3) * .pi * 2
            let fm=0.8+sin(s*0.3)*0.4
            let ax=screenSize.width*0.18, ay=screenSize.height*0.15
            let fx=center.x+CGFloat(sin(t*0.5*fm+px)*Double(ax)+sin(t*1.7*fm+px*0.6)*Double(ax)*0.35)
            let fy=center.y+CGFloat(cos(t*0.4*fm+py)*Double(ay)+cos(t*1.4*fm+py*0.7)*Double(ay)*0.35)
            let fp = CGPoint(x:fx,y:fy)
            let tp = CGPoint(x:center.x+tgts[i].x*shapeScale,y:center.y+tgts[i].y*shapeScale)
            var pos:CGPoint
            switch phase {
            case .freeFloat: pos=fp
            case .converging: let e=eio(prog); pos=lp(fp,lp(tp,center,t:e*0.5),t:e)
            case .holdingShape: pos=center
            case .pulse: pos=center
            case .nameReveal: pos=center
            case .scattering: pos=lp(center,fp,t:eoc(prog))
            }
            if let touch=touchPoint {
                let dx=touch.x-pos.x,dy=touch.y-pos.y,dist=sqrt(dx*dx+dy*dy)
                if dist<200&&dist>1{pos.x+=dx/dist*(200-dist)/200*18;pos.y+=dy/dist*(200-dist)/200*18}
            }
            let breath=CGFloat(sin(t*1.5+Double(i)*0.7)*3)
            res.append((position:pos,radius:(br+breath)*CGFloat(blobSc),color:col))
        }
        var waves:[(scale:Double,opacity:Double)]=[]
        if phase == .pulse {
            for w in 0..<8 {
                let delay=Double(w)*0.35
                let wp=(prog*pDur-delay)/(pDur-delay)
                if wp>0&&wp<1{waves.append((scale:1+Double(eoc(wp))*5,opacity:max(0,(1-wp)*0.7)))}
            }
        }
        return FrameData(blobs:res,phase:phase,showName:phase == .nameReveal && prog>0.4,
            nameOpacity:nameOp,nameScale:nameSc,heartOpacity:heartOp,heartScale:heartSc,
            heartBlur:heartBlur,centerBlobRadius:centerBlobR,centerBlobOpacity:centerBlobOp,
            pulseWaves:waves,pulseCenter:center)
    }
    private func eio(_ t:Double)->CGFloat{let x=min(max(t,0),1);return x<0.5 ? CGFloat(4*x*x*x):CGFloat(1-pow(-2*x+2,3)/2)}
    private func eoc(_ t:Double)->CGFloat{CGFloat(1-pow(1-min(max(t,0),1),3))}
    private func lp(_ a:CGPoint,_ b:CGPoint,t:CGFloat)->CGPoint{CGPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t)}
}
