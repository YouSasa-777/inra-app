import SwiftUI
import UIKit

enum InraHaptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat = 0.9) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: intensity)
    }
}

enum SummaryTileStyle {
    case standard
    case hero

    var primary: Color { self == .hero ? .white : Color.inraText }
    var secondary: Color { self == .hero ? Color.white.opacity(0.64) : Color.inraSecondaryText }
    var tertiary: Color { self == .hero ? Color.white.opacity(0.42) : Color.inraTertiaryText }
    var accent: Color { self == .hero ? .white : Color.inraAccent }
}

struct SummaryView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showLayoutEditor = false
    @State private var showModulesSheet = false
    @State private var showCheckInSheet = false
    @StateObject private var insightStore = InraLocalInsightStore()

    private var visibleModules: [SummaryModuleConfig] {
        model.summaryLayout.filter(\.visible)
    }

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "摘要",
                onRefresh: { await model.refreshAll() }
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .center, spacing: 10) {
                        InraEyebrow(text: dateLineWithUpdateTime)
                            .padding(.horizontal, 2)
                        Spacer(minLength: 8)
                        NavigationLink {
                            AppearanceSettingsView()
                        } label: {
                            SummaryAppearanceButton()
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("外观设置")
                        .offset(y: -63)
                    }

                    if visibleModules.isEmpty {
                        emptyDashboard
                    } else {
                        DashboardGridLayout(
                            sizes: visibleModules.map(\.size),
                            columns: 4,
                            gap: 12
                        ) {
                            ForEach(visibleModules) { config in
                                SummaryModuleTile(
                                    config: config,
                                    isEditing: false,
                                    isBeingDragged: false,
                                    unit: 0,
                                    gap: 12,
                                    onCheckIn: { showCheckInSheet = true },
                                    onBeginEditing: { beginLayoutEditing() }
                                )
                            }
                        }
                    }

                    if let insight = insightStore.insight {
                        InraLocalInsightCard(insight: insight)
                    }

                    if !model.hasIGPSPORTCredentials {
                        IGPSPORTLoginCard()
                    }
                    statusFooter
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 40)
            }
            .sheet(isPresented: $showCheckInSheet) {
                MorningCheckInSheet(prefill: model.todayCheckIn)
                    .environmentObject(model)
            }
            .sheet(isPresented: $showModulesSheet) {
                SummaryModulesSheet()
                    .environmentObject(model)
            }
            .fullScreenCover(isPresented: $showLayoutEditor) {
                SummaryLayoutEditorView()
                    .environmentObject(model)
            }
            .onAppear { refreshInsight() }
            .onChange(of: model.healthUpdatedAt) { _, _ in refreshInsight() }
        }
    }

    private var dateLine: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 · EEEE"
        return formatter.string(from: Date())
    }

    private var dateLineWithUpdateTime: String {
        guard let updatedAt = model.healthUpdatedAt else { return dateLine }
        let timestamp = InraAppModel.snapshotTimestamp(updatedAt)
        if model.healthIsShowingCachedSnapshot {
            return "\(dateLine) · 上次快照 \(timestamp)"
        }
        return "\(dateLine) · 更新于 \(timestamp)"
    }

    private func beginLayoutEditing() {
        guard !showLayoutEditor else { return }
        InraHaptics.impact(.medium)
        showLayoutEditor = true
    }

    private func refreshInsight() {
        let analytics = TrainingLoadAnalytics.compute(
            rides: model.rides,
            now: Date(),
            formDisplay: model.trainingLoadFormDisplay
        )
        insightStore.refreshIfNeeded(
            assessment: model.recovery,
            load: analytics,
            now: Date()
        )
    }

    private var emptyDashboard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("摘要还没有模块")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("先添加想看的模块。长按任意模块可以打开独立的布局编辑画布。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                Button("添加模块") { showModulesSheet = true }
                    .buttonStyle(InraGradientButtonStyle())
            }
        }
    }

    private var statusFooter: some View {
        VStack(alignment: .leading, spacing: 5) {
            if !model.healthStatus.hasPrefix("已更新"),
               !model.healthStatus.hasPrefix("上次快照"),
               !model.healthStatus.hasPrefix("Apple 健康尚未更新"),
               !model.healthStatus.hasPrefix("Apple 健康暂无新数据") {
                Text(model.healthStatus)
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
            }
            if let error = model.storeError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Color.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 4)
    }
}

/// Quick entry to the same Appearance hub that lives under Settings.
private struct SummaryAppearanceButton: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.30), Color.white.opacity(0.03)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "paintbrush.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.inraText.opacity(0.92))
        }
            .frame(width: 42, height: 42)
            .overlay {
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.85), Color.white.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: Color.black.opacity(0.16), radius: 12, x: 0, y: 5)
    }
}

private struct SummaryGridWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct SummaryModuleTile: View {
    @EnvironmentObject private var model: InraAppModel
    let config: SummaryModuleConfig
    let isEditing: Bool
    let isBeingDragged: Bool
    let unit: CGFloat
    let gap: CGFloat
    let onCheckIn: () -> Void
    let onBeginEditing: () -> Void
    @State private var trendWindowDays: Int? = nil

    private var style: SummaryTileStyle {
        .standard
    }

    private var moduleBackgroundColor: Color {
        model.customModuleBackground(for: config.kind)
            ?? Color(uiColor: UIColor(hex: 0x050506))
    }

    private var moduleBackgroundIsLight: Bool {
        guard let hex = model.moduleBackgroundHex(for: config.kind),
              let color = UIColor(inraHex: hex) else { return false }
        return color.inraIsLightBackground
    }

    private var supportsWideTrendWindow: Bool {
        guard config.size.width == 4, config.size.height == 2, config.kind.supportsTrendWindow else {
            return false
        }
        switch config.kind {
        case .hrv:
            return model.trendData.hrvRollingMedian.count >= 2
        case .restingHR:
            return model.trendData.restingHR.count >= 2
        case .sleep:
            return model.trendData.sleepHours.count >= 2
        case .fatigue, .trainingLoad, .form:
            return TrainingLoadAnalytics.compute(
                rides: model.rides,
                now: Date(),
                formDisplay: model.trainingLoadFormDisplay
            ).points.count >= 2
        default:
            return false
        }
    }

    var body: some View {
        if isEditing {
            tileSurface
        } else {
            tileSurface
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                        onBeginEditing()
                    }
                )
        }
    }

    private var tileSurface: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let cornerRadius = min(34, max(22, min(width, height) * 0.24))
            let cornerInset = cornerRadius * (1 - 1 / sqrt(2))
            let padding: CGFloat = config.size.width == 1
                ? 9
                : min(18, max(11, min(width, height) * 0.085))

            ZStack(alignment: .topLeading) {
                SummaryTileBackground(
                    style: style,
                    cornerRadius: cornerRadius,
                    fill: moduleBackgroundColor
                )

                linkedContent
                    .padding(padding)
                    .opacity(isEditing ? 0.95 : 1)
                    .allowsHitTesting(!isEditing)

                if supportsWideTrendWindow, !isEditing {
                    HStack(spacing: 3) {
                        SummaryTrendWindowPicker(
                            defaultDays: config.kind.defaultTrendWindowDays,
                            selection: $trendWindowDays
                        )
                        trendDetailLink
                    }
                    .padding(.top, padding + 1)
                    .padding(.trailing, padding + 1)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .zIndex(10)
                }

                if isEditing {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            Color.inraAccent.opacity(0.78),
                            style: StrokeStyle(lineWidth: 1.3, dash: [5, 4])
                        )
                        .allowsHitTesting(false)

                    resizeHandle
                        .frame(width: 44, height: 44)
                        .position(x: width - cornerInset, y: height - cornerInset)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: width, height: height)
            .scaleEffect(isBeingDragged ? 1.03 : 1)
            .shadow(
                color: Color.black.opacity(isBeingDragged ? 0.24 : 0),
                radius: isBeingDragged ? 22 : 0,
                x: 0,
                y: isBeingDragged ? 12 : 0
            )
            .animation(.spring(response: 0.24, dampingFraction: 0.86), value: isBeingDragged)
            .environment(\.colorScheme, moduleBackgroundIsLight ? .light : .dark)
        }
    }

    @ViewBuilder
    private var trendDetailLink: some View {
        switch config.kind {
        case .hrv:
            NavigationLink { HRVDetailView().inraModuleDetailTheme(kind: config.kind) } label: { detailChevron }
        case .restingHR:
            NavigationLink { RestingHeartRateDetailView().inraModuleDetailTheme(kind: config.kind) } label: { detailChevron }
        case .sleep:
            NavigationLink { SleepDetailView().inraModuleDetailTheme(kind: config.kind) } label: { detailChevron }
        case .fatigue, .trainingLoad, .form:
            NavigationLink { TrainingLoadModelDetailView(focus: config.kind).inraModuleDetailTheme(kind: config.kind) } label: { detailChevron }
        default:
            EmptyView()
        }
    }

    private var detailChevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Color.inraTertiaryText)
            .frame(width: 22, height: 22)
            .contentShape(Rectangle())
    }

    @ViewBuilder
    private var linkedContent: some View {
        let body = SummaryModuleBody(
            kind: config.kind,
            style: style,
            size: config.size,
            trendWindowDays: $trendWindowDays
        )
            .contentShape(Rectangle())
        if config.size.width == 4, config.size.height == 2, config.kind.supportsTrendWindow {
            body
        } else {
            switch config.kind {
        case .checkIn:
            NavigationLink {
                MorningCheckInDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .recentRide:
            if let ride = model.rides.first {
                NavigationLink {
                    RideDetailView(ride: ride)
                        .inraModuleDetailTheme(kind: config.kind)
                } label: {
                    body
                }
                .buttonStyle(.plain)
            } else {
                body
            }
        case .recovery:
            NavigationLink {
                RecoveryDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .bodyBattery:
            NavigationLink {
                BodyBatteryDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .fatigue, .trainingLoad, .form:
            NavigationLink {
                TrainingLoadModelDetailView(focus: config.kind)
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .hrv:
            NavigationLink {
                HRVDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .restingHR:
            NavigationLink {
                RestingHeartRateDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .sleep:
            NavigationLink {
                SleepDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .steps:
            NavigationLink {
                StepsDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .appleWorkout:
            NavigationLink {
                AppleWorkoutDetailView()
                    .inraModuleDetailTheme(kind: config.kind)
            } label: {
                body
            }
            .buttonStyle(.plain)
            }
        }
    }

    /// OriginOS-style resize corner: two solid triangles, one inside the card
    /// and one outside, straddling the bottom-right corner.
    private var resizeHandle: some View {
        ZStack {
            InraSolidTriangle()
                .fill(style.primary.opacity(0.78))
                .frame(width: 8, height: 8)
                .rotationEffect(.degrees(-45))
                .offset(x: -4.5, y: -4.5)
            InraSolidTriangle()
                .fill(Color.inraAccent)
                .frame(width: 8, height: 8)
                .rotationEffect(.degrees(135))
                .offset(x: 4.5, y: 4.5)
        }
    }
}

struct InraSolidTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct SummaryTileBackground: View {
    let style: SummaryTileStyle
    let cornerRadius: CGFloat
    let fill: Color

    var body: some View {
        switch style {
        case .standard:
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(fill)
        case .hero:
            GeometryReader { proxy in
                ZStack {
                    Color.inraHeroBase
                    Circle()
                        .fill(Color.inraRoseLight)
                        .frame(width: proxy.size.width * 1.8, height: proxy.size.width * 1.8)
                        .blur(radius: 60)
                        .opacity(0.55)
                        .position(x: proxy.size.width * 0.02, y: -12)
                    Circle()
                        .fill(Color.inraVioletLight)
                        .frame(width: proxy.size.width * 1.9, height: proxy.size.width * 1.9)
                        .blur(radius: 64)
                        .opacity(0.58)
                        .position(x: proxy.size.width * 0.96, y: proxy.size.height * 0.96)
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
        }
    }
}

// MARK: - Module visibility sheet

struct SummaryModulesSheet: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(model.summaryLayout) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.kind.icon)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color.inraAccent)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.kind.title)
                                    .foregroundStyle(Color.inraText)
                                Text(item.size.label)
                                    .font(.caption2)
                                    .foregroundStyle(Color.inraTertiaryText)
                            }
                            Spacer(minLength: 8)
                            Toggle("", isOn: Binding(
                                get: { item.visible },
                                set: { model.setSummaryModuleVisible(item.kind, visible: $0) }
                            ))
                            .labelsHidden()
                        }
                    }
                } header: {
                    Text("选择摘要页显示的模块")
                } footer: {
                    Text("长按任意模块进入编辑：直接拖动换位、拖动右下角调整大小。模块的尺寸、顺序和显示状态会保存到本机。")
                }

                Section {
                    Button("恢复默认布局", role: .destructive) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            model.resetSummaryLayout()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(InraAmbientBackground())
            .navigationTitle("模块")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

/// Compact range control shown only on wide (4×2) summary trend modules.
private struct SummaryTrendWindowPicker: View {
    let defaultDays: Int
    @Binding var selection: Int?

    private var options: [Int] {
        [7, 14, defaultDays]
    }

    private var selectedDays: Int {
        selection ?? defaultDays
    }

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.self) { days in
                Button {
                    selection = days == defaultDays ? nil : days
                    InraHaptics.impact(.light, intensity: 0.6)
                } label: {
                    Text("\(days)天")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(selectedDays == days ? Color.inraText : Color.inraSecondaryText)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2.5)
                        .background {
                            Capsule()
                                .fill(selectedDays == days ? Color.white.opacity(0.16) : Color.white.opacity(0.045))
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
