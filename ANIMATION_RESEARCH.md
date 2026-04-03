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
