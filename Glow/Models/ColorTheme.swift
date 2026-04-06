import SwiftUI

enum ColorTheme: String, CaseIterable, Identifiable, Codable {
    case rose, ocean, sunset, aurora, midnight, neon, forest, ruby, gold, ice

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .rose: return "Rose"
        case .ocean: return "Ocean"
        case .sunset: return "Sunset"
        case .aurora: return "Aurora"
        case .midnight: return "Dark"
        case .neon: return "Neon"
        case .forest: return "Forest"
        case .ruby: return "Ruby"
        case .gold: return "Gold"
        case .ice: return "Ice"
        }
    }

    var primaryColor: Color {
        switch self {
        case .rose:     return Color(hex: 0xFF6B9D)
        case .ocean:    return Color(hex: 0x0ABDE3)
        case .sunset:   return Color(hex: 0xFF9F43)
        case .aurora:   return Color(hex: 0xA29BFE)
        case .midnight: return Color(hex: 0x2C3E50)
        case .neon:     return Color(red: 0.0, green: 1.0, blue: 0.8)
        case .forest:   return Color(red: 0.2, green: 0.8, blue: 0.3)
        case .ruby:     return Color(red: 0.9, green: 0.1, blue: 0.25)
        case .gold:     return Color(red: 1.0, green: 0.8, blue: 0.1)
        case .ice:      return Color(red: 0.6, green: 0.9, blue: 1.0)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .rose:     return Color(hex: 0xC44569)
        case .ocean:    return Color(hex: 0x2E86DE)
        case .sunset:   return Color(hex: 0xEE5A24)
        case .aurora:   return Color(hex: 0x6C5CE7)
        case .midnight: return Color(hex: 0x1A1A2E)
        case .neon:     return Color(red: 0.1, green: 0.5, blue: 0.9)
        case .forest:   return Color(red: 0.05, green: 0.45, blue: 0.15)
        case .ruby:     return Color(red: 0.6, green: 0.0, blue: 0.15)
        case .gold:     return Color(red: 0.9, green: 0.55, blue: 0.0)
        case .ice:      return Color(red: 0.3, green: 0.7, blue: 1.0)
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
            return [Color(hex:0x2C3E50),Color(hex:0x3498DB),Color(hex:0x9B59B6),Color(hex:0x1ABC9C),Color(hex:0x34495E)]
        case .neon:
            return [Color(red:0,green:1,blue:0.8),Color(red:0.1,green:0.5,blue:0.9),Color(red:0,green:0.8,blue:1),Color(red:0.2,green:1,blue:0.6),Color(red:0.5,green:0,blue:1)]
        case .forest:
            return [Color(red:0.2,green:0.8,blue:0.3),Color(red:0.05,green:0.45,blue:0.15),Color(red:0.4,green:0.9,blue:0.2),Color(red:0.1,green:0.6,blue:0.25),Color(red:0.3,green:0.7,blue:0.1)]
        case .ruby:
            return [Color(red:0.9,green:0.1,blue:0.25),Color(red:0.6,green:0,blue:0.15),Color(red:1,green:0.3,blue:0.35),Color(red:0.8,green:0.05,blue:0.2),Color(red:1,green:0.15,blue:0.3)]
        case .gold:
            return [Color(red:1,green:0.8,blue:0.1),Color(red:0.9,green:0.55,blue:0),Color(red:1,green:0.9,blue:0.3),Color(red:0.9,green:0.65,blue:0.05),Color(red:1,green:0.75,blue:0.2)]
        case .ice:
            return [Color(red:0.6,green:0.9,blue:1),Color(red:0.3,green:0.7,blue:1),Color(red:0.8,green:0.95,blue:1),Color(red:0.4,green:0.8,blue:0.95),Color(red:0.7,green:0.85,blue:1)]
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
        case .neon:     return "bolt.fill"
        case .forest:   return "leaf.fill"
        case .ruby:     return "diamond.fill"
        case .gold:     return "star.fill"
        case .ice:      return "snowflake"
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
