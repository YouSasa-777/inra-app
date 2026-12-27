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

// MARK: - Per-chart curve style

enum InraChartStyle: String, CaseIterable, Identifiable {
    case capsule
    case line

    var id: String { rawValue }
    var title: String {
        switch self {
        case .capsule: return "胶囊曲线"
        case .line: return "普通曲线"
        }
    }
}

enum InraChartStyleKey: String, CaseIterable, Identifiable {
    case bodyBattery
    case recovery
    case hrv
    case restingHR
    case sleep
    case fatigue
    case fitness
    case form
    case dailyLoad
    case ramp
    case loadOverview
    case rideSpeedZone
    case rideHeartZone
    case ridePowerZone
    case rideMultiSeries

    var id: String { rawValue }
    var storageKey: String { "inra.chart_style.v1.\(rawValue)" }

    var title: String {
        switch self {
        case .bodyBattery: return "全天身体电量"
        case .recovery: return "恢复圆环"
        case .hrv: return "HRV 趋势"
        case .restingHR: return "静息心率趋势"
        case .sleep: return "睡眠趋势"
        case .fatigue: return "疲劳趋势"
        case .fitness: return "体能趋势"
        case .form: return "状态趋势"
        case .dailyLoad: return "日常训练负荷"
        case .ramp: return "训练负荷坡度"
        case .loadOverview: return "体能 / 疲劳叠加图"
        case .rideSpeedZone: return "速度区间图"
        case .rideHeartZone: return "心率区间图"
        case .ridePowerZone: return "功率区间图"
        case .rideMultiSeries: return "多指标曲线图"
        }
    }

    var subtitle: String {
        switch self {
        case .bodyBattery: return "摘要与身体电量详情"
        case .recovery: return "摘要里的恢复状态环"
        case .hrv, .restingHR, .sleep, .fatigue, .fitness, .form:
            return "摘要小图与对应详情"
        case .dailyLoad: return "体能页近 28 天训练负荷"
        case .ramp: return "体能页训练负荷坡度"
        case .loadOverview: return "体能页体能与疲劳叠加"
        case .rideSpeedZone: return "运动详情 · 速度"
        case .rideHeartZone: return "运动详情 · 心率"
        case .ridePowerZone: return "运动详情 · 功率"
        case .rideMultiSeries: return "运动详情 · 多图表"
        }
    }

    static let summaryKeys: [InraChartStyleKey] = [
        .bodyBattery, .recovery, .hrv, .restingHR, .sleep, .fatigue, .fitness, .form, .dailyLoad, .ramp, .loadOverview,
    ]
    static let rideKeys: [InraChartStyleKey] = [
        .rideSpeedZone, .rideHeartZone, .ridePowerZone, .rideMultiSeries,
    ]
}

/// Reads one chart's saved style. ViewBuilder call sites use this so switching
/// a chart in Appearance immediately updates every occurrence of that chart.
struct InraChartStyleReader<Content: View>: View {
    let key: InraChartStyleKey
    let content: (InraChartStyle) -> Content
    @AppStorage private var raw: String

    init(key: InraChartStyleKey, @ViewBuilder content: @escaping (InraChartStyle) -> Content) {
        self.key = key
        self.content = content
        _raw = AppStorage(wrappedValue: InraChartStyle.capsule.rawValue, key.storageKey)
    }

    var body: some View {
        content(InraChartStyle(rawValue: raw) ?? .capsule)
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

/// Background glow palettes for the black live-island cards. Each theme has a
/// two-or-three-color Apple Health-style band at the top, fading into a neutral
/// gray below so the flat black cards stay legible. Colors are Apple system
/// semantic colors; light and dark variants resolve automatically.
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
        case .mist: return "冰蓝、紫与蜜桃"
        case .aurora: return "青绿、蓝与紫电"
        case .dusk: return "杏橙、玫瑰与紫"
        case .tide: return "海青、薄荷与晴空"
        case .ember: return "炽橙、红与洋红"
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

    /// Bottom of the fade: system gray in both appearances.
    func baseColor(for scheme: ColorScheme) -> Color {
        _ = scheme
        return Color.inraDynamic(light: 0xF2F2F7, dark: 0x151517)
    }

    /// Horizontal top colors, left → right. The ambient background fades these
    /// into `baseColor` below, like Apple Health's tinted summary header.
    func gradientColors(for scheme: ColorScheme) -> [Color] {
        let colors: [UIColor]
        switch self {
        case .mist:
            colors = [.systemBlue, .systemPurple, .systemOrange]
        case .aurora:
            colors = [.systemTeal, .systemBlue, .systemPurple]
        case .dusk:
            colors = [.systemOrange, .systemPink, .systemPurple]
        case .tide:
            colors = [.systemMint, .systemTeal, .systemBlue]
        case .ember:
            colors = [.systemOrange, .systemRed, .systemPink]
        }
        _ = scheme
        return colors.map { Color(uiColor: $0) }
    }
}

// MARK: - Custom appearance: hex colors, swatches, and background storage

extension UIColor {
    convenience init?(inraHex string: String) {
        let cleaned = string.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, let value = UInt32(cleaned, radix: 16) else { return nil }
        self.init(hex: value)
    }

    var inraHexString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard getRed(&r, green: &g, blue: &b, alpha: &a) else { return "#FFFFFF" }
        func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", channel(r), channel(g), channel(b))
    }

    /// Used to flip the text / secondary colors when a custom module
    /// background is lighter than the default black card.
    var inraIsLightBackground: Bool {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard getRed(&r, green: &g, blue: &b, alpha: &a) else { return false }
        return (0.299 * r + 0.587 * g + 0.114 * b) > 0.58
    }
}

extension String {
    var inraNormalizedHex: String? {
        let cleaned = trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, UInt32(cleaned, radix: 16) != nil else { return nil }
        return "#" + cleaned.uppercased()
    }
}

enum InraColorPalette {
    /// Apple system colors plus a small neutral / pastel set for quick picks.
    static let swatches: [String] = [
        "#FF453A", "#FF9F0A", "#FFD60A", "#30D158", "#63E6E2", "#40C8E0",
        "#64D2FF", "#0A84FF", "#5E5CE6", "#BF5AF2", "#FF375F", "#AC8E68",
        "#FFFFFF", "#F2F2F7", "#C7C7CC", "#8E8E93", "#48484A", "#1C1C1E",
        "#151517", "#050506", "#B8D8F5", "#DCD1F4", "#F1D2C4", "#CDE8D0"
    ]

    static let recentKey = "inra.color_picker_recent.v1"

    static func loadRecent() -> [String] {
        (UserDefaults.standard.stringArray(forKey: recentKey) ?? []).compactMap { $0.inraNormalizedHex }
    }

    static func addRecent(_ hex: String) {
        guard let normalized = hex.inraNormalizedHex else { return }
        var values = loadRecent()
        values.removeAll { $0 == normalized }
        values.insert(normalized, at: 0)
        UserDefaults.standard.set(Array(values.prefix(24)), forKey: recentKey)
    }
}

enum InraBackgroundStorage {
    static let topGlowEnabledKey = "inra.background.top_glow_enabled.v1"
    static let topGlowModeKey = "inra.background.top_glow_mode.v1"
    static let topGlowSingleColorKey = "inra.background.top_glow_single.v1"
    static let topGlowColorAKey = "inra.background.top_glow_a.v1"
    static let topGlowColorBKey = "inra.background.top_glow_b.v1"
    static let topGlowSpeedKey = "inra.background.top_glow_speed.v1"
    static let mainColorKey = "inra.background.main_color.v1"
    static let imageTokenKey = "inra.background.image_token.v1"

    static let defaultTopSingle = "#40C8E0"
    static let defaultTopA = "#40C8E0"
    static let defaultTopB = "#BF5AF2"
    static let defaultSpeed: Double = 0.35
    static let defaultMainLight = "#F2F2F7"
    static let defaultMainDark = "#151517"

    static func defaultMainHex(for scheme: ColorScheme) -> String {
        scheme == .dark ? defaultMainDark : defaultMainLight
    }
}

enum InraCustomBackgroundImageStore {
    private static var cachedToken: String?
    private static var cachedImage: UIImage?

    private static var fileURL: URL {
        let fileManager = FileManager.default
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("inra-custom-background.jpg")
    }

    /// Backgrounds are rendered behind every screen, so never keep a full
    /// camera-resolution image around. Downscale once on import and keep the
    /// decoded copy in memory instead of reading the file on each view update.
    private static func preparedImage(_ image: UIImage, maxDimension: CGFloat = 1800) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxDimension else { return image }
        let scale = maxDimension / longest
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// Returns the new image token on success.
    static func save(_ image: UIImage) -> String? {
        let prepared = preparedImage(image)
        guard let data = prepared.jpegData(compressionQuality: 0.84) else { return nil }
        do {
            try data.write(to: fileURL, options: .atomic)
            let token = UUID().uuidString
            cachedToken = token
            cachedImage = prepared
            return token
        } catch {
            return nil
        }
    }

    static func image(for token: String) -> UIImage? {
        guard !token.isEmpty else { return nil }
        if cachedToken == token, let cachedImage { return cachedImage }
        guard let original = UIImage(contentsOfFile: fileURL.path) else { return nil }
        let image = preparedImage(original)
        // Images chosen before this cache existed may still be full camera
        // resolution. Shrink and rewrite them once so the next launches are fast.
        if image !== original, let data = image.jpegData(compressionQuality: 0.84) {
            try? data.write(to: fileURL, options: .atomic)
        }
        cachedToken = token
        cachedImage = image
        return image
    }

    static func remove() {
        try? FileManager.default.removeItem(at: fileURL)
        cachedToken = nil
        cachedImage = nil
    }

    // MARK: Per-preset copies

    private static var presetDirectoryURL: URL {
        let fileManager = FileManager.default
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("InraPresetBackgrounds", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func presetFileURL(for id: String) -> URL {
        let safeID = id.replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: ":", with: "_")
        return presetDirectoryURL.appendingPathComponent("\(safeID).jpg")
    }

    /// Copies the current background image so a later image change cannot
    /// alter an already-saved appearance preset.
    static func copyCurrentImageToPreset(id: String) -> Bool {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: fileURL.path) else { return false }
        let destination = presetFileURL(for: id)
        do {
            try? fileManager.removeItem(at: destination)
            try fileManager.copyItem(at: fileURL, to: destination)
            return true
        } catch {
            return false
        }
    }

    static func removePresetImage(id: String) {
        try? FileManager.default.removeItem(at: presetFileURL(for: id))
    }

    /// Makes a preset's image current again and returns a fresh cache token.
    static func applyPresetImage(id: String) -> String? {
        let fileManager = FileManager.default
        let source = presetFileURL(for: id)
        guard fileManager.fileExists(atPath: source.path),
              let image = UIImage(contentsOfFile: source.path) else { return nil }
        do {
            try? fileManager.removeItem(at: fileURL)
            try fileManager.copyItem(at: source, to: fileURL)
            let token = UUID().uuidString
            cachedToken = token
            cachedImage = image
            return token
        } catch {
            return nil
        }
    }
}
