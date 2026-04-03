# Flowing Animations & Shape Formation Research

## Key Findings

### 1. What Makes Motion Feel "Flowy"

**Sine Wave vs Linear:** 
- Sine/cosine waves create smooth, organic undulation
- Linear motion feels mechanical and stiff
- Combination: base sine + small high-frequency noise = natural wobble

**Spring Physics (iOS Standard):**
```swift
// Natural damping ratio (0.7-0.8 = feels organic, not bouncy)
let damping = 0.75
let stiffness = 1.2
velocity += (target - position) * stiffness * dt
velocity *= (1 - damping * dt)  // friction
position += velocity * dt
```

**Avoid:** Pure ease-in-out curves feel artificial. Layer motion:
- Base: slow sine wave (main rhythm)
- Mid: faster sine (secondary flutter)
- High: noise (organic jitter)

### 2. Metaball Blending (Liquid Effect)

**Core Principle:** Metaballs are isosurfaces. Each blob contributes to a 3D scalar field:
```
field(p) = sum(r_i / |p - p_i|^2)  // inverse distance squared
```

**Simplified for 2D Canvas:**
- Render each blob as soft-edged circle (radial gradient)
- Stack them with `multiply` or `lighten` blend mode
- High blur radius (20+) = organic merging
- Vary opacity by distance = liquid appearance

**iOS Canvas Implementation:**
- Use radial gradients instead of per-pixel distance fields (cheaper)
- Stack multiple pass: outer glow, mid blob, inner solid
- Blur radius 20-30 for merge effect

### 3. Spring Physics vs Easing

**For Converging Phase:**
- Start with spring physics (overshoot, settle)
- Once near target: switch to damped spring (0.8 damping) = no bounce
- Visual result: feels like water settling, not a ball bouncing

**Velocity Integration (Critical for Smoothness):**
```swift
// WRONG (loses momentum):
position = lerp(start, end, t)  // t = 0...1

// RIGHT (momentum-aware):
velocity += force * dt
position += velocity * dt
velocity *= (1 - damping * dt)
```

### 4. Shape Formation (Morphing Circles → Heart/Star)

**Algorithm: Circle Packing with Targets**
1. Generate N target points forming the desired shape (e.g., heart shape)
2. Assign each blob to nearest target
3. Apply spring force toward target:
   - Stiffness: 0.8 (allows smooth convergence)
   - Damping: 0.75 (prevents oscillation)
4. Add collision avoidance (repulsion if distance < 2*radius)

**Forming a Heart (5 blobs):**
```
y = 0.16 * x^2 - 0.48 * |x|^0.5 + 1  // rough heart curve
```

**Best Interpolation:** Ease the "pull to target" strength over 2 seconds:
```swift
let convergenceProgress = (elapsed - convergencStartTime) / convergenceDuration
let pullStrength = ease(convergenceProgress)  // 0→1 smoothly
target = lerp(freePosition, shapeTarget, t: pullStrength)
```

### 5. Noise Patterns for Organic Motion

**Perlin/Simplex Noise (iOS):**
```swift
// iOS 15+ supports simd_noise or use SimplexNoise library
func perlinNoise2D(_ x: Float, _ y: Float) -> Float {
    // Returns -1...1
}

// In free-float phase:
position.x += sin(time * freq + phaseX) * amplitude
position.x += perlinNoise2D(time * 0.5, Float(i)) * amplitude * 0.3
```

**Best for Glow:** Combine 2-3 sine waves at different frequencies:
```swift
let wave1 = sin(time * 0.8 + phase) * amp
let wave2 = sin(time * 2.1 + phase * 0.7) * amp * 0.5
position += (wave1 + wave2) * 0.5
```

### 6. iOS/SwiftUI Implementation Patterns

**Timing Options:**

| Approach | Pros | Cons |
|----------|------|------|
| TimelineView (.animation) | SwiftUI native, easy | Fixed 60 fps, no control |
| CADisplayLink | Precise timing, variable frame rate | Requires ObjectiveC bridge |
| Timer | Simple | Inconsistent timing |

**Recommendation:** CADisplayLink for physics, but TimelineView is fine if we:
- Use precise `elapsed` time (not frame count)
- Apply spring physics corrections per-frame
- Use dt-based integration

**Rendering:** Canvas + radial gradients + blur is optimal for iOS performance.

### 7. Recommended Animation Flow for Glow

**Phase 1: Free Float (3s)**
- Each blob: base sine + secondary sine + light Perlin noise
- Amplitudes: 30% screen width (subtle, not frantic)
- Damping: 0.5 (loose, floaty)

**Phase 2: Converging (2.5s)**
- Pull each blob toward its target (spring with damping 0.75)
- Ease the pull strength: 0 → 1 over the duration
- Maintain small secondary motion (doesn't stop abruptly)
- Speed: interpolate over duration, not instant

**Phase 3: Hold Shape (2s)**
- Blobs at targets but with gentle wobble
- Very small sine waves (frequency 3-4 Hz, amplitude 2-3px)
- Maintain blob size breathing (radius ± 3px)

**Phase 4: Name Reveal (3.5s)**
- Keep wobble going (organic, not static)
- Add shimmer effect to text (gradient shift)
- Soft glow around name

**Phase 5: Scatter (2s)**
- Reverse converge: spring push away from targets
- Back to free float motion
- Fade out smoothly

### 8. Code Patterns (Pseudocode)

```swift
// Spring force calculation (core loop)
func updateBlobWithSpring(
    position: inout CGPoint,
    velocity: inout CGPoint,
    target: CGPoint,
    springStrength: Double,
    dampingRatio: Double,
    dt: Double
) {
    let force = (target - position) * springStrength
    velocity += force * dt
    velocity *= (1 - dampingRatio * dt)  // damping
    position += velocity * dt
}

// Perlin-enhanced position
func getOrganiPosition(
    baseTime: Double,
    basePhase: Double,
    amplitude: CGFloat
) -> CGPoint {
    let sine1 = sin(baseTime * 0.8 + basePhase) * Double(amplitude)
    let sine2 = sin(baseTime * 2.3 + basePhase * 0.6) * Double(amplitude) * 0.4
    let noise = perlin(baseTime * 0.5, basePhase) * Double(amplitude) * 0.2
    return CGPoint(x: sine1 + sine2 + noise, y: ...)
}
```

## Recommended Next Steps

1. **Replace linear motion with spring + damping**
2. **Add 2-3 sine waves at different frequencies** (not one sine)
3. **Implement ease-in for converge phase** (pull strength 0→1)
4. **Add micro-oscillation during hold phase** (breathing effect)
5. **Use higher blur radius** (25-35) for metaball merge effect
6. **Layer multiple rendering passes** (glow + mid + core)

---

**Result:** Motion should feel like viscous fluid, not mechanical circles.

---

## DEEP DIVE: Implementation-Grade Code & Algorithms

### A. Spring Physics — Exact Equations for SwiftUI

The spring equation: `x'' = -k*(x - target) - d*x'`

```swift
struct SpringState {
    var position: CGFloat = 0
    var velocity: CGFloat = 0
    
    mutating func update(target: CGFloat, stiffness: CGFloat = 120, damping: CGFloat = 12, dt: CGFloat) {
        let displacement = position - target
        let springForce = -stiffness * displacement
        let dampingForce = -damping * velocity
        let acceleration = springForce + dampingForce
        velocity += acceleration * dt
        position += velocity * dt
    }
}

// SwiftUI spring animation presets:
// FLUID: .spring(response: 0.8, dampingFraction: 0.6)
// BOUNCY: .spring(response: 0.4, dampingFraction: 0.5)
// SNAPPY: .spring(response: 0.3, dampingFraction: 0.7)

### B. Perlin Noise for Organic Motion

```swift
// 2D Simplex noise: returns value -1 to 1
// Use for wobble, drifting, organic pulsing

func noise2D(x: Double, y: Double) -> Double {
    let F2 = 0.5 * (sqrt(3.0) - 1.0)
    let G2 = (3.0 - sqrt(3.0)) / 6.0
    let s = (x + y) * F2
    let i = floor(x + s)
    let j = floor(y + s)
    let t = (i + j) * G2
    let X0 = i - t
    let Y0 = j - t
    let x0 = x - X0
    let y0 = y - Y0
    let (i1, j1) = x0 > y0 ? (1.0, 0.0) : (0.0, 1.0)
    
    // Gradient hashing (simplified)
    let perm = [151,160,137,91,90,15,131,13,201,95,96,53,194,233,7,225]
    
    var n0 = 0.0, n1 = 0.0, n2 = 0.0
    var t0 = 0.5 - x0*x0 - y0*y0
    if t0 > 0 { t0 *= t0; n0 = t0 * t0 * 0.4 } // simplified
    
    return 70.0 * (n0 + n1 + n2)
}

// Usage: let wobble = noise2D(x: time * 0.5, y: Double(i)) * 5

### C. Metaball Algorithm — Signed Distance Field

```swift
// Key insight: metaballs blend smoothly when their distance fields overlap
// Threshold at field > 1.0 determines the boundary

struct MetaBall {
    var center: CGPoint
    var radius: CGFloat
}

func metaballField(point: CGPoint, balls: [MetaBall]) -> CGFloat {
    var sum: CGFloat = 0
    for ball in balls {
        let dx = point.x - ball.center.x
        let dy = point.y - ball.center.y
        let distSq = dx * dx + dy * dy
        // Contribution: r^2 / distance^2 creates smooth blending
        sum += (ball.radius * ball.radius) / max(distSq, 0.0001)
    }
    return sum  // > 1.0 = inside blob, < 1.0 = outside
}

// For real-time rendering, compute on lower resolution (1/4 screen) then upscale

### D. Shape Formation — Circle Packing

```swift
struct TargetShape {
    // Parametric heart curve
    static func heart(count: Int, scale: CGFloat = 100) -> [CGPoint] {
        return (0..<count).map { i in
            let t = CGFloat(i) / CGFloat(count) * 2 * .pi
            let x = scale * 16 * pow(sin(t), 3)
            let y = -scale * (13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t))
            return CGPoint(x: x, y: y)
        }
    }
    
    // Star shape
    static func star(count: Int, outerR: CGFloat = 120, innerR: CGFloat = 50) -> [CGPoint] {
        return (0..<count).map { i in
            let angle = CGFloat(i) / CGFloat(count) * 2 * .pi - .pi / 2
            let progress = CGFloat(i) / CGFloat(count)
            let radius = innerR + (outerR - innerR) * (0.5 + 0.5 * cos(progress * 10 * .pi))
            return CGPoint(x: radius * cos(angle), y: radius * sin(angle))
        }
    }
    
    // Idle circle
    static func circle(count: Int, radius: CGFloat = 80) -> [CGPoint] {
        return (0..<count).map { i in
            let angle = CGFloat(i) / CGFloat(count) * 2 * .pi
            return CGPoint(x: radius * cos(angle), y: radius * sin(angle))
        }
    }
}

// Animate particles to target shape with staggered timing
for (i, particle) in particles.enumerated() {
    let delay = Double(i) * 0.02
    withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(delay)) {
        particle.position = targetPositions[i]
    }
}

### E. CADisplayLink for Frame-by-Frame Control

```swift
class AnimationEngine {
    var displayLink: CADisplayLink?
    var lastTimestamp: CFTimeInterval = 0
    var particles: [Particle] = []
    var onUpdate: (() -> Void)?
    
    func start() {
        displayLink = CADisplayLink(target: self, selector: #selector(tick))
        displayLink?.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 120, preferred: 60)
        displayLink?.add(to: .main, forMode: .common)
    }
    
    @objc private func tick(_ link: CADisplayLink) {
        let dt = lastTimestamp == 0 ? 1.0/60.0 : link.timestamp - lastTimestamp
        lastTimestamp = link.timestamp
        let clampedDt = min(CGFloat(dt), 1.0/30.0)  // Prevent explosion after background
        
        for i in particles.indices {
            // Spring physics
            particles[i].spring.update(target: particles[i].target.x, stiffness: 120, damping: 12, dt: clampedDt)
            particles[i].springY.update(target: particles[i].target.y, stiffness: 120, damping: 12, dt: clampedDt)
            
            // Noise wobble
            let wobbleX = noise2D(x: link.timestamp * 0.3, y: Double(i) * 73.1) * 5
            let wobbleY = noise2D(x: link.timestamp * 0.3 + 100, y: Double(i) * 73.1) * 5
            
            particles[i].renderPosition = CGPoint(
                x: CGFloat(particles[i].spring.position) + CGFloat(wobbleX),
                y: CGFloat(particles[i].springY.position) + CGFloat(wobbleY)
            )
        }
        onUpdate?()
    }
}

### F. Multi-Layer Glow Rendering

```swift
// 3-layer rendering: outer glow + mid glow + sharp core
// Creates rich, luminous effect without consuming too much performance

Canvas { context, size in
    let center = CGPoint(x: size.width/2, y: size.height/2)
    
    for particle in particles {
        let pos = particle.renderPosition + center
        
        // Layer 1: Outer glow (3x radius, 20% opacity, heavy blur)
        var outerGlow = context
        outerGlow.opacity = 0.2
        outerGlow.addFilter(.blur(radius: particle.radius * 1.5))
        let outerPath = Circle().path(in: CGRect(center: pos, size: CGSize(width: particle.radius * 3, height: particle.radius * 3)))
        outerGlow.fill(outerPath, with: .color(particle.color))
        
        // Layer 2: Mid glow (1.5x radius, 50% opacity, light blur)
        var midGlow = context
        midGlow.opacity = 0.5
        midGlow.addFilter(.blur(radius: particle.radius * 0.5))
        let midPath = Circle().path(in: CGRect(center: pos, size: CGSize(width: particle.radius * 1.5, height: particle.radius * 1.5)))
        midGlow.fill(midPath, with: .color(particle.color))
        
        // Layer 3: Core (actual radius, full opacity, no blur)
        let corePath = Circle().path(in: CGRect(center: pos, size: CGSize(width: particle.radius, height: particle.radius)))
        context.fill(corePath, with: .color(particle.color.opacity(0.9)))
    }
}
```

Performance targets:
- 5-15 particles: Canvas works fine at 60fps
- 15-30 particles: reduce blur layers or use Metal
- 30+: Metal shader required


### G. Metal Shader for GPU Acceleration

```metal
// metaball.metal — runs on GPU for 100+ particles at 60fps

#include <metal_stdlib>
using namespace metal;

struct Ball {
    float2 center;
    float radius;
    float4 color;
};

kernel void metaballKernel(
    texture2d<float, access::write> output [[texture(0)]],
    constant Ball *balls [[buffer(0)]],
    constant int &ballCount [[buffer(1)]],
    constant float &threshold [[buffer(2)]],
    uint2 gid [[thread_position_in_grid]]
) {
    float2 pixelPos = float2(gid);
    float fieldValue = 0.0;
    float4 colorAccum = float4(0);
    
    for (int i = 0; i < ballCount; i++) {
        float2 diff = pixelPos - balls[i].center;
        float distSq = dot(diff, diff);
        float contribution = (balls[i].radius * balls[i].radius) / max(distSq, 0.001);
        fieldValue += contribution;
        colorAccum += balls[i].color * contribution;
    }
    
    if (fieldValue > threshold) {
        float4 color = colorAccum / fieldValue;
        float edge = smoothstep(threshold - 0.05, threshold + 0.05, fieldValue);
        color.a *= edge;
        output.write(color, gid);
    } else {
        output.write(float4(0), gid);
    }
}
```

Use with MTKView for efficient compute rendering.


### H. Complete Integration Example

```swift
// Full example: 20 particles, spring physics, noise wobble, 3-layer glow

@main
struct GlowApp: App {
    var body: some Scene {
        WindowGroup {
            GlowView()
        }
    }
}

struct GlowView: View {
    @State private var particles: [Particle] = []
    @State private var engine: AnimationEngine?
    @State private var shapeMode: ShapeMode = .circle
    
    enum ShapeMode {
        case circle, heart, star
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            Canvas { context, size in
                let center = CGPoint(x: size.width/2, y: size.height/2)
                
                for particle in particles {
                    let pos = particle.position + center
                    
                    // Outer glow
                    var outer = context
                    outer.opacity = 0.15
                    outer.addFilter(.blur(radius: 12))
                    outer.fill(
                        Circle().path(in: CGRect(center: pos, size: CGSize(width: 30, height: 30))),
                        with: .color(particle.color)
                    )
                    
                    // Mid glow
                    var mid = context
                    mid.opacity = 0.5
                    mid.addFilter(.blur(radius: 4))
                    mid.fill(
                        Circle().path(in: CGRect(center: pos, size: CGSize(width: 20, height: 20))),
                        with: .color(particle.color)
                    )
                    
                    // Core
                    context.fill(
                        Circle().path(in: CGRect(center: pos, size: CGSize(width: 10, height: 10))),
                        with: .color(particle.color.opacity(0.95))
                    )
                }
            }
            
            VStack {
                HStack(spacing: 20) {
                    Button("Circle") { transitionToShape(.circle) }
                    Button("Heart") { transitionToShape(.heart) }
                    Button("Star") { transitionToShape(.star) }
                }
                .padding()
                
                Spacer()
            }
        }
        .onAppear { setupAnimation() }
    }
    
    private func setupAnimation() {
        particles = (0..<20).map { i in
            Particle(
                position: CGPoint(
                    x: CGFloat.random(in: -100...100),
                    y: CGFloat.random(in: -100...100)
                ),
                color: [.blue, .cyan, .purple].randomElement()!
            )
        }
        
        let engine = AnimationEngine()
        engine.particles = particles
        engine.onUpdate = { particles = engine.particles }
        engine.start()
        
        self.engine = engine
    }
    
    private func transitionToShape(_ mode: ShapeMode) {
        shapeMode = mode
        
        let targets: [CGPoint] = {
            switch mode {
            case .circle:
                return TargetShape.circle(count: 20, radius: 80)
            case .heart:
                return TargetShape.heart(count: 20, scale: 50)
            case .star:
                return TargetShape.star(count: 20, outerR: 100, innerR: 40)
            }
        }()
        
        for (i, target) in targets.enumerated() {
            particles[i].target = target
        }
    }
}

struct Particle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var target: CGPoint
    var color: Color
    var spring = SpringState()
    var springY = SpringState()
}
```


---

## PERFORMANCE GUIDE

| Particle Count | Method | FPS Target | Notes |
|---|---|---|---|
| 1-15 | SwiftUI Canvas | 60fps | Best for prototyping |
| 15-30 | Canvas + reduce layers | 50-60fps | Remove blur from mid layer if needed |
| 30-100 | Metal shader | 60fps | Compute kernel, quarter-res upscale |
| 100-500 | Metal instanced | 60fps | Use instance buffers |
| 500+ | Metal + LOD | 30-60fps | Distance LOD: far particles = 1-2 pixels |

Profiling steps:
1. Start with Canvas
2. Run in Instruments (Core Animation tool)
3. Watch GPU/CPU load at 30fps
4. If bottlenecked → switch to Metal
5. Profile metal shader with GPU Frame Debugger

---

## FINAL RECOMMENDATIONS FOR GLOW

✓ Use 15-20 particles for on-screen glow effect
✓ Spring physics (response: 0.6, damping: 0.7) for liquid feel
✓ Perlin noise wobble (5px) for organic motion
✓ 3-layer rendering (outer 0.15 opacity, mid 0.5, core 0.95)
✓ Shape transitions with 20ms stagger between particles
✓ CADisplayLink for dt-aware physics updates
✓ Canvas rendering for prototyping, Metal for shipping

Estimated implementation time: 4-6 hours end-to-end.

