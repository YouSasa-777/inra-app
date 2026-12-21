import SwiftUI
import UIKit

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
    static let inraModuleCard = Color.inraDynamic(light: 0xFFFFFF, dark: 0x1C1C1E)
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
}

/// The luminous glow field shared by every main screen. The palette is
/// selectable in Settings → Background Glow; colors remain Apple system colors.
struct InraAmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(InraGlowTheme.storageKey) private var glowThemeRaw = InraGlowTheme.mist.rawValue
    @AppStorage(InraGlowTheme.intensityKey) private var glowIntensity = InraGlowTheme.defaultIntensity
    @AppStorage(InraGlowTheme.motionKey) private var glowMotionEnabled = true
    @State private var glowDrift = false

    var body: some View {
        GeometryReader { proxy in
            let theme = InraGlowTheme(rawValue: glowThemeRaw) ?? .mist
            let blobs = theme.blobs(for: colorScheme)
            let longestSide = max(proxy.size.width, proxy.size.height)
            let animates = glowMotionEnabled && !reduceMotion

            ZStack {
                theme.baseColor(for: colorScheme)
                ZStack {
                    ForEach(Array(blobs.enumerated()), id: \.offset) { index, blob in
                        let direction: CGFloat = index.isMultiple(of: 2) ? 1 : -1
                        let shift = glowDrift ? blob.drift : -blob.drift
                        Circle()
                            .fill(blob.color.opacity(blob.opacity))
                            .frame(width: longestSide * blob.diameter, height: longestSide * blob.diameter)
                            .blur(radius: blob.blur)
                            .position(
                                x: proxy.size.width * (blob.x + direction * shift),
                                y: proxy.size.height * (blob.y + direction * shift * 0.7)
                            )
                    }
                }
                .opacity(glowIntensity)
                .animation(
                    animates ? .easeInOut(duration: 17).repeatForever(autoreverses: true) : nil,
                    value: glowDrift
                )
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .onAppear { glowDrift = animates }
            .onChange(of: animates) { _, newValue in
                glowDrift = newValue
            }
        }
        .ignoresSafeArea()
    }
}

struct InraCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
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
                .font(.system(size: 20, weight: .semibold))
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
            .font(.system(size: 12, weight: .semibold, design: .rounded))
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
                    .font(.system(size: 29, weight: .semibold, design: .rounded))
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
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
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
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}
