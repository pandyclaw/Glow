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
    
    // Fill the entire heart area with points (not just outline)
    private func heartFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        // Use seeded random for determinism per count
        var rng = count
        func nextR() -> Double {
            rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff
            return Double(rng) / Double(0x7fffffff)
        }
        // Heart test: parametric heart at point
        func isInsideHeart(_ x: Double, _ y: Double) -> Bool {
            // (x^2 + y^2 - 1)^3 - x^2*y^3 <= 0
            let x2 = x * x, y2 = y * y
            let v = x2 + y2 - 1
            return v * v * v - x2 * y * y2 <= 0
        }
        while pts.count < count {
            let x = nextR() * 2.4 - 1.2
            let y = nextR() * 2.4 - 1.2
            // Transform: heart formula uses y inverted, scaled
            let hx = x * 0.9
            let hy = -(y * 0.75 - 0.2)
            if isInsideHeart(hx, hy) {
                pts.append(CGPoint(x: x * 0.9, y: y * 0.9))
            }
        }
        return pts
    }
    
    private func circleFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let a = nextR() * 2 * .pi
            let r = sqrt(nextR()) * 0.9
            pts.append(CGPoint(x: r * cos(a), y: r * sin(a)))
        }
        return pts
    }
    
    private func starFilled(count: Int) -> [CGPoint] {
        // Star outline with some fill
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        for _ in 0..<count {
            let a = nextR() * 2 * .pi - .pi / 2
            let maxR = 0.3 + 0.7 * abs(cos(2.5 * (a + .pi / 2)))
            let r = sqrt(nextR()) * maxR
            pts.append(CGPoint(x: r * cos(a), y: r * sin(a)))
        }
        return pts
    }
    
    private func diamondFilled(count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var rng = count
        func nextR() -> Double { rng = (rng &* 1103515245 &+ 12345) & 0x7fffffff; return Double(rng) / Double(0x7fffffff) }
        while pts.count < count {
            let x = nextR() * 2 - 1
            let y = nextR() * 2 - 1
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
            let d = 1 + sin(t) * sin(t)
            let spread = 0.7 + nextR() * 0.6
            pts.append(CGPoint(x: cos(t) / d * 1.5 * spread, y: sin(t) * cos(t) / d * 1.5 * spread))
        }
        return pts
    }
}
