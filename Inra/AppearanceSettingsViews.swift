import SwiftUI
import UIKit
import PhotosUI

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
                                    .font(.inraSystem(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(mode.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if model.colorMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.inraSystem(size: 20, weight: .semibold))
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
                    .font(.inraSystem(size: 20, weight: .semibold))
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
                        .font(.inraSystem(size: 14, weight: .semibold))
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

            } header: {
                Text("光晕强度")
            } footer: {
                Text("顶部颜色会向下淡出，融进中性灰背景。强度越低，撞色越轻；纯黑卡片保持清晰可读。")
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
                let colors = theme.gradientColors(for: colorScheme)
                ZStack(alignment: .top) {
                    theme.baseColor(for: colorScheme)
                    LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                        .frame(width: proxy.size.width, height: proxy.size.height * 0.86)
                        .mask {
                            LinearGradient(
                                stops: [
                                    .init(color: .black, location: 0.0),
                                    .init(color: .black.opacity(0.75), location: 0.42),
                                    .init(color: .clear, location: 1.0),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
            }
            .frame(height: 70)

            Text(theme.name)
                .font(.inraSystem(size: 15, weight: .semibold))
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
                            .font(.inraSystem(size: 9, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(width: 19, height: 19)
                            .background(Color.black.opacity(0.5), in: Circle())
                            .accessibilityLabel("当前选择")
                    }
                }

                Spacer(minLength: 0)

                Text(theme.name)
                    .font(.inraSystem(size: 21, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.82))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(theme.previewNote)
                    .font(.inraSystem(size: 11, weight: .medium))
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
    @AppStorage(InraBackgroundStorage.mainColorKey) private var mainColorHex = ""
    @AppStorage(InraBackgroundStorage.imageTokenKey) private var imageToken = ""

    var body: some View {
        List {
            Section {
                ForEach(InraAppearanceMode.allCases) { mode in
                    Button {
                        select(mode)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: mode.icon)
                                .font(.inraSystem(size: 19, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                                .frame(width: 30)
                            Text(mode.name)
                                .font(.inraSystem(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            if model.appearanceMode == mode {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.inraSystem(size: 20, weight: .semibold))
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
                VStack(alignment: .leading, spacing: 4) {
                    Text("「跟随系统」会随 iPhone 的显示与亮度设置自动切换；也可以固定为浅色或深色。")
                    if let contrastNote {
                        Text(contrastNote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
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

    private var contrastNote: String? {
        if !imageToken.isEmpty {
            return "当前使用自定义图片：文字会自动按深色背景方案显示，以保证可读。"
        }
        guard !mainColorHex.isEmpty, let color = UIColor(inraHex: mainColorHex) else { return nil }
        return color.inraIsLightBackground
            ? "当前自定义主色是浅色：文字会自动按浅色表面显示。"
            : "当前自定义主色是深色：文字会自动按深色表面显示，以保证可读。"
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
                                    .font(.inraSystem(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text(icon.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            if currentIcon == icon {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.inraSystem(size: 20, weight: .semibold))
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

// MARK: - Appearance hub

struct AppearanceSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section("外观") {
                NavigationLink {
                    AppearancePresetsView()
                } label: {
                    AppSettingsRow(
                        icon: "rectangle.stack.fill",
                        tint: Color.inraAccent,
                        title: "外观预设",
                        subtitle: "官方预设 · 保存我的搭配"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    AppearanceModeSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "circle.lefthalf.filled",
                        tint: Color.inraAccent,
                        title: "显示模式",
                        subtitle: model.appearanceMode.name
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    ThemeColorSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "paintpalette.fill",
                        tint: Color.inraAccent,
                        title: "主题颜色",
                        subtitle: "主题色 / 功能色"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    ModuleColorSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "square.grid.2x2.fill",
                        tint: Color.inraAccent,
                        title: "模块颜色",
                        subtitle: "分别设置每个摘要模块的颜色"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    BackgroundSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "rectangle.fill",
                        tint: Color.inraAccent,
                        title: "背景",
                        subtitle: "顶部光晕 · 主色 · 自定义图片"
                    )
                }
                .listRowBackground(Color.inraCard)
            }

            Section("图表") {
                NavigationLink {
                    ChartStyleSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "chart.xyaxis.line",
                        tint: Color.inraAccent,
                        title: "图表样式",
                        subtitle: "每张图选择胶囊曲线或普通曲线"
                    )
                }
                .listRowBackground(Color.inraCard)
            }

            Section("界面") {
                NavigationLink {
                    NavigationBarSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "rectangle.bottomthird.inset.filled",
                        tint: Color.inraAccent,
                        title: "导航栏",
                        subtitle: "选择底部显示的标签"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    AppIconSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "app.badge.fill",
                        tint: Color.inraAccent,
                        title: "图标",
                        subtitle: "选择主屏幕上的 Inra 图标"
                    )
                }
                .listRowBackground(Color.inraCard)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("外观")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ChartStyleSettingsView: View {
    var body: some View {
        List {
            Section {
                ChartStyleLegendView()
                    .listRowBackground(Color.inraCard)
            } header: {
                Text("开关代表什么")
            } footer: {
                Text("打开 = 胶囊曲线（现在的高亮样式）；关闭 = 普通曲线（采样点直接连成折线）。每个图独立保存，不用展开菜单，改完立即生效。")
            }

            Section {
                ForEach(InraChartStyleKey.summaryKeys) { key in
                    ChartStyleSettingRow(key: key)
                }
            } header: {
                Text("摘要与趋势")
            } footer: {
                Text("默认保持现在的胶囊曲线。切换为「普通曲线」后，采样点会直接连成连续折线。每一项独立保存并立即生效。")
            }

            Section {
                ForEach(InraChartStyleKey.rideKeys) { key in
                    ChartStyleSettingRow(key: key)
                }
            } header: {
                Text("运动详情")
            } footer: {
                Text("区间图的普通曲线直接复用同一套分区色纵向渐变，不再使用单一平均色；胶囊模式保持原来的纵向渐变。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("图表样式")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ChartStyleSettingRow: View {
    let key: InraChartStyleKey
    @AppStorage private var style: InraChartStyle

    init(key: InraChartStyleKey) {
        self.key = key
        _style = AppStorage(wrappedValue: InraChartStyle.capsule, key.storageKey)
    }

    var body: some View {
        Toggle(isOn: Binding(
            get: { style == .capsule },
            set: { style = $0 ? .capsule : .line }
        )) {
            VStack(alignment: .leading, spacing: 2) {
                Text(key.title)
                    .font(.inraSystem(size: 16, weight: .medium))
                    .foregroundStyle(Color.inraText)
                Text(key.subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
        .tint(Color.inraAccent)
        .listRowBackground(Color.inraCard)
    }
}

private struct ChartStyleLegendView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                legendColumn(title: "开 · 胶囊曲线", style: .capsule)
                legendColumn(title: "关 · 普通曲线", style: .line)
            }
            Text("同一组采样点，开关打开时悬空成短胶囊，关闭时直接连成连续折线。")
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("示例图：开关打开表示胶囊曲线，关闭表示普通曲线。")
    }

    private func legendColumn(title: String, style: InraChartStyle) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ChartStyleSample(style: style)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.inraSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ChartStyleSample: View {
    let style: InraChartStyle
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Canvas { context, size in
            let values: [CGFloat] = [0.62, 0.42, 0.52, 0.3, 0.48, 0.44, 0.36, 0.24, 0.4, 0.66]
            let left: CGFloat = 5
            let right = max(left + 1, size.width - 5)
            let top: CGFloat = 6
            let bottom = max(top + 1, size.height - 6)
            let points = values.enumerated().map { index, value in
                CGPoint(
                    x: left + (right - left) * CGFloat(index) / CGFloat(max(values.count - 1, 1)),
                    y: bottom - (bottom - top) * value
                )
            }
            let tint = Color.inraAccent.inraAdaptiveInk(for: colorScheme)
            if style == .line {
                var path = Path()
                for (index, point) in points.enumerated() {
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                context.stroke(
                    path,
                    with: .linearGradient(
                        Gradient(colors: [tint.opacity(0.45), tint]),
                        startPoint: CGPoint(x: left, y: bottom),
                        endPoint: CGPoint(x: left, y: top)
                    ),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                )
            } else {
                let width: CGFloat = 3.2
                let length: CGFloat = 11
                for point in points {
                    let rect = CGRect(
                        x: point.x - width / 2,
                        y: min(point.y, bottom - length),
                        width: width,
                        height: length
                    )
                    context.fill(
                        Path(roundedRect: rect, cornerRadius: width / 2),
                        with: .linearGradient(
                            Gradient(colors: [tint, tint.opacity(0.45)]),
                            startPoint: CGPoint(x: rect.midX, y: rect.minY),
                            endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                        )
                    )
                }
            }
        }
        .frame(height: 48)
        .background(Color.inraField, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// MARK: - Module colors

private enum InraModuleColorRole: String {
    case background
    case theme

    var shortTitle: String {
        switch self {
        case .background: return "背景"
        case .theme: return "主题"
        }
    }

    var pickerTitle: String {
        switch self {
        case .background: return "模块背景颜色"
        case .theme: return "模块主题颜色"
        }
    }
}

private struct InraModuleColorEdit: Identifiable {
    let kind: SummaryModuleKind?
    let role: InraModuleColorRole
    var id: String { (kind?.rawValue ?? "all") + "-" + role.rawValue }
}

struct ModuleColorSettingsView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var editing: InraModuleColorEdit?

    var body: some View {
        List {
            Section {
                allModulesRow
                ForEach(SummaryModuleKind.allCases) { kind in
                    HStack(spacing: 10) {
                        Image(systemName: kind.icon)
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .foregroundStyle(currentThemeTint(for: kind))
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kind.title)
                                .font(.inraSystem(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Text(statusText(for: kind))
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        Spacer(minLength: 4)
                        colorButton(kind: kind, role: .background)
                        colorButton(kind: kind, role: .theme)
                    }
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("模块颜色")
            } footer: {
                Text("「所有模块」一次修改全部模块；下面的单个模块可再独立调整。每行左边「背景」改变卡片底色，右边「主题」改变图标、曲线、圆环和面积色。点色圆打开调色盘：系统色盘、常用色块、输入色号添加颜色。浅色背景会自动换用深色文字。")
            }

            if !model.moduleColors.isEmpty || !model.moduleBackgroundColors.isEmpty {
                Section {
                    Button("全部恢复默认", role: .destructive) {
                        model.resetModuleColors()
                    }
                    .listRowBackground(Color.inraCard)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("模块颜色")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { edit in
            InraColorPickerSheet(
                title: edit.kind.map { "\($0.title) · \(edit.role.pickerTitle)" }
                    ?? "所有模块 · \(edit.role.pickerTitle)",
                initialHex: edit.kind.map { currentHex(for: $0, role: edit.role) }
                    ?? allModulesInitialHex(for: edit.role)
            ) { hex in
                if let kind = edit.kind {
                    switch edit.role {
                    case .background:
                        model.setModuleBackgroundColor(hex, for: kind)
                    case .theme:
                        model.setModuleColor(hex, for: kind)
                    }
                } else {
                    switch edit.role {
                    case .background:
                        model.setAllModuleBackgroundColors(hex)
                    case .theme:
                        model.setAllModuleColors(hex)
                    }
                }
                InraHaptics.impact(.light, intensity: 0.7)
            }
        }
    }

    private var allModulesRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "square.grid.2x2.fill")
                .font(.inraSystem(size: 15, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text("所有模块")
                    .font(.inraSystem(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("一次修改全部模块")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
            Spacer(minLength: 4)
            allColorButton(role: .background, unified: unifiedColor(for: .background))
            allColorButton(role: .theme, unified: unifiedColor(for: .theme))
        }
        .listRowBackground(Color.inraCard)
    }

    private func allColorButton(role: InraModuleColorRole, unified: Color?) -> some View {
        Button {
            editing = InraModuleColorEdit(kind: nil, role: role)
        } label: {
            VStack(spacing: 4) {
                Group {
                    if let unified {
                        Circle().fill(unified)
                    } else {
                        Circle().fill(
                            AngularGradient(
                                colors: InraColorPalette.swatches.prefix(8).map {
                                    Color(uiColor: UIColor(inraHex: $0) ?? .gray)
                                },
                                center: .center
                            )
                        )
                    }
                }
                .frame(width: 28, height: 28)
                .overlay {
                    Circle().strokeBorder(Color.inraModuleStroke.opacity(0.85), lineWidth: 0.8)
                }
                Text(role.shortTitle)
                    .font(.inraSystem(size: 9, weight: .medium))
                    .foregroundStyle(Color.inraSecondaryText)
            }
            .frame(width: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("所有模块 \(role.pickerTitle)")
    }

    private func unifiedColor(for role: InraModuleColorRole) -> Color? {
        let hexes = SummaryModuleKind.allCases.map { currentHex(for: $0, role: role) }
        guard let first = hexes.first, hexes.allSatisfy({ $0 == first }) else { return nil }
        return Color(uiColor: UIColor(inraHex: first) ?? .gray)
    }

    private func allModulesInitialHex(for role: InraModuleColorRole) -> String {
        switch role {
        case .background:
            return model.moduleBackgroundColors[SummaryModuleKind.recovery.rawValue] ?? "#050506"
        case .theme:
            return model.moduleColors[SummaryModuleKind.recovery.rawValue] ?? "#30D158"
        }
    }

    private func colorButton(kind: SummaryModuleKind, role: InraModuleColorRole) -> some View {
        Button {
            editing = InraModuleColorEdit(kind: kind, role: role)
        } label: {
            VStack(spacing: 4) {
                Circle()
                    .fill(currentColor(for: kind, role: role))
                    .frame(width: 28, height: 28)
                    .overlay {
                        Circle().strokeBorder(Color.inraModuleStroke.opacity(0.85), lineWidth: 0.8)
                    }
                Text(role.shortTitle)
                    .font(.inraSystem(size: 9, weight: .medium))
                    .foregroundStyle(Color.inraSecondaryText)
            }
            .frame(width: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(kind.title) \(role.pickerTitle)")
    }

    private func statusText(for kind: SummaryModuleKind) -> String {
        let hasBackground = model.moduleBackgroundHex(for: kind) != nil
        let hasTheme = model.moduleColorHex(for: kind) != nil
        return "\(hasBackground ? "背景自定义" : "背景默认") · \(hasTheme ? "主题自定义" : "主题默认")"
    }

    private func currentColor(for kind: SummaryModuleKind, role: InraModuleColorRole) -> Color {
        switch role {
        case .background:
            return model.customModuleBackground(for: kind)
                ?? Color(uiColor: UIColor(hex: 0x050506))
        case .theme:
            return currentThemeTint(for: kind)
        }
    }

    private func currentThemeTint(for kind: SummaryModuleKind) -> Color {
        if let custom = model.customModuleColor(for: kind) { return custom }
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

    private func currentHex(for kind: SummaryModuleKind, role: InraModuleColorRole) -> String {
        switch role {
        case .background:
            return model.moduleBackgroundHex(for: kind) ?? "#050506"
        case .theme:
            if let saved = model.moduleColorHex(for: kind) { return saved }
            let uiColor = UIColor(currentThemeTint(for: kind))
                .resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
            return uiColor.inraHexString
        }
    }
}
// MARK: - Background

struct BackgroundSettingsView: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(InraBackgroundStorage.mainColorKey) private var mainColorHex = ""
    @AppStorage(InraBackgroundStorage.imageTokenKey) private var imageToken = ""
    @AppStorage(InraBackgroundStorage.topGlowEnabledKey) private var topGlowEnabled = true
    @AppStorage(InraBackgroundStorage.topGlowModeKey) private var topGlowModeRaw = "dual"
    @AppStorage(InraBackgroundStorage.topGlowSpeedKey) private var topGlowSpeed = InraBackgroundStorage.defaultSpeed
    @State private var showMainPicker = false
    @State private var showPhotoPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var photoError: String?

    private var mainHex: String {
        mainColorHex.inraNormalizedHex ?? InraBackgroundStorage.defaultMainHex(for: colorScheme)
    }

    private var mainColor: Color {
        Color(uiColor: UIColor(inraHex: mainHex) ?? .white)
    }

    private var topGlowSummary: String {
        guard topGlowEnabled else { return "已关闭" }
        let mode = topGlowModeRaw == "single" ? "单色" : "双色"
        let speed = Int((topGlowSpeed * 100).rounded())
        return "\(mode) · 流动速度 \(speed)%"
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    TopGlowSettingsView()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "sun.haze.fill")
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .foregroundStyle(Color.inraAccent)
                            .frame(width: 26)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("顶部光晕")
                                .font(.inraSystem(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Text(topGlowSummary)
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Spacer(minLength: 8)
                    }
                }
                .listRowBackground(Color.inraCard)

                Button {
                    showMainPicker = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "paintpalette.fill")
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .foregroundStyle(Color.inraAccent)
                            .frame(width: 26)
                        Text("主色")
                            .font(.inraSystem(size: 16, weight: .medium))
                            .foregroundStyle(Color.inraText)
                        Spacer(minLength: 8)
                        Circle()
                            .fill(mainColor)
                            .frame(width: 32, height: 32)
                            .overlay {
                                Circle().strokeBorder(Color.inraModuleStroke.opacity(0.9), lineWidth: 1)
                            }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.inraCard)
            } header: {
                Text("背景")
            } footer: {
                Text("「主色」没有二级页面：点这一行会直接展开调色盘。顶部光晕会从顶部向下淡出，露出主色或自定义图片。")
            }

            Section {
                if !imageToken.isEmpty, let image = InraCustomBackgroundImageStore.image(for: imageToken) {
                    HStack(spacing: 12) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("已使用自定义图片")
                                .font(.inraSystem(size: 15, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Text("图片只保存在这台设备")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Spacer(minLength: 6)
                        Button("更换") { showPhotoPicker = true }
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inraAccent)
                    }
                    .listRowBackground(Color.inraCard)
                    Button("移除自定义图片", role: .destructive) {
                        removeCustomImage()
                    }
                    .listRowBackground(Color.inraCard)
                } else {
                    Button {
                        showPhotoPicker = true
                    } label: {
                        Label("上传图片", systemImage: "photo.badge.plus")
                            .foregroundStyle(Color.inraAccent)
                    }
                    .listRowBackground(Color.inraCard)
                }
                if let photoError {
                    Text(photoError)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("自定义图片")
            } footer: {
                Text("上传一张图片作为底部与主色背景；顶部光晕仍会按上方开关叠加。使用图片时会暂停光晕流动、保存为适合屏幕的尺寸以保证流畅。图片不会离开本机。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("背景")
        .navigationBarTitleDisplayMode(.inline)
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, selected in
            guard let selected else { return }
            Task { @MainActor in
                do {
                    guard let data = try await selected.loadTransferable(type: Data.self),
                          let image = UIImage(data: data),
                          let token = InraCustomBackgroundImageStore.save(image) else {
                        photoError = "无法读取或保存这张图片"
                        photoItem = nil
                        return
                    }
                    photoError = nil
                    imageToken = token
                } catch {
                    photoError = "读取图片失败：\(error.localizedDescription)"
                }
                photoItem = nil
            }
        }
        .sheet(isPresented: $showMainPicker) {
            InraColorPickerSheet(title: "主色", initialHex: mainHex) { hex in
                mainColorHex = hex
                InraHaptics.impact(.light, intensity: 0.7)
            }
        }
    }

    private func removeCustomImage() {
        InraCustomBackgroundImageStore.remove()
        imageToken = ""
        photoItem = nil
        photoError = nil
    }
}

// MARK: - Top glow

struct TopGlowSettingsView: View {
    @AppStorage(InraBackgroundStorage.topGlowEnabledKey) private var enabled = true
    @AppStorage(InraBackgroundStorage.topGlowModeKey) private var modeRaw = "dual"
    @AppStorage(InraBackgroundStorage.topGlowSingleColorKey) private var singleHex = InraBackgroundStorage.defaultTopSingle
    @AppStorage(InraBackgroundStorage.topGlowColorAKey) private var colorAHex = InraBackgroundStorage.defaultTopA
    @AppStorage(InraBackgroundStorage.topGlowColorBKey) private var colorBHex = InraBackgroundStorage.defaultTopB
    @AppStorage(InraBackgroundStorage.topGlowSpeedKey) private var speed = InraBackgroundStorage.defaultSpeed
    @State private var editingColor: TopGlowColor?

    private enum TopGlowColor: String, Identifiable {
        case single, first, second
        var id: String { rawValue }
        var title: String {
            switch self {
            case .single: return "单色"
            case .first: return "第一颜色"
            case .second: return "第二颜色"
            }
        }
    }

    private var selectedMode: Binding<String> {
        Binding(get: { modeRaw == "single" ? "single" : "dual" }, set: { modeRaw = $0 })
    }

    var body: some View {
        List {
            Section {
                Toggle("顶部光晕", isOn: $enabled)
                    .tint(Color.inraAccent)
            } footer: {
                Text("关闭后，背景只剩主色或自定义图片。")
            }

            Section("模式") {
                Picker("模式", selection: selectedMode) {
                    Text("单色").tag("single")
                    Text("双色").tag("dual")
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.inraCard)
            }
            .disabled(!enabled)

            Section {
                if modeRaw == "single" {
                    colorRow(title: "颜色", hex: singleHex, target: .single)
                } else {
                    colorRow(title: "左色", hex: colorAHex, target: .first)
                    colorRow(title: "右色", hex: colorBHex, target: .second)
                }
            } header: {
                Text(modeRaw == "single" ? "单色" : "双色")
            } footer: {
                Text("点色圆打开调色盘：可用系统色盘、常用色块，或输入色号添加颜色。")
            }
            .disabled(!enabled)

            Section {
                HStack(spacing: 10) {
                    Image(systemName: "tortoise.fill")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                    Slider(value: $speed, in: 0...1, step: 0.01)
                        .tint(Color.inraAccent)
                        .accessibilityLabel("顶部光晕流动速度")
                    Image(systemName: "hare.fill")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
                .listRowBackground(Color.inraCard)
            } header: {
                Text("流动速度")
            } footer: {
                Text("速度从左侧的静止，到右侧的较快流动；光色会在顶部缓慢地来回流动。使用自定义图片时会自动暂停流动，移除图片后恢复。")
            }
            .disabled(!enabled)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("顶部光晕")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingColor) { target in
            InraColorPickerSheet(title: target.title, initialHex: hex(for: target)) { hex in
                switch target {
                case .single: singleHex = hex
                case .first: colorAHex = hex
                case .second: colorBHex = hex
                }
                InraHaptics.impact(.light, intensity: 0.7)
            }
        }
    }

    private func colorRow(title: String, hex: String, target: TopGlowColor) -> some View {
        Button {
            editingColor = target
        } label: {
            HStack(spacing: 12) {
                Text(title)
                    .font(.inraSystem(size: 16, weight: .medium))
                    .foregroundStyle(Color.inraText)
                Spacer(minLength: 8)
                Circle()
                    .fill(color(hex, fallback: 0x40C8E0))
                    .frame(width: 32, height: 32)
                    .overlay {
                        Circle().strokeBorder(Color.inraModuleStroke.opacity(0.9), lineWidth: 1)
                    }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.inraCard)
    }

    private func color(_ hex: String, fallback: UInt32) -> Color {
        Color(uiColor: UIColor(inraHex: hex) ?? UIColor(hex: fallback))
    }

    private func hex(for target: TopGlowColor) -> String {
        switch target {
        case .single: return singleHex.inraNormalizedHex ?? InraBackgroundStorage.defaultTopSingle
        case .first: return colorAHex.inraNormalizedHex ?? InraBackgroundStorage.defaultTopA
        case .second: return colorBHex.inraNormalizedHex ?? InraBackgroundStorage.defaultTopB
        }
    }
}

// MARK: - Shared color picker (wheel + swatches + hex)

struct InraColorPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let onSelect: (String) -> Void

    @State private var draftColor: Color
    @State private var hexText: String
    @State private var recentColors: [String]
    @State private var invalidHex = false

    init(title: String, initialHex: String, onSelect: @escaping (String) -> Void) {
        let normalized = initialHex.inraNormalizedHex ?? "#FFFFFF"
        self.title = title
        self.onSelect = onSelect
        _draftColor = State(initialValue: Color(uiColor: UIColor(inraHex: normalized) ?? UIColor(hex: 0xFFFFFF)))
        _hexText = State(initialValue: normalized)
        _recentColors = State(initialValue: InraColorPalette.loadRecent())
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 6)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 14) {
                        Circle()
                            .fill(draftColor)
                            .frame(width: 54, height: 54)
                            .overlay {
                                Circle().strokeBorder(Color.inraModuleStroke.opacity(0.9), lineWidth: 1)
                            }
                        VStack(alignment: .leading, spacing: 3) {
                            Text("当前颜色")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                            Text(hexText)
                                .font(.inraSystem(.body, design: .monospaced))
                                .foregroundStyle(Color.inraText)
                        }
                    }
                    .padding(.horizontal, 2)

                    colorPanel {
                        ColorPicker("在系统色盘里选择", selection: Binding(
                            get: { draftColor },
                            set: { newColor in
                                draftColor = newColor
                                hexText = UIColor(newColor).inraHexString
                                invalidHex = false
                            }
                        ), supportsOpacity: false)
                    }

                    swatchSection(title: "常用色块", hexes: InraColorPalette.swatches)

                    if !recentColors.isEmpty {
                        swatchSection(title: "最近使用 / 自定义色块", hexes: recentColors)
                    }

                    colorPanel {
                        VStack(alignment: .leading, spacing: 9) {
                            Text("用色号添加颜色")
                                .font(.inraSystem(size: 15, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            HStack(spacing: 9) {
                                TextField("#RRGGBB", text: $hexText)
                                    .font(.inraSystem(.body, design: .monospaced))
                                    .textInputAutocapitalization(.characters)
                                    .autocorrectionDisabled()
                                    .submitLabel(.done)
                                    .onSubmit { applyHex(addToRecent: true) }
                                    .padding(.horizontal, 12)
                                    .frame(height: 42)
                                    .background(Color.inraField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                Button("添加") {
                                    applyHex(addToRecent: true)
                                }
                                .font(.inraSystem(size: 14, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                                .padding(.horizontal, 12)
                                .frame(height: 42)
                                .background(Color.inraField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            if invalidHex {
                                Text("请输入 6 位十六进制色号，例如 #30D158。")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(InraAmbientBackground())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("使用") {
                        applyCurrentAndDismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private func colorPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.inraCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func swatchSection(title: String, hexes: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.inraSystem(size: 15, weight: .semibold))
                .foregroundStyle(Color.inraText)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(hexes, id: \.self) { hex in
                    Button {
                        setHex(hex)
                    } label: {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color(uiColor: UIColor(inraHex: hex) ?? .gray))
                            .frame(height: 34)
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(
                                        hex == hexText ? Color.inraText.opacity(0.9) : Color.inraModuleStroke.opacity(0.55),
                                        lineWidth: hex == hexText ? 2.5 : 0.7
                                    )
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("色块 \(hex)")
                }
            }
        }
        .padding(14)
        .background(Color.inraCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func setHex(_ hex: String) {
        guard let normalized = hex.inraNormalizedHex else { return }
        hexText = normalized
        draftColor = Color(uiColor: UIColor(inraHex: normalized) ?? .white)
        invalidHex = false
    }

    private func applyHex(addToRecent: Bool) {
        guard let normalized = hexText.inraNormalizedHex else {
            invalidHex = true
            return
        }
        setHex(normalized)
        if addToRecent {
            InraColorPalette.addRecent(normalized)
            recentColors = InraColorPalette.loadRecent()
            InraHaptics.impact(.light, intensity: 0.6)
        }
    }

    private func applyCurrentAndDismiss() {
        guard let normalized = hexText.inraNormalizedHex else {
            invalidHex = true
            return
        }
        InraColorPalette.addRecent(normalized)
        recentColors = InraColorPalette.loadRecent()
        onSelect(normalized)
        dismiss()
    }
}
