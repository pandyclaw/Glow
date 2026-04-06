import Foundation

// MARK: - Point3D
struct Point3D {
    var x, y, z: Double
    init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z }
}

// MARK: - ShapeLibrary
enum ShapeLibrary {

    private static func rng(_ seed: inout Int) -> Double {
        seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
        return Double(seed) / Double(0x7fffffff)
    }

    static func points(for shape: GlowShape, count: Int, faceVariant: FaceVariant = .neutral) -> [Point3D] {
        switch shape {
        case .sphere:          return sphere(count: count)
        case .face:            return faceEmoji(count: count, variant: faceVariant)
        case .heart:           return heart(count: count)
        case .star:            return star(count: count)
        case .diamond:         return diamond(count: count)
        case .infinity:        return infinityShape(count: count)
        case .skull:           return skull(count: count)
        case .animalBlob:      return animalBlob(count: count)
        case .wavingPlane:     return wavingPlane(count: count)
        case .fire:            return fire(count: count)
        case .crescent:        return crescent(count: count)
        case .cloud:           return cloud(count: count)
        case .disc:            return disc(count: count)
        case .cone:            return cone(count: count)
        case .ribbedSphere:    return ribbedSphere(count: count)
        case .clover:          return clover(count: count)
        case .musicNote:       return musicNote(count: count)
        case .arc:             return arc(count: count)
        case .bolt:            return bolt(count: count)
        case .snowflake:       return snowflake(count: count)
        case .elongatedSphere: return elongatedSphere(count: count)
        case .globe:           return globe(count: count)
        case .flower:          return flower(count: count)
        case .wave:            return wave(count: count)
        }
    }

    // MARK: - Original Shapes

    static func sphere(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count + 99
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x+y*y+z*z <= 1 { pts.append(Point3D(x:x*0.9, y:y*0.9, z:z*0.9)) }
        }
        return pts
    }


    // MARK: - Face Variants
    enum FaceVariant {
        case neutral       // 😀😊 — basic smile + eyes
        case laughingCry   // 😂🤣 — squint + tears
        case heartEyes     // 😍🥰 — heart shapes for eyes
        case crying        // 😭😢 — tear streams
        case winkKiss      // 😘😗 — one wink + kiss mark
        case sunglasses    // 😎🤙 — rectangular lens bar
        case devilHorns    // 😈👿 — two small horn bumps
        case pleading      // 🥺 — large round eyes
        case starEyes      // 🤩 — 6-point star eyes
        case angry         // 😤😡 — slash brows + steam
        case sick          // 🤢🤮 — green tint, droopy eyes
        case skull         // 💀 — handled separately
    }

    static func faceEmoji(count: Int, variant: FaceVariant = .neutral) -> [Point3D] {
        var pts: [Point3D] = []; var s = count + 42
        let faceShare  = Int(Double(count) * 0.62)
        let eyeShare   = Int(Double(count) * 0.22)
        let mouthShare = Int(Double(count) * 0.10)
        let extraShare = count - faceShare - eyeShare - mouthShare

        // --- FACE: surface shell (front hemisphere only) ---
        // Use sphere surface sampling so eyes/mouth are visible against the surface
        while pts.count < faceShare {
            // Sample on sphere surface (not volume) using normal sampling
            var x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            let r2 = x*x+y*y+z*z; guard r2 > 0.0001 else { continue }
            let r = sqrt(r2)
            x/=r; y/=r; z/=r  // normalize to surface
            guard z > -0.2 else { continue }  // front hemisphere only
            // Eye cavity positions vary by variant
            let eyeY: Double = variant == .pleading ? 0.18 : 0.22
            let eyeR: Double = variant == .pleading ? 0.10 : (variant == .starEyes ? 0.08 : 0.06)
            let lEye = (x+0.30)*(x+0.30) + (y-eyeY)*(y-eyeY)
            let rEye = (x-0.30)*(x-0.30) + (y-eyeY)*(y-eyeY)
            // Keep nose region clear for face shape
            let noseClr = x*x + (y+0.05)*(y+0.05)
            if lEye > eyeR && rEye > eyeR {
                if variant == .devilHorns {
                    let lHorn = (x+0.45)*(x+0.45) + (y-0.75)*(y-0.75)
                    let rHorn = (x-0.45)*(x-0.45) + (y-0.75)*(y-0.75)
                    if lHorn > 0.03 && rHorn > 0.03 {
                        pts.append(Point3D(x:x*0.88, y:y*0.88, z:z*0.88))
                    }
                } else {
                    pts.append(Point3D(x:x*0.88, y:y*0.88, z:z*0.88))
                }
            }
        }

        // Devil horns
        if variant == .devilHorns {
            let hornStart = pts.count - (faceShare - (pts.count - (pts.count - faceShare + faceShare)))
            // Just add horn points directly
            var hornAdded = 0
            while hornAdded < extraShare {
                let side: Double = hornAdded < extraShare/2 ? -1 : 1
                let x = rng(&s)*2-1; let y = rng(&s)*2-1; let z = rng(&s)*2-1
                if x*x+y*y+z*z <= 1 {
                    pts.append(Point3D(x: x*0.12 + side*0.45, y: y*0.12 + 0.78, z: z*0.1 + 0.4))
                    hornAdded += 1
                }
            }
        }

        // --- EYES ---
        let eyeStart = pts.count
        while pts.count < eyeStart + eyeShare {
            let side: Double = pts.count - eyeStart < eyeShare/2 ? -1 : 1
            let eyeX = side * 0.28
            let eyeY: Double = variant == .pleading ? 0.10 : 0.18

            switch variant {
            case .heartEyes:
                // Heart-shaped eyes: use heart parametric
                let t = rng(&s) * 2 * Double.pi
                let hx = 16 * pow(sin(t), 3) / 17.0
                let hy = -(13*cos(t) - 5*cos(2*t) - 2*cos(3*t) - cos(4*t)) / 17.0
                pts.append(Point3D(x: hx*0.14 + eyeX, y: hy*0.14 + eyeY, z: rng(&s)*0.06 + 0.55))

            case .laughingCry:
                // Squinted/closed eyes: thin horizontal slit
                let ex = (rng(&s)*2-1)*0.12 + eyeX
                let ey = (rng(&s)*2-1)*0.02 + eyeY  // thin
                let ez = rng(&s)*0.04 + 0.55
                pts.append(Point3D(x:ex, y:ey, z:ez))

            case .winkKiss:
                // Left eye: normal; Right eye: closed slit
                if side < 0 {
                    let x = rng(&s)*2-1; let y = rng(&s)*2-1; let z = rng(&s)*2-1
                    if x*x+y*y+z*z <= 1 {
                        pts.append(Point3D(x:x*0.10+eyeX, y:y*0.10+eyeY, z:z*0.06+0.55))
                    }
                } else {
                    // wink: thin slit
                    pts.append(Point3D(x:(rng(&s)*2-1)*0.10+eyeX, y:(rng(&s)*2-1)*0.015+eyeY, z:rng(&s)*0.04+0.55))
                }

            case .sunglasses:
                // Horizontal bar across both eyes
                let lensX = (rng(&s)*2-1)*0.35  // spans both eyes
                let lensY = eyeY + (rng(&s)*2-1)*0.04
                pts.append(Point3D(x:lensX, y:lensY, z:rng(&s)*0.03+0.58))

            case .starEyes:
                // 6-point star per eye
                let starT = rng(&s) * Double.pi / 3  // 6 sectors
                let starR = 0.06 + rng(&s)*0.04
                pts.append(Point3D(x:cos(starT)*starR + eyeX, y:sin(starT)*starR + eyeY, z:rng(&s)*0.04+0.55))

            case .pleading:
                // Large round eyes
                let x=rng(&s)*2-1; let y=rng(&s)*2-1; let z=rng(&s)*2-1
                if x*x+y*y+z*z <= 1 {
                    pts.append(Point3D(x:x*0.15+eyeX, y:y*0.15+eyeY, z:z*0.07+0.55))
                }

            default:
                // Normal round eyes
                let x=rng(&s)*2-1; let y=rng(&s)*2-1; let z=rng(&s)*2-1
                if x*x+y*y+z*z <= 1 {
                    pts.append(Point3D(x:x*0.10+eyeX, y:y*0.10+eyeY, z:z*0.06+0.55))
                }
            }
        }

        // Sunglasses: skip duplicate eyes
        if variant == .sunglasses {
            // Eyes already done in lens sweep above, skip second pass
        }

        // --- MOUTH ---
        let mouthStart = pts.count
        while pts.count < mouthStart + mouthShare {
            switch variant {
            case .laughingCry, .crying:
                // Open mouth (bigger arc)
                let t = rng(&s) * Double.pi * 1.4 + Double.pi * (-0.2)
                let mx = cos(t) * 0.35
                let my = -0.28 - sin(t) * 0.18
                let mz = sqrt(max(0, 1 - mx*mx - my*my)) * 0.75
                pts.append(Point3D(x:mx, y:my, z:mz))

            case .angry:
                // Flat or slight frown
                let t = rng(&s) * Double.pi * 0.8 + Double.pi * 0.1
                let mx = cos(t) * 0.28
                let my = -0.18 + sin(t) * 0.06  // upward = frown
                let mz = sqrt(max(0, 1 - mx*mx - my*my)) * 0.78
                pts.append(Point3D(x:mx, y:my, z:mz))

            case .winkKiss:
                // Small kiss pout on one side
                let t = rng(&s) * Double.pi * 0.5 + Double.pi * 0.25
                let mx = cos(t) * 0.15 + 0.25  // right side
                let my = -0.22
                let mz = sqrt(max(0, 1 - mx*mx - my*my)) * 0.78
                pts.append(Point3D(x:mx, y:my, z:mz))

            default:
                // Standard smile arc
                let t = rng(&s) * Double.pi * 0.9 + Double.pi * 0.05
                let mx = cos(t) * 0.35
                let my = -0.18 - sin(t) * 0.14
                let mz = sqrt(max(0, 1 - mx*mx - my*my)) * 0.80
                pts.append(Point3D(x:mx, y:my, z:mz))
            }
        }

        // --- EXTRA FEATURES ---
        let extraStart = pts.count
        var extraCount = 0
        while extraCount < extraShare {
            switch variant {
            case .laughingCry, .crying:
                // Tears: vertical streaks below eyes
                let side: Double = extraCount < extraShare/2 ? -1 : 1
                let tx = side * (0.25 + (rng(&s)-0.5)*0.06)
                let ty = rng(&s) * (-0.35) + 0.05  // falling down
                let tz = sqrt(max(0, 1 - tx*tx - ty*ty)) * 0.82
                pts.append(Point3D(x:tx, y:ty, z:tz))

            case .angry:
                // Steam puffs above head
                let sx = (rng(&s)*2-1)*0.3
                let sy = 0.85 + rng(&s)*0.25
                let sz = (rng(&s)*2-1)*0.2
                pts.append(Point3D(x:sx, y:sy, z:sz))

            case .sunglasses:
                // Bridge of glasses
                let bx = (rng(&s)*2-1)*0.08
                let by = 0.18 + (rng(&s)-0.5)*0.02
                let bz = 0.60
                pts.append(Point3D(x:bx, y:by, z:bz))

            default:
                // Small cheek blush circles
                let side: Double = extraCount < extraShare/2 ? -1 : 1
                let cx = side * (0.45 + (rng(&s)-0.5)*0.05)
                let cy = 0.05 + (rng(&s)-0.5)*0.05
                let cz = sqrt(max(0, 1 - cx*cx - cy*cy)) * 0.85
                pts.append(Point3D(x:cx, y:cy, z:cz))
            }
            extraCount += 1
        }

        return pts
    }



    static func heart(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count + 42
        func inside(_ x: Double, _ y: Double) -> Bool {
            let x2=x*x, y2=y*y, v=x2+y2-1; return v*v*v - x2*y*y2 <= 0
        }
        func width(at y: Double) -> Double {
            var mx = 0.0
            for xi in stride(from: 0.0, through: 1.3, by: 0.01) { if inside(xi,y) { mx=xi } }
            return mx
        }
        while pts.count < count {
            let hy=rng(&s)*2.2-1.0; let w=width(at:hy); guard w > 0.01 else { continue }
            let ang=rng(&s)*2*Double.pi; let r=sqrt(rng(&s))*w
            let px=cos(ang)*r; let pz=sin(ang)*r
            if inside(abs(px), hy) { pts.append(Point3D(x:px*0.75, y:-hy*0.75, z:pz*0.7)) }
        }
        return pts
    }

    static func diamond(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+55
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if abs(x)+abs(y)+abs(z) <= 1 { pts.append(Point3D(x:x, y:y, z:z)) }
        }
        return pts
    }

    static func star(count: Int) -> [Point3D] {
        // 5-pointed star: outline-concentrated so silhouette reads clearly
        var pts: [Point3D] = []; var s = count+77
        let outlineShare = Int(Double(count)*0.72)
        let fillShare = count - outlineShare
        let h = Double.pi/5

        // Outline particles: concentrated near the star perimeter
        for _ in 0..<outlineShare {
            let t = rng(&s)*2*Double.pi
            let seg = t.truncatingRemainder(dividingBy: h*2)
            let eR = seg < h ? 1.0-0.6*(seg/h) : 0.4+0.6*((seg-h)/h)
            let inward = rng(&s)*0.12  // mostly on outline
            let r = eR * (1.0 - inward)
            let z = (rng(&s)*2-1)*0.12
            pts.append(Point3D(x:r*cos(t - .pi/2)*0.92, y:r*sin(t - .pi/2)*0.92, z:z))
        }

        // Light interior fill
        let fStart = pts.count
        while pts.count < fStart + fillShare {
            let t = rng(&s)*2*Double.pi
            let f = sqrt(rng(&s))*0.85
            let seg = t.truncatingRemainder(dividingBy: h*2)
            let eR = seg < h ? 1.0-0.6*(seg/h) : 0.4+0.6*((seg-h)/h)
            let r = eR*f
            let z = (rng(&s)*2-1)*0.10
            pts.append(Point3D(x:r*cos(t - .pi/2)*0.92, y:r*sin(t - .pi/2)*0.92, z:z))
        }
        return pts
    }

    static func infinityShape(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+33
        for _ in 0..<count {
            let t = rng(&s) * 2 * Double.pi
            let sinT = sin(t), cosT = cos(t)
            let denom = sinT*sinT + 1
            let x = 1.4 * cosT / denom
            let y = 1.4 * cosT * sinT / denom
            let th = rng(&s) * 0.18 - 0.09
            let z = (rng(&s)*2-1) * 0.12
            pts.append(Point3D(x: x, y: y + th, z: z))
        }
        return pts
    }

    static func animalBlob(count: Int) -> [Point3D] {
        // Animal face: large round head + two round ears (like a cat/bear/dog face)
        // Surface-based for clarity
        var pts: [Point3D] = []; var s = count+202
        let headShare = Int(Double(count)*0.65)
        let earShare = Int(Double(count)*0.35)

        // Head: front hemisphere surface
        while pts.count < headShare {
            var x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            let r2=x*x+y*y+z*z; guard r2 > 0.0001 else { continue }
            let r=sqrt(r2); x/=r; y/=r; z/=r
            guard z > -0.1 else { continue }
            pts.append(Point3D(x:x*0.85, y:y*0.85, z:z*0.85))
        }

        // Two round ears on top
        let eStart = pts.count
        while pts.count < eStart + earShare {
            let side: Double = pts.count - eStart < earShare/2 ? -1 : 1
            var x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            let r2=x*x+y*y+z*z; guard r2 > 0.0001 else { continue }
            let r=sqrt(r2); x/=r; y/=r; z/=r
            guard z > 0 else { continue }  // front only
            pts.append(Point3D(x:x*0.28 + side*0.55, y:y*0.28 + 0.82, z:z*0.2))
        }
        return pts
    }

    static func wavingPlane(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+303
        for _ in 0..<count {
            let x = rng(&s)*2-1; let y = rng(&s)*1.4-0.7
            let z = sin(x * Double.pi * 1.5) * 0.25 * ((x+1)/2)
            pts.append(Point3D(x:x, y:y, z:z))
        }
        return pts
    }

    static func fire(count: Int) -> [Point3D] {
        // Flame: multiple overlapping teardrop lobes, concentrated at base
        // Main flame + two side wisps = recognizable fire shape
        var pts: [Point3D] = []; var s = count+404
        let mainShare = Int(Double(count)*0.6)
        let leftShare = Int(Double(count)*0.2)
        let rightShare = count - mainShare - leftShare

        // Main flame lobe (tall center)
        while pts.count < mainShare {
            let t = rng(&s)  // 0=base, 1=tip
            let maxR = (1 - t*t) * 0.55  // parabolic taper
            let ang = rng(&s)*2*Double.pi
            let r = sqrt(rng(&s)) * maxR
            let x = cos(ang)*r; let z = sin(ang)*r*0.6
            let y = t*1.8 - 0.9  // -0.9 to 0.9 (base bottom)
            let jitter = (rng(&s)-0.5)*0.08*(1-t)
            pts.append(Point3D(x:x+jitter, y:y, z:z))
        }

        // Left wisp
        let lStart = pts.count
        while pts.count < lStart + leftShare {
            let t = rng(&s)
            let maxR = (1 - t*t) * 0.28
            let ang = rng(&s)*2*Double.pi
            let r = sqrt(rng(&s)) * maxR
            let y = t*1.2 - 0.7 + sin(t*3)*0.1
            pts.append(Point3D(x: r*cos(ang)-0.35, y: y, z: r*sin(ang)*0.4))
        }

        // Right wisp
        let rStart = pts.count
        while pts.count < rStart + rightShare {
            let t = rng(&s)
            let maxR = (1 - t*t) * 0.28
            let ang = rng(&s)*2*Double.pi
            let r = sqrt(rng(&s)) * maxR
            let y = t*1.1 - 0.65 + sin(t*2.5)*0.12
            pts.append(Point3D(x: r*cos(ang)+0.38, y: y, z: r*sin(ang)*0.4))
        }
        return pts
    }

    static func crescent(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+505
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            let outer = x*x+y*y+z*z
            let cut = (x-0.45)*(x-0.45) + y*y + z*z
            if outer <= 1.0 && cut > 0.62 { pts.append(Point3D(x:x*0.9, y:y*0.9, z:z*0.5)) }
        }
        return pts
    }

    static func cloud(count: Int) -> [Point3D] {
        let centers: [(Double,Double,Double,Double)] = [(0,0,0,0.6),(-0.55,-0.1,0,0.45),(0.55,-0.1,0,0.45),(0,0.35,0,0.4)]
        var pts: [Point3D] = []; var s = count+606
        while pts.count < count {
            let (cx,cy,cz,cr) = centers[Int(rng(&s)*4)]
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x+y*y+z*z <= 1 { pts.append(Point3D(x:(x*cr+cx)*0.9, y:(y*cr+cy)*0.9, z:z*cr*0.5+cz)) }
        }
        return pts
    }

    static func disc(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+707
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x+z*z <= 1 && abs(y) <= 0.35 { pts.append(Point3D(x:x*0.9, y:y, z:z*0.9)) }
        }
        return pts
    }

    static func cone(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+808
        while pts.count < count {
            let y = rng(&s)*2-1; let maxR = (1-y)*0.5
            let x=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x+z*z <= maxR*maxR { pts.append(Point3D(x:x, y:y, z:z)) }
        }
        return pts
    }

    static func ribbedSphere(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+909
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            guard x*x+y*y+z*z <= 1 else { continue }
            let theta = atan2(z, x)
            let rib = 1 + cos(theta*8)*0.08
            if x*x+y*y+z*z <= rib*rib { pts.append(Point3D(x:x*0.85, y:y*0.95, z:z*0.85)) }
        }
        return pts
    }

    static func clover(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1010
        let offsets: [(Double,Double)] = [(0,-0.5),(0,0.5),(-0.5,0),(0.5,0)]
        let perLobe = count / 4
        for (ox,oy) in offsets {
            var lobe = 0
            while lobe < perLobe && pts.count < count {
                let x=rng(&s)*2-1, y=rng(&s)*2-1
                let x2=x*x, y2=y*y, v=x2+y2-1
                if v*v*v - x2*y*y2 <= 0 {
                    pts.append(Point3D(x:x*0.45+ox, y:y*0.45+oy, z:(rng(&s)*2-1)*0.3))
                    lobe += 1
                }
            }
        }
        return pts
    }

    static func musicNote(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1111
        let headShare = Int(Double(count)*0.5); let stemShare = Int(Double(count)*0.35)
        let flagShare = count - headShare - stemShare
        while pts.count < headShare {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x/1.2+y*y/0.6+z*z/0.5 <= 1 { pts.append(Point3D(x:x*0.3-0.3, y:y*0.2-0.65, z:z*0.2)) }
        }
        let sStart = pts.count
        while pts.count < sStart+stemShare {
            pts.append(Point3D(x:(rng(&s)-0.5)*0.06, y:rng(&s)*1.4-0.65, z:(rng(&s)-0.5)*0.06))
        }
        let fStart = pts.count
        while pts.count < fStart+flagShare {
            let t=rng(&s)
            pts.append(Point3D(x:sin(t*Double.pi)*0.5, y:0.75-t*0.4+sin(t*Double.pi)*0.2, z:(rng(&s)-0.5)*0.08))
        }
        return pts
    }

    static func arc(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1212
        for _ in 0..<count {
            let t = rng(&s) * Double.pi
            let r = 0.7 + rng(&s) * 0.5
            pts.append(Point3D(x:cos(t)*r, y:sin(t)*r-0.2, z:(rng(&s)*2-1)*0.15))
        }
        return pts
    }

    static func bolt(count: Int) -> [Point3D] {
        let segs: [(Double,Double,Double,Double)] = [(0.1,0.9,0.0,0.3),(0.0,0.3,0.15,0.0),(0.15,0.0,-0.1,-0.9)]
        var pts: [Point3D] = []; var s = count+1313; let per = count/segs.count
        for (x1,y1,x2,y2) in segs {
            var added = 0
            while added < per {
                let t=rng(&s)
                pts.append(Point3D(x:x1+(x2-x1)*t+(rng(&s)-0.5)*0.08, y:y1+(y2-y1)*t+(rng(&s)-0.5)*0.08, z:(rng(&s)*2-1)*0.1))
                added += 1
            }
        }
        return pts
    }

    static func snowflake(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1414; let arms = 6; let per = count/arms
        for arm in 0..<arms {
            let base = Double(arm) * (2*Double.pi/6)
            var added = 0
            while added < per {
                let t=rng(&s); let r=t*0.95
                let branchLen = rng(&s) < 0.3 ? rng(&s)*0.3 : 0.0
                let bAngle = base + (rng(&s)<0.5 ? 1:-1) * Double.pi/3
                let px=cos(base)*r+cos(bAngle)*branchLen
                let py=sin(base)*r+sin(bAngle)*branchLen
                pts.append(Point3D(x:px+rng(&s)*0.03, y:py+rng(&s)*0.03, z:(rng(&s)*2-1)*0.05))
                added += 1
            }
        }
        return pts
    }

    static func elongatedSphere(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1515
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x/0.6+y*y/1.3+z*z/0.5 <= 1 { pts.append(Point3D(x:x, y:y, z:z)) }
        }
        return pts
    }

    static func globe(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1616
        while pts.count < count {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            guard x*x+y*y+z*z <= 1 else { continue }
            let lat = asin(max(-1,min(1,y)))
            let lon = atan2(z, x)
            if abs(sin(lat*6)) < 0.15 || abs(sin(lon*8)) < 0.12 || rng(&s) < 0.35 {
                pts.append(Point3D(x:x*0.9, y:y*0.9, z:z*0.9))
            }
        }
        return pts
    }

    static func flower(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1717; let petals=5
        let petalShare = Int(Double(count)*0.8); let per=petalShare/petals
        for p in 0..<petals {
            let a = Double(p)*(2*Double.pi/5); let cx=cos(a)*0.6, cy=sin(a)*0.6
            var added=0
            while added < per {
                let x=rng(&s)*2-1, y=rng(&s)*2-1
                if x*x+y*y<=1 { pts.append(Point3D(x:x*0.35+cx, y:y*0.35+cy, z:(rng(&s)*2-1)*0.2)); added+=1 }
            }
        }
        let cStart=pts.count; let centerShare=count-petalShare
        while pts.count < cStart+centerShare {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            if x*x+y*y+z*z<=1 { pts.append(Point3D(x:x*0.22, y:y*0.22, z:z*0.22)) }
        }
        return pts
    }

    static func wave(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+1818
        for _ in 0..<count {
            let x=rng(&s)*2-1, z=rng(&s)*2-1
            let y=sin((x+1)*Double.pi*1.5)*0.4 + sin((z+1)*Double.pi*0.8)*0.2
            pts.append(Point3D(x:x, y:y+(rng(&s)-0.5)*0.1, z:z*0.8))
        }
        return pts
    }



    static func skull(count: Int) -> [Point3D] {
        var pts: [Point3D] = []; var s = count+101
        let craniumShare = Int(Double(count) * 0.65)
        let jawShare = Int(Double(count) * 0.25)
        let teethShare = count - craniumShare - jawShare
        while pts.count < craniumShare {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            guard x*x+y*y+z*z <= 1 else { continue }
            let sy = y * 1.1
            let lEye = (x+0.35)*(x+0.35) + (sy-0.15)*(sy-0.15) + z*z
            let rEye = (x-0.35)*(x-0.35) + (sy-0.15)*(sy-0.15) + z*z
            let nose = x*x + (sy+0.1)*(sy+0.1)*2 + z*z
            if lEye > 0.08 && rEye > 0.08 && nose > 0.04 && sy > -0.2 {
                pts.append(Point3D(x: x*0.85, y: sy*0.85, z: z*0.75))
            }
        }
        let jawStart = pts.count
        while pts.count < jawStart + jawShare {
            let x=rng(&s)*2-1, y=rng(&s)*2-1, z=rng(&s)*2-1
            guard x*x + y*y*4 + z*z <= 1 else { continue }
            let sy = -0.5 - abs(y)*0.4
            pts.append(Point3D(x: x*0.7, y: sy, z: z*0.6))
        }
        let teethStart = pts.count
        while pts.count < teethStart + teethShare {
            let ti = Int(rng(&s) * 6)
            let ta = (Double(ti) - 2.5) / 5.0 * Double.pi * 0.6
            let tx = sin(ta) * 0.55; let tz = cos(ta) * 0.35 - 0.2
            let ty = -0.72 - rng(&s) * 0.15
            pts.append(Point3D(x: tx+(rng(&s)-0.5)*0.04, y: ty, z: tz+(rng(&s)-0.5)*0.04))
        }
        return pts
    }
}
