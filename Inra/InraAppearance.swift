import SwiftUI
import UIKit

enum InraThemeColor: String, CaseIterable, Identifiable {
    case rose
    case violet
    case indigo
    case teal
    case amber

    static let storageKey = "inra.theme_color.v1"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .rose: return "玫光"
        case .violet: return "暮紫"
        case .indigo: return "靛蓝"
        case .teal: return "松石"
        case .amber: return "琥珀"
        }
    }

    var subtitle: String {
        switch self {
        case .rose: return "从 Radiance 图标里长出的玫瑰色"
        case .violet: return "安静一点的紫罗兰"
        case .indigo: return "清澈、偏冷的蓝"
        case .teal: return "像水面一样的青绿"
        case .amber: return "像黄昏暖光一样的琥珀"
        }
    }

    private var accentLightHex: UInt32 {
        switch self {
        case .rose: return 0xD2477D
        case .violet: return 0x7053C7
        case .indigo: return 0x3F6FDB
        case .teal: return 0x0C8B87
        case .amber: return 0xB56E0A
        }
    }

    private var accentDarkHex: UInt32 {
        switch self {
        case .rose: return 0xF1649A
        case .violet: return 0xA995FF
        case .indigo: return 0x7EA9FF
        case .teal: return 0x4AD6CB
        case .amber: return 0xFFBF63
        }
    }

    private var secondaryLightHex: UInt32 {
        switch self {
        case .rose: return 0x7659D8
        case .violet: return 0xC24787
        case .indigo: return 0x6F5AD1
        case .teal: return 0x3D6FCE
        case .amber: return 0xCC4E79
        }
    }

    private var secondaryDarkHex: UInt32 {
        switch self {
        case .rose: return 0x9A85FF
        case .violet: return 0xF17CA9
        case .indigo: return 0xA99BFF
        case .teal: return 0x7EACFF
        case .amber: return 0xF388A5
        }
    }

    var accent: Color {
        Color.inraDynamic(light: accentLightHex, dark: accentDarkHex)
    }

    var secondary: Color {
        Color.inraDynamic(light: secondaryLightHex, dark: secondaryDarkHex)
    }

    var gradient: LinearGradient {
        LinearGradient(
            colors: [accent, secondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var current: InraThemeColor {
        let raw = UserDefaults.standard.string(forKey: storageKey) ?? ""
        return InraThemeColor(rawValue: raw) ?? .rose
    }

    static func persist(_ theme: InraThemeColor) {
        UserDefaults.standard.set(theme.rawValue, forKey: storageKey)
    }
}

enum InraAppIcon: String, CaseIterable, Identifiable {
    case radiance
    case aurora
    case dusk
    case breath

    var id: String { rawValue }

    /// The primary icon uses nil; alternates use their asset catalog set name.
    var alternateName: String? {
        switch self {
        case .radiance: return nil
        case .aurora: return "AppIconAurora"
        case .dusk: return "AppIconDusk"
        case .breath: return "AppIconBreath"
        }
    }

    var name: String {
        switch self {
        case .radiance: return "04 · Radiance"
        case .aurora: return "05 · Aurora"
        case .dusk: return "10 · Dusk"
        case .breath: return "12 · Breath"
        }
    }

    var subtitle: String {
        switch self {
        case .radiance: return "默认 · 黑底钥匙孔里的玫红光"
        case .aurora: return "像极光一样展开"
        case .dusk: return "暮色里的微光"
        case .breath: return "更安静的呼吸"
        }
    }

    var previewAsset: String {
        "IconPreview\(rawValue.capitalized)"
    }

    @MainActor
    static var currentFromSystem: InraAppIcon {
        let alternate = UIApplication.shared.alternateIconName
        return InraAppIcon.allCases.first { $0.alternateName == alternate } ?? .radiance
    }
}

// MARK: - Color mode

enum InraColorMode: String, CaseIterable, Identifiable {
    case theme
    case functional

    static let storageKey = "inra.color_mode.v1"

    var id: String { rawValue }

    /// User-facing name for the multicolor mode: 「功能色」.
    var name: String {
        switch self {
        case .theme: return "主题色"
        case .functional: return "功能色"
        }
    }

    var subtitle: String {
        switch self {
        case .theme: return "所有图标和圆环使用所选主题色"
        case .functional: return "按模块含义和数值自动着色"
        }
    }

    var icon: String {
        switch self {
        case .theme: return "paintpalette.fill"
        case .functional: return "circle.grid.2x2.fill"
        }
    }

    static var current: InraColorMode {
        InraColorMode(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .theme
    }

    static func persist(_ mode: InraColorMode) {
        UserDefaults.standard.set(mode.rawValue, forKey: storageKey)
    }
}

enum InraModulePalette {
    static let red = Color.inraDynamic(light: 0xD94A42, dark: 0xFF6961)
    static let orange = Color.inraDynamic(light: 0xC87512, dark: 0xFFB340)
    static let yellow = Color.inraDynamic(light: 0x9E7B00, dark: 0xFFD60A)
    static let green = Color.inraDynamic(light: 0x1B8A4B, dark: 0x3DDC84)
    static let teal = Color.inraDynamic(light: 0x087F8C, dark: 0x63D9E6)
    static let blue = Color.inraDynamic(light: 0x1768D8, dark: 0x5AA7FF)
    static let purple = Color.inraDynamic(light: 0x8944C5, dark: 0xC88CFF)
    static let pink = Color.inraDynamic(light: 0xC84580, dark: 0xFF7DB0)

    static func recovery(_ score: Int?) -> Color {
        guard let score else { return Color.inraSecondaryText }
        if score >= 80 { return green }
        if score >= 60 { return yellow }
        if score >= 40 { return orange }
        return red
    }

    static func bodyBattery(_ value: Int?) -> Color {
        guard let value else { return Color.inraSecondaryText }
        if value >= 50 { return green }
        if value >= 20 { return yellow }
        return red
    }
}

// MARK: - Appearance mode

enum InraAppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    static let storageKey = "inra.appearance_mode.v1"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    static var current: InraAppearanceMode {
        InraAppearanceMode(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .system
    }

    static func persist(_ mode: InraAppearanceMode) {
        UserDefaults.standard.set(mode.rawValue, forKey: storageKey)
    }
}
