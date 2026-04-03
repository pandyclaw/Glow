import SwiftUI

struct Point3D {
    var x: Double
    var y: Double  
    var z: Double
}

enum ShapeType: String, CaseIterable, Identifiable, Codable {
    case heart, circle, star, diamond, infinity
    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
    var iconName: String {
        switch self {
        case .heart: return "heart.fill"
        case .circle: return "circle.fill"
        case .star: return "star.fill"
        case .diamond: return "diamond.fill"
        case .infinity: return "infinity"
        }
    }
    
    func formationPoints3D(count: Int) -> [Point3D] {
        switch self {
        case .heart: return heartVolume(count: count)
        case .circle: return sphereVolume(count: count)
        case .star: return starVolume(count: count)
        case .diamond: return diamondVolume(count: count)
        case .infinity: return infinityVolume(count: count)
        }
    }
    
    // Keep 2D for compatibility
    func formationPoints(count: Int) -> [CGPoint] {
        formationPoints3D(count: count).map { CGPoint(x: $0.x, y: $0.y) }
    }
    
    private func rng(_ seed: inout Int) -> Double {
        seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
        return Double(seed) / Double(0x7fffffff)
    }
    
    private func heartVolume(count: Int) -> [Point3D] {
        var pts: [Point3D] = []
        var seed = count + 42
        func insideHeart(_ x: Double, _ y: Double) -> Bool {
            let x2 = x*x, y2 = y*y, v = x2+y2-1
            return v*v*v - x2*y*y2 <= 0
        }
        while pts.count < count {
            let x = rng(&seed) * 2.6 - 1.3
            let y = rng(&seed) * 2.5 - 1.2
            if insideHeart(x * 0.9, -(y * 0.75 - 0.2)) {
                // Z based on distance from edge (thicker in center)
                let hx = x * 0.9, hy = -(y * 0.75 - 0.2)
                let x2 = hx*hx, y2 = hy*hy, v = x2+y2-1
                let distFromEdge = -(v*v*v - x2*hy*y2)
                let maxThickness = sqrt(min(1, distFromEdge * 3))
                let z = (rng(&seed) * 2 - 1) * maxThickness
                pts.append(Point3D(x: x * 0.75, y: y * 0.75, z: z))
            }
        }
        return pts
    }
    
    private func sphereVolume(count: Int) -> [Point3D] {
        var pts: [Point3D] = []
        var seed = count + 99
        // Uniform distribution on sphere surface + some interior
        for _ in 0..<count {
            // Random point in sphere using rejection
            var x: Double, y: Double, z: Double
            repeat {
                x = rng(&seed) * 2 - 1
                y = rng(&seed) * 2 - 1
                z = rng(&seed) * 2 - 1
            } while x*x + y*y + z*z > 1
            pts.append(Point3D(x: x * 0.9, y: y * 0.9, z: z * 0.9))
        }
        return pts
    }
    
    private func starVolume(count: Int) -> [Point3D] {
        var pts: [Point3D] = []
        var seed = count + 77
        for _ in 0..<count {
            let t = rng(&seed) * 2 * .pi
            let f = sqrt(rng(&seed))
            let spikes = 5.0, halfSpike = Double.pi / spikes
            let seg = t.truncatingRemainder(dividingBy: halfSpike * 2)
            let edgeR = seg < halfSpike ? 1.0 - 0.6*(seg/halfSpike) : 0.4 + 0.6*((seg-halfSpike)/halfSpike)
            let r = edgeR * f
            let x = r * cos(t - .pi/2)
            let y = r * sin(t - .pi/2)
            let maxZ = sqrt(max(0, 1 - (r/edgeR) * (r/edgeR))) * 0.5
            let z = (rng(&seed) * 2 - 1) * maxZ
            pts.append(Point3D(x: x, y: y, z: z))
        }
        return pts
    }
    
    private func diamondVolume(count: Int) -> [Point3D] {
        // 3D octahedron
        var pts: [Point3D] = []
        var seed = count + 55
        while pts.count < count {
            let x = rng(&seed)*2-1, y = rng(&seed)*2-1, z = rng(&seed)*2-1
            if abs(x)+abs(y)+abs(z) <= 1 { pts.append(Point3D(x: x, y: y, z: z)) }
        }
        return pts
    }
    
    private func infinityVolume(count: Int) -> [Point3D] {
        var pts: [Point3D] = []
        var seed = count + 33
        for _ in 0..<count {
            let t = rng(&seed) * 2 * .pi
            let f = sqrt(rng(&seed))
            let d = 1 + sin(t)*sin(t)
            let x = cos(t)/d * 1.5 * f
            let y = sin(t)*cos(t)/d * 1.5 * f
            let z = (rng(&seed) * 2 - 1) * 0.4
            pts.append(Point3D(x: x, y: y, z: z))
        }
        return pts
    }
}
