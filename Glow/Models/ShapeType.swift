import SwiftUI

enum ShapeType: String, CaseIterable, Identifiable, Codable {
    case heart, circle, star, diamond, infinity

    var id: String { rawValue }

    var displayName: String {
        rawValue.capitalized
    }

    var iconName: String {
        switch self {
        case .heart:    return "heart.fill"
        case .circle:   return "circle.fill"
        case .star:     return "star.fill"
        case .diamond:  return "diamond.fill"
        case .infinity: return "infinity"
        }
    }

    /// Returns normalized points (0...1 range) that outline the shape.
    /// Used to position blobs when forming the shape.
    func formationPoints(count: Int) -> [CGPoint] {
        switch self {
        case .heart:    return heartPoints(count: count)
        case .circle:   return circlePoints(count: count)
        case .star:     return starPoints(count: count)
        case .diamond:  return diamondPoints(count: count)
        case .infinity: return infinityPoints(count: count)
        }
    }

    private func heartPoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let t = Double(i) / Double(count) * 2 * .pi
            // Parametric heart curve
            let x = 16 * pow(sin(t), 3)
            let y = -(13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t))
            return CGPoint(
                x: 0.5 + x / 40.0,
                y: 0.5 + y / 40.0
            )
        }
    }

    private func circlePoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let angle = Double(i) / Double(count) * 2 * .pi
            return CGPoint(
                x: 0.5 + 0.3 * cos(angle),
                y: 0.5 + 0.3 * sin(angle)
            )
        }
    }

    private func starPoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let angle = Double(i) / Double(count) * 2 * .pi - .pi / 2
            let radius: Double = i % 2 == 0 ? 0.3 : 0.15
            return CGPoint(
                x: 0.5 + radius * cos(angle),
                y: 0.5 + radius * sin(angle)
            )
        }
    }

    private func diamondPoints(count: Int) -> [CGPoint] {
        let corners: [CGPoint] = [
            CGPoint(x: 0.5, y: 0.2),  // top
            CGPoint(x: 0.8, y: 0.5),  // right
            CGPoint(x: 0.5, y: 0.8),  // bottom
            CGPoint(x: 0.2, y: 0.5)   // left
        ]
        return (0..<count).map { i in
            let segment = Double(i) / Double(count) * 4
            let segIndex = Int(segment) % 4
            let fraction = segment - Double(segIndex)
            let from = corners[segIndex]
            let to = corners[(segIndex + 1) % 4]
            return CGPoint(
                x: from.x + (to.x - from.x) * fraction,
                y: from.y + (to.y - from.y) * fraction
            )
        }
    }

    private func infinityPoints(count: Int) -> [CGPoint] {
        (0..<count).map { i in
            let t = Double(i) / Double(count) * 2 * .pi
            // Lemniscate of Bernoulli
            let scale = 0.3
            let denom = 1 + sin(t) * sin(t)
            let x = scale * cos(t) / denom
            let y = scale * sin(t) * cos(t) / denom
            return CGPoint(x: 0.5 + x, y: 0.5 + y)
        }
    }
}
