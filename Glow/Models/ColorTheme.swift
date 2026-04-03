import SwiftUI

enum ColorTheme: String, CaseIterable, Identifiable, Codable {
    case rose, ocean, sunset, aurora, midnight

    var id: String { rawValue }

    var displayName: String {
        rawValue.capitalized
    }

    var primaryColor: Color {
        switch self {
        case .rose:     return Color(hex: 0xFF6B9D)
        case .ocean:    return Color(hex: 0x0ABDE3)
        case .sunset:   return Color(hex: 0xFF9F43)
        case .aurora:   return Color(hex: 0xA29BFE)
        case .midnight: return Color(hex: 0x2C3E50)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .rose:     return Color(hex: 0xC44569)
        case .ocean:    return Color(hex: 0x2E86DE)
        case .sunset:   return Color(hex: 0xEE5A24)
        case .aurora:   return Color(hex: 0x6C5CE7)
        case .midnight: return Color(hex: 0x1A1A2E)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(
            colors: [secondaryColor.opacity(0.8), Color.black, secondaryColor.opacity(0.4)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var blobColors: [Color] {
        switch self {
        case .rose:
            return [
                Color(hex: 0xFF6B9D),
                Color(hex: 0xC44569),
                Color(hex: 0xFF8E9E),
                Color(hex: 0xE84393),
                Color(hex: 0xFD79A8)
            ]
        case .ocean:
            return [
                Color(hex: 0x0ABDE3),
                Color(hex: 0x2E86DE),
                Color(hex: 0x48DBFB),
                Color(hex: 0x54A0FF),
                Color(hex: 0x74B9FF)
            ]
        case .sunset:
            return [
                Color(hex: 0xFF9F43),
                Color(hex: 0xEE5A24),
                Color(hex: 0xFECA57),
                Color(hex: 0xFF6348),
                Color(hex: 0xF0932B)
            ]
        case .aurora:
            return [
                Color(hex: 0xA29BFE),
                Color(hex: 0x6C5CE7),
                Color(hex: 0xDFE6E9),
                Color(hex: 0x81ECEC),
                Color(hex: 0xFD79A8)
            ]
        case .midnight:
            return [
                Color(hex: 0x2C3E50),
                Color(hex: 0x3498DB),
                Color(hex: 0x9B59B6),
                Color(hex: 0x1ABC9C),
                Color(hex: 0x34495E)
            ]
        }
    }

    var particleColor: Color {
        primaryColor
    }

    var iconName: String {
        switch self {
        case .rose:     return "heart.fill"
        case .ocean:    return "drop.fill"
        case .sunset:   return "sun.max.fill"
        case .aurora:   return "sparkles"
        case .midnight: return "moon.stars.fill"
        }
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
