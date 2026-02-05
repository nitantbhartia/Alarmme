import SwiftUI

extension Color {
    // MARK: - Background Colors
    static let background = Color(hex: "1A1612")
    static let backgroundSecondary = Color(hex: "252019")
    static let surface = Color(hex: "2D261F")

    // MARK: - Accent Colors (Warm Amber/Gold)
    static let accent = Color(hex: "D4A055")
    static let accentLight = Color(hex: "E8C078")
    static let accentDark = Color(hex: "B8863D")

    // MARK: - Semantic Colors
    static let ember = Color(hex: "FF6B35")
    static let emberGlow = Color(hex: "FF8C5A")
    static let success = Color(hex: "7CB342")
    static let danger = Color(hex: "E53935")
    static let dangerLight = Color(hex: "FF5252")

    // MARK: - Text Colors
    static let textPrimary = Color(hex: "F5F0E8")
    static let textSecondary = Color(hex: "A89F91")
    static let textMuted = Color(hex: "6B635A")

    // MARK: - Calendar Heat Map Colors
    static let heatNone = Color(hex: "2D261F")
    static let heatLow = Color(hex: "5C4A2A")
    static let heatMedium = Color(hex: "8B6914")
    static let heatHigh = Color(hex: "D4A055")
    static let heatMax = Color(hex: "FFD700")

    // MARK: - Hex Initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Font Extensions
extension Font {
    static func instrumentSerif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        // Fallback to system serif if custom font not available
        return .system(size: size, weight: weight, design: .serif)
    }

    static func inter(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        return .system(size: size, weight: weight, design: .default)
    }

    // App-specific fonts
    static let largeTitle = instrumentSerif(34, weight: .bold)
    static let title = instrumentSerif(28, weight: .semibold)
    static let title2 = instrumentSerif(22, weight: .semibold)
    static let headline = inter(17, weight: .semibold)
    static let body = inter(17, weight: .regular)
    static let callout = inter(16, weight: .regular)
    static let subheadline = inter(15, weight: .regular)
    static let footnote = inter(13, weight: .regular)
    static let caption = inter(12, weight: .regular)

    // Special
    static let clockTime = instrumentSerif(72, weight: .light)
    static let streakCount = instrumentSerif(48, weight: .bold)
    static let stakeAmount = instrumentSerif(24, weight: .semibold)
}
