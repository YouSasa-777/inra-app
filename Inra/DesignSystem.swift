import Foundation
import SwiftUI
import UIKit

extension Font {
    /// Dense metric/chart layouts use explicit point sizes, so they do not
    /// inherit Dynamic Type automatically. Scale them with UIKit's metrics
    /// (capped at 1.25× so fixed-width chart columns do not overflow at the
    /// largest accessibility sizes; verified at AX XXXL). Full per-page reflow
    /// remains a later
    /// accessibility pass.
    static func inraSystem(
        size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default
    ) -> Font {
        let scaled = UIFontMetrics(forTextStyle: .body).scaledValue(for: size)
        return .system(size: min(scaled, size * 1.25), weight: weight, design: design)
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

extension Color {
    static func inraDynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// Accent roles follow the theme chosen in 设置 → 外观 → 主题颜色.
    static var inraAccent: Color { InraThemeColor.current.accent }
    static var inraAccentSecondary: Color { InraThemeColor.current.secondary }

    static let inraCanvas = Color.inraDynamic(light: 0xF4F2F7, dark: 0x07060B)
    static let inraCard = Color.inraDynamic(light: 0xFFFFFF, dark: 0x15131C)
    /// Apple Health-style grouped card surface: white in light mode, #1C1C1E in dark.
    static let inraModuleCard = Color.inraDynamic(light: 0xFFFFFF, dark: 0x050506)
    static let inraModuleStroke = Color.inraDynamic(light: 0xE5E5EA, dark: 0x2C2C2E)
    static let inraField = Color.inraDynamic(light: 0xF3F0F7, dark: 0x211D2B)
    static let inraBackground = Color.inraDynamic(light: 0xF4F2F7, dark: 0x07060B)
    static let inraText = Color(uiColor: .label)
    static let inraSecondaryText = Color.inraDynamic(light: 0x6C6C70, dark: 0x98989F)
    static let inraTertiaryText = Color.inraDynamic(light: 0x8E8E93, dark: 0x6C6C70)
    static let inraSeparator = Color.inraDynamic(light: 0xE5E5EA, dark: 0x2C2C2E)

    static let inraHeroBase = Color(red: 0.042, green: 0.034, blue: 0.060)
    static let inraRoseLight = Color(red: 0.98, green: 0.20, blue: 0.40)
    static let inraVioletLight = Color(red: 0.44, green: 0.25, blue: 0.97)

    /// Activity metrics keep their Apple-style hues on dark cards. On a light
    /// module surface only the glaring yellow/green pair is shifted to a
    /// softer, still saturated tone; purple, red and blue stay unchanged.
    func inraAdaptiveInk(for colorScheme: ColorScheme) -> Color {
        guard colorScheme == .light else { return self }
        let ui = UIColor(self)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return self
        }
        if abs(red - 0.980) < 0.02, abs(green - 0.898) < 0.02, abs(blue - 0.337) < 0.02 {
            return Color(red: 181 / 255, green: 138 / 255, blue: 18 / 255)
        }
        if abs(red - 0.741) < 0.02, abs(green - 0.992) < 0.02, abs(blue - 0.310) < 0.02 {
            return Color(red: 118 / 255, green: 155 / 255, blue: 18 / 255)
        }
        return self
    }
}

private struct InraModuleDetailTintKey: EnvironmentKey {
    static let defaultValue: Color? = nil
}

private struct InraModuleDetailBackgroundKey: EnvironmentKey {
    static let defaultValue: Color? = nil
}

private struct InraModuleDetailSurfaceIsLightKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var inraModuleDetailTint: Color? {
        get { self[InraModuleDetailTintKey.self] }
        set { self[InraModuleDetailTintKey.self] = newValue }
    }

    var inraModuleDetailBackground: Color? {
        get { self[InraModuleDetailBackgroundKey.self] }
        set { self[InraModuleDetailBackgroundKey.self] = newValue }
    }

    /// Whether this module has an explicitly chosen light background. The
    /// activity detail page keeps its dark hero/map chrome, so only its cards
    /// should switch their text to the light-surface palette.
    var inraModuleDetailSurfaceIsLight: Bool {
        get { self[InraModuleDetailSurfaceIsLightKey.self] }
        set { self[InraModuleDetailSurfaceIsLightKey.self] = newValue }
    }
}

extension View {
    /// Carry a summary module's theme color and background into its detail page.
    func inraModuleDetailTheme(kind: SummaryModuleKind) -> some View {
        modifier(InraModuleDetailThemeModifier(kind: kind))
    }
}

private struct InraModuleDetailThemeModifier: ViewModifier {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.colorScheme) private var baseScheme
    let kind: SummaryModuleKind

    @ViewBuilder
    func body(content: Content) -> some View {
        let tint = model.customModuleColor(for: kind) ?? fallbackTint
        if let background = model.customModuleBackground(for: kind) {
            let light = model.moduleBackgroundHex(for: kind)
                .flatMap { UIColor(inraHex: $0) }
                .map(\.inraIsLightBackground) ?? false
            content
                .environment(\.inraModuleDetailTint, tint)
                .environment(\.inraModuleDetailBackground, background)
                .environment(\.inraModuleDetailSurfaceIsLight, light)
                .environment(\.colorScheme, light ? .light : .dark)
                .tint(tint)
                .accentColor(tint)
        } else if baseScheme == .dark {
            // Dark-mode detail pages use the same flat black card surface as
            // the summary tiles; light mode keeps the native grouped card.
            content
                .environment(\.inraModuleDetailTint, tint)
                .environment(\.inraModuleDetailBackground, Color(uiColor: UIColor(hex: 0x050506)))
                .environment(\.inraModuleDetailSurfaceIsLight, false)
                .tint(tint)
                .accentColor(tint)
        } else {
            content
                .environment(\.inraModuleDetailTint, tint)
                .environment(\.inraModuleDetailBackground, nil)
                .environment(\.inraModuleDetailSurfaceIsLight, false)
                .tint(tint)
                .accentColor(tint)
        }
    }

    private var fallbackTint: Color {
        if model.colorMode == .theme { return Color.inraAccent }
        switch kind {
        case .recovery:
            return InraModulePalette.recovery(model.recovery.recoveryScore)
        case .bodyBattery:
            return InraModulePalette.bodyBattery(model.recovery.bodyBatteryCurrent ?? model.recovery.bodyBatteryMorning)
        case .fatigue: return InraModulePalette.orange
        case .hrv: return InraModulePalette.teal
        case .restingHR: return InraModulePalette.red
        case .sleep: return InraModulePalette.purple
        case .steps: return InraModulePalette.green
        case .checkIn: return InraModulePalette.yellow
        case .recentRide, .appleWorkout: return InraModulePalette.pink
        case .trainingLoad: return InraModulePalette.blue
        case .form:
            let load = TrainingLoadAnalytics.compute(
                rides: model.rides,
                now: Date(),
                formDisplay: model.trainingLoadFormDisplay
            )
            return load.status.tint
        }
    }
}

/// Customizable background: a main color or image, plus an optional flowing
/// Apple Health-style top glow that melts into the base.
struct InraAmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(InraBackgroundStorage.topGlowEnabledKey) private var topGlowEnabled = true
    @AppStorage(InraBackgroundStorage.topGlowModeKey) private var topGlowModeRaw = "dual"
    @AppStorage(InraBackgroundStorage.topGlowSingleColorKey) private var singleGlowHex = InraBackgroundStorage.defaultTopSingle
    @AppStorage(InraBackgroundStorage.topGlowColorAKey) private var topGlowAHex = InraBackgroundStorage.defaultTopA
    @AppStorage(InraBackgroundStorage.topGlowColorBKey) private var topGlowBHex = InraBackgroundStorage.defaultTopB
    @AppStorage(InraBackgroundStorage.topGlowSpeedKey) private var topGlowSpeed = InraBackgroundStorage.defaultSpeed
    @AppStorage(InraBackgroundStorage.mainColorKey) private var mainColorHex = ""
    @AppStorage(InraBackgroundStorage.imageTokenKey) private var imageToken = ""

    var body: some View {
        GeometryReader { proxy in
            let bandHeight = min(max(proxy.size.height * 0.46, 300), 430)
            let fallbackMain = UIColor(hex: colorScheme == .dark ? 0x151517 : 0xF2F2F7)
            let mainColor = Color(uiColor: UIColor(inraHex: mainColorHex) ?? fallbackMain)
            let singleColor = Color(uiColor: UIColor(inraHex: singleGlowHex) ?? UIColor(hex: 0x40C8E0))
            let colorA = Color(uiColor: UIColor(inraHex: topGlowAHex) ?? UIColor(hex: 0x40C8E0))
            let colorB = Color(uiColor: UIColor(inraHex: topGlowBHex) ?? UIColor(hex: 0xBF5AF2))
            let glowColors = topGlowModeRaw == "single" ? [singleColor] : [colorA, colorB]
            let customImage = imageToken.isEmpty ? nil : InraCustomBackgroundImageStore.image(for: imageToken)

            ZStack(alignment: .top) {
                mainColor

                if let image = customImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                        .overlay(Color.black.opacity(colorScheme == .dark ? 0.26 : 0.10))
                }

                if topGlowEnabled {
                    InraAnimatedTopGlow(
                        colors: glowColors,
                        speed: topGlowSpeed,
                        height: bandHeight,
                        isPausedByImage: customImage != nil
                    )
                        .opacity(colorScheme == .dark ? 1.0 : 0.72)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
    }
}

private struct InraAnimatedTopGlow: View {
    let colors: [Color]
    let speed: Double
    let height: CGFloat
    var isPausedByImage = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion || speed <= 0.001 || isPausedByImage {
            InraTopGlowBand(colors: colors, phase: 0, height: height)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 10.0)) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let phase = sin(time * (0.25 + speed * 0.9))
                InraTopGlowBand(colors: colors, phase: phase, height: height)
            }
        }
    }
}

struct InraTopGlowBand: View {
    let colors: [Color]
    let phase: Double
    let height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let flowColors: [Color] = colors.count == 1
                ? [colors[0].opacity(0.62), colors[0], colors[0].opacity(0.62)]
                : [colors[0], colors[1], colors[0]]

            LinearGradient(colors: flowColors, startPoint: .leading, endPoint: .trailing)
                .frame(width: width * 1.9, height: height)
                .offset(x: -width * 0.45 + CGFloat(phase) * width * 0.28)
                .frame(width: width, height: height, alignment: .leading)
                .clipped()
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0.0),
                            .init(color: .black.opacity(0.92), location: 0.18),
                            .init(color: .black.opacity(0.62), location: 0.38),
                            .init(color: .black.opacity(0.22), location: 0.68),
                            .init(color: .clear, location: 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
        .frame(height: height)
    }
}

struct InraCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.inraModuleDetailBackground) private var moduleDetailBackground
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if let moduleDetailBackground {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(moduleDetailBackground)
                } else {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.inraModuleCard)
                        .overlay(
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .strokeBorder(Color.inraModuleStroke.opacity(colorScheme == .dark ? 0.75 : 0.6), lineWidth: 0.6)
                        )
                        .shadow(
                            color: Color.black.opacity(colorScheme == .dark ? 0.0 : 0.055),
                            radius: 22,
                            x: 0,
                            y: 9
                        )
                }
            }
    }
}

/// A dark, glowing card — the icon's keyhole light becomes the hero surface.
struct InraHeroCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                GeometryReader { proxy in
                    ZStack {
                        Color.inraHeroBase
                        Circle()
                            .fill(Color.inraRoseLight)
                            .frame(width: 330, height: 330)
                            .blur(radius: 82)
                            .opacity(0.56)
                            .position(x: proxy.size.width * 0.04, y: -18)
                        Circle()
                            .fill(Color.inraVioletLight)
                            .frame(width: 340, height: 340)
                            .blur(radius: 88)
                            .opacity(0.58)
                            .position(x: proxy.size.width * 0.96, y: proxy.size.height * 0.96)
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.20), Color.white.opacity(0.03), Color.white.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: Color.black.opacity(0.20), radius: 26, x: 0, y: 14)
    }
}

struct InraSectionTitle: View {
    let title: String
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.inraSystem(size: 20, weight: .semibold))
                .tracking(-0.2)
                .foregroundStyle(Color.inraText)
            if let caption {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
    }
}

struct InraEyebrow: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.inraSystem(size: 12, weight: .semibold, design: .rounded))
            .tracking(0.8)
            .foregroundStyle(Color.inraSecondaryText)
    }
}

struct InraMetricCell: View {
    let title: String
    let value: String
    let unit: String
    var footnote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.inraSecondaryText)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.inraSystem(size: 29, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inraText)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
            if let footnote {
                Text(footnote)
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A quiet gradient button used for the main action on a card.
struct InraGradientButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.inraSystem(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.87, green: 0.28, blue: 0.51),
                        Color(red: 0.49, green: 0.31, blue: 0.90),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.82 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}
