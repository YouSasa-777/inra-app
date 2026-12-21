import SwiftUI
import UIKit

struct ThemeColorSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                ForEach(InraColorMode.allCases) { mode in
                    Button {
                        selectColorMode(mode)
                    } label: {
                        HStack(spacing: 14) {
                            colorModeIcon(mode)
                                .frame(width: 46, height: 46)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(mode.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(mode.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if model.colorMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .accessibilityLabel("当前选择")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("配色方式")
            } footer: {
                Text("「主题色」让所有图标和圆环跟随所选主题色；「功能色」按每个模块的含义和数值自动着色。主题色仍用于按钮、导航和强调文字。")
            }

            Section {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    ForEach(InraThemeColor.allCases) { theme in
                        Button {
                            select(theme)
                        } label: {
                            ThemeWatercolorCard(theme: theme, isSelected: model.themeColor == theme)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(theme.name)，\(theme.subtitle)\(model.themeColor == theme ? "，当前选择" : "")")
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } header: {
                Text("主题颜色")
            } footer: {
                Text("色块是水墨晕染预览；选中后图标、圆环、曲线和强调文字会使用对应主题色。浅色与深色模式会自动调整明暗。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("主题颜色")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func select(_ theme: InraThemeColor) {
        guard theme != model.themeColor else { return }
        model.setThemeColor(theme)
        InraHaptics.impact(.light, intensity: 0.7)
    }

    private func selectColorMode(_ mode: InraColorMode) {
        guard mode != model.colorMode else { return }
        model.setColorMode(mode)
        InraHaptics.impact(.light, intensity: 0.7)
    }

    @ViewBuilder
    private func colorModeIcon(_ mode: InraColorMode) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.inraField)
            if mode == .theme {
                Image(systemName: mode.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
            } else {
                HStack(spacing: 3) {
                    Circle().fill(InraModulePalette.green).frame(width: 7, height: 7)
                    Circle().fill(InraModulePalette.yellow).frame(width: 7, height: 7)
                    Circle().fill(InraModulePalette.blue).frame(width: 7, height: 7)
                    Circle().fill(InraModulePalette.purple).frame(width: 7, height: 7)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Watercolor theme cards

private struct ThemeWatercolorBlob {
    let color: Color
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat
    let blur: CGFloat
    let opacity: Double
}

private struct ThemeWatercolorArt: View {
    let theme: InraThemeColor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                let colors = theme.previewSwatches
                let index = InraThemeColor.allCases.firstIndex(of: theme) ?? 0
                let mirrored = index % 2 == 1
                let blobs = [
                    ThemeWatercolorBlob(color: colors[1], x: 0.68, y: 0.22, width: 0.82, height: 0.30, blur: 15, opacity: 0.94),
                    ThemeWatercolorBlob(color: colors[2], x: 0.50, y: 0.48, width: 0.62, height: 0.24, blur: 14, opacity: 0.88),
                    ThemeWatercolorBlob(color: colors[3], x: 0.76, y: 0.80, width: 0.72, height: 0.28, blur: 15, opacity: 0.90),
                    ThemeWatercolorBlob(color: colors[4], x: 0.30, y: 0.38, width: 0.45, height: 0.22, blur: 16, opacity: 0.62),
                    ThemeWatercolorBlob(color: colors[1], x: 0.74, y: 0.56, width: 0.75, height: 0.55, blur: 25, opacity: 0.30)
                ]

                ZStack {
                    LinearGradient(
                        colors: [colors[0], colors[0].opacity(0.88), colors[3].opacity(0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    ZStack {
                        ForEach(Array(blobs.enumerated()), id: \.offset) { offset, blob in
                            let phase = Double(offset) * 1.57 + Double(index) * 0.83
                        let angle = time * (Double.pi / 2) + phase
                            let baseX = w * (mirrored ? 1 - blob.x : blob.x)
                            let baseY = h * blob.y
                            let driftX = CGFloat(sin(angle)) * w * (0.10 + CGFloat(offset % 3) * 0.024)
                            let driftY = CGFloat(cos(angle * 0.86 + 0.9)) * h * (0.075 + CGFloat((offset + 1) % 3) * 0.022)
                            let scale = 1 + CGFloat(sin(angle * 0.95 + 0.6)) * 0.17
                            let opacity = blob.opacity * (0.84 + 0.16 * sin(angle * 0.9 + 0.8))

                            Ellipse()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            blob.color.opacity(opacity),
                                            blob.color.opacity(opacity * 0.62),
                                            blob.color.opacity(0)
                                        ],
                                        center: .center,
                                        startRadius: 0,
                                        endRadius: max(w * blob.width, h * blob.height) * 0.56
                                    )
                                )
                                .frame(width: w * blob.width, height: h * blob.height)
                                .scaleEffect(scale)
                                .rotationEffect(.degrees(sin(angle * 0.95) * 24))
                                .position(x: baseX + driftX, y: baseY + driftY)
                                .blur(radius: blob.blur)
                        }
                    }
                    .rotationEffect(.degrees(sin(time * 1.05) * 10))

                    RadialGradient(
                        colors: [Color.white.opacity(0.36), Color.white.opacity(0.10), Color.white.opacity(0)],
                        center: UnitPoint(x: 0.18, y: 0.28),
                        startRadius: 0,
                        endRadius: max(w, h) * 0.72
                    )
                }
            }
        }
    }
}

// MARK: - Glow settings

struct GlowSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    ForEach(InraGlowTheme.allCases) { theme in
                        Button {
                            select(theme)
                        } label: {
                            GlowThemeTile(theme: theme, isSelected: model.glowTheme == theme)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(theme.name)，\(theme.subtitle)\(model.glowTheme == theme ? "，当前选择" : "")")
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } header: {
                Text("光晕颜色")
            } footer: {
                Text("光晕使用 Apple 系统语义色；浅色与深色模式会自动取各自的明暗版本。只改变背景，不影响数据、摘要和主题色。")
            }

            Section {
                HStack(spacing: 12) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                    Slider(
                        value: Binding(
                            get: { model.glowIntensity },
                            set: { model.setGlowIntensity($0) }
                        ),
                        in: 0.30...1.0,
                        step: 0.01
                    )
                    .tint(Color.inraAccent)
                    .accessibilityLabel("光晕强度")
                    Text("\(Int((model.glowIntensity * 100).rounded()))%")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Color.inraSecondaryText)
                        .frame(width: 38, alignment: .trailing)
                }
                .listRowBackground(Color.inraCard)

                Toggle(isOn: Binding(
                    get: { model.glowMotionEnabled },
                    set: { model.setGlowMotionEnabled($0) }
                )) {
                    Label("缓慢流动", systemImage: "wind")
                }
                .tint(Color.inraAccent)
                .listRowBackground(Color.inraCard)
            } header: {
                Text("光晕强度")
            } footer: {
                Text("流动是幅度很小的缓慢漂移；开启「减少动态效果」后会自动静止。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("背景光晕")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func select(_ theme: InraGlowTheme) {
        guard theme != model.glowTheme else { return }
        model.setGlowTheme(theme)
        InraHaptics.impact(.light, intensity: 0.7)
    }
}

private struct GlowThemeTile: View {
    let theme: InraGlowTheme
    let isSelected: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            GeometryReader { proxy in
                let blobs = theme.blobs(for: colorScheme)
                ZStack {
                    theme.baseColor(for: colorScheme)
                    ForEach(Array(blobs.enumerated()), id: \.offset) { _, blob in
                        Circle()
                            .fill(blob.color.opacity(min(1, blob.opacity * 1.5)))
                            .frame(width: proxy.size.width * blob.diameter, height: proxy.size.width * blob.diameter)
                            .blur(radius: 22)
                            .position(x: proxy.size.width * blob.x, y: proxy.size.height * blob.y)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
            }
            .frame(height: 70)

            Text(theme.name)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Text(theme.subtitle)
                .font(.caption2)
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(Color.inraModuleCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .strokeBorder(isSelected ? Color.inraAccent : Color.inraModuleStroke.opacity(0.65), lineWidth: isSelected ? 2 : 0.7)
        }
    }
}

private struct ThemeWatercolorCard: View {
    let theme: InraThemeColor
    let isSelected: Bool

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ThemeWatercolorArt(theme: theme)

            LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(0.60), location: 0),
                    .init(color: Color.white.opacity(0.16), location: 0.46),
                    .init(color: Color.white.opacity(0), location: 1)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 4) {
                    Spacer(minLength: 4)
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(width: 19, height: 19)
                            .background(Color.black.opacity(0.5), in: Circle())
                            .accessibilityLabel("当前选择")
                    }
                }

                Spacer(minLength: 0)

                Text(theme.name)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(theme.previewNote)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.56))
                    .padding(.top, 2)
            }
            .padding(13)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 126)
        .clipShape(shape)
        .overlay {
            shape
                .strokeBorder(
                    Color.white.opacity(isSelected ? 0.98 : 0.48),
                    lineWidth: isSelected ? 2.2 : 0.8
                )
        }
        .overlay {
            if isSelected {
                shape
                    .strokeBorder(theme.accent.opacity(0.7), lineWidth: 1.1)
                    .padding(2.8)
            }
        }
        .shadow(
            color: isSelected ? theme.accent.opacity(0.38) : Color.black.opacity(0.16),
            radius: isSelected ? 10 : 5,
            x: 0,
            y: 3
        )
        .contentShape(shape)
    }
}

struct AppearanceModeSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                ForEach(InraAppearanceMode.allCases) { mode in
                    Button {
                        select(mode)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: mode.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                                .frame(width: 30)
                            Text(mode.name)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            if model.appearanceMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .accessibilityLabel("当前选择")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("显示模式")
            } footer: {
                Text("「跟随系统」会随 iPhone 的显示与亮度设置自动切换；也可以固定为浅色或深色。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("显示模式")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func select(_ mode: InraAppearanceMode) {
        guard mode != model.appearanceMode else { return }
        model.setAppearanceMode(mode)
        InraHaptics.impact(.light, intensity: 0.7)
    }
}

struct AppIconSettingsView: View {
    @State private var currentIcon: InraAppIcon = .radiance
    @State private var isChanging = false
    @State private var errorMessage: String?

    var body: some View {
        List {
            Section {
                ForEach(InraAppIcon.allCases) { icon in
                    Button {
                        select(icon)
                    } label: {
                        HStack(spacing: 14) {
                            Image(icon.previewAsset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 58, height: 58)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6)
                                }
                                .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 4)
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(icon.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(icon.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if currentIcon == icon {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .accessibilityLabel("当前图标")
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isChanging)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("主屏幕图标")
            } footer: {
                Text("切换时系统会弹出确认提示。只会更换 iPhone 主屏幕上的 Inra 图标，不会改变 App 数据或 Apple 健康中的记录。")
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Color.red)
                        .listRowBackground(Color.inraCard)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("图标")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            currentIcon = InraAppIcon.currentFromSystem
        }
    }

    private func select(_ icon: InraAppIcon) {
        guard !isChanging, icon != currentIcon else { return }
        isChanging = true
        errorMessage = nil
        UIApplication.shared.setAlternateIconName(icon.alternateName) { error in
            DispatchQueue.main.async {
                isChanging = false
                if let error {
                    errorMessage = "切换失败：\(error.localizedDescription)"
                } else {
                    currentIcon = icon
                    InraHaptics.impact(.light, intensity: 0.8)
                }
            }
        }
    }
}
