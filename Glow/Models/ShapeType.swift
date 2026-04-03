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
    
    /// Returns offset points centered at (0,0) in range roughly -1...1
    func formationPoints(count: Int) -> [CGPoint] {
        switch self {
        case .heart: return heartPoints(count: count)
        case .circle: return circlePoints(count: count)
        case .star: return starPoints(count: count)
        case .diamond: return diamondPoints(count: count)
        case .infinity: return infinityPoints(count: count)
        }
    }
    
    private func heartPoints(count: Int) -> [CGPoint] {
        // Parametric heart: evenly spaced around the curve
        (0..<count).map { i in
            let t = Double(i) / Double(count) * 2 * .pi
            let x = 16 * pow(sin(t), 3)
            let y = -(13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t))
            // Normalize to -1...1 range (heart x range is -16...16, y roughly -17...15)
            return CGPoint(x: x / 17.0, y: y / 17.0)
        }
    }
    
    private func circlePoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let a = Double(i) / Double(count) * 2 * .pi
            return CGPoint(x: cos(a), y: sin(a))
        }
    }
    
    private func starPoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let a = Double(i) / Double(count) * 2 * .pi - .pi / 2
            let r: Double = i % 2 == 0 ? 1.0 : 0.45
            return CGPoint(x: r * cos(a), y: r * sin(a))
        }
    }
    
    private func diamondPoints(count: Int) -> [CGPoint] {
        let corners: [CGPoint] = [
            CGPoint(x: 0, y: -1), CGPoint(x: 1, y: 0),
            CGPoint(x: 0, y: 1), CGPoint(x: -1, y: 0)
        ]
        return (0..<count).map { i in
            let seg = Double(i) / Double(count) * 4
            let si = Int(seg) % 4
            let frac = seg - Double(si)
            let from = corners[si], to = corners[(si+1)%4]
            return CGPoint(x: from.x + (to.x - from.x) * frac, y: from.y + (to.y - from.y) * frac)
        }
    }
    
    private func infinityPoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let t = Double(i) / Double(count) * 2 * .pi
            let d = 1 + sin(t) * sin(t)
            return CGPoint(x: cos(t) / d * 1.5, y: sin(t) * cos(t) / d * 1.5)
        }
    }
}
