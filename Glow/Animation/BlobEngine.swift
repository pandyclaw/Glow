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
    var nameOnlyMode: Bool = false
    var overrideShape: GlowShape? = nil
    var faceVariant: ShapeLibrary.FaceVariant = .neutral
    var emojiSpherePoints: [EmojiSphere.ColoredPoint] = []
    var isEmojiSphereMode: Bool = false
    private var textTargetPoints: [CGPoint] = []
    private var zDepths: [Double] = []
    
    // 3D particle positions (normalized -1...1)
    private var positions3D: [(x: Double, y: Double, z: Double)] = []
    
    func setup(size: CGSize, colors: [Color], count: Int) {
        screenSize = size; self.colors = colors; self.count = max(count, 800)
        // Generate 3D heart volume positions
        var rng = count + 77
        func nextR() -> Double {
            rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff
            return Double(rng) / Double(0x7fffffff)
        }
        positions3D = []
        // Pre-compute z-depths for 3D effect
        zDepths = []
        for _ in 0..<self.count {
            // Random z in -1...1
            let z = nextR() * 2 - 1
            // z determines how much to shrink the 2D cross-section
            // Heart cross-section at depth z: scale by sqrt(1 - z*z) (sphere-like)
            let zScale = sqrt(max(0, 1 - z * z * 0.85))  // 0.85 = flatter, more pillow-like
            positions3D.append((x: 0, y: 0, z: z * zScale))
            zDepths.append(z * 0.5 + 0.5)  // normalized 0-1
        }
    }
    
    func setEmojiSphere(emoji: String, count: Int) {
        isEmojiSphereMode = true
        emojiSpherePoints = EmojiSphere.points(for: emoji, count: count)
    }

    func clearEmojiSphere() {
        isEmojiSphereMode = false
        emojiSpherePoints = []
    }

    func setTextTargets(name: String, size: CGSize) {
        guard !name.isEmpty else { textTargetPoints = []; return }
        let pts = TextPointGenerator.points(for: name, count: count, screenSize: size)
        let cx = size.width * 0.5, cy = size.height * 0.5
        // pts are in -1...1 relative to canvas size
        // canvas is screenSize, so scale directly by half-dimensions
        let xHalf = size.width * 0.5
        let yHalf = size.height * 0.5
        textTargetPoints = pts.map { p in
            CGPoint(x: cx + CGFloat(p.x) * xHalf, y: cy + CGFloat(p.y) * yHalf)
        }
    }

    func computeFrame(at time: Double, shape: ShapeType, speed: Double, touchPoint: CGPoint?, manualRevealElapsed: Double? = nil) -> FrameData {
        let t = time * speed
        let cx = screenSize.width * 0.5, cy = screenSize.height * 0.5
        let center = CGPoint(x: cx, y: cy)
        let shapeScale = min(screenSize.width, screenSize.height) * 0.28  // bigger shape
        
        let ff=2.5, conv=1.5, hold=2.5, pDur=2.5, nr=4.0, scat=2.0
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
        

        // Name-only mode: scatter → converge to letters → hold → repeat
        if nameOnlyMode && !textTargetPoints.isEmpty {
            let loopLen = 8.0  // 8s total loop
            let c = t.truncatingRemainder(dividingBy: loopLen)
            if c < 1.5 {
                // Scatter phase — particles fly free
                phase = .freeFloat
                prog = c / 1.5
            } else {
                // Name reveal phase — converge and hold
                phase = .nameReveal
                prog = min(1.0, (c - 1.5) / 6.5)
            }
        }

        // Use overrideShape (emoji mode) or default shape
        let pts3D: [Point3D]
        if let override = overrideShape {
            pts3D = ShapeLibrary.points(for: override, count: count, faceVariant: faceVariant)
        } else {
            pts3D = shape.formationPoints3D(count: count)
        }
        var particles: [Particle] = []
        var heartGlow = 0.0
        var nameOp = 0.0, nameSc = 0.0

        // Emoji sphere mode: use colored sphere points directly
        if isEmojiSphereMode && !emojiSpherePoints.isEmpty {
            let sphPts = emojiSpherePoints.prefix(count)
            let shapeRadius = min(screenSize.width, screenSize.height) * 0.38
            let cosA = cos(t * 0.5), sinA = sin(t * 0.5)  // slow Y-rotation
            for sp in sphPts {
                // Rotate around Y axis
                let rx = sp.x * cosA - sp.z * sinA
                let ry = sp.y
                let rz = sp.x * sinA + sp.z * cosA
                // Perspective
                let fov = 800.0
                let pScale = fov / (fov + rz * 100)
                let sx = cx + CGFloat(rx) * shapeRadius * CGFloat(pScale)
                let sy = cy + CGFloat(ry) * shapeRadius * CGFloat(pScale)
                let depth = (rz + 1.5) / 3.0
                let particleR = CGFloat(1.5 + depth * 2.5) * CGFloat(pScale)
                let brightness = 0.5 + depth * 0.5
                let col = Color(red: sp.r * brightness, green: sp.g * brightness, blue: sp.b * brightness)
                particles.append(Particle(position: CGPoint(x: sx, y: sy), color: col,
                                          radius: particleR, brightness: brightness))
            }
            return FrameData(particles: particles, phase: .holdingShape, showName: false,
                             nameOpacity: 0, nameScale: 0, pulseWaves: [],
                             pulseCenter: CGPoint(x: cx, y: cy), heartGlowOpacity: 0)
        }
        
        switch phase {
        case .converging: heartGlow = Double(eio(prog)) * 0.35
        case .holdingShape: heartGlow = 0.35 + sin(t*1.5)*0.08
        case .pulse: heartGlow = max(0, 0.35 - prog * 0.15)  // fade slower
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
            
            let p3 = pts3D[i]
            let tp = CGPoint(x: cx + CGFloat(p3.x) * shapeScale, y: cy + CGFloat(p3.y) * shapeScale)
            let pz = p3.z  // native 3D z from shape
            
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
                // Start 3D rotation in the last 40% of convergence
                let rotBlend = max(0, (prog - 0.6) / 0.4)  // 0 until 60%, then ramps to 1
                let rotY = t * 1.2
                let thickness: CGFloat = 55
                let dx = tp.x - cx, dy = tp.y - cy
                
                // 3D target position (blended)
                let px3 = Double(dx)
                let pz3 = pz * Double(thickness)  // use shape's native z
                let cosY = cos(rotY), sinY = sin(rotY)
                let rx = px3 * cosY + pz3 * sinY
                let rz = -px3 * sinY + pz3 * cosY
                let fov = 600.0
                let perspScale = fov / (fov + rz)
                let target3dX = cx + CGFloat(rx * perspScale)
                let target3dY = cy + CGFloat(Double(dy) * perspScale)
                
                // Blend between flat target and 3D target
                let flatTarget = CGPoint(x: tp.x, y: tp.y)
                let rot3dTarget = CGPoint(x: target3dX, y: target3dY)
                let blendedTarget = lp(flatTarget, rot3dTarget, t: CGFloat(rotBlend))
                
                let windFade = CGFloat(1 - e)
                pos = lp(CGPoint(x: fp.x + wX, y: fp.y + wY),
                         CGPoint(x: blendedTarget.x + wX * windFade, y: blendedTarget.y + wY * windFade), t: e)
                brightness = (0.3 + z * 0.3) + Double(e) * 0.4
                r = baseR * (1 + CGFloat(e) * 0.15)
                
            case .holdingShape:
                // True 3D rotation around Y axis
                let rotY = t * 1.2
                let dx = tp.x - cx, dy = tp.y - cy
                // 3D position: (dx, dy, z * thickness)
                let thickness: CGFloat = 55  // heart depth in points
                let px3 = Double(dx)
                let py3 = Double(dy)
                let pz3 = pz * Double(thickness)  // use shape's native z  // -thickness...+thickness
                // Y-axis rotation matrix
                let cosY = cos(rotY), sinY = sin(rotY)
                let rx = px3 * cosY + pz3 * sinY
                let ry = py3
                let rz = -px3 * sinY + pz3 * cosY
                // Perspective projection (stronger = more 3D feel)
                let fov = 600.0
                let perspScale = fov / (fov + rz)
                let screenX = cx + CGFloat(rx * perspScale)
                let screenY = cy + CGFloat(ry * perspScale)
                // Heartbeat: rhythmic scale (2 beats per second)
                let beat = 1.0 + sin(t * 4 * .pi) * 0.06  // ±6% scale
                let beatX = cx + (screenX - cx) * CGFloat(beat)
                let beatY = cy + (screenY - cy) * CGFloat(beat)
                pos = CGPoint(x: beatX + wX, y: beatY + wY)
                // Depth shading: front bright, back dim
                let depthNorm = (rz + Double(thickness)) / (2 * Double(thickness))  // 0=back, 1=front
                brightness = max(0.35, depthNorm * 0.4 + 0.45) + sin(t*3.5+seed)*0.05
                r = baseR * CGFloat(0.85 + depthNorm * 0.3) * CGFloat(perspScale)
                
            case .pulse:
                let pushAmt = sin(prog * .pi * 0.5) * 0.12
                let rotY = t * 1.2
                let dx = tp.x-cx, dy = tp.y-cy
                let thickness: CGFloat = 55
                let px3 = Double(dx)
                let py3 = Double(dy)
                let pz3 = pz * Double(thickness)  // use shape's native z
                let cosY = cos(rotY), sinY = sin(rotY)
                let rx = px3 * cosY + pz3 * sinY
                let ry = py3
                let rz = -px3 * sinY + pz3 * cosY
                let fov = 600.0
                let perspScale = fov / (fov + rz)
                // Push outward from center
                let sx = cx + CGFloat(rx * perspScale)
                let sy = cy + CGFloat(ry * perspScale)
                let pulseBeat = 1.0 + sin(t * 4 * .pi) * 0.05
                let bsx = cx + (sx - cx) * CGFloat(pulseBeat)
                let bsy = cy + (sy - cy) * CGFloat(pulseBeat)
                pos = CGPoint(x: bsx + (bsx - cx) * CGFloat(pushAmt) + wX, y: bsy + (bsy - cy) * CGFloat(pushAmt) + wY)
                let depthNorm = (rz + Double(thickness)) / (2 * Double(thickness))
                brightness = max(0.35, depthNorm * 0.35 + 0.5)
                
            case .nameReveal:
                let hasText = !textTargetPoints.isEmpty && i < textTargetPoints.count
                if hasText {
                    let textPt = textTargetPoints[i]
                    if prog < 0.2 {
                        // Gather toward center
                        let p = min(1.0, prog/0.2)
                        let e = CGFloat(eio(Double(p)))
                        pos = CGPoint(x: tp.x+(cx-tp.x)*e*0.6, y: tp.y+(cy-tp.y)*e*0.6)
                        brightness = max(0.15, 0.5 - Double(p)*0.3)
                        r = baseR * CGFloat(max(0.3, 1-p*0.5))
                    } else if prog < 0.65 {
                        // Redistribute to letter positions
                        let p = min(1.0, (prog-0.2)/0.45)
                        let e = CGFloat(eio(Double(p)))
                        let gathered = CGPoint(x: tp.x+(cx-tp.x)*0.6, y: tp.y+(cy-tp.y)*0.6)
                        pos = CGPoint(x: gathered.x+(textPt.x-gathered.x)*e,
                                      y: gathered.y+(textPt.y-gathered.y)*e)
                        brightness = 0.2 + Double(p) * 0.8
                        r = baseR * (0.5 + CGFloat(p)*0.7)
                    } else {
                        // Hold in letter formation, subtle shimmer
                        let shimmer = sin(t*3 + Double(i)*0.08) * 0.025
                        pos = CGPoint(x: textPt.x + CGFloat(shimmer)*12,
                                      y: textPt.y + CGFloat(shimmer)*8)
                        brightness = 0.75 + sin(t*2 + Double(i)*0.05)*0.25
                        r = baseR * 1.1
                    }
                } else {
                    // No text set — collapse to center and fade
                    if prog < 0.6 {
                        let p = min(1.0, prog/0.6)
                        let e = eio(Double(p))
                        let inward = CGFloat(e)*0.4
                        pos = CGPoint(x: tp.x+(cx-tp.x)*inward+wX*CGFloat(1-e),
                                      y: tp.y+(cy-tp.y)*inward+wY*CGFloat(1-e))
                        brightness = max(0, (0.5+z*0.3) - Double(p)*0.6)
                        r = baseR * CGFloat(max(0.2, 1-p*0.5))
                    } else {
                        brightness = max(0, 0.1*(1-(prog-0.6)/0.4))
                        r = baseR * 0.2
                        pos = CGPoint(x: tp.x+(cx-tp.x)*0.4+wX*0.1, y: tp.y+(cy-tp.y)*0.4+wY*0.1)
                    }
                }
                // Text overlay: only show when no dot-text (fallback)
                nameOp = hasText ? 0 : (prog<0.35 ? 0 : min(1, Double(eoc((prog-0.35)/0.65))))
                nameSc = hasText ? 0 : (prog<0.35 ? 0.3 : 0.3+0.8*Double(eoc((prog-0.35)/0.65)))
                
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
        
        // Pulse waves tied to heartbeat — each contraction emits a wave
        // Beat frequency: 2Hz (sin(t * 4π)), waves during hold AND pulse phases
        var waves:[(scale:Double,opacity:Double)]=[]
                if phase == .holdingShape || phase == .pulse {
            // Calculate elapsed time since hold started
            let elapsed: Double
            if phase == .holdingShape {
                elapsed = prog * hold
            } else {
                elapsed = hold + prog * pDur
            }
            // Each beat at t = n * 0.5s emits a wave
            let beatInterval = 0.5  // 2Hz
            let numBeats = Int(elapsed / beatInterval)
            for b in max(0, numBeats - 6)..<(numBeats + 1) {
                let beatTime = Double(b) * beatInterval
                let age = elapsed - beatTime
                if age >= 0 && age < 3.5 {  // waves last 3.5 seconds
                    let wp = age / 3.5
                    let scale = 1.0 + Double(eoc(wp)) * 6.0
                    let opacity = max(0, pow(1.0 - wp, 1.5) * 0.85)
                    waves.append((scale: scale, opacity: opacity))
                }
            }
        }
        
        return FrameData(particles:particles,phase:phase,showName:phase == .nameReveal && prog>0.35,nameOpacity:nameOp,nameScale:nameSc,pulseWaves:waves,pulseCenter:center,heartGlowOpacity:heartGlow)
    }
    
    private func eio(_ t:Double)->CGFloat{let x=min(max(t,0),1);return x<0.5 ? CGFloat(4*x*x*x):CGFloat(1-pow(-2*x+2,3)/2)}
    private func eoc(_ t:Double)->CGFloat{CGFloat(1-pow(1-min(max(t,0),1),3))}
    private func lp(_ a:CGPoint,_ b:CGPoint,t:CGFloat)->CGPoint{CGPoint(x:a.x+(b.x-a.x)*t,y:a.y+(b.y-a.y)*t)}
}
