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
