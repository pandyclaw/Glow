# Glow App — Technical Research

## Fluid / Glass Animation Techniques

### 1. Metaballs (Best for merging/splitting shapes)
- Mathematical technique where shapes blend together when close, split when apart
- Looks like liquid mercury or lava lamp blobs
- Implementation: threshold function on distance fields
- iOS: Can do with SpriteKit shaders or Metal compute shaders
- SwiftUI: Use `Canvas` view with custom drawing + `TimelineView` for animation
- Key resource: "Creating Cool UI: iOS Shape Morphing" by Kyle Howells

### 2. Liquid Glass (iOS 26 / Apple's new design)
- Apple's latest material design uses Metal shaders
- Real-time fluid simulation via Navier-Stokes equations on GPU
- Blur + refraction + reflection effects
- Available in SwiftUI as built-in modifier (iOS 26+)
- For older iOS: custom Metal shaders needed

### 3. Blob Animation (Simplest approach)
- Animated SVG/path morphing with sine wave noise
- `TimelineView` drives continuous animation
- Control: points (shape complexity), speed, amplitude
- Can look very fluid with proper easing
- No Metal shaders needed — pure SwiftUI

### 4. SpriteKit Particles
- Built-in particle system for hearts, stars, sparkles
- `SKEmitterNode` with custom particle images
- Easy to configure: birth rate, lifetime, speed, rotation
- Can combine with blob animation for romantic effect

### 5. Lock Screen Integration
- **Live Activities** — dynamic content on lock screen (iOS 16+)
- Custom SwiftUI animations supported (iOS 17+)
- Always-On Display disables animations (battery saving)
- **Widget Kit** — static/timeline widgets on lock screen
- For "unlock effect": use app's launch animation triggered on open

## Recommended Tech Stack
- **SwiftUI** — primary UI framework
- **Canvas + TimelineView** — for blob/metaball animation (60fps)
- **SpriteKit** — for particle effects (hearts, sparkles)
- **Metal Shaders** — optional, for glass/refraction effects
- **Combine** — for reactive state management

## Design Direction
- Glass morphism background (frosted glass panels)
- Metaball blobs that merge/split fluidly
- Heart shapes that morph and flow
- Name reveal through particle explosion or blob morphing
- Pastel/gradient color palette (romantic: pink, purple, rose gold)
