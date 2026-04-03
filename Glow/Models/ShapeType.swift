import SwiftUI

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
    
    func formationPoints(count: Int) -> [CGPoint] {
        switch self {
        case .heart: return heartFilled(count: count)
        case .circle: return circleFilled(count: count)
        case .star: return starFilled(count: count)
        case .diamond: return diamondFilled(count: count)
        case .infinity: return infinityFilled(count: count)
        }
    }
    
    private func heartFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count + 42
        func nextR() -> Double {
            rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff
            return Double(rng) / Double(0x7fffffff)
        }
        
        // Use parametric heart to generate filled points:
        // Pick random angle t, random fill factor f (0=center, 1=edge)
        // Position = center + (heartPoint(t) - center) * f
        // This guarantees all points are inside the heart
        for _ in 0..<count {
            let t = nextR() * 2 * .pi
            let fillFactor = sqrt(nextR())  // sqrt for uniform area distribution
            
            // Parametric heart (same as Apple SF Symbol heart)
            let hx = 16 * pow(sin(t), 3)
            let hy = -(13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t))
            
            // Normalize to -1...1
            let nx = hx / 17.0
            let ny = hy / 17.0
            
            // Fill: scale from center (0,0) to edge by fillFactor
            pts.append(CGPoint(x: nx * fillFactor, y: ny * fillFactor))
        }
        return pts
    }
    
    private func circleFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let a = nextR() * 2 * .pi
            let r = sqrt(nextR()) * 0.95
            pts.append(CGPoint(x: r * cos(a), y: r * sin(a)))
        }
        return pts
    }
    
    private func starFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let t = nextR() * 2 * .pi
            let f = sqrt(nextR())
            let outerR = 1.0
            let innerR = 0.4
            let spikes = 5.0
            let angle = t
            let halfSpike = .pi / spikes
            let segment = angle.truncatingRemainder(dividingBy: halfSpike * 2)
            let edgeR = segment < halfSpike
                ? outerR - (outerR - innerR) * (segment / halfSpike)
                : innerR + (outerR - innerR) * ((segment - halfSpike) / halfSpike)
            let r = edgeR * f
            pts.append(CGPoint(x: r * cos(angle - .pi/2), y: r * sin(angle - .pi/2)))
        }
        return pts
    }
    
    private func diamondFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        while pts.count < count {
            let x = nextR() * 2 - 1; let y = nextR() * 2 - 1
            if abs(x) + abs(y) <= 1 { pts.append(CGPoint(x: x, y: y)) }
        }
        return pts
    }
    
    private func infinityFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let t = nextR() * 2 * .pi
            let f = sqrt(nextR())
            let d = 1 + sin(t) * sin(t)
            pts.append(CGPoint(x: cos(t) / d * 1.5 * f, y: sin(t) * cos(t) / d * 1.5 * f))
        }
        return pts
    }
}
