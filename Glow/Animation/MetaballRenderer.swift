import SwiftUI

/// Single-pass renderer for metaballs, ripples, particles, and glass highlights.
/// Everything drawn in ONE Canvas to avoid multiple render passes.
struct MetaballRenderer: View {
    let blobs: [Blob]
    let ripples: [Ripple]
    let particles: [Particle]
    let theme: ColorTheme
    let particlesEnabled: Bool

    var body: some View {
        Canvas { context, size in
            // 1. Draw metaball blobs with radial gradients (soft edges without blur)
            for blob in blobs {
                let center = blob.position
                let r = blob.radius * 1.5
                let rect = CGRect(
                    x: center.x - r,
                    y: center.y - r,
                    width: r * 2,
                    height: r * 2
                )
                let gradient = Gradient(stops: [
                    .init(color: blob.color.opacity(0.9), location: 0),
                    .init(color: blob.color.opacity(0.7), location: 0.4),
                    .init(color: blob.color.opacity(0.15), location: 0.75),
                    .init(color: blob.color.opacity(0), location: 1.0),
                ])
                context.fill(
                    Circle().path(in: rect),
                    with: .radialGradient(
                        gradient,
                        center: center,
                        startRadius: 0,
                        endRadius: r
                    )
                )
            }

            // 2. Glass highlights (drawn on top of blobs)
            for blob in blobs {
                let highlightRect = CGRect(
                    x: blob.position.x - blob.radius * 0.4,
                    y: blob.position.y - blob.radius * 0.6,
                    width: blob.radius * 0.8,
                    height: blob.radius * 0.5
                )
                context.fill(
                    Ellipse().path(in: highlightRect),
                    with: .color(.white.opacity(0.12))
                )
                // Edge glow
                let edgeRect = CGRect(
                    x: blob.position.x - blob.radius,
                    y: blob.position.y - blob.radius,
                    width: blob.radius * 2,
                    height: blob.radius * 2
                )
                context.stroke(
                    Circle().path(in: edgeRect),
                    with: .color(.white.opacity(0.06)),
                    lineWidth: 1.5
                )
            }

            // 3. Ripples
            for ripple in ripples {
                let rect = CGRect(
                    x: ripple.center.x - ripple.radius,
                    y: ripple.center.y - ripple.radius,
                    width: ripple.radius * 2,
                    height: ripple.radius * 2
                )
                context.stroke(
                    Circle().path(in: rect),
                    with: .color(ripple.color.opacity(ripple.opacity)),
                    lineWidth: 2
                )
            }

            // 4. Particles
            if particlesEnabled {
                for particle in particles {
                    var ctx = context
                    ctx.opacity = particle.life
                    let rect = CGRect(
                        x: particle.position.x - particle.size / 2,
                        y: particle.position.y - particle.size / 2,
                        width: particle.size,
                        height: particle.size
                    )
                    ctx.rotate(by: .radians(particle.rotation))
                    ctx.fill(
                        Circle().path(in: rect),
                        with: .color(particle.color)
                    )
                }
            }
        }
        .blur(radius: 15)
        .contrast(2.5)
        .brightness(0.05)
        .drawingGroup()
        .allowsHitTesting(false)
    }
}
