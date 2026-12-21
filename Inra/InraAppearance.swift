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
        case .ink: return "水墨"
        case .illustration: return "插画"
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
        case .rose: hexes = [0xF7ECEE, 0xF872A0, 0xF89A6E, 0xAE8BEA, 0xF3D592]
        case .violet: hexes = [0xEEE8F8, 0x8D72E5, 0xE58BB8, 0x95A6F2, 0xF2D1DC]
        case .indigo: hexes = [0xE8EEF9, 0x4D85E8, 0x83BCF6, 0x9D8DEA, 0x72CDE3]
        case .teal: hexes = [0xE6F3EF, 0x3BB9A9, 0x8CD3DF, 0xAAD48F, 0xB9B5EC]
        case .amber: hexes = [0xF8EDDA, 0xF0A655, 0xE8785B, 0xF4C761, 0xC895B8]
        case .ink: hexes = [0xF3EFE5, 0x3F5663, 0x829BA5, 0xCDBFA6, 0x1E3440]
        case .illustration: hexes = [0xFFF2DA, 0xF27D68, 0xF0BE4D, 0x55B9AE, 0x9D83DA]
        }
        return hexes.map { Color(uiColor: UIColor(hex: $0)) }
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

enum TrainingLoadFormDisplay: String, CaseIterable, Identifiable {
    case absolute
    case percent

    static let storageKey = "inra.training_load_form_display.v1"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .absolute: return "绝对值"
        case .percent: return "百分比"
        }
    }

    var fullName: String {
        switch self {
        case .absolute: return "绝对值（TSB）"
        case .percent: return "百分比（Form%）"
        }
    }

    var subtitle: String {
        switch self {
        case .absolute:
            return "体能 − 疲劳，单位是训练负荷分。负值越大，近期训练压力相对长期基础越高。"
        case .percent:
            return "（体能 − 疲劳）÷ 体能 × 100。体能较低时，比例波动会被放大。"
        }
    }

    static var current: TrainingLoadFormDisplay {
        TrainingLoadFormDisplay(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .absolute
    }

    static func persist(_ display: TrainingLoadFormDisplay) {
        UserDefaults.standard.set(display.rawValue, forKey: storageKey)
    }
}

// MARK: - Background glow (live-island surface)

struct InraGlowBlob {
    let color: Color
    let opacity: Double
    let diameter: CGFloat
    let x: CGFloat
    let y: CGFloat
    let drift: CGFloat
    let blur: CGFloat
}

/// Background glow palettes for the black live-island cards. Every theme has
/// a light and a dark base, and the colored light comes from Apple's system
/// semantic colors so it stays consistent with the rest of iOS.
enum InraGlowTheme: String, CaseIterable, Identifiable {
    case mist
    case aurora
    case dusk
    case tide
    case ember

    static let storageKey = "inra.glow_theme.v1"
    static let intensityKey = "inra.glow_intensity.v1"
    static let motionKey = "inra.glow_motion.v1"
    static let defaultIntensity: Double = 0.78

    var id: String { rawValue }

    var name: String {
        switch self {
        case .mist: return "晨雾"
        case .aurora: return "极光"
        case .dusk: return "暮色"
        case .tide: return "海盐"
        case .ember: return "余烬"
        }
    }

    var subtitle: String {
        switch self {
        case .mist: return "银灰雾光 · 冰蓝与蜜桃"
        case .aurora: return "深空 · 青绿与紫电"
        case .dusk: return "暖灰 · 杏橙与玫瑰"
        case .tide: return "冷雾 · 海青与晴空"
        case .ember: return "夜幕 · 炽橙与洋红"
        }
    }

    static var current: InraGlowTheme {
        InraGlowTheme(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .mist
    }

    static var intensity: Double {
        guard UserDefaults.standard.object(forKey: intensityKey) != nil else { return defaultIntensity }
        return min(max(UserDefaults.standard.double(forKey: intensityKey), 0.30), 1.0)
    }

    static var motionEnabled: Bool {
        guard UserDefaults.standard.object(forKey: motionKey) != nil else { return true }
        return UserDefaults.standard.bool(forKey: motionKey)
    }

    static func persist(_ theme: InraGlowTheme) {
        UserDefaults.standard.set(theme.rawValue, forKey: storageKey)
    }

    static func persistIntensity(_ value: Double) {
        UserDefaults.standard.set(min(max(value, 0.30), 1.0), forKey: intensityKey)
    }

    static func persistMotion(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: motionKey)
    }

    func baseColor(for scheme: ColorScheme) -> Color {
        switch self {
        case .mist:
            return Color.inraDynamic(light: 0xE9E9ED, dark: 0x080A0E)
        case .aurora:
            return Color.inraDynamic(light: 0xE9EEF3, dark: 0x070B12)
        case .dusk:
            return Color.inraDynamic(light: 0xEDE3DD, dark: 0x110C0C)
        case .tide:
            return Color.inraDynamic(light: 0xE4ECEB, dark: 0x071013)
        case .ember:
            return Color.inraDynamic(light: 0xF2E8DE, dark: 0x120B08)
        }
    }

    func blobs(for scheme: ColorScheme) -> [InraGlowBlob] {
        let dark = scheme == .dark
        let colors: [UIColor]
        let alpha: (Double, Double, Double, Double)
        switch self {
        case .mist:
            colors = [.systemBlue, .systemOrange, .systemPurple, .systemGreen]
            alpha = dark ? (0.34, 0.20, 0.30, 0.25) : (0.30, 0.22, 0.24, 0.20)
        case .aurora:
            colors = [.systemTeal, .systemBlue, .systemIndigo, .systemPurple]
            alpha = dark ? (0.38, 0.32, 0.32, 0.30) : (0.28, 0.24, 0.22, 0.22)
        case .dusk:
            colors = [.systemOrange, .systemPink, .systemPurple, .systemYellow]
            alpha = dark ? (0.36, 0.24, 0.30, 0.18) : (0.28, 0.22, 0.22, 0.20)
        case .tide:
            colors = [.systemTeal, .systemBlue, .systemMint, .systemIndigo]
            alpha = dark ? (0.34, 0.30, 0.24, 0.28) : (0.28, 0.24, 0.22, 0.20)
        case .ember:
            colors = [.systemOrange, .systemRed, .systemPink, .systemYellow]
            alpha = dark ? (0.38, 0.26, 0.28, 0.18) : (0.30, 0.22, 0.22, 0.18)
        }
        let frames: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (1.00, 0.14, 0.06, 0.045, 120),
            (0.72, 0.90, 0.20, 0.035, 100),
            (0.92, 0.18, 0.88, 0.040, 115),
            (0.82, 0.89, 0.84, 0.045, 110),
        ]
        return colors.enumerated().map { index, color in
            let frame = frames[index]
            return InraGlowBlob(
                color: Color(uiColor: color),
                opacity: [alpha.0, alpha.1, alpha.2, alpha.3][index],
                diameter: frame.0,
                x: frame.1,
                y: frame.2,
                drift: frame.3,
                blur: frame.4
            )
        }
    }
}
