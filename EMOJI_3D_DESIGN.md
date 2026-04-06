# Glow 3D Emoji — Full Product Design

## Vision
Send any emoji in iMessage and it bursts into a 3D particle animation. 
Like iOS Pulse/Echo effects but for every emoji, with full 3D depth, rotation, and glow.

## Product Tiers
- **Free:** 3 sends/day, small watermark, 5 emoji types
- **Glow Pro — $2.99 one-time:** Unlimited, no watermark, all emoji shapes, full customization

---

## Architecture

### Targets
1. `Glow` — main app (emoji picker, customizer, preview, IAP)
2. `GlowMessages` — iMessage extension (MSMessagesAppViewController)
3. `GlowShared` — shared framework (EmojiMapper, BlobEngine, ShapeLibrary, Renderer)

### Data Flow
```
User taps emoji → EmojiMapper → (ShapeType + ColorPalette) 
→ BlobEngine.setup(shape, colors) 
→ AnimationRenderer.render(5sec, 60fps) → .mp4
→ MSSticker → Messages
```

---

## Emoji → Shape Mapping

### Category System
```swift
enum EmojiCategory {
    case yellowFace    // 😀😅😂😍 → sphere
    case heart         // ❤️💜💛 → heart (existing)
    case skull         // 💀☠️ → skull shape
    case animal        // 🐶🐱🐻🦊 → animal silhouette blob
    case flag          // 🇺🇸🏴🇯🇵 → flat plane + wave
    case star          // ⭐🌟✨ → star (existing)
    case fire          // 🔥 → teardrop + turbulence
    case gem           // 💎 → diamond (existing)
    case moon          // 🌙🌛 → crescent
    case cloud         // ☁️ → metaball cluster
    case food          // 🍕🍔🍎 → cylinder/disc
    case tree          // 🎄🌲🌴 → cone
    case pumpkin       // 🎃 → squashed sphere with ridges
    case clover        // 🍀 → 4x heart lobes
    case music         // 🎵🎶🎸 → music note path
    case rainbow       // 🌈 → arc
    case lightning     // ⚡ → bolt path
    case snowflake     // ❄️ → 6-arm radial
    case alien         // 👽👾 → elongated sphere
    case globe         // 🌍🌎🌏 → sphere with texture lines
    case default_      // everything else → sphere
}
```

### Color Extraction
- Render emoji at 64x64 using `CTFont` + `CoreText`
- Sample dominant colors with k-means (k=3)
- Map to particle color palette

---

## 3D Shape Library (New Shapes)

### Skull
- Upper cranium: sphere (r=1.0)
- Eye sockets: two negative spheres (subtracted via SDF)
- Nasal cavity: small triangle negative
- Jaw: flattened partial sphere attached below
- Teeth: small rectangular protrusions on jaw arc

### Animal Blob (simplified, works for most animals)
- Body: ellipsoid (wider than tall)
- Head: sphere slightly overlapping body
- Ears: two small spheres at top of head
- Each part gets particles separately

### Flag
- Flat rectangular grid of particles
- Sin wave ripple animation (wind effect)
- Color rows/columns based on flag colors from emoji

### Crescent (Moon)
- Full sphere → subtract offset sphere
- Results in crescent-shaped particle volume

### Fire / Teardrop
- Narrow at top, wide at bottom
- Turbulence: high-frequency noise offset on y-axis
- Particles rise upward slowly

### Cone (Tree)
- Stack of circles shrinking toward apex
- Optional: layered for pine tree silhouette

### Metaball Cloud
- 3-5 overlapping spheres of different radii
- Merged volume = cloud shape

### Music Note
- Circle (note head) + line (stem) + flags
- Particles distributed along path

---

## Rendering Pipeline

### AVFoundation MP4 Export
```swift
// 1. Render frames off-screen using ImageRenderer or Metal
// 2. Write to CMSampleBuffer via AVAssetWriter
// 3. Compress to H.264 at 1080x1080, 60fps, 3-5s loop
// 4. Save to temp directory
// 5. Load as MSSticker(contentsOfURL:localizedDescription:)
```

### Performance
- Particle count: 400-800 (sweet spot for 60fps + visual density)
- Pre-compute all shape volumes, cache by (emoji, count)
- Render in background task, show progress ring
- Cache rendered MP4s by emoji hash

---

## iMessage Extension UI

### Compact Mode (keyboard height)
```
[🔍 Search emoji] [⭐ Recent]
[😀][❤️][💀][🔥][⭐][💎][🌙][🎵]
[🐶][🇺🇸][☁️][🎃][🍕][🌈][⚡][❄️]
                    [Send → ]
```

### Expanded Mode (full screen)
```
┌─────────────────────────────────┐
│  [LIVE 3D PREVIEW — spinning]   │
│                                 │
│  😀  Emoji: [😀 change]         │
│  ━━  Speed: [●────] Fast        │
│  ✨  Glow:  [──●──] Medium      │
│  🎨  Colors: [emoji] [custom]   │
│                                 │
│  [  Pro — $2.99 once  ]        │
│  [     Send to Chat    ]       │
└─────────────────────────────────┘
```

---

## StoreKit 2 Integration

```swift
// Products
let proUnlock = "com.glow.pro.lifetime"  // $2.99

// Purchase flow
func purchase() async {
    let result = try await Product.purchase(proProduct)
    switch result {
    case .success(let verification):
        // Unlock features
        UserDefaults.standard.set(true, forKey: "glow_pro")
    }
}

// Restore
func restore() async {
    for await result in Transaction.currentEntitlements {
        // Restore pro
    }
}
```

---

## File Structure

```
Glow/
  GlowShared/            ← NEW framework target
    EmojiMapper.swift    ← emoji → shape + colors
    ShapeLibrary.swift   ← all 20 shape volumes
    AnimationRenderer.swift  ← MP4 export
    EmojiColorExtractor.swift
  Glow/                  ← existing app target
    Paywall/
      PaywallView.swift
      StoreManager.swift
    Emoji/
      EmojiPickerView.swift
      EmojiPreviewView.swift
  GlowMessages/          ← NEW iMessage extension
    MessagesViewController.swift
    CompactEmojiGrid.swift
    ExpandedCustomizerView.swift
```

---

## Build Order
1. GlowShared framework (EmojiMapper + ShapeLibrary expanded)
2. MessagesExtension target + basic UI
3. MP4 renderer (AVFoundation pipeline)
4. StoreKit 2 paywall
5. Polish: UI animations, loading states, cached previews
6. App Store screenshots + preview video

## Pricing Rationale
- $2.99 one-time: impulse buy territory, no subscription fatigue
- 3 free sends: enough to get hooked, not enough to not pay
- Comparable: Mango (sticker app) $1.99, Unfolder $3.99
