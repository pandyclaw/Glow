import SwiftUI

/// Renders the metaball effect using blurred circles + contrast threshold.
/// This is GPU-accelerated and avoids per-pixel CPU work.
struct MetaballRenderer: View {
    let blobs: [Blob]
    let ripples: [BlobEngine.Ripple]
    let particles: [BlobEngine.Particle]
    let theme: ColorTheme
    let particlesEnabled: Bool

    var body: some View {
        ZStack {
            // Layer 1: Metaball blobs (blur + threshold trick)
            metaballLayer

            // Layer 2: Ripple effects
            rippleLayer

            // Layer 3: Particles
            if particlesEnabled {
                particleLayer
            }
        }
    }

    private var metaballLayer: some View {
        Canvas { context, size in
            for blob in blobs {
                let rect = CGRect(
                    x: blob.position.x - blob.radius * 1.5,
                    y: blob.position.y - blob.radius * 1.5,
                    width: blob.radius * 3,
                    height: blob.radius * 3
                )
                context.fill(
                    Circle().path(in: rect),
                    with: .color(blob.color.opacity(0.85))
                )
            }
        }
        .blur(radius: 30)
        .contrast(3.5)
        .brightness(0.05)
        .blur(radius: 2) // smooth edges after threshold
        .compositingGroup()
    }

    private var rippleLayer: some View {
        Canvas { context, size in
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
        }
        .allowsHitTesting(false)
    }

    private var particleLayer: some View {
        Canvas { context, size in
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
        .allowsHitTesting(false)
    }
}

/// Frosted glass overlay on top of the metaballs
struct GlassOverlay: View {
    let blobs: [Blob]

    var body: some View {
        Canvas { context, size in
            for blob in blobs {
                let rect = CGRect(
                    x: blob.position.x - blob.radius,
                    y: blob.position.y - blob.radius,
                    width: blob.radius * 2,
                    height: blob.radius * 2
                )
                // Glass highlight — small bright spot offset toward top-left
                let highlightRect = CGRect(
                    x: blob.position.x - blob.radius * 0.4,
                    y: blob.position.y - blob.radius * 0.6,
                    width: blob.radius * 0.8,
                    height: blob.radius * 0.5
                )
                context.fill(
                    Ellipse().path(in: highlightRect),
                    with: .color(.white.opacity(0.15))
                )
                // Edge glow
                context.stroke(
                    Circle().path(in: rect),
                    with: .color(.white.opacity(0.08)),
                    lineWidth: 1.5
                )
            }
        }
        .blur(radius: 8)
        .allowsHitTesting(false)
    }
}
