import SwiftUI
import UIKit

enum InraThemeColor: String, CaseIterable, Identifiable {
    case rose
    case violet
    case indigo
    case teal
    case amber
    case ink
    case illustration

    static let storageKey = "inra.theme_color.v1"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .rose: return "玫光"
        case .violet: return "暮紫"
        case .indigo: return "靛蓝"
        case .teal: return "松石"
        case .amber: return "琥珀"
        case .ink: return "水墨风"
        case .illustration: return "插画风"
        }
    }

    var subtitle: String {
        switch self {
        case .rose: return "从 Radiance 图标里长出的玫瑰色"
        case .violet: return "安静一点的紫罗兰"
        case .indigo: return "清澈、偏冷的蓝"
        case .teal: return "像水面一样的青绿"
        case .amber: return "像黄昏暖光一样的琥珀"
        case .ink: return "宣纸、淡墨与留白"
        case .illustration: return "像绘本一样的暖色"
        }
    }

    private var accentLightHex: UInt32 {
        switch self {
        case .rose: return 0xD2477D
        case .violet: return 0x7053C7
        case .indigo: return 0x3F6FDB
        case .teal: return 0x0C8B87
        case .amber: return 0xB56E0A
        case .ink: return 0x4C6370
        case .illustration: return 0xCC5F43
        }
    }

    private var accentDarkHex: UInt32 {
        switch self {
        case .rose: return 0xF1649A
        case .violet: return 0xA995FF
        case .indigo: return 0x7EA9FF
        case .teal: return 0x4AD6CB
        case .amber: return 0xFFBF63
        case .ink: return 0xA6BAC5
        case .illustration: return 0xFFA07E
        }
    }

    private var secondaryLightHex: UInt32 {
        switch self {
        case .rose: return 0x7659D8
        case .violet: return 0xC24787
        case .indigo: return 0x6F5AD1
        case .teal: return 0x3D6FCE
        case .amber: return 0xCC4E79
        case .ink: return 0x8B7A63
        case .illustration: return 0x1E8A86
        }
    }

    private var secondaryDarkHex: UInt32 {
        switch self {
        case .rose: return 0x9A85FF
        case .violet: return 0xF17CA9
        case .indigo: return 0xA99BFF
        case .teal: return 0x7EACFF
        case .amber: return 0xF388A5
        case .ink: return 0xD3C2A5
        case .illustration: return 0x6BD5CB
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

    /// Light, paper-like colors used only for the watercolor theme cards.
    var previewSwatches: [Color] {
        let hexes: [UInt32]
        switch self {
        case .rose: hexes = [0xF6E4EA, 0xF28BAA, 0xF6A986, 0xC6A4EE, 0xF4D8B0]
        case .violet: hexes = [0xEEE5F8, 0x9D85E3, 0xE69BC4, 0xAEBDF5, 0xF1D5E1]
        case .indigo: hexes = [0xE7EEF9, 0x5C8FE5, 0x9BC3FA, 0xB2A2EC, 0x80D4E8]
        case .teal: hexes = [0xE5F2EE, 0x4FBBAE, 0x8CD4E3, 0xB4D89D, 0xC8C5F2]
        case .amber: hexes = [0xF8EDD9, 0xF2B36A, 0xE88A64, 0xF5CF7B, 0xD6A5C1]
        case .ink: hexes = [0xF3F0E7, 0x4F606A, 0x95A9B1, 0xCFC9BB, 0x273C47]
        case .illustration: hexes = [0xFFF2DF, 0xF38C70, 0xF2C45B, 0x65BDB2, 0xB295DF]
        }
        return hexes.map { Color(uiColor: UIColor(hex: $0)) }
    }

    var previewCode: String {
        let index = (InraThemeColor.allCases.firstIndex(of: self) ?? 0) + 1
        return String(format: "SIGNAL %02d", index)
    }

    var previewNote: String {
        switch self {
        case .rose: return "柔雾玫瑰"
        case .violet: return "静谧暮紫"
        case .indigo: return "清冷靛蓝"
        case .teal: return "松石水色"
        case .amber: return "黄昏琥珀"
        case .ink: return "宣纸淡墨"
        case .illustration: return "绘本暖色"
        }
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
    // Apple system semantic colors, including their native light/dark variants.
    static let red = Color(uiColor: .systemRed)
    static let orange = Color(uiColor: .systemOrange)
    static let yellow = Color(uiColor: .systemYellow)
    static let green = Color(uiColor: .systemGreen)
    static let teal = Color(uiColor: .systemTeal)
    static let blue = Color(uiColor: .systemBlue)
    static let purple = Color(uiColor: .systemPurple)
    static let pink = Color(uiColor: .systemPink)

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
