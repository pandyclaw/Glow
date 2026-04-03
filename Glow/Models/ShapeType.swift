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
        // Implicit heart: (x^2 + y^2 - 1)^3 - x^2 * y^3 <= 0
        // x in [-1.3, 1.3], y in [-1.2, 1.3] (y UP)
        // Output: normalized so heart fits in -1...1
        var pts: [CGPoint] = []
        var rng = count + 42
        func nextR() -> Double {
            rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff
            return Double(rng) / Double(0x7fffffff)
        }
        func insideHeart(_ x: Double, _ y: Double) -> Bool {
            let x2 = x * x, y2 = y * y
            let v = x2 + y2 - 1
            return v * v * v - x2 * y * y2 <= 0
        }
        while pts.count < count {
            // Sample in heart's bounding box
            let x = nextR() * 2.6 - 1.3  // -1.3 to 1.3
            let y = nextR() * 2.5 - 1.2  // -1.2 to 1.3
            if insideHeart(x, y) {
                // Output: x stays, y inverted (screen y is down)
                // Scale to fit in -1...1 range
                pts.append(CGPoint(x: x * 0.75, y: -y * 0.75))
            }
        }
        return pts
    }
    
    private func circleFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let a = nextR() * 2 * .pi; let r = sqrt(nextR()) * 0.95
            pts.append(CGPoint(x: r * cos(a), y: r * sin(a)))
        }
        return pts
    }
    
    private func starFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let t = nextR() * 2 * .pi; let f = sqrt(nextR())
            let spikes = 5.0; let halfSpike = .pi / spikes
            let seg = t.truncatingRemainder(dividingBy: halfSpike * 2)
            let edgeR = seg < halfSpike ? 1.0 - 0.6 * (seg / halfSpike) : 0.4 + 0.6 * ((seg - halfSpike) / halfSpike)
            let r = edgeR * f
            pts.append(CGPoint(x: r * cos(t - .pi/2), y: r * sin(t - .pi/2)))
        }
        return pts
    }
    
    private func diamondFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        while pts.count < count { let x = nextR()*2-1; let y = nextR()*2-1; if abs(x)+abs(y)<=1 { pts.append(CGPoint(x:x,y:y)) } }
        return pts
    }
    
    private func infinityFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let t = nextR() * 2 * .pi; let f = sqrt(nextR())
            let d = 1 + sin(t)*sin(t)
            pts.append(CGPoint(x: cos(t)/d*1.5*f, y: sin(t)*cos(t)/d*1.5*f))
        }
        return pts
    }
}
