import SwiftUI

// MARK: - EmojiParticlePreview
// Live 2D particle preview of the 3D emoji animation
// Shows spinning dots in the emoji's shape + colors

struct EmojiParticlePreview: View {
    let emoji: String
    let rotationSpeed: Double
    @State private var rotation: Double = 0
    @State private var points: [PreviewParticle] = []
    @State private var appeared = false

    struct PreviewParticle: Identifiable {
        let id: Int
        let normX: Double  // -1...1
        let normY: Double
        let normZ: Double
        let colorOffset: Double
    }

    var body: some View {
        let mapping = EmojiMapper.map(emoji)
        let primary = mapping.palette.primary
        let secondary = mapping.palette.secondary

        return ZStack {
            // Background glow
            Circle()
                .fill(RadialGradient(
                    colors: [primary.opacity(0.15), .clear],
                    center: .center, startRadius: 0, endRadius: 80))
                .frame(width: 200, height: 200)
                .blur(radius: 20)

            // Emoji at center (small, behind particles)
            Text(emoji)
                .font(.system(size: 28))
                .opacity(0.3)
                .scaleEffect(0.7)

            // Particles (Canvas for performance)
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate * rotationSpeed * 0.5
                Canvas { ctx, size in
                    let cx = size.width / 2, cy = size.height / 2
                    let scale = min(size.width, size.height) * 0.38
                    let cosA = cos(t), sinA = sin(t)

                    for p in points {
                        // Rotate around Y axis
                        let rx = p.normX * cosA - p.normZ * sinA
                        let rz = p.normX * sinA + p.normZ * cosA
                        let ry = p.normY

                        // Sort approximation: z depth
                        let depth = (rz + 1.5) / 3.0
                        let screenX = cx + rx * scale
                        let screenY = cy + ry * scale
                        let radius = 1.5 + depth * 2.5
                        let alpha = appeared ? (0.3 + depth * 0.7) : 0

                        let t01 = p.colorOffset
                        let r = primary.components.red + (secondary.components.red - primary.components.red) * t01
                        let g = primary.components.green + (secondary.components.green - primary.components.green) * t01
                        let b = primary.components.blue + (secondary.components.blue - primary.components.blue) * t01
                        let color = Color(red: r, green: g, blue: b).opacity(alpha)

                        ctx.fill(Path(ellipseIn: CGRect(
                            x: screenX - radius, y: screenY - radius,
                            width: radius*2, height: radius*2)),
                            with: .color(color))
                    }
                }
            }
            .frame(width: 240, height: 240)
        }
        .onAppear {
            let mapping = EmojiMapper.map(emoji)
            let pts = ShapeLibrary.points(for: mapping.shape, count: 300, faceVariant: mapping.faceVariant)
            points = pts.enumerated().map { i, p in
                PreviewParticle(id: i, normX: p.x, normY: p.y, normZ: p.z,
                                colorOffset: Double(i) / Double(pts.count))
            }
            withAnimation(.easeIn(duration: 0.6)) { appeared = true }
        }
        .onChange(of: emoji) { _, _ in
            appeared = false
            let mapping = EmojiMapper.map(emoji)
            let pts = ShapeLibrary.points(for: mapping.shape, count: 300, faceVariant: mapping.faceVariant)
            points = pts.enumerated().map { i, p in
                PreviewParticle(id: i, normX: p.x, normY: p.y, normZ: p.z,
                                colorOffset: Double(i) / Double(pts.count))
            }
            withAnimation(.easeIn(duration: 0.5)) { appeared = true }
        }
    }
}

private extension Color {
    var components: (red: Double, green: Double, blue: Double) {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }
}
