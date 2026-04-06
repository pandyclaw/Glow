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
}
