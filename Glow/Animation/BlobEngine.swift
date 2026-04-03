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
    private var zDepths: [Double] = []
    
    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size; self.colors = colors; self.count = max(count, 800)
        // Pre-compute z-depths for 3D effect (0=far, 1=near)
        zDepths = (0..<self.count).map { i in
            let s = Double(i) * 0.73 + 0.11
            return 0.3 + sin(s) * 0.3 + cos(s * 1.7) * 0.2
        }
    }
    
    func computeFrame(at time: Double, shape: ShapeType, speed: Double, touchPoint: CGPoint?, manualRevealElapsed: Double? = nil) -> FrameData {
        let t = time * speed
        let cx = screenSize.width * 0.5, cy = screenSize.height * 0.5
        let center = CGPoint(x: cx, y: cy)
        let shapeScale = min(screenSize.width, screenSize.height) * 0.28  // bigger shape
        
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
        
        switch phase {
        case .converging: heartGlow = Double(eio(prog)) * 0.35
        case .holdingShape: heartGlow = 0.35 + sin(t*1.5)*0.08
        case .pulse: heartGlow = max(0, 0.35-prog*0.25)
        case .nameReveal: if prog<0.3{heartGlow=max(0,0.25-prog)}
        default: heartGlow = 0
        }
        
        for i in 0..<count {
            let col = colors[i % colors.count]
            let z = zDepths[i]  // 0.1-0.9 depth
            let seed = Double(i) * 0.73
            let px = sin(seed * 0.37) * .pi * 2
            let py = cos(seed * 0.73) * .pi * 2
            
            // Size varies by depth (near=larger, far=smaller)
            let baseR: CGFloat = CGFloat(0.4 + z * 0.8)  // 0.4-1.2px
            
            // Free position
            let ax = screenSize.width * 0.48, ay = screenSize.height * 0.42
            // Parallax: near particles move more
            let parallax = 0.5 + z * 0.5
            let freeX = cx + CGFloat(sin(t*0.2*parallax + px) * Double(ax) + sin(t*0.55*parallax + py*0.5) * Double(ax)*0.2)
            let freeY = cy + CGFloat(cos(t*0.18*parallax + py) * Double(ay) + cos(t*0.45*parallax + px*0.6) * Double(ay)*0.2)
            let fp = CGPoint(x: freeX, y: freeY)
            
            let tp = CGPoint(x: cx + heartPts[i].x * shapeScale, y: cy + heartPts[i].y * shapeScale)
            
            var pos: CGPoint
            var brightness = (0.3 + z * 0.4) + sin(t*2.5+seed)*0.15  // depth-based brightness + twinkle
            var r = baseR
            
            // Gentle wind (very subtle during shape, stronger during float)
            let windStr: Double
            switch phase {
            case .freeFloat: windStr = 12
            case .converging: windStr = 12 * (1-Double(eio(prog)))
            case .holdingShape: windStr = 2  // very subtle
            case .pulse: windStr = 3
            case .nameReveal: windStr = 2
            case .scattering: windStr = 8 * Double(eoc(prog))
            }
            let wX = sin(t*0.6 + Double(i)*0.008) * windStr + sin(t*0.25 + Double(i)*0.015) * windStr*0.4
            let wY = cos(t*0.45 + Double(i)*0.01) * windStr*0.8 + cos(t*0.2 + Double(i)*0.02) * windStr*0.3
            
            switch phase {
            case .freeFloat:
                pos = CGPoint(x: fp.x + wX, y: fp.y + wY)
                r = baseR * (0.8 + CGFloat(sin(t*1.5+seed*0.2)*0.2))
                
            case .converging:
                let e = eio(prog)
                pos = lp(CGPoint(x:fp.x+wX,y:fp.y+wY), CGPoint(x:tp.x+wX*CGFloat(1-e),y:tp.y+wY*CGFloat(1-e)), t: e)
                brightness = (0.3+z*0.3) + Double(e)*0.4
                r = baseR * (1 + CGFloat(e)*0.15)
                
            case .holdingShape:
                // 3D rotation: simulate Y-axis rotation of the heart
                let rotAngle = t * 0.4
                let dx = tp.x - cx, dy = tp.y - cy
                // Y-axis rotation: x compresses by cos(rot), z determines parallax offset
                let cosRot = cos(rotAngle)
                let sinRot = sin(rotAngle)
                let x3d = dx * CGFloat(cosRot) + CGFloat(sinRot * z * 20)
                let y3d = dy + CGFloat(sin(rotAngle * 0.5) * z * 8)
                // Depth-based brightness: particles "behind" are dimmer
                let depthBright = 0.5 + (cosRot * CGFloat(z) + 1) * 0.25
                pos = CGPoint(x: cx + x3d + wX, y: cy + y3d + wY)
                brightness = Double(depthBright) + sin(t*3.5+seed)*0.1
                r = baseR * (0.9 + CGFloat(z) * 0.3)
                
            case .pulse:
                let pushAmt = sin(prog * .pi * 0.5) * 0.12
                let rotAngle = t * 0.4
                let dx = tp.x-cx, dy = tp.y-cy
                let cosRot = cos(rotAngle)
                let sinRot = sin(rotAngle)
                let x3d = dx * CGFloat(cosRot) + CGFloat(sinRot * z * 20)
                let y3d = dy + CGFloat(sin(rotAngle * 0.5) * z * 8)
                let pushX = x3d * CGFloat(pushAmt)
                let pushY = y3d * CGFloat(pushAmt)
                pos = CGPoint(x: cx + x3d + pushX + wX, y: cy + y3d + pushY + wY)
                brightness = 0.7 + z*0.2
                
            case .nameReveal:
                if prog < 0.6 {
                    let p = min(1, prog/0.6)
                    let e = eio(Double(p))
                    let inward = CGFloat(e)*0.4
                    pos = CGPoint(x: tp.x+(cx-tp.x)*inward+wX*CGFloat(1-e), y: tp.y+(cy-tp.y)*inward+wY*CGFloat(1-e))
                    brightness = max(0, (0.5+z*0.3) - Double(p)*0.6)
                    r = baseR * CGFloat(max(0.2, 1-p*0.5))
                } else {
                    brightness = max(0, 0.1*(1-(prog-0.6)/0.4))
                    r = baseR * 0.2
                    pos = CGPoint(x: tp.x+(cx-tp.x)*0.4+wX*0.1, y: tp.y+(cy-tp.y)*0.4+wY*0.1)
                }
                nameOp = prog<0.35 ? 0 : min(1, Double(eoc((prog-0.35)/0.65)))
                nameSc = prog<0.35 ? 0.3 : 0.3+0.8*Double(eoc((prog-0.35)/0.65))
                
            case .scattering:
                let e = eoc(prog)
                pos = lp(tp, CGPoint(x:fp.x+wX,y:fp.y+wY), t: e)
                brightness = (0.2+z*0.3) + Double(1-e)*0.4
                r = baseR * CGFloat(0.5+e*0.5)
            }
            
            if let touch = touchPoint {
                let dx=touch.x-pos.x,dy=touch.y-pos.y,dist=sqrt(dx*dx+dy*dy)
                if dist<150&&dist>1{pos.x+=dx/dist*(150-dist)/150*12;pos.y+=dy/dist*(150-dist)/150*12;brightness=min(1,brightness+0.3)}
            }
            
            particles.append(Particle(position:pos,color:col,radius:max(0.3,r),brightness:min(1,max(0,brightness))))
        }
        
        var waves:[(scale:Double,opacity:Double)]=[]
        if phase == .pulse {
            for w in 0..<8 {
                let delay=Double(w)*0.3
                let wp=max(0,min(1,(prog*pDur-delay)/(pDur-delay)))
                if wp>0&&wp<1{waves.append((scale:1+Double(eoc(wp))*5,opacity:max(0,(1-wp)*0.5)))}
            }
        }
        
        return FrameData(particles:particles,phase:phase,showName:phase == .nameReveal && prog>0.35,nameOpacity:nameOp,nameScale:nameSc,pulseWaves:waves,pulseCenter:center,heartGlowOpacity:heartGlow)
    }
    
    private func eio(_ t:Double)->CGFloat{let x=min(max(t,0),1);return x<0.5 ? CGFloat(4*x*x*x):CGFloat(1-pow(-2*x+2,3)/2)}
    private func eoc(_ t:Double)->CGFloat{CGFloat(1-pow(1-min(max(t,0),1),3))}
    private func lp(_ a:CGPoint,_ b:CGPoint,t:CGFloat)->CGPoint{CGPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t)}
}
