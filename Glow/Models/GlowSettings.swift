import SwiftUI

enum AnimationSpeed: String, CaseIterable, Identifiable, Codable {
    case slow, normal, fast

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }

    var multiplier: Double {
        switch self {
        case .slow:   return 0.5
        case .normal: return 1.0
        case .fast:   return 1.8
        }
    }
}

enum BackgroundMode: String, CaseIterable, Identifiable, Codable {
    case dark, light, auto

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }
}

enum AnimationMode: String, CaseIterable, Identifiable, Codable {
    case shapeFirst    // Default: shape → pulse → name
    case nameOnly      // Skip shape, pulse name directly
    case emojiMode     // Show 3D emoji (useEmojiMode = true)
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .shapeFirst: return "Shape + Name"
        case .nameOnly:   return "Name Only"
        case .emojiMode:  return "Emoji"
        }
    }
    var iconName: String {
        switch self {
        case .shapeFirst: return "sparkles"
        case .nameOnly:   return "textformat"
        case .emojiMode:  return "face.smiling"
        }
    }
}

class GlowSettings: ObservableObject {
    @Published var name: String = ""
    @Published var shape: ShapeType = .heart
    @Published var theme: ColorTheme = .rose
    @Published var speed: AnimationSpeed = .normal
    @Published var particlesEnabled: Bool = true
    @Published var backgroundMode: BackgroundMode = .dark
    @Published var blobCount: Int = 20
    @Published var selectedEmoji: String = "✨"
    @Published var useEmojiMode: Bool = false
    @Published var animationMode: AnimationMode = .shapeFirst
}
