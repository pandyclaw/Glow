import SwiftUI

struct Blob: Identifiable {
    let id: Int
    var position: CGPoint
    var radius: CGFloat
    var baseRadius: CGFloat
    var color: Color
    var velocity: CGPoint

    // Organic movement parameters (unique per blob)
    var phaseX: Double
    var phaseY: Double
    var frequencyX: Double
    var frequencyY: Double
    var amplitudeX: Double
    var amplitudeY: Double

    // Target position for shape formation
    var targetPosition: CGPoint?

    init(id: Int, in size: CGSize, color: Color) {
        self.id = id
        self.color = color
        self.baseRadius = CGFloat.random(in: 40...70)
        self.radius = baseRadius
        self.position = CGPoint(
            x: CGFloat.random(in: size.width * 0.2...size.width * 0.8),
            y: CGFloat.random(in: size.height * 0.2...size.height * 0.8)
        )
        self.velocity = .zero

        // Randomize organic movement
        self.phaseX = Double.random(in: 0...(.pi * 2))
        self.phaseY = Double.random(in: 0...(.pi * 2))
        self.frequencyX = Double.random(in: 0.3...0.8)
        self.frequencyY = Double.random(in: 0.3...0.8)
        self.amplitudeX = Double.random(in: 30...80)
        self.amplitudeY = Double.random(in: 30...80)
    }

    var center: CGPoint { position }
}
