# Glow

3D emoji particle animations for iMessage. Pick any emoji, watch it explode into a swirling cloud of colored particles mapped to a 3D sphere.

**Live on the App Store.**

## Features

- Texture-mapped 3D sphere rendering — emoji pixels mapped to sphere surface coordinates
- Spring physics particle system with perspective projection
- Pulse animations that match emoji shape (hearts pulse as hearts, stars as stars)
- 60fps Metal-accelerated rendering
- iMessage app extension with inline preview

## Tech

- SwiftUI + SceneKit + Metal
- Custom particle engine (`BlobEngine`) with per-particle color sampling
- Binary search font sizing for text-to-particle rendering
- UV coordinate mapping for emoji → sphere projection

## Build

Requires Xcode 15+, iOS 17+. Open `Glow.xcodeproj`, select an iPhone simulator, build and run.

No dependencies. No API keys. Everything is bundled.

## Bundle ID

`com.pandyclaw.Glow`
