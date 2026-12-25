import SwiftUI
import UIKit
import CoreLocation
import MapKit

struct TrainingView: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var recentEntries: [ActivityRecentEntry] {
        Array(model.recentActivityEntries.prefix(model.activityRecentCount))
    }

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "运动",
                onRefresh: { await model.syncNow() }
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    activityEditRow

                    if !model.hasIGPSPORTCredentials {
                        IGPSPORTLoginCard()
                    }

                    if model.activityShowRecent {
                        recentSection
                    }

                    if model.activityShowTypes {
                        sportTypesSection
                    }

                    if !model.activityShowRecent && !model.activityShowTypes {
                        hiddenCardsCard
                    }

                    if model.hasIGPSPORTCredentials || !model.rides.isEmpty {
                        syncLine
                    }

                    if let error = model.storeError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(Color.red)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 40)
            }
        }
    }

    private var activityEditRow: some View {
        HStack {
            Spacer(minLength: 0)
            NavigationLink {
                ActivityPageEditorView()
            } label: {
                Text("编辑")
                    .font(.inraSystem(size: 15, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                    .padding(.horizontal, 17)
                    .frame(height: 38)
                    .background(
                        reduceTransparency
                            ? AnyShapeStyle(Color.inraCard.opacity(0.96))
                            : AnyShapeStyle(.ultraThinMaterial),
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.inraText.opacity(0.82), Color.inraText.opacity(0.15)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                    }
                    .shadow(color: Color.black.opacity(0.14), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("编辑运动页")
        }
        .offset(y: -61)
    }

    @ViewBuilder
    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeading(
                "近期运动",
                trailing: recentEntries.isEmpty ? nil : "最近 \(recentEntries.count) 条"
            )

            if model.recentActivityEntries.isEmpty {
                emptyState
            } else {
                ForEach(recentEntries) { entry in
                    activityEntryLink(entry)
                }
            }
        }
    }

    @ViewBuilder
    private func activityEntryLink(_ entry: ActivityRecentEntry) -> some View {
        switch entry.kind {
        case .ride(let ride):
            NavigationLink {
                RideDetailView(ride: ride)
                    .inraModuleDetailTheme(kind: .recentRide)
            } label: {
                RideSummaryCard(ride: ride)
                    .inraModuleDetailTheme(kind: .recentRide)
            }
            .buttonStyle(.plain)
        case .appleWorkout(let workout):
            NavigationLink {
                AppleWorkoutDetailView(workoutID: workout.id)
                    .inraModuleDetailTheme(kind: .appleWorkout)
            } label: {
                RecentHealthWorkoutCard(workout: workout)
                    .inraModuleDetailTheme(kind: .appleWorkout)
            }
            .buttonStyle(.plain)
        }
    }

    private var sportTypesSection: some View {
        let enabled = model.enabledActivitySports
        return VStack(alignment: .leading, spacing: 14) {
            sectionHeading("运动类型", trailing: "\(enabled.count) 种")
            if enabled.isEmpty {
                InraCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("还没有开启运动类型")
                            .font(.inraSystem(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("点右上角「编辑」，在「运动类型」里选择要显示的运动。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                ForEach(enabled) { sport in
                    sportPreviewSection(sport)
                }
            }
        }
    }

    private func sportPreviewSection(_ sport: ActivitySportType) -> some View {
        let entries = model.activityHistoryEntries(for: sport)
        let previews = Array(entries.prefix(model.activitySportPreviewCount))
        return VStack(alignment: .leading, spacing: 8) {
            NavigationLink {
                ActivitySportHistoryView(sport: sport)
            } label: {
                InraCard {
                    HStack(spacing: 12) {
                        Image(systemName: sport.symbol)
                            .font(.inraSystem(size: 19, weight: .semibold))
                            .foregroundStyle(activitySportColor(sport.id))
                            .frame(width: 42, height: 42)
                            .background(
                                activitySportColor(sport.id).opacity(0.16),
                                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                            )
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(sport.title)
                                .font(.inraSystem(size: 21, weight: .bold))
                                .foregroundStyle(Color.inraText)
                            Text(entries.isEmpty ? "暂无记录 · 查看全部历史" : "\(entries.count) 条记录 · 查看全部历史")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.inraSystem(size: 13, weight: .semibold))
                            .foregroundStyle(Color.inraTertiaryText)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("查看全部历史，按月份分组")

            if previews.isEmpty {
                Text("这一类还没有同步到的运动。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)
            } else {
                ForEach(previews) { entry in
                    activityEntryLink(entry)
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func activitySportColor(_ id: String) -> Color {
        switch id {
        case "cycling", "indoorCycling": return Color(red: 0.741, green: 0.992, blue: 0.310)
        case "strength": return Color(red: 0.698, green: 0.455, blue: 0.984)
        case "running", "trailRunning": return Color(red: 0.980, green: 0.898, blue: 0.337)
        case "walking", "hiking": return Color(red: 0.482, green: 0.890, blue: 0.894)
        case "swimming": return Color(red: 0.322, green: 0.702, blue: 0.969)
        default: return Color(red: 0.918, green: 0.298, blue: 0.184)
        }
    }

    private var hiddenCardsCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Label("运动页暂无卡片", systemImage: "rectangle.stack.badge.minus")
                    .font(.inraSystem(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("点右上角「编辑」，选择「近期运动」或「运动类型」即可重新显示。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func sectionHeading(_ title: String, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.inraSystem(size: 22, weight: .bold))
                .foregroundStyle(Color.inraText)
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
        .padding(.horizontal, 4)
    }

    private func sportRecordLabel(for sport: ActivitySportType) -> String {
        let count = model.activityRecordCount(for: sport)
        return count > 0 ? "\(count) 条记录" : "暂无记录"
    }

    private var emptyState: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.inraAccent.opacity(0.16), Color.inraAccentSecondary.opacity(0.16)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                    Image(systemName: "figure.outdoor.cycle")
                        .font(.inraSystem(size: 22, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .accessibilityHidden(true)

                Text("还没有运动记录")
                    .font(.inraSystem(size: 20, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("连接 iGPSPORT 后会自动导入骑行；Apple 健康里最近一次训练也会出现在这里。")
                    .font(.subheadline)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var syncLine: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: model.isSyncing ? "arrow.triangle.2.circlepath" : "checkmark.circle.fill")
                .font(.inraSystem(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
                .padding(.top, 1)
                .accessibilityHidden(true)
            Text(model.syncMessage)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }
}

private enum ActivityPreviewPalette {
    static let time = Color(red: 0.980, green: 0.898, blue: 0.337)
    static let distance = Color(red: 0.741, green: 0.992, blue: 0.310)
    static let power = Color(red: 0.698, green: 0.455, blue: 0.984)
    static let heart = Color(red: 0.918, green: 0.298, blue: 0.184)
    static let calories = Color(red: 0.902, green: 0.208, blue: 0.318)
    static let blue = Color(red: 0.322, green: 0.702, blue: 0.969)

    static func timeText(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter.string(from: date)
    }

    static func tint(forTitle title: String) -> Color {
        switch ActivitySportCatalog.sport(matchingTitle: title)?.id {
        case "strength": return power
        case "running", "trailRunning": return time
        case "walking", "hiking", "swimming": return blue
        default: return calories
        }
    }

    static func icon(forTitle title: String) -> String {
        ActivitySportCatalog.sport(matchingTitle: title)?.symbol ?? "figure.mixed.cardio"
    }
}

private struct RecentHealthWorkoutCard: View {
    let workout: HealthWorkoutSummary
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.inraModuleDetailTint) private var moduleTint
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        let sportID = ActivitySportCatalog.sport(matchingTitle: workout.title)?.id ?? "other"
        let tint = (moduleTint ?? ActivityPreviewPalette.tint(forTitle: workout.title)).inraAdaptiveInk(for: colorScheme)
        return InraCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(ActivityPreviewPalette.timeText(workout.start))
                    .font(.inraSystem(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraText)

                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: ActivityPreviewPalette.icon(forTitle: workout.title))
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 36, height: 36)
                        .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .accessibilityHidden(true)
                    Text(workout.title)
                        .font(.inraSystem(size: 21, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.inraSystem(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraTertiaryText)
                        .accessibilityHidden(true)
                }

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 72), spacing: 8, alignment: .leading)],
                    alignment: .leading,
                    spacing: 10
                ) {
                    ForEach(model.previewMetrics(for: sportID)) { metric in
                        let item = previewMetric(metric)
                        RideStatBlock(value: item.value, label: item.label, valueColor: item.color)
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func previewMetric(_ metric: ActivityPreviewMetric) -> (value: String, label: String, color: Color) {
        switch metric {
        case .duration:
            return (InraFormat.compactDuration(workout.durationSec), "时长", ActivityPreviewPalette.time)
        case .heartRate:
            let suffix = workout.isStrengthTraining == true ? "" : " 次/分"
            return (workout.averageHeartRate.map { "\(Int($0.rounded()))\(suffix)" } ?? "—", "平均心率", ActivityPreviewPalette.heart)
        case .calories:
            return (workout.calories.map { "\(Int($0.rounded())) kcal" } ?? "—", "活动热量", ActivityPreviewPalette.calories)
        case .distance:
            return ("—", "距离", ActivityPreviewPalette.distance)
        case .power:
            return ("—", "平均功率", ActivityPreviewPalette.power)
        }
    }
}

/// One ride card, shared by Today and Training.
struct RideSummaryCard: View {
    let ride: RideSummary
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.inraModuleDetailTint) private var moduleTint
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        let sportID = ride.isIndoor ? "indoorCycling" : "cycling"
        let distanceTint = (moduleTint ?? ActivityPreviewPalette.distance).inraAdaptiveInk(for: colorScheme)
        return InraCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(ActivityPreviewPalette.timeText(ride.startAt))
                    .font(.inraSystem(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraText)

                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: ride.isIndoor ? "figure.indoor.cycle" : "figure.outdoor.cycle")
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(distanceTint)
                        .frame(width: 36, height: 36)
                        .background(distanceTint.opacity(0.15), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .accessibilityHidden(true)
                    Text(ride.displayTitle)
                        .font(.inraSystem(size: 21, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(Color.inraText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.inraSystem(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraTertiaryText)
                        .accessibilityHidden(true)
                }

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 72), spacing: 8, alignment: .leading)],
                    alignment: .leading,
                    spacing: 10
                ) {
                    ForEach(model.previewMetrics(for: sportID)) { metric in
                        let item = previewMetric(metric)
                        RideStatBlock(value: item.value, label: item.label, valueColor: item.color)
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func previewMetric(_ metric: ActivityPreviewMetric) -> (value: String, label: String, color: Color) {
        switch metric {
        case .duration:
            return (InraFormat.compactDuration(ride.durationSec), "时长", ActivityPreviewPalette.time)
        case .heartRate:
            return (InraFormat.bpm(ride.avgHR), "平均心率", ActivityPreviewPalette.heart)
        case .calories:
            return (ride.calories.map { "\(Int($0.rounded())) kcal" } ?? "—", "活动热量", ActivityPreviewPalette.calories)
        case .distance:
            return (InraFormat.distance(ride.distanceM), "距离", ActivityPreviewPalette.distance)
        case .power:
            return (InraFormat.watts(ride.avgPower), "平均功率", ActivityPreviewPalette.power)
        }
    }
}

struct RideStatBlock: View {
    let value: String
    let label: String
    var valueColor: Color = Color.inraText
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.inraSystem(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(valueColor.inraAdaptiveInk(for: colorScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            Text(label)
                .font(.inraSystem(size: 10, weight: .medium))
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct RideDetailView: View {
    let ride: RideSummary
    @EnvironmentObject private var model: InraAppModel
    @State private var detail: RideDetail?
    @State private var loadError: String?
    @State private var exportCSV: URL?
    @State private var exportJSON: URL?
    @State private var exportError: String?
    @State private var showRewriteConfirmation = false
    @State private var showSource = false
    @State private var showRPE = false
    @State private var showAllMetrics = false
    @State private var preferences = RideDetailPreferences.load()
    @State private var showConfiguration = false
    @State private var showShareOptions = false
    @State private var analysis = RidePerformanceAnalysis()
    @State private var mapImage: UIImage?
    @StateObject private var locationProvider = RideLocationProvider()
    @State private var zonePreferences = RideZonePreferences.load()
    @State private var showZoneSettings = false
    @State private var zoneSettingsFocus: RideDetailZoneChartKind?
    @State private var showMapEditor = false
    @State private var currentMapRegion: MKCoordinateRegion?
    @State private var mapAnchor: CLLocationCoordinate2D?
    @State private var isRideSyncActionRunning = false
    @State private var rideScrollMinY: CGFloat = 0
    @State private var rideScrollRestMinY: CGFloat?
    @State private var rideMapPullArmed = true
    @Environment(\.inraModuleDetailBackground) private var moduleDetailBackground
    @Environment(\.inraModuleDetailSurfaceIsLight) private var moduleDetailSurfaceIsLight
    @Environment(\.inraModuleDetailTint) private var moduleDetailTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(InraBackgroundStorage.mainColorKey) private var mainColorHex = ""
    @AppStorage(InraBackgroundStorage.imageTokenKey) private var backgroundImageToken = ""

    var body: some View {
        ZStack(alignment: .top) {
            InraAmbientBackground().ignoresSafeArea()
            ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if preferences.usesMapBackground, let region = currentMapRegion {
                    rideMapHero(region: region)
                        .padding(.horizontal, -18)
                } else {
                    heroCard
                }
                if preferences.showsSection(.coreMetrics),
                   RideMetricKey.allCases.contains(where: { preferences.showsMetric($0) }) {
                    metricsCard
                }
                if preferences.showsSection(.effort) {
                    rpeCard
                }
                if preferences.showsSection(.zoneCharts), detail != nil {
                    zoneChartsSection
                }
                if preferences.showsSection(.timeCharts), !analysis.series.isEmpty {
                    rideTimeChartsCard
                }
                if preferences.showsSection(.decoupling), !analysis.scatter.isEmpty {
                    RideDecouplingCard(analysis: analysis)
                }
                if preferences.showsSection(.powerCurve), !analysis.powerCurve.isEmpty {
                    ridePowerCurveCard
                }
                if preferences.showsSection(.source) {
                    sourceCard
                }
                if preferences.showsSection(.health) {
                    writebackCard
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, usesInlineMap ? 8 : 128)
            .padding(.bottom, 40)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: RideDetailScrollOffsetKey.self,
                        value: proxy.frame(in: .named("rideDetailScroll")).minY
                    )
                }
            }
        }
        .ignoresSafeArea(edges: usesInlineMap ? .top : [])
        .coordinateSpace(name: "rideDetailScroll")
        .onPreferenceChange(RideDetailScrollOffsetKey.self) { value in
            if rideScrollRestMinY == nil { rideScrollRestMinY = value }
            rideScrollMinY = value
            let overscroll = value - (rideScrollRestMinY ?? value)
            if overscroll > 24, rideMapPullArmed, !showMapEditor {
                rideMapPullArmed = false
                openMapEditor()
            }
            if overscroll < 4 {
                rideMapPullArmed = true
            }
        }
        .background(
            RidePullDownRecognizer(onPullDown: { openMapEditor() })
                .allowsHitTesting(false)
        )
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    openMapEditor()
                } label: {
                    Image(systemName: "map")
                        .foregroundStyle(Color.inraText)
                }
                .accessibilityLabel("打开地图")
                Button {
                    syncRideToHealth()
                } label: {
                    HStack(spacing: 4) {
                        if isRideSyncBusy {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(Color.inraText)
                        } else {
                            Image(systemName: isHealthSynced ? "checkmark.circle.fill" : "arrow.triangle.2.circlepath.circle")
                                .foregroundStyle(isHealthSynced ? Color(red: 0.741, green: 0.992, blue: 0.310) : Color.inraText)
                        }
                        Text(syncToolbarLabel)
                            .font(.inraSystem(size: 11, weight: .semibold))
                            .foregroundStyle(isHealthSynced ? Color(red: 0.741, green: 0.992, blue: 0.310) : Color.inraText)
                    }
                }
                .disabled(isRideSyncBusy || model.isWritingBack)
                .accessibilityLabel("Apple 健康同步：\(syncToolbarLabel)")
                Button {
                    showConfiguration = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(Color.inraText)
                }
                .accessibilityLabel("选择显示的数据和卡片")
                Button {
                    showShareOptions = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(Color.inraText)
                }
                .accessibilityLabel("分享长图")
            }
        }
        .tint(Color.inraText)
        .environment(\.colorScheme, detailAppearanceScheme)
        .alert("重新写回 Apple 健康？", isPresented: $showRewriteConfirmation) {
            Button("重新写回", role: .destructive) {
                Task {
                    await model.writeRideToHealthKit(id: ride.id, replacingExisting: true)
                    detail = model.rideDetail(id: ride.id)
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("会先移除 Inra 之前写入的这条训练和关联样本，再用 FIT 里的正确计时重新写入。Apple Watch 或其他 App 的记录不会被改动。")
        }
        .sheet(isPresented: $showRPE) {
            WorkoutRPEInputSheet(
                title: ride.displayTitle,
                start: ride.startAt ?? Date(),
                durationSec: currentSummary.durationSec ?? ride.durationSec ?? 0,
                initialRPE: model.workoutRPEs[WorkoutRPEStore.rideKey(ride.id)]
            ) { rpe in
                model.setWorkoutRPE(rpe, forRideID: ride.id)
            }
        }
        .sheet(isPresented: $showConfiguration) {
            RideDetailSettingsSheet(preferences: $preferences)
                .environment(\.colorScheme, .dark)
                .environment(\.inraModuleDetailBackground, nil)
                .environment(\.inraModuleDetailSurfaceIsLight, false)
        }
        .sheet(isPresented: $showShareOptions) {
            RideShareOptionsSheet(
                ride: ride,
                detail: detail,
                rpe: model.workoutRPEs[WorkoutRPEStore.rideKey(ride.id)],
                preferences: preferences,
                mapImage: mapImage
            )
            .environment(\.colorScheme, .dark)
            .environment(\.inraModuleDetailBackground, nil)
            .environment(\.inraModuleDetailSurfaceIsLight, false)
        }
        .sheet(isPresented: $showZoneSettings) {
            RideZoneSettingsSheet(
                preferences: $zonePreferences,
                ride: currentSummary,
                restingHeartRate: model.health.restingHeartRate?.value,
                syncedHeartRateBoundaries: model.zoneSettings?.heartRateBoundaries ?? [],
                syncedPowerBoundaries: model.zoneSettings?.powerBoundaries ?? [],
                syncedPowerFTP: model.zoneSettings?.ftp,
                focus: zoneSettingsFocus
            )
            .environment(\.colorScheme, .dark)
            .environment(\.inraModuleDetailBackground, nil)
            .environment(\.inraModuleDetailSurfaceIsLight, false)
        }
        .fullScreenCover(isPresented: $showMapEditor) {
            if let currentMapRegion {
                RideMapEditorView(
                    route: routeCoordinates,
                    initialRegion: currentMapRegion
                ) { updatedRegion in
                    RideMapRegionStore.save(updatedRegion, for: ride.id)
                    self.currentMapRegion = updatedRegion
                    mapImage = nil
                    Task { await loadMapImage() }
                }
                .environment(\.colorScheme, .dark)
                .environment(\.inraModuleDetailBackground, nil)
                .environment(\.inraModuleDetailSurfaceIsLight, false)
            } else {
                Color.black.ignoresSafeArea()
            }
        }
        .onChange(of: preferences) { _, newValue in
            newValue.save()
            if newValue.usesMapBackground, mapImage == nil {
                Task { await loadMapImage() }
            }
        }
        .onChange(of: zonePreferences) { _, newValue in
            newValue.save()
        }
        .task(id: ride.id) {
            guard let loaded = model.rideDetail(id: ride.id) else {
                detail = nil
                loadError = model.storeError ?? "无法读取这条骑行的本地详情。"
                return
            }
            detail = loaded
            analysis = RidePerformanceAnalysis(records: loaded.records)
            mapImage = nil
            loadError = nil
            do {
                let files = try RideExporter.export(detail: loaded)
                exportCSV = files.csv
                exportJSON = files.json
                exportError = nil
            } catch {
                exportError = "导出文件生成失败：\(error.localizedDescription)"
            }
            await loadMapImage()
        }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ride.displayTitle)
                .font(.inraSystem(size: 32, weight: .bold))
                .foregroundStyle(Color.inraText)
            Text(distanceLineText)
                .font(.inraSystem(size: 40, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color(red: 0.741, green: 0.992, blue: 0.310).inraAdaptiveInk(for: detailAppearanceScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(dateRangeText)
                .font(.inraSystem(size: 15, weight: .regular))
                .monospacedDigit()
                .foregroundStyle(Color.inraText.opacity(0.54))
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    private var detailAppearanceScheme: ColorScheme {
        if !backgroundImageToken.isEmpty { return .dark }
        if let color = UIColor(inraHex: mainColorHex) {
            return color.inraIsLightBackground ? .light : .dark
        }
        return model.appearanceMode.colorScheme ?? .light
    }

    private var usesInlineMap: Bool {
        preferences.usesMapBackground && currentMapRegion != nil
    }

    private func rideMapHero(region: MKCoordinateRegion) -> some View {
        ZStack(alignment: .bottomLeading) {
            RideDetailInteractiveMap(route: routeCoordinates, initialRegion: region, anchor: mapAnchor) { updated in
                currentMapRegion = updated
                RideMapRegionStore.save(updated, for: ride.id)
            }
            .frame(height: 455)
            .clipped()
            // Cut the map itself out at the bottom instead of covering it with
            // an opaque main-color gradient. The full InraAmbientBackground
            // (main color, top glow and optional image) then shows through
            // continuously as the map scrolls away. Using destination-out on
            // the layer keeps the map extending behind the status bar; a
            // SwiftUI .mask here caused the top safe-area strip to show.
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0), location: 0),
                        .init(color: .black.opacity(0), location: 0.45),
                        .init(color: .black.opacity(0.30), location: 0.70),
                        .init(color: .black, location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .blendMode(.destinationOut)
                .allowsHitTesting(false)
            }
            .compositingGroup()

            heroCard
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
        }
        .frame(height: 455)
    }

    private var distanceLineText: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "— 公里" }
        return String(format: "%.2f 公里", meters / 1000)
    }

    private var dateRangeText: String {
        guard let start = ride.startAt else { return "—" }
        let seconds = currentSummary.durationSec ?? ride.durationSec ?? 0
        let end = start.addingTimeInterval(max(0, seconds))
        let day = DateFormatter()
        day.locale = Locale(identifier: "zh_CN")
        day.dateFormat = "yyyy年M月d日 HH:mm"
        let time = DateFormatter()
        time.locale = Locale(identifier: "zh_CN")
        time.dateFormat = "HH:mm"
        let sameDay = Calendar.current.isDate(start, inSameDayAs: end)
        return sameDay
            ? "\(day.string(from: start))–\(time.string(from: end))"
            : "\(day.string(from: start))–\(day.string(from: end))"
    }

    private var routeCoordinates: [CLLocationCoordinate2D] {
        let raw = (detail?.records ?? []).compactMap { record -> CLLocationCoordinate2D? in
            guard let latitude = record.latitude, let longitude = record.longitude,
                  latitude.isFinite, longitude.isFinite,
                  abs(latitude) > 0.0001, abs(longitude) > 0.0001 else { return nil }
            return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
        let step = max(1, raw.count / 600)
        return raw.enumerated().compactMap { index, coordinate in
            index % step == 0 ? coordinate : nil
        }
    }

    private func loadMapImage() async {
        guard mapImage == nil else { return }
        let route = routeCoordinates
        var center: CLLocationCoordinate2D?
        var region = RideMapRegionStore.load(for: ride.id)
        if mapAnchor == nil {
            if let first = route.first {
                mapAnchor = first
                RideMapAnchorStore.save(first, for: ride.id)
            } else if let savedAnchor = RideMapAnchorStore.load(for: ride.id) {
                mapAnchor = savedAnchor
            }
        }
        if region == nil {
            if route.count >= 2 {
                region = RideMapSnapshotter.region(for: route)
            } else {
                center = await locationProvider.currentCoordinate()
                if let center {
                    region = MKCoordinateRegion(
                        center: center,
                        span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
                    )
                }
            }
        }
        guard let region else { return }
        currentMapRegion = region
        if mapAnchor == nil {
            let anchor = region.center
            mapAnchor = anchor
            RideMapAnchorStore.save(anchor, for: ride.id)
        }
        guard let image = await RideMapSnapshotter.make(route: route, center: center, regionOverride: region) else { return }
        mapImage = image
    }

    private func openMapEditor() {
        if currentMapRegion == nil {
            if routeCoordinates.count >= 2 {
                currentMapRegion = RideMapSnapshotter.region(for: routeCoordinates)
            } else if let loaded = RideMapRegionStore.load(for: ride.id) {
                currentMapRegion = loaded
            } else {
                Task {
                    await loadMapImage()
                    if currentMapRegion != nil { showMapEditor = true }
                }
                return
            }
        }
        showMapEditor = true
    }

    private var rpeCard: some View {
        let rpe = model.workoutRPEs[WorkoutRPEStore.rideKey(ride.id)]
        let accent = rpe.map { RideEffortVisuals.accent(for: $0) } ?? Color.inraText
        let disc = rpe == nil ? Color.inraText.opacity(0.16) : accent.opacity(0.28)
        return Button {
            showRPE = true
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("耗能")
                        .font(.inraSystem(size: 15, weight: .regular))
                        .foregroundStyle(Color.inraText)
                    Image(systemName: "plusminus")
                        .font(.inraSystem(size: 10, weight: .semibold))
                        .foregroundStyle(Color.inraText.opacity(0.38))
                    Spacer(minLength: 0)
                }
                if let rpe {
                    HStack(alignment: .bottom, spacing: 10) {
                        Text("\(rpe)")
                            .font(.inraSystem(size: 20, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                            .frame(width: 28, height: 28)
                            .background(disc, in: Circle())
                        Text(rpeLabel(rpe))
                            .font(.inraSystem(size: 26, weight: .semibold))
                            .foregroundStyle(accent)
                        Spacer(minLength: 8)
                        RideEffortMeterView(fillFraction: Double(rpe) / 10, tint: accent)
                            .frame(width: 54, height: 27.3)
                            .padding(.bottom, 4)
                    }
                } else {
                    HStack(alignment: .bottom, spacing: 10) {
                        Text("未评级")
                            .font(.inraSystem(size: 22, weight: .semibold))
                            .foregroundStyle(Color.inraText.opacity(0.58))
                        Spacer(minLength: 8)
                        RideEffortMeterView(fillFraction: 0, tint: accent)
                            .frame(width: 54, height: 27.3)
                            .padding(.bottom, 4)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                moduleDetailBackground ?? Color.inraModuleCard,
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .environment(\.colorScheme, moduleDetailSurfaceIsLight ? .light : .dark)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("耗能，\(rpe.map(rpeLabel) ?? "未评级")")
        .accessibilityHint("点按修改耗能评级")
    }
    private var isHealthSynced: Bool {
        currentSummary.hkWorkoutUUID != nil || currentSummary.writebackStatus == "written"
    }

    private var isRideSyncBusy: Bool {
        isRideSyncActionRunning || (model.isWritingBack && model.writebackRideID == ride.id)
    }

    private var syncToolbarLabel: String {
        if isRideSyncBusy { return "同步中" }
        return isHealthSynced ? "已同步" : "未同步"
    }

    private func syncRideToHealth() {
        guard !isRideSyncBusy, !model.isWritingBack else { return }
        Task { @MainActor in
            isRideSyncActionRunning = true
            defer { isRideSyncActionRunning = false }
            let alreadyWritten = isHealthSynced
            await model.writeRideToHealthKit(id: ride.id, replacingExisting: alreadyWritten)
            detail = model.rideDetail(id: ride.id)
        }
    }

    private func rpeLabel(_ rpe: Int) -> String {
        workoutRPELabel(rpe)
    }
    private var distanceNumber: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "—" }
        return String(format: "%.2f", meters / 1000.0)
    }

    private var metricsCard: some View {
        let enabled = RideMetricKey.allCases.filter { preferences.showsMetric($0) }
        let priorities: [RideMetricKey] = [.duration, .distance, .calories, .avgHR]
        var primary = priorities.filter { enabled.contains($0) }
        for key in enabled where primary.count < 4 && !primary.contains(key) {
            primary.append(key)
        }
        let selectedCollapsed = preferences.resolvedCollapsedMetrics.filter { enabled.contains($0) }
        let visible = showAllMetrics ? enabled : (selectedCollapsed.isEmpty ? primary : selectedCollapsed)
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                if reduceMotion {
                    showAllMetrics.toggle()
                } else {
                    withAnimation(.easeInOut(duration: 0.2)) { showAllMetrics.toggle() }
                }
            } label: {
                HStack(spacing: 6) {
                    Text("体能训练详细信息")
                        .font(.inraSystem(size: 20, weight: .bold))
                        .foregroundStyle(Color.inraText)
                    Image(systemName: showAllMetrics ? "chevron.down" : "chevron.right")
                        .font(.inraSystem(size: 14, weight: .semibold))
                        .foregroundStyle(Color.inraText.opacity(0.5))
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(showAllMetrics ? "收起运动数据" : "展开全部运动数据")
            .padding(.horizontal, 4)
            RideAppleCard {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                        GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                    ],
                    alignment: .leading,
                    spacing: 20
                ) {
                    ForEach(visible) { metric in
                        RideMetricView(
                            title: metric.title,
                            value: metric.value(for: currentSummary),
                            valueColor: metric.color
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var zoneChartsSection: some View {
        let records = detail?.records ?? []
        let kinds = preferences.orderedZoneCharts.filter(preferences.showsZoneChart)
        if records.count > 1, !kinds.isEmpty {
            ForEach(kinds) { kind in
                zoneChartCard(kind, records: records)
            }
        }
    }

    private func zoneChartCard(_ kind: RideDetailZoneChartKind, records: [RideRecordPoint]) -> some View {
        let boundaries = RideZoneResolver.boundaries(
            for: kind,
            preferences: zonePreferences,
            ride: currentSummary,
            restingHeartRate: model.health.restingHeartRate?.value,
            zoneSettings: model.zoneSettings
        )
        let axis = preferences.zoneAxis(for: kind)
        let data = RideZoneChartData(records: records, kind: kind, axis: axis, boundaries: boundaries)
        let colors = RideZonePalette.colors(for: kind, zoneCount: boundaries.count + 1)
        return RideZoneChartCard(
            kind: kind,
            data: data,
            boundaries: boundaries,
            colors: colors,
            axis: axis,
            onAxisChange: { newAxis in
                var updated = preferences
                updated.setZoneChartAxis(newAxis, for: kind)
                preferences = updated
            },
            onEditZones: {
                zoneSettingsFocus = kind
                showZoneSettings = true
            }
        )
    }

    private var rideTimeChartsCard: some View {
        let selected = RideChartMetric.allCases.filter {
            preferences.showsChartMetric($0) && !(analysis.series[$0] ?? []).isEmpty
        }
        return RideAppleCard {
            VStack(alignment: .leading, spacing: 16) {
                RideAppleSectionTitle(title: "多图表")
                if selected.isEmpty {
                    Text("在右上角设置里选择要显示的图表指标。")
                        .font(.inraSystem(size: 15))
                        .foregroundStyle(Color.inraText.opacity(0.58))
                } else {
                    RideMultiSeriesCurveChart(metrics: selected, series: analysis.series)
                }
            }
        }
    }
    private var ridePowerCurveCard: some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 14) {
                RideAppleSectionTitle(title: "最佳功率")
                RidePowerCurveView(points: analysis.powerCurve)
            }
        }
    }
    private var parsedCard: some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 8) {
                RideAppleSectionTitle(title: "逐段数据")
                if let detail {
                    Text("\(detail.records.count) 个 record · \(detail.laps.count) 个 lap")
                        .font(.inraSystem(size: 17, weight: .regular))
                        .foregroundStyle(Color.inraText.opacity(0.88))
                    if let first = detail.records.first, let last = detail.records.last {
                        Text("\(InraFormat.shortDate(first.timestamp)) – \(InraFormat.shortDate(last.timestamp))")
                            .font(.inraSystem(size: 15, weight: .regular))
                            .foregroundStyle(Color.inraText.opacity(0.56))
                    }
                    HStack(spacing: 8) {
                        NavigationLink {
                            RawRideView(ride: ride, records: detail.records)
                        } label: {
                            exportChip("逐段浏览", icon: "list.bullet")
                        }
                        .buttonStyle(.plain)
                        if let exportCSV {
                            ShareLink(item: exportCSV) {
                                exportChip("CSV", icon: "square.and.arrow.up")
                            }
                        }
                        if let exportJSON {
                            ShareLink(item: exportJSON) {
                                exportChip("JSON", icon: "square.and.arrow.up")
                            }
                        }
                    }
                    .padding(.top, 4)
                    if let exportError {
                        Text(exportError)
                            .font(.caption)
                            .foregroundStyle(Color.red)
                    }
                } else if let loadError {
                    Text(loadError)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                } else {
                    ProgressView()
                }
            }
        }
    }

    private var sourceCard: some View {
        RideAppleCard {
            DisclosureGroup(isExpanded: $showSource) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("iGPSPORT 国内站 · 原始 FIT 已保存在本机", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                    if let hash = ride.rawSHA256 {
                        Text("FIT SHA-256 \(hash.prefix(16))…")
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color.inraTertiaryText)
                    }
                    InraTrustStrip(
                        source: "iGPSPORT 国内站 · 原始 FIT",
                        updatedAt: InraFormat.shortDate(ride.startAt),
                        facts: [
                            InraTrustFact(label: "活动 ID", value: ride.sourceRideId),
                            InraTrustFact(label: "校验", value: ride.rawSHA256 == nil ? "未记录" : "SHA-256 已保存"),
                        ],
                        badge: ride.source
                    )
                }
                .padding(.top, 8)
            } label: {
                Label("数据来源", systemImage: "doc.text.magnifyingglass")
                    .font(.inraSystem(size: 20, weight: .semibold))
                    .foregroundStyle(Color.inraText)
            }
            .tint(Color.inraSecondaryText)
        }
    }
    private func exportChip(_ title: String, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.caption.weight(.semibold))
                            .foregroundStyle(moduleDetailTint ?? Color.inraAccent)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.inraField, in: Capsule())
    }

    private var writebackCard: some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Apple 健康")
                        .font(.inraSystem(size: 24, weight: .bold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Image(systemName: "heart.text.square.fill")
                        .font(.inraSystem(size: 16, weight: .medium))
                        .foregroundStyle(moduleDetailTint ?? Color.inraAccent)
                        .accessibilityHidden(true)
                }
                Text(writebackText)
                    .font(.inraSystem(size: 15, weight: .regular))
                    .foregroundStyle(Color.inraText.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)

                if model.writebackRideID == ride.id, !model.writebackMessage.isEmpty {
                    Text(model.writebackMessage)
                        .font(.caption)
                        .foregroundStyle(model.writebackMessage.contains("失败") ? Color.red : Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if canWriteBack {
                    Button {
                        Task {
                            await model.writeRideToHealthKit(id: ride.id)
                            detail = model.rideDetail(id: ride.id)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if model.writebackRideID == ride.id && model.isWritingBack {
                                ProgressView().tint(.white)
                            }
                            Text(writeButtonTitle)
                        }
                    }
                    .buttonStyle(InraGradientButtonStyle())
                    .disabled(model.isWritingBack)
                    .opacity(model.isWritingBack ? 0.7 : 1)
                    .padding(.top, 2)
                } else {
                    Label("已写入 Apple 健康", systemImage: "checkmark.circle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(moduleDetailTint ?? Color.inraAccent)
                        .padding(.top, 2)
                    Button("重新写回 Apple 健康…") {
                        showRewriteConfirmation = true
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .disabled(model.isWritingBack)
                    .padding(.top, 2)
                }
            }
        }
    }

    private var currentSummary: RideSummary {
        detail?.summary ?? ride
    }

    private var canWriteBack: Bool {
        currentSummary.hkWorkoutUUID == nil && currentSummary.writebackStatus != "written"
    }

    private var writeButtonTitle: String {
        if model.writebackRideID == ride.id && model.isWritingBack { return "正在写回…" }
        return currentSummary.writebackStatus == "failed" ? "重试写回 Apple 健康" : "写回 Apple 健康"
    }

    private var writebackText: String {
        let summary = currentSummary
        switch summary.writebackStatus {
        case "written":
            if let warning = summary.writebackError, !warning.isEmpty {
                return "这次骑行已经写入 Apple 健康。\n提醒：\(warning)"
            }
            return "这次骑行已经写入 Apple 健康。"
        case "failed":
            return "上次写入失败：\(summary.writebackError ?? "未知错误")"
        default:
            return "写回会在 Apple 健康中创建一条骑行 workout，并把心率、功率、踏频、速度、距离、活动能量等 HealthKit 允许的内容全部关联进去。"
        }
    }
}

struct RideMetricView: View {
    let title: String
    let value: String
    var valueColor: Color = Color.inraText
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.inraSystem(size: 15, weight: .regular))
                .foregroundStyle(Color.inraText.opacity(0.58))
            Text(value)
                .font(.inraSystem(size: 30, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(valueColor.inraAdaptiveInk(for: colorScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.58)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}


// MARK: - Ride detail analytics and user preferences

enum RideChartMetric: String, CaseIterable, Codable, Identifiable {
    case heartRate
    case power
    case cadence
    case speed

    var id: String { rawValue }
    var title: String {
        switch self {
        case .heartRate: return "心率"
        case .power: return "功率"
        case .cadence: return "踏频"
        case .speed: return "速度"
        }
    }
    var unit: String {
        switch self {
        case .heartRate: return "次/分"
        case .power: return "W"
        case .cadence: return "rpm"
        case .speed: return "km/h"
        }
    }
    var color: Color {
        switch self {
        case .heartRate: return Color(red: 0.918, green: 0.298, blue: 0.184)
        case .power: return Color(red: 0.741, green: 0.992, blue: 0.310)
        case .cadence: return Color(red: 0.482, green: 0.890, blue: 0.894)
        case .speed: return Color(red: 0.322, green: 0.702, blue: 0.969)
        }
    }
    var digits: Int {
        switch self {
        case .heartRate: return 0
        case .power: return 0
        case .cadence: return 0
        case .speed: return 1
        }
    }
    func value(_ record: RideRecordPoint) -> Double? {
        switch self {
        case .heartRate: return record.heartRate
        case .power: return record.power
        case .cadence: return record.cadence
        case .speed: return record.speedMPS.map { $0 * 3.6 }
        }
    }
}

struct RideTimeBucket: Identifiable, Equatable {
    let id: Int
    let date: Date
    let value: Double
}

struct RideHRPowerPoint: Identifiable, Equatable {
    let id: Int
    let power: Double
    let heartRate: Double
    let isSecondHalf: Bool
}

struct RidePowerCurvePoint: Identifiable, Equatable {
    let seconds: Int
    let watts: Double
    var id: Int { seconds }
    var label: String {
        seconds < 60 ? "\(seconds)秒" : "\(seconds / 60)分钟"
    }
}

struct RidePerformanceAnalysis {
    var series: [RideChartMetric: [RideTimeBucket]] = [:]
    var scatter: [RideHRPowerPoint] = []
    var powerCurve: [RidePowerCurvePoint] = []
    var decouplingPercent: Double?
    var heartRateDriftPercent: Double?
    var powerHeartRateRatio: Double?
    var firstEfficiency: Double?
    var secondEfficiency: Double?
    var elapsed: TimeInterval = 0

    init() {}

    init(records: [RideRecordPoint]) {
        let sorted = records.sorted { $0.timestamp < $1.timestamp }
        guard let first = sorted.first?.timestamp, let last = sorted.last?.timestamp, last > first else { return }
        elapsed = last.timeIntervalSince(first)
        for metric in RideChartMetric.allCases {
            series[metric] = Self.bucketSeries(records: sorted, metric: metric, bucketCount: 54)
        }

        let paired = sorted.filter { ($0.power ?? 0) > 0 && ($0.heartRate ?? 0) > 0 }
        let midpoint = first.addingTimeInterval(elapsed / 2)
        let firstHalf = paired.filter { $0.timestamp < midpoint }
        let secondHalf = paired.filter { $0.timestamp >= midpoint }
        if let p1 = Self.mean(firstHalf.compactMap(\.power)),
           let h1 = Self.mean(firstHalf.compactMap(\.heartRate)),
           let p2 = Self.mean(secondHalf.compactMap(\.power)),
           let h2 = Self.mean(secondHalf.compactMap(\.heartRate)),
           h1 > 0, h2 > 0, p2 > 0 {
            let ef1 = p1 / h1
            let ef2 = p2 / h2
            firstEfficiency = ef1
            secondEfficiency = ef2
            decouplingPercent = (ef1 / ef2 - 1) * 100
            heartRateDriftPercent = (h2 / h1 - 1) * 100
            powerHeartRateRatio = ((p1 + p2) / 2) / ((h1 + h2) / 2)
        }

        let stride = max(1, paired.count / 420)
        scatter = paired.enumerated().compactMap { index, sample in
            guard index % stride == 0, let power = sample.power, let hr = sample.heartRate else { return nil }
            return RideHRPowerPoint(id: index, power: power, heartRate: hr, isSecondHalf: sample.timestamp >= midpoint)
        }
        powerCurve = Self.powerCurve(records: sorted)
    }

    private static func mean(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private static func bucketSeries(
        records: [RideRecordPoint],
        metric: RideChartMetric,
        bucketCount: Int
    ) -> [RideTimeBucket] {
        let pairs = records.compactMap { record -> (Date, Double)? in
            guard let value = metric.value(record), value > 0 else { return nil }
            return (record.timestamp, value)
        }
        guard let first = records.first?.timestamp, let last = records.last?.timestamp, last > first, !pairs.isEmpty else { return [] }
        let span = last.timeIntervalSince(first)
        let bucketLength = span / Double(bucketCount)
        var sums = [Double](repeating: 0, count: bucketCount)
        var counts = [Int](repeating: 0, count: bucketCount)
        for (date, value) in pairs {
            let index = min(bucketCount - 1, max(0, Int(date.timeIntervalSince(first) / bucketLength)))
            sums[index] += value
            counts[index] += 1
        }
        return (0..<bucketCount).compactMap { index in
            guard counts[index] > 0 else { return nil }
            return RideTimeBucket(
                id: index,
                date: first.addingTimeInterval((Double(index) + 0.5) * bucketLength),
                value: sums[index] / Double(counts[index])
            )
        }
    }

    private static func powerCurve(records: [RideRecordPoint]) -> [RidePowerCurvePoint] {
        let samples = records.compactMap { record -> (Date, Double)? in
            guard let power = record.power, power > 0 else { return nil }
            return (record.timestamp, power)
        }.sorted { $0.0 < $1.0 }
        guard let firstDate = samples.first?.0, let lastDate = samples.last?.0 else { return [] }
        let duration = lastDate.timeIntervalSince(firstDate)
        return [5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 300, 420, 600, 900, 1200, 1800, 2700, 3600].compactMap { seconds in
            guard duration >= Double(seconds) - 2, samples.count >= seconds else { return nil }
            var start = 0
            var sum = 0.0
            var best = 0.0
            for end in samples.indices {
                sum += samples[end].1
                while start <= end, samples[end].0.timeIntervalSince(samples[start].0) > Double(seconds) {
                    sum -= samples[start].1
                    start += 1
                }
                if samples[end].0.timeIntervalSince(samples[start].0) >= Double(seconds) - 2 {
                    best = max(best, sum / Double(max(end - start + 1, 1)))
                }
            }
            guard best > 0 else { return nil }
            return RidePowerCurvePoint(seconds: seconds, watts: best)
        }
    }
}

enum RideDetailSection: String, CaseIterable, Identifiable {
    case effort
    case coreMetrics
    case zoneCharts
    case timeCharts
    case decoupling
    case powerCurve
    case source
    case health

    var id: String { rawValue }
    var title: String {
        switch self {
        case .effort: return "运动后 RPE / sRPE"
        case .coreMetrics: return "核心数据"
        case .zoneCharts: return "速度 / 心率 / 功率区间图"
        case .timeCharts: return "心率 / 功率 / 多图表"
        case .decoupling: return "解耦与漂移"
        case .powerCurve: return "最佳功率"
        case .source: return "数据来源"
        case .health: return "Apple 健康写回"
        }
    }
    var detail: String {
        switch self {
        case .effort: return "RPE、sRPE 与修改入口"
        case .coreMetrics: return "功率、心率、踏频、速度等数值网格"
        case .zoneCharts: return "苹果胶囊柱、时间/路程横轴与自定义区间"
        case .timeCharts: return "按时间聚合的胶囊柱多图表"
        case .decoupling: return "功率心率散点、效率解耦、心率漂移"
        case .powerCurve: return "5 秒 / 1 / 5 / 20 分钟最佳平均功率"
        case .source: return "iGPSPORT FIT、活动 ID、SHA、Trust"
        case .health: return "写回 Apple 健康与重新写回"
        }
    }
}

enum RideMetricKey: String, CaseIterable, Identifiable {
    case duration, distance, calories, avgPower, maxPower, normalizedPower, avgHR, maxHR, avgCadence, maxCadence
    case avgSpeed, maxSpeed, tss, intensityFactor, ascent, descent, avgTemperature

    var id: String { rawValue }
    var title: String {
        switch self {
        case .duration: return "体能训练时间"
        case .distance: return "距离"
        case .calories: return "活动热量"
        case .avgPower: return "平均功率"
        case .maxPower: return "最大功率"
        case .normalizedPower: return "标准化功率"
        case .avgHR: return "平均心率"
        case .maxHR: return "最大心率"
        case .avgCadence: return "平均踏频"
        case .maxCadence: return "最大踏频"
        case .avgSpeed: return "平均速度"
        case .maxSpeed: return "最高速度"
        case .tss: return "TSS"
        case .intensityFactor: return "强度系数 IF"
        case .ascent: return "爬升"
        case .descent: return "下降"
        case .avgTemperature: return "平均温度"
        }
    }
    var color: Color {
        switch self {
        case .duration: return Color(red: 0.980, green: 0.898, blue: 0.337)
        case .distance: return Color(red: 0.322, green: 0.702, blue: 0.969)
        case .avgPower, .maxPower, .normalizedPower: return Color(red: 0.741, green: 0.992, blue: 0.310)
        case .avgHR, .maxHR: return Color(red: 0.918, green: 0.298, blue: 0.184)
        case .avgCadence, .maxCadence: return Color(red: 0.482, green: 0.890, blue: 0.894)
        case .avgSpeed, .maxSpeed: return Color(red: 0.322, green: 0.702, blue: 0.969)
        case .calories: return Color(red: 0.902, green: 0.208, blue: 0.318)
        case .ascent, .descent: return Color(red: 0.30, green: 0.82, blue: 0.55)
        default: return Color.inraText
        }
    }
    func value(for ride: RideSummary) -> String {
        switch self {
        case .duration: return InraFormat.compactDuration(ride.durationSec)
        case .distance: return ride.distanceM.map { String(format: "%.2f 公里", $0 / 1000) } ?? "—"
        case .calories: return ride.calories.map { "\(Int($0.rounded())) kcal" } ?? "—"
        case .avgPower: return InraFormat.watts(ride.avgPower)
        case .maxPower: return InraFormat.watts(ride.maxPower)
        case .normalizedPower: return InraFormat.watts(ride.normalizedPower)
        case .avgHR: return ride.avgHR.map { "\(InraFormat.bpm($0)) 次/分" } ?? "—"
        case .maxHR: return ride.maxHR.map { "\(InraFormat.bpm($0)) 次/分" } ?? "—"
        case .avgCadence: return ride.avgCadence.map { "\(Int($0.rounded())) rpm" } ?? "—"
        case .maxCadence: return ride.maxCadence.map { "\(Int($0.rounded())) rpm" } ?? "—"
        case .avgSpeed: return ride.avgSpeedMPS.map { String(format: "%.1f km/h", $0 * 3.6) } ?? "—"
        case .maxSpeed: return ride.maxSpeedMPS.map { String(format: "%.1f km/h", $0 * 3.6) } ?? "—"
        case .tss: return InraFormat.decimal(ride.tss)
        case .intensityFactor: return InraFormat.decimal(ride.intensityFactor, digits: 2)
        case .ascent: return ride.ascentM.map { "\(Int($0.rounded())) m" } ?? "—"
        case .descent: return ride.descentM.map { "\(Int($0.rounded())) m" } ?? "—"
        case .avgTemperature: return ride.avgTemperatureC.map { String(format: "%.0f°C", $0) } ?? "—"
        }
    }
}

struct RideDetailPreferences: Codable, Equatable {
    var hiddenSections: Set<String> = []
    var hiddenMetrics: Set<String> = []
    var chartMetrics: Set<String> = Set([RideChartMetric.heartRate.rawValue, RideChartMetric.power.rawValue, RideChartMetric.cadence.rawValue])
    var mapBackgroundEnabled: Bool? = true
    var zoneChartOrder: [String]? = nil
    var hiddenZoneCharts: Set<String>? = nil
    var zoneChartAxes: [String: String]? = nil
    var collapsedMetrics: [String]? = nil

    private static let key = "inra.ride_detail.preferences.v1"

    func showsSection(_ section: RideDetailSection) -> Bool {
        !hiddenSections.contains(section.rawValue)
    }
    func showsMetric(_ metric: RideMetricKey) -> Bool {
        !hiddenMetrics.contains(metric.rawValue)
    }
    func showsChartMetric(_ metric: RideChartMetric) -> Bool {
        chartMetrics.contains(metric.rawValue)
    }
    var resolvedCollapsedMetrics: [RideMetricKey] {
        let defaults: [RideMetricKey] = [.duration, .distance, .calories, .avgHR]
        let saved = (collapsedMetrics ?? []).compactMap(RideMetricKey.init(rawValue:))
        let selected = saved.isEmpty ? defaults : saved
        return Array(selected.prefix(4))
    }
    var usesMapBackground: Bool {
        mapBackgroundEnabled ?? true
    }
    var orderedZoneCharts: [RideDetailZoneChartKind] {
        let saved = (zoneChartOrder ?? []).compactMap(RideDetailZoneChartKind.init(rawValue:))
        let unique = saved.reduce(into: [RideDetailZoneChartKind]()) { result, kind in
            if !result.contains(kind) { result.append(kind) }
        }
        return unique + RideDetailZoneChartKind.allCases.filter { !unique.contains($0) }
    }
    func showsZoneChart(_ kind: RideDetailZoneChartKind) -> Bool {
        !(hiddenZoneCharts ?? []).contains(kind.rawValue)
    }
    func zoneAxis(for kind: RideDetailZoneChartKind) -> RideChartXAxis {
        RideChartXAxis(rawValue: zoneChartAxes?[kind.rawValue] ?? "") ?? .time
    }
    mutating func setZoneChartAxis(_ axis: RideChartXAxis, for kind: RideDetailZoneChartKind) {
        var updated = zoneChartAxes ?? [:]
        updated[kind.rawValue] = axis.rawValue
        zoneChartAxes = updated
    }
    mutating func setZoneChartVisible(_ kind: RideDetailZoneChartKind, visible: Bool) {
        var updated = hiddenZoneCharts ?? []
        if visible { updated.remove(kind.rawValue) } else { updated.insert(kind.rawValue) }
        hiddenZoneCharts = updated
    }
    mutating func moveZoneChart(_ kind: RideDetailZoneChartKind, by offset: Int) {
        var order = orderedZoneCharts
        guard let index = order.firstIndex(of: kind) else { return }
        let target = index + offset
        guard order.indices.contains(target) else { return }
        order.swapAt(index, target)
        zoneChartOrder = order.map(\.rawValue)
    }
    mutating func setSection(_ section: RideDetailSection, enabled: Bool) {
        if enabled { hiddenSections.remove(section.rawValue) } else { hiddenSections.insert(section.rawValue) }
    }
    mutating func setMetric(_ metric: RideMetricKey, enabled: Bool) {
        if enabled { hiddenMetrics.remove(metric.rawValue) } else { hiddenMetrics.insert(metric.rawValue) }
    }
    mutating func setChartMetric(_ metric: RideChartMetric, enabled: Bool) {
        if enabled { chartMetrics.insert(metric.rawValue) } else { chartMetrics.remove(metric.rawValue) }
    }
    mutating func setCollapsedMetric(_ metric: RideMetricKey, enabled: Bool) {
        var updated = resolvedCollapsedMetrics
        if enabled {
            guard updated.count < 4, !updated.contains(metric) else { return }
            updated.append(metric)
        } else {
            updated.removeAll { $0 == metric }
        }
        guard !updated.isEmpty else { return }
        collapsedMetrics = updated.map(\.rawValue)
    }
    static func load() -> RideDetailPreferences {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode(RideDetailPreferences.self, from: data) else { return RideDetailPreferences() }
        return value
    }
    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }
}


// MARK: - Ride detail pro charts

struct RideTimeSeriesCapsuleChart: View {
    let metric: RideChartMetric
    let buckets: [RideTimeBucket]
    var allowsScrub: Bool = true
    @State private var selectedIndex: Int?
    @Environment(\.colorScheme) private var colorScheme

    private var selectedBucket: RideTimeBucket? {
        guard let selectedIndex, buckets.indices.contains(selectedIndex) else { return nil }
        return buckets[selectedIndex]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Circle().fill(metric.color).frame(width: 7, height: 7)
                Text(metric.title)
                    .font(.inraSystem(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Spacer(minLength: 6)
                if let selectedBucket {
                    Text("\(Self.timeText(selectedBucket.date)) · \(Self.valueText(selectedBucket.value, metric: metric))")
                        .font(.inraSystem(size: 13, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(metric.color.inraAdaptiveInk(for: colorScheme))
                } else {
                    let average = buckets.isEmpty ? 0 : buckets.map(\.value).reduce(0, +) / Double(buckets.count)
                    Text("平均 \(Self.valueText(average, metric: metric))")
                        .font(.inraSystem(size: 13, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraText.opacity(0.56))
                }
            }
            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                let values = buckets.map(\.value)
                let lowValue = values.min() ?? 0
                let highValue = values.max() ?? 1
                let low = max(0, lowValue - max(highValue - lowValue, 1) * 0.08)
                let high = highValue + max(highValue - lowValue, 1) * 0.12
                ZStack {
                    Canvas { context, size in
                        let topPad: CGFloat = 6
                        let bottomPad: CGFloat = 16
                        let plotHeight = max(12, size.height - topPad - bottomPad)
                        let slot = size.width / CGFloat(max(buckets.count, 1))
                        let barWidth = min(10, max(2, slot * 0.56))
                        for (index, bucket) in buckets.enumerated() {
                            let fraction = CGFloat(min(max((bucket.value - low) / max(high - low, 0.0001), 0), 1))
                            let barHeight = max(2, plotHeight * fraction)
                            let centerX = slot * (CGFloat(index) + 0.5)
                            let rect = CGRect(x: centerX - barWidth / 2, y: topPad + plotHeight - barHeight, width: barWidth, height: barHeight)
                            context.fill(
                                Path(roundedRect: rect, cornerRadius: barWidth / 2),
                                with: .linearGradient(
                                    Gradient(colors: [metric.color.opacity(0.98), metric.color.opacity(0.38)]),
                                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                                )
                            )
                            if selectedIndex == index {
                                context.stroke(
                                    Path(roundedRect: rect.insetBy(dx: -1.2, dy: -1.2), cornerRadius: barWidth / 2 + 1.2),
                                    with: .color(Color.inraText.opacity(0.8)),
                                    style: StrokeStyle(lineWidth: 1)
                                )
                            }
                        }
                        guard let first = buckets.first, let last = buckets.last, buckets.count > 1 else { return }
                        let formatter = Self.dateFormatter
                        let span = last.date.timeIntervalSince(first.date)
                        let start = first.date.addingTimeInterval(-span / Double(max(buckets.count, 1)) / 2)
                        let end = last.date.addingTimeInterval(span / Double(max(buckets.count, 1)) / 2)
                        let labels: [(Date, CGFloat, UnitPoint)] = [
                            (start, 0, .leading),
                            (start.addingTimeInterval(end.timeIntervalSince(start) / 2), size.width / 2, .center),
                            (end, size.width, .trailing),
                        ]
                        for (date, x, anchor) in labels {
                            context.draw(
                                Text(formatter.string(from: date))
                                    .font(.inraSystem(size: 10, weight: .medium))
                                    .foregroundColor(Color.inraText.opacity(0.4)),
                                at: CGPoint(x: x, y: size.height - 7),
                                anchor: anchor
                            )
                        }
                    }
                    .contentShape(Rectangle())
                    if allowsScrub {
                        Color.clear
                            .contentShape(Rectangle())
                            .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                                let index = min(max(Int(location.x / max(width, 1) * CGFloat(buckets.count)), 0), max(buckets.count - 1, 0))
                                if selectedIndex != index {
                                    selectedIndex = index
                                    InraHaptics.selection()
                                }
                            }
                    }
                }
            }
            .frame(height: 74)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(metric.title)时间图")
        .accessibilityValue(selectedBucket.map { "\(Self.timeText($0.date))，\(Self.valueText($0.value, metric: metric))" } ?? "未选择，可按住横向拖动查看")
        .accessibilityHint("按住横向拖动查看该时段平均值")
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let elapsedFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "m:ss"
        return formatter
    }()

    private static func timeText(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    private static func valueText(_ value: Double, metric: RideChartMetric) -> String {
        String(format: "%.\(metric.digits)f", value) + " \(metric.unit)"
    }
}

struct RideHRPowerScatterChart: View {
    let points: [RideHRPowerPoint]
    var allowsInteraction: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            ZStack {
                Canvas { context, size in
                    guard !points.isEmpty else { return }
                    let plot = CGRect(x: 38, y: 8, width: max(20, size.width - 46), height: max(20, size.height - 30))
                    let powers = points.map(\.power)
                    let hrs = points.map(\.heartRate)
                    let minPower = powers.min() ?? 0
                    let maxPower = powers.max() ?? 1
                    let minHR = hrs.min() ?? 0
                    let maxHR = hrs.max() ?? 1
                    let xLow = max(0, minPower - max(maxPower - minPower, 1) * 0.08)
                    let xHigh = maxPower + max(maxPower - minPower, 1) * 0.08
                    let yLow = minHR - max(maxHR - minHR, 1) * 0.12
                    let yHigh = maxHR + max(maxHR - minHR, 1) * 0.12
                    let xSpan = max(xHigh - xLow, 0.001)
                    let ySpan = max(yHigh - yLow, 0.001)

                    func px(_ power: Double) -> CGFloat {
                        plot.minX + plot.width * CGFloat(min(max((power - xLow) / xSpan, 0), 1))
                    }
                    func py(_ hr: Double) -> CGFloat {
                        plot.maxY - plot.height * CGFloat(min(max((hr - yLow) / ySpan, 0), 1))
                    }

                    for index in 0...2 {
                        let value = yLow + ySpan * Double(index) / 2
                        let yy = plot.maxY - plot.height * CGFloat(index) / 2
                        var grid = Path()
                        grid.move(to: CGPoint(x: plot.minX, y: yy))
                        grid.addLine(to: CGPoint(x: plot.maxX, y: yy))
                        context.stroke(grid, with: .color(Color.inraSeparator.opacity(0.5)), style: StrokeStyle(lineWidth: 0.6))
                        context.draw(
                            Text("\(Int(value.rounded()))")
                                .font(.inraSystem(size: 10, weight: .medium))
                                .foregroundColor(Color.inraText.opacity(0.4)),
                            at: CGPoint(x: plot.minX - 5, y: yy),
                            anchor: .trailing
                        )
                    }
                    for index in 0...2 {
                        let value = xLow + xSpan * Double(index) / 2
                        let xx = plot.minX + plot.width * CGFloat(index) / 2
                        context.draw(
                            Text("\(Int(value.rounded()))W")
                                .font(.inraSystem(size: 10, weight: .medium))
                                .foregroundColor(Color.inraText.opacity(0.4)),
                            at: CGPoint(x: xx, y: size.height - 8),
                            anchor: index == 0 ? .leading : (index == 2 ? .trailing : .center)
                        )
                    }

                    let firstColor = Color(red: 0.698, green: 0.455, blue: 0.984)
                    let secondColor = Color(red: 0.918, green: 0.298, blue: 0.184)
                    let firstHalf = points.filter { !$0.isSecondHalf }
                    let secondHalf = points.filter { $0.isSecondHalf }
                    for point in firstHalf {
                        let rect = CGRect(x: px(point.power) - 2.2, y: py(point.heartRate) - 2.2, width: 4.4, height: 4.4)
                        context.fill(Path(ellipseIn: rect), with: .color(firstColor.opacity(0.82)))
                    }
                    for point in secondHalf {
                        let rect = CGRect(x: px(point.power) - 2.2, y: py(point.heartRate) - 2.2, width: 4.4, height: 4.4)
                        context.fill(Path(ellipseIn: rect), with: .color(secondColor.opacity(0.82)))
                    }

                    context.drawLayer { layer in
                        layer.clip(to: Path(plot))
                        for (group, color) in [(firstHalf, firstColor), (secondHalf, secondColor)] where group.count >= 2 {
                            let n = Double(group.count)
                            let mx = group.map(\.power).reduce(0, +) / n
                            let my = group.map(\.heartRate).reduce(0, +) / n
                            let numerator = group.reduce(0.0) { $0 + ($1.power - mx) * ($1.heartRate - my) }
                            let denominator = group.reduce(0.0) { $0 + ($1.power - mx) * ($1.power - mx) }
                            guard denominator > 0 else { continue }
                            let slope = numerator / denominator
                            let intercept = my - slope * mx
                            let start = CGPoint(x: px(xLow), y: py(slope * xLow + intercept))
                            let end = CGPoint(x: px(xHigh), y: py(slope * xHigh + intercept))
                            var fit = Path()
                            fit.move(to: start)
                            fit.addLine(to: end)
                            layer.stroke(fit, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                        }
                    }
                }
                VStack {
                    Spacer()
                    HStack(spacing: 14) {
                        Label("前半段", systemImage: "circle.fill")
                            .foregroundStyle(Color(red: 0.698, green: 0.455, blue: 0.984).inraAdaptiveInk(for: colorScheme))
                        Label("后半段", systemImage: "circle.fill")
                            .foregroundStyle(Color(red: 0.918, green: 0.298, blue: 0.184).inraAdaptiveInk(for: colorScheme))
                        Spacer()
                    }
                    .font(.caption2)
                    .labelStyle(.titleAndIcon)
                }
                .padding(.bottom, 14)
                .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("功率与心率散点图。前半段为紫色，后半段为红色，并带各自回归线。")
    }
}

struct RidePowerCurveView: View {
    let points: [RidePowerCurvePoint]
    @State private var selectedIndex: Int?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let maximum = max(points.map(\.watts).max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("最佳平均功率")
                    .font(.inraSystem(size: 15, weight: .regular))
                    .foregroundStyle(Color.inraText.opacity(0.58))
                Spacer(minLength: 8)
                if let selectedIndex, points.indices.contains(selectedIndex) {
                    Text("\(points[selectedIndex].label) · \(Int(points[selectedIndex].watts.rounded())) W")
                        .font(.inraSystem(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color(red: 0.741, green: 0.992, blue: 0.310).inraAdaptiveInk(for: colorScheme))
                } else {
                    Text("峰值 \(Int(maximum.rounded())) W")
                        .font(.inraSystem(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraText.opacity(0.58))
                }
            }

            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                let topPad: CGFloat = 10
                let bottomPad: CGFloat = 22
                let plotHeight = max(20, height - topPad - bottomPad)
                let slotWidth = width / CGFloat(max(points.count, 1))
                let barWidth = min(13, max(2.5, slotWidth * 0.56))

                Canvas { context, size in
                    for (index, point) in points.enumerated() {
                        let cx = slotWidth * (CGFloat(index) + 0.5)
                        let barHeight = max(3, plotHeight * CGFloat(point.watts / maximum))
                        let rect = CGRect(x: cx - barWidth / 2, y: topPad + plotHeight - barHeight, width: barWidth, height: barHeight)
                        let topColor = Color(red: 0.698, green: 0.455, blue: 0.984)
                        let bottomColor = Color(red: 0.322, green: 0.702, blue: 0.969)
                        let dim: Double = selectedIndex == nil || selectedIndex == index ? 1.0 : 0.35
                        context.fill(
                            Path(roundedRect: rect, cornerRadius: barWidth / 2),
                            with: .linearGradient(
                                Gradient(colors: [topColor.opacity(dim), bottomColor.opacity(dim)]),
                                startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                            )
                        )
                        if selectedIndex == index {
                            context.stroke(
                                Path(roundedRect: rect.insetBy(dx: -1.2, dy: -1.2), cornerRadius: barWidth / 2 + 1.2),
                                with: .color(Color.inraText.opacity(0.8)),
                                style: StrokeStyle(lineWidth: 1.1)
                            )
                        }
                    }
                    for seconds in [5, 60, 300, 1200] {
                        guard let index = points.firstIndex(where: { $0.seconds == seconds }) else { continue }
                        let cx = slotWidth * (CGFloat(index) + 0.5)
                        context.draw(
                            Text(points[index].label)
                                .font(.inraSystem(size: 11, weight: .medium))
                                .foregroundColor(Color.inraText.opacity(0.52)),
                            at: CGPoint(x: cx, y: size.height - 7),
                            anchor: index == 0 ? .leading : .center
                        )
                    }
                }
                .contentShape(Rectangle())
                .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                    guard !points.isEmpty else { return }
                    let index = min(max(Int(location.x / max(slotWidth, 1)), 0), points.count - 1)
                    if selectedIndex != index {
                        selectedIndex = index
                        InraHaptics.selection()
                    }
                }
            }
            .frame(height: 166)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("最佳平均功率曲线，\(points.count) 个时长胶囊柱")
        .accessibilityValue("选中的时长可按住查看，峰值 \(Int(maximum.rounded())) 瓦")
        .accessibilityHint("按住横向拖动查看各时长的最佳平均功率")
    }
}
struct RideDecouplingCard: View {
    let analysis: RidePerformanceAnalysis
    @Environment(\.colorScheme) private var colorScheme

    private func signedPercent(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%+.1f%%", value)
    }

    var body: some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 14) {
                RideAppleSectionTitle(title: "解耦与漂移")
                RideHRPowerScatterChart(points: analysis.scatter)
                    .frame(height: 190)
                HStack(alignment: .top, spacing: 12) {
                    decouplingStat(title: "有氧解耦", value: signedPercent(analysis.decouplingPercent), color: Color(red: 0.902, green: 0.208, blue: 0.318))
                    decouplingStat(title: "心率漂移", value: signedPercent(analysis.heartRateDriftPercent), color: Color(red: 0.980, green: 0.898, blue: 0.337))
                    decouplingStat(title: "功率 / 心率", value: analysis.powerHeartRateRatio.map { String(format: "%.2f", $0) } ?? "—", color: Color(red: 0.698, green: 0.455, blue: 0.984))
                }
                Text("前半 / 后半各取平均功率与平均心率。解耦 =（前半效率 ÷ 后半效率 − 1）× 100%，正值表示后半效率下降；漂移为后半心率相对前半的变化。")
                    .font(.inraSystem(size: 12))
                    .foregroundStyle(Color.inraText.opacity(0.42))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func decouplingStat(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.inraSystem(size: 15, weight: .regular))
                .foregroundStyle(Color.inraText.opacity(0.58))
            Text(value)
                .font(.inraSystem(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color.inraAdaptiveInk(for: colorScheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Ride detail customization and long-image sharing

struct RideDetailSettingsSheet: View {
    @Binding var preferences: RideDetailPreferences
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    RideAppleCard {
                        Toggle(isOn: mapBackgroundBinding) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("地图背景")
                                    .font(.inraSystem(size: 15, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                Text("Apple Fitness 风格地图，有 GPS 路线时显示路线")
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                        }
                        .tint(Color.accentColor)
                    }
                    settingsGroup(title: "显示哪些卡片") {
                        ForEach(RideDetailSection.allCases) { section in
                            Toggle(isOn: sectionBinding(section)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(section.title)
                                        .font(.inraSystem(size: 15, weight: .medium))
                                        .foregroundStyle(Color.inraText)
                                    Text(section.detail)
                                        .font(.caption)
                                        .foregroundStyle(Color.inraSecondaryText)
                                }
                            }
                            .tint(Color.accentColor)
                            .padding(.vertical, 3)
                        }
                    }
                    settingsGroup(title: "区间图表顺序与显示") {
                        ForEach(preferences.orderedZoneCharts) { kind in
                            HStack(spacing: 10) {
                                VStack(spacing: 4) {
                                    Button {
                                        var updated = preferences
                                        updated.moveZoneChart(kind, by: -1)
                                        preferences = updated
                                    } label: {
                                        Image(systemName: "chevron.up")
                                    }
                                    Button {
                                        var updated = preferences
                                        updated.moveZoneChart(kind, by: 1)
                                        preferences = updated
                                    } label: {
                                        Image(systemName: "chevron.down")
                                    }
                                }
                                .font(.inraSystem(size: 12, weight: .semibold))
                                .foregroundStyle(Color.inraText.opacity(0.62))
                                .buttonStyle(.plain)
                                .accessibilityLabel("调整\(kind.title)图顺序")
                                Toggle(isOn: zoneChartVisibilityBinding(kind)) {
                                    Text(kind.title)
                                        .font(.inraSystem(size: 15, weight: .medium))
                                        .foregroundStyle(Color.inraText)
                                }
                                .tint(Color.accentColor)
                            }
                            .padding(.vertical, 2)
                        }
                        Text("在骑行页的每张图里切换「时间 / 路程」并打开「区间设置」。")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    settingsGroup(title: "核心数据里显示哪些数值") {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 4) {
                            ForEach(RideMetricKey.allCases) { metric in
                                Toggle(metric.title, isOn: metricBinding(metric))
                                    .font(.inraSystem(size: 14, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                    .tint(Color.accentColor)
                                    .padding(.vertical, 3)
                            }
                        }
                    }
                    settingsGroup(title: "折叠时显示哪些数值（最多 4 项）") {
                        Text("收起「体能训练详细信息」时优先显示这些数值；展开后仍显示全部已开启数据。")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 4) {
                            ForEach(RideMetricKey.allCases.filter { preferences.showsMetric($0) }) { metric in
                                Toggle(metric.title, isOn: collapsedMetricBinding(metric))
                                    .font(.inraSystem(size: 14, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                    .tint(Color.accentColor)
                                    .padding(.vertical, 3)
                            }
                        }
                        Text("已选 \(preferences.resolvedCollapsedMetrics.filter { preferences.showsMetric($0) }.count) / 4")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    settingsGroup(title: "多图表里显示哪些指标") {
                        ForEach(RideChartMetric.allCases) { metric in
                            Toggle(isOn: chartMetricBinding(metric)) {
                                Label(metric.title, systemImage: "circle.fill")
                                    .font(.inraSystem(size: 15, weight: .medium))
                                    .foregroundStyle(metric.color)
                            }
                            .tint(Color.accentColor)
                            .padding(.vertical, 3)
                        }
                    }
                    Button("恢复默认") {
                        preferences = RideDetailPreferences()
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("自定义运动详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func settingsGroup<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.inraSystem(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                content()
            }
        }
    }

    private func sectionBinding(_ section: RideDetailSection) -> Binding<Bool> {
        Binding(
            get: { preferences.showsSection(section) },
            set: { newValue in
                var updated = preferences
                updated.setSection(section, enabled: newValue)
                preferences = updated
            }
        )
    }
    private func metricBinding(_ metric: RideMetricKey) -> Binding<Bool> {
        Binding(
            get: { preferences.showsMetric(metric) },
            set: { newValue in
                var updated = preferences
                updated.setMetric(metric, enabled: newValue)
                preferences = updated
            }
        )
    }
    private func chartMetricBinding(_ metric: RideChartMetric) -> Binding<Bool> {
        Binding(
            get: { preferences.showsChartMetric(metric) },
            set: { newValue in
                var updated = preferences
                updated.setChartMetric(metric, enabled: newValue)
                preferences = updated
            }
        )
    }
    private func collapsedMetricBinding(_ metric: RideMetricKey) -> Binding<Bool> {
        Binding(
            get: { preferences.resolvedCollapsedMetrics.contains(metric) },
            set: { newValue in
                var updated = preferences
                updated.setCollapsedMetric(metric, enabled: newValue)
                preferences = updated
            }
        )
    }
    private var mapBackgroundBinding: Binding<Bool> {
        Binding(
            get: { preferences.usesMapBackground },
            set: { newValue in
                var updated = preferences
                updated.mapBackgroundEnabled = newValue
                preferences = updated
            }
        )
    }
    private func zoneChartVisibilityBinding(_ kind: RideDetailZoneChartKind) -> Binding<Bool> {
        Binding(
            get: { preferences.showsZoneChart(kind) },
            set: { newValue in
                var updated = preferences
                updated.setZoneChartVisible(kind, visible: newValue)
                preferences = updated
            }
        )
    }
}

struct RideShareOptions: Equatable {
    var includeMap = true
    var includeMetrics = true
    var includeEffort = true
    var includeTimeCharts = true
    var includeDecoupling = true
    var includePowerCurve = true
    var includeSource = false
}

struct RideShareOptionsSheet: View {
    let ride: RideSummary
    let detail: RideDetail?
    let rpe: Int?
    let preferences: RideDetailPreferences
    let mapImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    @State private var options = RideShareOptions()
    @State private var preview: UIImage?
    @State private var showSystemShare = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("选择要出现在长图里的数据")
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    RideAppleCard {
                        VStack(alignment: .leading, spacing: 4) {
                            shareToggle("地图背景", isOn: $options.includeMap)
                            shareToggle("核心数据", isOn: $options.includeMetrics)
                            shareToggle("运动后 RPE / sRPE", isOn: $options.includeEffort)
                            shareToggle("多图表（已选时间指标）", isOn: $options.includeTimeCharts)
                            shareToggle("解耦与漂移", isOn: $options.includeDecoupling)
                            shareToggle("最佳功率", isOn: $options.includePowerCurve)
                            shareToggle("数据来源", isOn: $options.includeSource)
                        }
                    }
                    Button("生成分享长图") {
                        preview = renderPreview()
                    }
                    .buttonStyle(InraGradientButtonStyle())
                    if let preview {
                        Text("长图预览")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inraSecondaryText)
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.inraText.opacity(0.16), lineWidth: 0.6))
                        Button("分享这张长图") {
                            showSystemShare = true
                        }
                        .buttonStyle(InraGradientButtonStyle())
                    }
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("分享长图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onChange(of: options) { _, _ in preview = nil }
            .sheet(isPresented: $showSystemShare) {
                if let preview {
                    InraActivityView(activityItems: [preview])
                }
            }
        }
    }

    private func shareToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .font(.inraSystem(size: 15, weight: .medium))
            .foregroundStyle(Color.inraText)
            .tint(Color.accentColor)
            .padding(.vertical, 6)
    }

    @MainActor
    private func renderPreview() -> UIImage? {
        let analysis = RidePerformanceAnalysis(records: detail?.records ?? [])
        let content = RideShareLongImage(
            ride: ride,
            detail: detail,
            analysis: analysis,
            rpe: rpe,
            preferences: preferences,
            options: options,
            mapImage: mapImage
        )
        .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        renderer.proposedSize = ProposedViewSize(width: 390, height: nil)
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

struct RideShareLongImage: View {
    let ride: RideSummary
    let detail: RideDetail?
    let analysis: RidePerformanceAnalysis
    let rpe: Int?
    let preferences: RideDetailPreferences
    let options: RideShareOptions
    let mapImage: UIImage?

    private var metrics: [RideMetricKey] {
        RideMetricKey.allCases.filter { preferences.showsMetric($0) }
    }

    private var rpeLoad: Int? {
        guard let rpe, let duration = ride.durationSec, duration > 0 else { return nil }
        return Int((Double(rpe) * duration / 60).rounded())
    }

    private var dateRangeText: String {
        guard let start = ride.startAt else { return "—" }
        let end = start.addingTimeInterval(max(0, ride.durationSec ?? 0))
        let day = DateFormatter()
        day.locale = Locale(identifier: "zh_CN")
        day.dateFormat = "yyyy年M月d日 HH:mm"
        let time = DateFormatter()
        time.locale = Locale(identifier: "zh_CN")
        time.dateFormat = "HH:mm"
        return Calendar.current.isDate(start, inSameDayAs: end)
            ? "\(day.string(from: start))–\(time.string(from: end))"
            : "\(day.string(from: start))–\(day.string(from: end))"
    }

    private var distanceText: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "— 公里" }
        return String(format: "%.2f 公里", meters / 1000)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.008, green: 0.008, blue: 0.008)
            if options.includeMap, let mapImage {
                Image(uiImage: mapImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 390, height: 360, alignment: .top)
                    .clipped()
                    .overlay {
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.06),
                                Color.black.opacity(0.2),
                                Color.black.opacity(0.78),
                                Color.black,
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
            }
            VStack(alignment: .leading, spacing: 16) {
                header
                if options.includeMetrics, !metrics.isEmpty {
                    shareBlock(title: "体能训练详细信息") {
                        LazyVGrid(columns: [GridItem(.flexible(), alignment: .topLeading), GridItem(.flexible(), alignment: .topLeading)], alignment: .leading, spacing: 16) {
                            ForEach(metrics) { metric in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(metric.title)
                                        .font(.inraSystem(size: 15, weight: .regular))
                                        .foregroundStyle(Color.inraText.opacity(0.58))
                                    Text(metric.value(for: ride))
                                        .font(.inraSystem(size: 28, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(metric.color)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                }
                            }
                        }
                    }
                }
                if options.includeEffort, let rpe, let rpeLoad {
                    let accent = RideEffortVisuals.accent(for: rpe)
                    shareBlock(title: "运动后 RPE") {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(rpe)")
                                .font(.inraSystem(size: 40, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(accent)
                                .frame(width: 46, height: 46)
                                .background(accent.opacity(0.28), in: Circle())
                            Text(rpeLabel(rpe))
                                .font(.inraSystem(size: 26, weight: .semibold))
                                .foregroundStyle(accent)
                            Spacer(minLength: 6)
                            VStack(alignment: .trailing, spacing: 1) {
                                Text("sRPE")
                                    .font(.inraSystem(size: 13))
                                    .foregroundStyle(Color.inraText.opacity(0.5))
                                Text("\(rpeLoad)")
                                    .font(.inraSystem(size: 26, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inraText)
                            }
                        }
                    }
                }
                if options.includeTimeCharts, detail != nil {
                    let selected = RideChartMetric.allCases.filter { preferences.showsChartMetric($0) && !(analysis.series[$0] ?? []).isEmpty }
                    if !selected.isEmpty {
                        shareBlock(title: "多图表") {
                            RideMultiSeriesCurveChart(metrics: selected, series: analysis.series, allowsScrub: false)
                        }
                    }
                }
                if options.includeDecoupling, !analysis.scatter.isEmpty {
                    shareBlock(title: "解耦与漂移") {
                        VStack(alignment: .leading, spacing: 10) {
                            RideHRPowerScatterChart(points: analysis.scatter).frame(height: 170)
                            HStack(alignment: .top, spacing: 12) {
                                shareStat(title: "有氧解耦", value: signedPercent(analysis.decouplingPercent), color: Color(red: 0.902, green: 0.208, blue: 0.318))
                                shareStat(title: "心率漂移", value: signedPercent(analysis.heartRateDriftPercent), color: Color(red: 0.980, green: 0.898, blue: 0.337))
                                shareStat(title: "功率 / 心率", value: analysis.powerHeartRateRatio.map { String(format: "%.2f", $0) } ?? "—", color: Color(red: 0.698, green: 0.455, blue: 0.984))
                            }
                        }
                    }
                }
                if options.includePowerCurve, !analysis.powerCurve.isEmpty {
                    shareBlock(title: "最佳功率") {
                        RidePowerCurveView(points: analysis.powerCurve)
                    }
                }
                if options.includeSource {
                    shareBlock(title: "数据来源") {
                        Text("iGPSPORT \(ride.sourceRideId) · 原始 FIT 已保存在本机")
                            .font(.inraSystem(size: 15))
                            .foregroundStyle(Color.inraText.opacity(0.6))
                    }
                }
                HStack {
                    Text("Inra · 运动详情")
                        .font(.inraSystem(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraText.opacity(0.35))
                    Spacer()
                    Text(InraFormat.shortDate(Date()))
                        .font(.inraSystem(size: 12))
                        .foregroundStyle(Color.inraText.opacity(0.35))
                }
            }
            .padding(16)
        }
        .frame(width: 390, alignment: .leading)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ride.displayTitle)
                .font(.inraSystem(size: 32, weight: .bold))
                .foregroundStyle(.white)
            Text(distanceText)
                .font(.inraSystem(size: 40, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color(red: 0.741, green: 0.992, blue: 0.310))
            Text(dateRangeText)
                .font(.inraSystem(size: 15, weight: .regular))
                .monospacedDigit()
                .foregroundStyle(Color.inraText.opacity(0.56))
                .padding(.top, 2)
        }
        .padding(.horizontal, 4)
        .padding(.top, 6)
    }

    private func shareBlock<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.inraSystem(size: 24, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.inraModuleCard,
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
    }

    private func shareStat(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.inraSystem(size: 15, weight: .regular))
                .foregroundStyle(Color.inraText.opacity(0.58))
            Text(value)
                .font(.inraSystem(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func signedPercent(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%+.1f%%", value)
    }

    private func rpeLabel(_ rpe: Int) -> String {
        workoutRPELabel(rpe)
    }
}
struct InraActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Apple Fitness-style ride detail surfaces

struct RideAppleCard<Content: View>: View {
    let content: Content
    @Environment(\.inraModuleDetailBackground) private var moduleDetailBackground
    @Environment(\.inraModuleDetailSurfaceIsLight) private var moduleDetailSurfaceIsLight

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                moduleDetailBackground ?? Color.inraModuleCard,
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .environment(\.colorScheme, moduleDetailSurfaceIsLight ? .light : .dark)
    }
}

struct RideAppleSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.inraSystem(size: 24, weight: .bold))
            .foregroundStyle(Color.inraText)
    }
}


struct RideMultiSeriesCurveChart: View {
    let metrics: [RideChartMetric]
    let series: [RideChartMetric: [RideTimeBucket]]
    var allowsScrub: Bool = true
    @State private var selectedID: Int?
    @AppStorage("inra.chart_style.v1.rideMultiSeries") private var chartStyleRaw = InraChartStyle.capsule.rawValue

    private var orderedIDs: [Int] {
        Array(Set(metrics.flatMap { series[$0]?.map(\.id) ?? [] })).sorted()
    }

    private var dateByID: [Int: Date] {
        var result: [Int: Date] = [:]
        for metric in metrics {
            for bucket in series[metric] ?? [] where result[bucket.id] == nil {
                result[bucket.id] = bucket.date
            }
        }
        return result
    }

    private func bucket(_ metric: RideChartMetric, id: Int) -> RideTimeBucket? {
        series[metric]?.first { $0.id == id }
    }

    private func valueText(_ value: Double, metric: RideChartMetric) -> String {
        String(format: "%.\(metric.digits)f", value) + " \(metric.unit)"
    }

    private func averageText(_ metric: RideChartMetric) -> String {
        let values = (series[metric] ?? []).map(\.value)
        guard !values.isEmpty else { return "—" }
        return valueText(values.reduce(0, +) / Double(values.count), metric: metric)
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    var body: some View {
        let ids = orderedIDs
        let dates = dateByID
        let firstDate = ids.first.flatMap { dates[$0] } ?? Date()
        let lastDate = ids.last.flatMap { dates[$0] } ?? firstDate
        let selectedDate = selectedID.flatMap { dates[$0] }
        let selectedReadings = selectedID.map { id in
            metrics.compactMap { metric -> (RideChartMetric, Double)? in
                guard let bucket = bucket(metric, id: id) else { return nil }
                return (metric, bucket.value)
            }
        } ?? []

        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], alignment: .leading, spacing: 6) {
                ForEach(metrics) { metric in
                    HStack(spacing: 6) {
                        Circle().fill(metric.color).frame(width: 8, height: 8)
                        Text(metric.title)
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Spacer(minLength: 3)
                        Text(averageText(metric))
                            .font(.inraSystem(size: 12, weight: .medium))
                            .foregroundStyle(Color.inraText.opacity(0.46))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
            }

            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                ZStack {
                    Canvas { context, size in
                        guard ids.count >= 2, lastDate > firstDate else { return }
                        let left: CGFloat = 4
                        let right: CGFloat = 4
                        let top: CGFloat = 8
                        let bottom: CGFloat = 14
                        let plot = CGRect(x: left, y: top, width: max(20, size.width - left - right), height: max(20, size.height - top - bottom))
                        for grid in 0...2 {
                            let yy = plot.minY + plot.height * CGFloat(grid) / 2
                            var line = Path()
                            line.move(to: CGPoint(x: plot.minX, y: yy))
                            line.addLine(to: CGPoint(x: plot.maxX, y: yy))
                            context.stroke(line, with: .color(Color.inraText.opacity(0.09)), style: StrokeStyle(lineWidth: 0.6))
                        }

                        func xFor(_ date: Date) -> CGFloat {
                            let fraction = date.timeIntervalSince(firstDate) / max(lastDate.timeIntervalSince(firstDate), 1)
                            return plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
                        }

                        for metric in metrics {
                            let buckets = (series[metric] ?? []).sorted { $0.id < $1.id }
                            let values = buckets.map(\.value)
                            guard let low = values.min(), let high = values.max(), buckets.count >= 2 else { continue }
                            let span = max(high - low, 0.0001)
                            let points = buckets.map { bucket -> CGPoint in
                                CGPoint(
                                    x: xFor(bucket.date),
                                    y: plot.maxY - plot.height * CGFloat(min(max((bucket.value - low) / span, 0), 1))
                                )
                            }
                            if InraChartStyle(rawValue: chartStyleRaw) == .line {
                                context.stroke(
                                    smoothPath(points),
                                    with: .linearGradient(
                                        Gradient(colors: [metric.color.opacity(0.58), metric.color]),
                                        startPoint: CGPoint(x: plot.minX, y: plot.maxY),
                                        endPoint: CGPoint(x: plot.minX, y: plot.minY)
                                    ),
                                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                                )
                            } else {
                                let capsuleWidth = min(4.2, max(2.2, plot.width / CGFloat(max(buckets.count, 1)) * 0.30))
                                let capsuleLength = min(13, max(6, plot.height * 0.16))
                                for point in points {
                                    let top = min(point.y, plot.maxY - capsuleLength)
                                    let rect = CGRect(x: point.x - capsuleWidth / 2, y: top, width: capsuleWidth, height: capsuleLength)
                                    context.fill(
                                        Path(roundedRect: rect, cornerRadius: capsuleWidth / 2),
                                        with: .linearGradient(
                                            Gradient(colors: [metric.color, metric.color.opacity(0.58)]),
                                            startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                            endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                                        )
                                    )
                                }
                            }
                            if let selectedID, let selected = bucket(metric, id: selectedID) {
                                let point = CGPoint(
                                    x: xFor(selected.date),
                                    y: plot.maxY - plot.height * CGFloat(min(max((selected.value - low) / span, 0), 1))
                                )
                                let dot = Path(ellipseIn: CGRect(x: point.x - 4.5, y: point.y - 4.5, width: 9, height: 9))
                                context.fill(dot, with: .color(Color.black.opacity(0.9)))
                                context.stroke(dot, with: .color(metric.color), style: StrokeStyle(lineWidth: 1.8))
                            }
                        }

                        if let selectedDate {
                            let xx = xFor(selectedDate)
                            var guide = Path()
                            guide.move(to: CGPoint(x: xx, y: plot.minY))
                            guide.addLine(to: CGPoint(x: xx, y: plot.maxY))
                            context.stroke(guide, with: .color(Color.inraText.opacity(0.34)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                        }

                        let formatter = DateFormatter()
                        formatter.locale = Locale(identifier: "zh_CN")
                        formatter.dateFormat = "HH:mm"
                        let labels: [(Date, CGFloat, UnitPoint)] = [
                            (firstDate, plot.minX, .leading),
                            (firstDate.addingTimeInterval(lastDate.timeIntervalSince(firstDate) / 2), plot.midX, .center),
                            (lastDate, plot.maxX, .trailing),
                        ]
                        for (date, xx, anchor) in labels {
                            context.draw(
                                Text(formatter.string(from: date))
                                    .font(.inraSystem(size: 10, weight: .medium))
                                    .foregroundColor(Color.inraText.opacity(0.42)),
                                at: CGPoint(x: xx, y: size.height - 5),
                                anchor: anchor
                            )
                        }
                    }
                    if allowsScrub {
                        Color.clear
                            .contentShape(Rectangle())
                            .chartScrubGesture(onEnded: { selectedID = nil }) { location in
                                guard !ids.isEmpty else { return }
                                let fraction = min(max(location.x / max(width, 1), 0), 0.9999)
                                let index = min(max(Int(fraction * CGFloat(ids.count)), 0), ids.count - 1)
                                let id = ids[index]
                                if selectedID != id {
                                    selectedID = id
                                    InraHaptics.selection()
                                }
                            }
                    }
                }
            }
            .frame(height: 190)

            if let selectedDate, !selectedReadings.isEmpty {
                Text("\(timeText(selectedDate)) · " + selectedReadings.map { "\($0.0.title) \(valueText($0.1, metric: $0.0))" }.joined(separator: " · "))
                    .font(.inraSystem(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraText.opacity(0.76))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            } else {
                Text("同一时间轴 · 各指标按自身范围归一化叠加")
                    .font(.inraSystem(size: 12))
                    .foregroundStyle(Color.inraText.opacity(0.4))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("多指标同一坐标曲线图")
        .accessibilityValue(selectedReadings.isEmpty ? "未选择时刻，可按住拖动查看" : "已选择时刻")
        .accessibilityHint("按住横向拖动查看同一时刻的各指标数值")
    }

    private func smoothPath(_ points: [CGPoint]) -> Path {
        guard points.count > 1 else { return Path() }
        var path = Path()
        path.move(to: points[0])
        for index in 0..<(points.count - 1) {
            let p0 = index > 0 ? points[index - 1] : points[index]
            let p1 = points[index]
            let p2 = points[index + 1]
            let p3 = index + 2 < points.count ? points[index + 2] : points[index + 1]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }
}


// MARK: - Ride map backdrop

final class RideLocationProvider: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var authorizationContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var locationContinuation: CheckedContinuation<CLLocation?, Never>?
    private var timeoutTask: Task<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    deinit { timeoutTask?.cancel() }

    func currentCoordinate() async -> CLLocationCoordinate2D? {
        guard CLLocationManager.locationServicesEnabled() else { return nil }
        var status = manager.authorizationStatus
        if status == .notDetermined {
            status = await withCheckedContinuation { continuation in
                authorizationContinuation = continuation
                manager.requestWhenInUseAuthorization()
            }
        }
        guard status == .authorizedWhenInUse || status == .authorizedAlways else { return nil }
        let location: CLLocation? = await withCheckedContinuation { continuation in
            locationContinuation = continuation
            timeoutTask?.cancel()
            timeoutTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                guard !Task.isCancelled else { return }
                self?.finishLocation(nil)
            }
            manager.requestLocation()
        }
        return location?.coordinate
    }

    private func finishLocation(_ location: CLLocation?) {
        guard let continuation = locationContinuation else { return }
        locationContinuation = nil
        timeoutTask?.cancel()
        timeoutTask = nil
        continuation.resume(returning: location)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined, let continuation = authorizationContinuation else { return }
        authorizationContinuation = nil
        continuation.resume(returning: status)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finishLocation(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finishLocation(nil)
    }
}

enum RideMapSnapshotter {
    static func make(
        route: [CLLocationCoordinate2D],
        center: CLLocationCoordinate2D?,
        regionOverride: MKCoordinateRegion? = nil
    ) async -> UIImage? {
        let snapshot: MKMapSnapshotter.Snapshot
        do {
            let options = MKMapSnapshotter.Options()
            options.size = CGSize(width: 480, height: 930)
            options.scale = 3
            options.traitCollection = UITraitCollection(userInterfaceStyle: .dark)
            options.pointOfInterestFilter = .excludingAll
            options.showsBuildings = true
            if let regionOverride {
                options.region = regionOverride
            } else if route.count >= 2 {
                options.region = region(for: route)
            } else if let center {
                options.region = MKCoordinateRegion(
                    center: center,
                    span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
                )
            } else {
                return nil
            }
            let snapshotter = MKMapSnapshotter(options: options)
            let loaded: MKMapSnapshotter.Snapshot = try await withCheckedThrowingContinuation { continuation in
                snapshotter.start(with: DispatchQueue.global(qos: .userInitiated)) { snapshot, error in
                    if let snapshot {
                        continuation.resume(returning: snapshot)
                    } else {
                        continuation.resume(throwing: error ?? HealthKitWriterError.unavailable)
                    }
                }
            }
            snapshot = loaded
        } catch {
            return nil
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = snapshot.image.scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: snapshot.image.size, format: format)
        return renderer.image { _ in
            snapshot.image.draw(at: .zero)
            let lime = UIColor(red: 0.741, green: 0.992, blue: 0.310, alpha: 1)
            if route.count >= 2 {
                let path = UIBezierPath()
                for (index, coordinate) in route.enumerated() {
                    let point = snapshot.point(for: coordinate)
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.lineWidth = 8
                path.lineCapStyle = .round
                path.lineJoinStyle = .round
                lime.setStroke()
                path.stroke()
            } else if let center {
                let point = snapshot.point(for: center)
                let dot = UIBezierPath(ovalIn: CGRect(x: point.x - 11, y: point.y - 11, width: 22, height: 22))
                lime.setFill()
                dot.fill()
                UIColor.white.withAlphaComponent(0.9).setStroke()
                dot.lineWidth = 4
                dot.stroke()
            }
        }
    }

    static func region(for route: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
        let latitudes = route.map(\.latitude)
        let longitudes = route.map(\.longitude)
        guard let minLat = latitudes.min(), let maxLat = latitudes.max(),
              let minLon = longitudes.min(), let maxLon = longitudes.max() else {
            return MKCoordinateRegion(center: route[0], latitudinalMeters: 1_500, longitudinalMeters: 1_500)
        }
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(
                latitudeDelta: max((maxLat - minLat) * 1.45, 0.008),
                longitudeDelta: max((maxLon - minLon) * 1.45, 0.008)
            )
        )
    }
}

struct RideMapBackdrop: View {
    let image: UIImage
    let height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: height, alignment: .top)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.10),
                            Color.black.opacity(0.26),
                            Color.black.opacity(0.82),
                            Color.black,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .frame(width: proxy.size.width, height: height, alignment: .top)
        }
        .frame(height: height)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }
}

/// The map at the top of the ride detail page. It lives in the scrolling
/// content like Apple Fitness, so it moves away as the data cards are read.
/// Pan, zoom and rotation are direct; the final region is persisted.
private struct RideDetailInteractiveMap: View {
    let route: [CLLocationCoordinate2D]
    let initialRegion: MKCoordinateRegion
    let anchor: CLLocationCoordinate2D?
    let onRegionChange: (MKCoordinateRegion) -> Void
    @State private var position: MapCameraPosition

    init(
        route: [CLLocationCoordinate2D],
        initialRegion: MKCoordinateRegion,
        anchor: CLLocationCoordinate2D?,
        onRegionChange: @escaping (MKCoordinateRegion) -> Void
    ) {
        self.route = route
        self.initialRegion = initialRegion
        self.anchor = anchor
        self.onRegionChange = onRegionChange
        _position = State(initialValue: .region(initialRegion))
    }

    var body: some View {
        Map(position: $position, interactionModes: [.pan, .zoom, .rotate]) {
            if route.count >= 2 {
                MapPolyline(coordinates: route)
                    .stroke(Color(red: 0.741, green: 0.992, blue: 0.310), lineWidth: 4.5)
            }
            if let anchor {
                Annotation("", coordinate: anchor) {
                    Circle()
                        .fill(Color(red: 0.741, green: 0.992, blue: 0.310))
                        .frame(width: 20, height: 20)
                        .overlay(Circle().stroke(Color.black.opacity(0.7), lineWidth: 3))
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted))
        .onMapCameraChange(frequency: .onEnd) { context in
            onRegionChange(context.region)
        }
        .accessibilityLabel("可拖动缩放的运动地图")
    }
}


// MARK: - Apple-style ride zone charts

/// The small ascending silhouette at the trailing edge of Apple's 「耗能」 card.
/// The rating fills it left-to-right as a proportion of 10.
enum RideEffortVisuals {
    // Top/bottom background colors sampled from Apple's RPE screens for grades 2, 4, 7 and 10;
    // the other grades are interpolated between those anchors.
    private static let backgroundTopHex = [
        "25625F", "295A56", "2E5263", "304770", "3B426F",
        "483B78", "57347A", "632E67", "6C2C5A", "732D4D",
    ]
    private static let backgroundBottomHex = [
        "0E2529", "112428", "111D2F", "111636", "1B183B",
        "261C48", "360D50", "3F0F3E", "440D2C", "470D1C",
    ]
    // Brighter accent for the detail-page effort card and share block, in the same hue family.
    private static let accentHex = [
        "6FE1D2", "7BE3E4", "70D2EF", "70B7FF", "7E9EFF",
        "9A86FF", "B274FB", "CA70DA", "F06B9B", "FF6B7A",
    ]

    private static func color(hex: String) -> Color {
        let value = UInt64(hex, radix: 16) ?? 0
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    private static func index(for rpe: Int?) -> Int {
        min(max(rpe ?? 7, 1), 10) - 1
    }

    static func backgroundTop(for rpe: Int?) -> Color {
        color(hex: backgroundTopHex[index(for: rpe)])
    }

    static func backgroundBottom(for rpe: Int?) -> Color {
        color(hex: backgroundBottomHex[index(for: rpe)])
    }

    static func accent(for rpe: Int) -> Color {
        color(hex: accentHex[index(for: rpe)])
    }

    static func label(for rpe: Int) -> String {
        switch rpe {
        case 1...3: return "轻松"
        case 4...6: return "适中"
        case 7...8: return "困难"
        case 9...10: return "竭尽全力"
        default: return "未评级"
        }
    }
}

struct RideEffortMeterView: View {
    let fillFraction: Double
    var tint: Color = Color(red: 0.482, green: 0.890, blue: 0.894)

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let fraction = CGFloat(min(max(fillFraction, 0), 1))
            let unlit = Color(red: 0.157, green: 0.157, blue: 0.165)
            ZStack(alignment: .leading) {
                Image("RideEffortShapeMask")
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(unlit)
                    .frame(width: size.width, height: size.height)
                Image("RideEffortShapeMask")
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(tint)
                    .frame(width: size.width, height: size.height)
                    .mask(alignment: .leading) {
                        Rectangle()
                            .frame(width: size.width * fraction, height: size.height)
                    }
            }
        }
        .aspectRatio(457.0 / 231.0, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct RideEffortBarShape: Shape {
    var topLeftFraction: CGFloat = 0.38
    var cornerRadius: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let automaticRadius = max(1, min(rect.width * 0.24, rect.height * 0.48))
        let requestedRadius = cornerRadius > 0 ? cornerRadius : automaticRadius
        let radius = max(1, min(requestedRadius, rect.width * 0.45, rect.height * 0.45))
        let points = [
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.minY + rect.height * topLeftFraction),
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.maxY),
        ]
        var path = Path()
        for index in points.indices {
            let previous = points[(index + points.count - 1) % points.count]
            let current = points[index]
            let next = points[(index + 1) % points.count]
            let inVector = CGVector(dx: previous.x - current.x, dy: previous.y - current.y)
            let outVector = CGVector(dx: next.x - current.x, dy: next.y - current.y)
            let inLength = max(0.001, hypot(inVector.dx, inVector.dy))
            let outLength = max(0.001, hypot(outVector.dx, outVector.dy))
            let inCut = min(radius, inLength * 0.45)
            let outCut = min(radius, outLength * 0.45)
            let start = CGPoint(
                x: current.x + inVector.dx / inLength * inCut,
                y: current.y + inVector.dy / inLength * inCut
            )
            let end = CGPoint(
                x: current.x + outVector.dx / outLength * outCut,
                y: current.y + outVector.dy / outLength * outCut
            )
            if index == 0 { path.move(to: start) } else { path.addLine(to: start) }
            path.addQuadCurve(to: end, control: current)
        }
        path.closeSubpath()
        return path
    }
}

private struct RideDetailScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Observes downward pans on the underlying UIScrollView without taking over
/// scrolling. SwiftUI child drag gestures inside a ScrollView were unreliable
/// for this edge case, so a simultaneous UIKit pan recognizer is used instead.
struct RidePullDownRecognizer: UIViewRepresentable {
    let onPullDown: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPullDown: onPullDown)
    }

    func makeUIView(context: Context) -> UIView {
        let probe = ProbeView()
        probe.isUserInteractionEnabled = false
        probe.backgroundColor = .clear
        probe.onMoveToWindow = { view in
            DispatchQueue.main.async {
                Coordinator.attach(from: view, coordinator: context.coordinator)
            }
        }
        return probe
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onPullDown = onPullDown
        if context.coordinator.scrollView == nil {
            DispatchQueue.main.async {
                Coordinator.attach(from: uiView, coordinator: context.coordinator)
            }
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class ProbeView: UIView {
        var onMoveToWindow: ((UIView) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { onMoveToWindow?(self) }
        }
    }

    final class Coordinator: NSObject {
        var onPullDown: () -> Void
        weak var scrollView: UIScrollView?
        private var triggered = false

        init(onPullDown: @escaping () -> Void) {
            self.onPullDown = onPullDown
        }

        static func attach(from view: UIView, coordinator: Coordinator, remainingAttempts: Int = 20) {
            var candidate: UIView? = view.superview
            while let current = candidate {
                if let scroll = current as? UIScrollView {
                    coordinator.attach(to: scroll)
                    return
                }
                candidate = current.superview
            }
            guard remainingAttempts > 0 else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak view, weak coordinator] in
                guard let view, let coordinator else { return }
                attach(from: view, coordinator: coordinator, remainingAttempts: remainingAttempts - 1)
            }
        }

        func attach(to scroll: UIScrollView) {
            guard scrollView !== scroll else { return }
            detach()
            scroll.panGestureRecognizer.addTarget(self, action: #selector(handlePan(_:)))
            scrollView = scroll
            triggered = false
        }

        func detach() {
            scrollView?.panGestureRecognizer.removeTarget(self, action: #selector(handlePan(_:)))
            scrollView = nil
            triggered = false
        }

        @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
            guard let scroll = scrollView else { return }
            switch recognizer.state {
            case .changed:
                let translation = recognizer.translation(in: scroll)
                let topOffset = -scroll.adjustedContentInset.top
                let isAtTop = scroll.contentOffset.y <= topOffset + 2
                if isAtTop, translation.y > 42, translation.y > abs(translation.x) * 1.25, !triggered {
                    triggered = true
                    onPullDown()
                }
            case .ended, .cancelled, .failed:
                triggered = false
            default:
                break
            }
        }
    }
}
enum RideChartXAxis: String, CaseIterable, Identifiable {
    case time
    case distance

    var id: String { rawValue }
    var title: String { self == .time ? "时间" : "路程" }
}

enum RideDetailZoneChartKind: String, CaseIterable, Identifiable, Codable {
    case speed
    case heartRate
    case power

    var id: String { rawValue }
    var title: String {
        switch self {
        case .speed: return "速度"
        case .heartRate: return "心率"
        case .power: return "功率"
        }
    }
    var unit: String {
        switch self {
        case .speed: return "公里/时"
        case .heartRate: return "次/分"
        case .power: return "瓦"
        }
    }
    var averageColor: Color {
        switch self {
        case .speed: return Color(red: 0.482, green: 0.890, blue: 0.894)
        case .heartRate: return Color(red: 0.918, green: 0.298, blue: 0.184)
        case .power: return Color(red: 0.741, green: 0.992, blue: 0.310)
        }
    }
    func value(from record: RideRecordPoint) -> Double? {
        switch self {
        case .speed: return record.speedMPS.map { $0 * 3.6 }
        case .heartRate: return record.heartRate
        case .power: return record.power
        }
    }
    func formatValue(_ value: Double) -> String {
        self == .speed ? String(format: "%.1f", value) : String(format: "%.0f", value)
    }
}

enum RideHeartRateZoneMethod: String, CaseIterable, Identifiable {
    case synced, reserve, maxHR, lthr, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .synced: return "iGPSPORT 同步区间"
        case .reserve: return "储备心率（最大 + 静息）"
        case .maxHR: return "最大心率百分比"
        case .lthr: return "乳酸阈值心率 LTHR"
        case .custom: return "自定义分界"
        }
    }
}

enum RidePowerZoneMethod: String, CaseIterable, Identifiable {
    case synced, custom
    var id: String { rawValue }
    var title: String { self == .synced ? "iGPSPORT 同步区间" : "自定义分界" }
}

enum RideSpeedZoneMethod: String, CaseIterable, Identifiable {
    case average, custom
    var id: String { rawValue }
    var title: String { self == .average ? "按平均速度自动" : "自定义分界" }
}

struct RideZonePreferences: Codable, Equatable {
    var heartRateMethod = RideHeartRateZoneMethod.synced.rawValue
    var maxHeartRate = ""
    var restingHeartRate = ""
    var lactateThreshold = ""
    var customHeartRate = ""
    var powerMethod = RidePowerZoneMethod.synced.rawValue
    var customPower = ""
    var speedMethod = RideSpeedZoneMethod.average.rawValue
    var customSpeed = ""

    private static let key = "inra.ride_detail.zone_preferences.v1"

    var heartRateZoneMethod: RideHeartRateZoneMethod {
        RideHeartRateZoneMethod(rawValue: heartRateMethod) ?? .synced
    }
    var powerZoneMethod: RidePowerZoneMethod {
        RidePowerZoneMethod(rawValue: powerMethod) ?? .synced
    }
    var speedZoneMethod: RideSpeedZoneMethod {
        RideSpeedZoneMethod(rawValue: speedMethod) ?? .average
    }

    static func load() -> RideZonePreferences {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode(RideZonePreferences.self, from: data) else { return RideZonePreferences() }
        return value
    }
    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }
}

enum RideZonePalette {
    static let blue = Color(red: 0.345, green: 0.627, blue: 0.941)
    static let cyan = Color(red: 0.471, green: 0.910, blue: 0.886)
    static let lime = Color(red: 0.784, green: 0.973, blue: 0.314)
    static let yellow = Color(red: 0.973, green: 0.878, blue: 0.282)
    static let orange = Color(red: 0.910, green: 0.533, blue: 0.188)
    static let pink = Color(red: 0.910, green: 0.188, blue: 0.408)
    static let magenta = Color(red: 0.847, green: 0.220, blue: 0.816)
    static let sweetSpotGreen = Color(red: 0.36, green: 0.92, blue: 0.64)

    static func colors(for kind: RideDetailZoneChartKind, zoneCount: Int) -> [Color] {
        let heartRatePalette = [blue, cyan, lime, orange, pink]
        let powerPalette = [blue, cyan, lime, sweetSpotGreen, yellow, orange, pink, magenta]
        let legacyPowerPalette = [blue, cyan, lime, yellow, orange, pink, magenta]
        let base: [Color]
        if kind == .power {
            base = zoneCount == 8 ? powerPalette : legacyPowerPalette
        } else if zoneCount <= heartRatePalette.count {
            base = Array(heartRatePalette.prefix(max(zoneCount, 1)))
        } else {
            base = legacyPowerPalette
        }
        guard zoneCount > 0 else { return [] }
        if zoneCount <= base.count { return Array(base.prefix(zoneCount)) }
        return (0..<zoneCount).map { base[$0 % base.count] }
    }
}

enum RideZoneResolver {
    static func boundaries(
        for kind: RideDetailZoneChartKind,
        preferences: RideZonePreferences,
        ride: RideSummary,
        restingHeartRate: Double?,
        zoneSettings: WorkoutZoneSettings?
    ) -> [Double] {
        switch kind {
        case .heartRate:
            return heartRateBoundaries(
                preferences: preferences,
                ride: ride,
                restingHeartRate: restingHeartRate,
                synced: zoneSettings?.heartRateBoundaries ?? []
            )
        case .power:
            return powerBoundaries(
                preferences: preferences,
                ride: ride,
                synced: zoneSettings?.powerBoundaries ?? [],
                syncedFTP: zoneSettings?.ftp
            )
        case .speed:
            return speedBoundaries(preferences: preferences, ride: ride)
        }
    }

    private static func number(_ text: String) -> Double? {
        let value = Double(text.trimmingCharacters(in: .whitespacesAndNewlines))
        return value.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
    }

    static func parse(_ text: String) -> [Double] {
        let parts = text.components(separatedBy: CharacterSet(charactersIn: ",，;； \n\t"))
        let numbers = parts.compactMap { number($0) }
        let unique = Array(Set(numbers)).sorted()
        guard !unique.isEmpty, unique.count <= 8 else { return [] }
        return unique
    }

    private static func reserveBoundaries(maxHR: Double, restingHR: Double) -> [Double] {
        guard maxHR > restingHR else { return [] }
        let reserve = maxHR - restingHR
        return [0.6, 0.7, 0.8, 0.9].map { restingHR + $0 * reserve }
    }

    private static func heartRateBoundaries(
        preferences: RideZonePreferences,
        ride: RideSummary,
        restingHeartRate: Double?,
        synced: [Double]
    ) -> [Double] {
        let maxHR = number(preferences.maxHeartRate) ?? ride.maxHR ?? 190
        let resting = number(preferences.restingHeartRate) ?? restingHeartRate ?? max(45, min(60, maxHR * 0.32))
        let fallback: [Double] = synced.count >= 1
            ? synced
            : reserveBoundaries(maxHR: maxHR, restingHR: resting)
        switch preferences.heartRateZoneMethod {
        case .synced:
            return synced.isEmpty ? fallback : synced
        case .reserve:
            let boundaries = reserveBoundaries(maxHR: maxHR, restingHR: resting)
            return boundaries.isEmpty ? fallback : boundaries
        case .maxHR:
            return [0.6, 0.7, 0.8, 0.9].map { maxHR * $0 }
        case .lthr:
            let lthr = number(preferences.lactateThreshold) ?? maxHR * 0.9
            return [0.81, 0.89, 0.93, 0.99].map { lthr * $0 }
        case .custom:
            let custom = parse(preferences.customHeartRate)
            return custom.isEmpty ? fallback : custom
        }
    }

    private static func powerBoundaries(
        preferences: RideZonePreferences,
        ride: RideSummary,
        synced: [Double],
        syncedFTP: Double?
    ) -> [Double] {
        let rideFTP = ride.normalizedPower ?? ride.avgPower ?? 200
        func resolvedFTP(supplied: Double?, derivedFrom boundaries: [Double]) -> Double {
            if let supplied, supplied.isFinite, supplied > 0 { return supplied }
            if let derived = RidePowerZoneLayout.derivedFTP(from: boundaries) { return derived }
            return rideFTP
        }
        switch preferences.powerZoneMethod {
        case .synced:
            guard !synced.isEmpty else {
                return RidePowerZoneLayout.standard(ftp: rideFTP)
            }
            let ftp = resolvedFTP(supplied: syncedFTP, derivedFrom: synced)
            if let expanded = RidePowerZoneLayout.addingSweetSpot(to: synced, ftp: ftp) {
                return expanded
            }
            return RidePowerZoneLayout.standard(ftp: ftp)
        case .custom:
            let custom = parse(preferences.customPower)
            if custom.count == 7 { return custom }
            if custom.count == 6 {
                let ftp = resolvedFTP(supplied: nil, derivedFrom: custom)
                if let expanded = RidePowerZoneLayout.addingSweetSpot(to: custom, ftp: ftp) {
                    return expanded
                }
            }
            guard custom.isEmpty else { return custom }
            guard !synced.isEmpty else {
                return RidePowerZoneLayout.standard(ftp: rideFTP)
            }
            let ftp = resolvedFTP(supplied: syncedFTP, derivedFrom: synced)
            return RidePowerZoneLayout.addingSweetSpot(to: synced, ftp: ftp)
                ?? RidePowerZoneLayout.standard(ftp: ftp)
        }
    }

    private static func speedBoundaries(preferences: RideZonePreferences, ride: RideSummary) -> [Double] {
        let average = (ride.avgSpeedMPS ?? 8) * 3.6
        let fallback = [0.7, 0.85, 1.0, 1.15].map { average * $0 }
        switch preferences.speedZoneMethod {
        case .average:
            return fallback
        case .custom:
            let custom = parse(preferences.customSpeed)
            return custom.isEmpty ? fallback : custom
        }
    }

    static func zoneIndex(value: Double, boundaries: [Double]) -> Int {
        for (index, boundary) in boundaries.enumerated() where value < boundary { return index }
        return boundaries.count
    }
}

struct RideZoneChartPoint: Identifiable, Equatable {
    let id: Int
    let x: Double
    let value: Double
    let minimum: Double
    let maximum: Double
}

struct RideZoneChartData {
    var points: [RideZoneChartPoint] = []
    var maximum: Double = 0
    var average: Double = 0
    var zoneDurations: [Double] = []
    var maximumX: Double = 0
    var startDate: Date? = nil
    var axis: RideChartXAxis = .time
    var unitLabel: String = ""
}

extension RideZoneChartData {
    init(records: [RideRecordPoint], kind: RideDetailZoneChartKind, axis: RideChartXAxis, boundaries: [Double]) {
        let sorted = records.sorted { $0.timestamp < $1.timestamp }
        guard let firstDate = sorted.first?.timestamp, let lastDate = sorted.last?.timestamp, lastDate > firstDate else { return }
        let zoneCount = max(boundaries.count + 1, 1)
        var durations = [Double](repeating: 0, count: zoneCount)
        for index in 1..<sorted.count {
            let dt = sorted[index].timestamp.timeIntervalSince(sorted[index - 1].timestamp)
            guard dt > 0, dt < 30 else { continue }
            let value = kind.value(from: sorted[index - 1]) ?? 0
            let zone = RideZoneResolver.zoneIndex(value: value, boundaries: boundaries)
            if durations.indices.contains(zone) { durations[zone] += dt }
        }

        let timeSpan = lastDate.timeIntervalSince(firstDate)
        let startDistance = sorted.compactMap(\.distanceMeters).first ?? 0
        let lastDistance = sorted.compactMap(\.distanceMeters).last ?? startDistance
        let distanceSpan = max(0, lastDistance - startDistance)
        let span = axis == .time ? timeSpan : distanceSpan
        guard span > 0 else {
            self.points = []
            self.maximum = 0
            self.average = 0
            self.zoneDurations = durations
            self.maximumX = 0
            self.startDate = axis == .time ? firstDate : nil
            self.axis = axis
            self.unitLabel = kind.unit
            return
        }

        let bucketCount = 90
        var sums = [Double](repeating: 0, count: bucketCount)
        var counts = [Int](repeating: 0, count: bucketCount)
        var minimums = [Double](repeating: .greatestFiniteMagnitude, count: bucketCount)
        var maximums = [Double](repeating: -.greatestFiniteMagnitude, count: bucketCount)
        var values: [Double] = []
        for record in sorted {
            guard let value = kind.value(from: record), value.isFinite, value >= 0 else { continue }
            let x: Double
            if axis == .time {
                x = record.timestamp.timeIntervalSince(firstDate)
            } else {
                guard let distance = record.distanceMeters else { continue }
                x = distance - startDistance
            }
            guard x.isFinite, x >= 0, x <= span else { continue }
            let index = min(bucketCount - 1, max(0, Int(x / span * Double(bucketCount))))
            sums[index] += value
            counts[index] += 1
            minimums[index] = min(minimums[index], value)
            maximums[index] = max(maximums[index], value)
            values.append(value)
        }
        let bucketSpan = span / Double(bucketCount)
        let builtPoints = (0..<bucketCount).compactMap { index -> RideZoneChartPoint? in
            guard counts[index] > 0 else { return nil }
            let mean = sums[index] / Double(counts[index])
            return RideZoneChartPoint(
                id: index,
                x: (Double(index) + 0.5) * bucketSpan,
                value: mean,
                minimum: minimums[index],
                maximum: maximums[index]
            )
        }
        self.points = builtPoints
        self.maximum = values.max() ?? 0
        self.average = values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
        self.zoneDurations = durations
        self.maximumX = span
        self.startDate = axis == .time ? firstDate : nil
        self.axis = axis
        self.unitLabel = kind.unit
    }
}


func rideZoneClock(_ seconds: Double) -> String {
    let total = max(0, Int(seconds.rounded()))
    if total >= 3600 {
        return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
    return String(format: "%02d:%02d", total / 60, total % 60)
}

struct RideZoneChartCard: View {
    let kind: RideDetailZoneChartKind
    let data: RideZoneChartData
    let boundaries: [Double]
    let colors: [Color]
    let axis: RideChartXAxis
    let onAxisChange: (RideChartXAxis) -> Void
    let onEditZones: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    private var zoneCount: Int { max(boundaries.count + 1, 1) }
    private var hasSweetSpot: Bool { kind == .power && zoneCount == 8 }
    private var durationFractions: [Double] {
        RideZoneDurationBarLayout.fractions(for: data.zoneDurations)
    }
    private var durationBarColumnWidth: CGFloat { 92 }

    var body: some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline) {
                    Text(kind.title)
                        .font(.inraSystem(size: 24, weight: .bold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    if data.maximum > 0 {
                        Text(kind.formatValue(data.maximum))
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText.opacity(0.55))
                    }
                }

                HStack(spacing: 6) {
                    ForEach(RideChartXAxis.allCases) { option in
                        Button {
                            onAxisChange(option)
                        } label: {
                            Text(option.title)
                                .font(.inraSystem(size: 13, weight: .semibold))
                                .foregroundStyle(axis == option ? Color.inraText : Color.inraText.opacity(0.5))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(
                                    axis == option ? Color.inraText.opacity(0.16) : Color.clear,
                                    in: Capsule()
                                )
                                .overlay {
                                    Capsule().strokeBorder(Color.inraText.opacity(axis == option ? 0 : 0.12), lineWidth: 0.6)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(axis == option ? .isSelected : [])
                    }
                    Spacer(minLength: 8)
                    Button {
                        onEditZones()
                    } label: {
                        Label("区间设置", systemImage: "slider.horizontal.3")
                            .font(.inraSystem(size: 13, weight: .semibold))
                            .foregroundStyle(Color.inraText.opacity(0.68))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("自定义\(kind.title)区间")
                }

                if data.points.isEmpty {
                    Text(axis == .distance ? "这条记录里没有可用的路程数据。" : "这条记录里没有可用的\(kind.title)数据。")
                        .font(.inraSystem(size: 15))
                        .foregroundStyle(Color.inraText.opacity(0.48))
                        .frame(maxWidth: .infinity, minHeight: 96, alignment: .center)
                } else {
                    InraChartStyleReader(key: kind == .speed ? .rideSpeedZone : (kind == .heartRate ? .rideHeartZone : .ridePowerZone)) { style in
                        RideZoneCapsuleChart(kind: kind, data: data, boundaries: boundaries, colors: colors, axis: axis, style: style)
                    }
                    Text("平均\(kind.formatValue(data.average)) \(kind.unit)")
                        .font(.inraSystem(size: 13, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(kind.averageColor.inraAdaptiveInk(for: colorScheme))
                        .padding(.top, -4)

                    VStack(spacing: 8) {
                        ForEach(0..<zoneCount, id: \.self) { zone in
                            zoneRow(zone)
                        }
                    }
                    .padding(.top, 2)

                    Text("每个\(kind.title)区间的估计时间；彩色横条长度按该区间时长占全部区间时间的比例绘制。")
                        .font(.inraSystem(size: 12))
                        .foregroundStyle(Color.inraText.opacity(0.4))
                        .padding(.top, 1)
                }
            }
        }
    }

    private func zoneRow(_ zone: Int) -> some View {
        let color = colors.indices.contains(zone) ? colors[zone] : Color.inraText.opacity(0.4)
        let ink = color.inraAdaptiveInk(for: colorScheme)
        let duration = data.zoneDurations.indices.contains(zone) ? data.zoneDurations[zone] : 0
        let fraction = durationFractions.indices.contains(zone) ? durationFractions[zone] : 0
        return HStack(spacing: 6) {
            Text(zoneTitle(zone))
                .font(.inraSystem(size: 15, weight: .semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(width: hasSweetSpot ? 80 : 55, alignment: .leading)
            RideZoneDurationBar(fraction: fraction, color: color)
                .frame(width: durationBarColumnWidth, height: 7)
            Text(rideZoneClock(duration))
                .font(.inraSystem(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
            Spacer(minLength: 6)
            Text(rangeLabel(zone))
                .font(.inraSystem(size: 14, weight: .regular))
                .foregroundStyle(Color.inraText.opacity(0.46))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(kind.title)\(zoneTitle(zone))，\(rideZoneClock(duration))，占区间总时间 \(Int((fraction * 100).rounded()))%，\(rangeLabel(zone))"
        )
    }

    private func zoneTitle(_ zone: Int) -> String {
        if hasSweetSpot && zone == RidePowerZoneLayout.sweetSpotIndex {
            return "区间S · 甜区"
        }
        if hasSweetSpot {
            return "区间\(zone < RidePowerZoneLayout.sweetSpotIndex ? zone + 1 : zone)"
        }
        return "区间\(zone + 1)"
    }

    private func rangeLabel(_ zone: Int) -> String {
        guard !boundaries.isEmpty else { return "—" }
        if zone == 0 { return "<\(kind.formatValue(boundaries[0])) \(kind.unit)" }
        if zone >= boundaries.count { return "\(kind.formatValue(boundaries.last!))+ \(kind.unit)" }
        return "\(kind.formatValue(boundaries[zone - 1]))–\(kind.formatValue(boundaries[zone])) \(kind.unit)"
    }
}

private struct RideZoneDurationBar: View {
    let fraction: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let fillWidth = max(0, min(1, fraction)) * proxy.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.inraText.opacity(0.11))
                Capsule()
                    .fill(color)
                    .frame(width: fillWidth)
            }
        }
        .accessibilityHidden(true)
    }
}

struct RideZoneCapsuleChart: View {
    let kind: RideDetailZoneChartKind
    let data: RideZoneChartData
    let boundaries: [Double]
    let colors: [Color]
    let axis: RideChartXAxis
    var style: InraChartStyle = .capsule
    @State private var selectedIndex: Int?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let topPad: CGFloat = 8
            let bottomPad: CGFloat = 22
            let leftPad: CGFloat = 2
            let rightPad: CGFloat = 2
            let plotWidth = max(1, width - leftPad - rightPad)
            let plotHeight = max(20, height - topPad - bottomPad)
            let maximum = max(data.maximum, 1)
            let axisMin = min(axisMinimum, data.points.map(\.minimum).min() ?? axisMinimum)
            let axisSpan = max(maximum - axisMin, 1)
            let slotWidth = plotWidth / CGFloat(max(data.points.count, 1))
            let barWidth = min(3.6, max(1.5, slotWidth * 0.58))
            let span = max(data.maximumX, 1)
            let zoneStops = Self.makeZoneStops(colors: colors, boundaries: boundaries, axisMin: axisMin, axisMax: maximum)

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let baselineY = topPad + plotHeight
                    for fraction in [CGFloat(0), 1.0 / 3.0, 2.0 / 3.0, 1.0] {
                        var line = Path()
                        let xx = leftPad + plotWidth * fraction
                        line.move(to: CGPoint(x: xx, y: topPad))
                        line.addLine(to: CGPoint(x: xx, y: baselineY))
                        context.stroke(line, with: .color(Color.inraText.opacity(fraction == 0 ? 0.14 : 0.055)), style: StrokeStyle(lineWidth: 0.6))
                    }
                    var bottom = Path()
                    bottom.move(to: CGPoint(x: leftPad, y: baselineY))
                    bottom.addLine(to: CGPoint(x: leftPad + plotWidth, y: baselineY))
                    context.stroke(bottom, with: .color(Color.inraText.opacity(0.18)), style: StrokeStyle(lineWidth: 0.7))

                    if style == .line {
                        let lineColor = kind.averageColor.inraAdaptiveInk(for: colorScheme)
                        let sortedPoints = data.points.sorted { $0.x < $1.x }
                        if sortedPoints.count >= 2 {
                            var line = Path()
                            for (index, point) in sortedPoints.enumerated() {
                                let xx = leftPad + plotWidth * CGFloat(min(max(point.x / span, 0), 1))
                                let yy = baselineY - plotHeight * CGFloat(min(max((point.value - axisMin) / axisSpan, 0), 1))
                                let location = CGPoint(x: xx, y: yy)
                                if index == 0 { line.move(to: location) } else { line.addLine(to: location) }
                            }
                            let lineShading = GraphicsContext.Shading.linearGradient(
                                Gradient(stops: zoneStops.map {
                                    Gradient.Stop(
                                        color: $0.color.opacity(selectedIndex == nil ? 1 : 0.64),
                                        location: $0.location
                                    )
                                }),
                                startPoint: CGPoint(x: 0, y: baselineY),
                                endPoint: CGPoint(x: 0, y: topPad)
                            )
                            context.stroke(
                                line,
                                with: lineShading,
                                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                            )
                        }
                        if let selectedIndex, data.points.indices.contains(selectedIndex) {
                            let point = data.points[selectedIndex]
                            let xx = leftPad + plotWidth * CGFloat(min(max(point.x / span, 0), 1))
                            let yy = baselineY - plotHeight * CGFloat(min(max((point.value - axisMin) / axisSpan, 0), 1))
                            let ring = Path(ellipseIn: CGRect(x: xx - 6.5, y: yy - 6.5, width: 13, height: 13))
                            context.stroke(ring, with: .color(Color(red: 0.32, green: 0.64, blue: 1.0)), style: StrokeStyle(lineWidth: 1.4))
                            let dot = Path(ellipseIn: CGRect(x: xx - 3.3, y: yy - 3.3, width: 6.6, height: 6.6))
                            let zone = RideZoneResolver.zoneIndex(value: point.value, boundaries: boundaries)
                            let pointColor = colors.indices.contains(zone) ? colors[zone] : lineColor
                            context.fill(dot, with: .color(pointColor))
                            context.stroke(dot, with: .color(Color.white.opacity(0.92)), style: StrokeStyle(lineWidth: 1.2))
                        }
                    } else {
                        for (index, point) in data.points.enumerated() {
                            let xx = leftPad + plotWidth * CGFloat(min(max(point.x / span, 0), 1))
                            let lowFraction = CGFloat(min(max((point.minimum - axisMin) / axisSpan, 0), 1))
                            let highFraction = CGFloat(min(max((point.maximum - axisMin) / axisSpan, 0), 1))
                            let rawHeight = max(0, highFraction - lowFraction) * plotHeight
                            let height = min(plotHeight, max(5, rawHeight))
                            let top = min(max(topPad + (1 - highFraction) * plotHeight, topPad), baselineY - height)
                            let rect = CGRect(x: xx - barWidth / 2, y: top, width: barWidth, height: height)
                            let dim = selectedIndex == nil || selectedIndex == index ? 1.0 : 0.64
                            let stops = zoneStops.map { Gradient.Stop(color: $0.color.opacity(dim), location: $0.location) }
                            context.fill(
                                Path(roundedRect: rect, cornerRadius: barWidth / 2),
                                with: .linearGradient(
                                    Gradient(stops: stops),
                                    startPoint: CGPoint(x: 0, y: baselineY),
                                    endPoint: CGPoint(x: 0, y: topPad)
                                )
                            )
                            if selectedIndex == index {
                                context.stroke(
                                    Path(roundedRect: rect.insetBy(dx: -1.2, dy: -1.2), cornerRadius: barWidth / 2 + 1.2),
                                    with: .color(Color.white.opacity(0.92)),
                                    style: StrokeStyle(lineWidth: 1.4)
                                )
                                context.stroke(
                                    Path(roundedRect: rect.insetBy(dx: -3.2, dy: -3.2), cornerRadius: barWidth / 2 + 3.2),
                                    with: .color(Color(red: 0.32, green: 0.64, blue: 1.0)),
                                    style: StrokeStyle(lineWidth: 1.4)
                                )
                            }
                        }
                    }

                    let labelY = size.height - 6
                    let anchors: [(Double, UnitPoint)] = [(0, .leading), (span / 3, .center), (span * 2 / 3, .center), (span, .trailing)]
                    for (distance, anchor) in anchors {
                        let xx = leftPad + plotWidth * CGFloat(min(max(distance / span, 0), 1))
                        context.draw(
                            Text(xLabel(distance))
                                .font(.inraSystem(size: 11, weight: .medium))
                                .foregroundColor(Color.inraText.opacity(0.42)),
                            at: CGPoint(x: xx, y: labelY),
                            anchor: anchor
                        )
                    }
                }
                .contentShape(Rectangle())
                .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                    guard !data.points.isEmpty else { return }
                    let fraction = min(max((location.x - leftPad) / plotWidth, 0), 0.9999)
                    let index = min(max(Int(fraction * CGFloat(data.points.count)), 0), data.points.count - 1)
                    if selectedIndex != index {
                        selectedIndex = index
                        InraHaptics.selection()
                    }
                }

                if let selectedIndex, data.points.indices.contains(selectedIndex) {
                    let point = data.points[selectedIndex]
                    Text("\(xLabel(point.x)) · \(kind.formatValue(point.value)) \(kind.unit)")
                        .font(.inraSystem(size: 11, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.78), in: Capsule())
                        .padding(.top, 1)
                        .padding(.leading, 4)
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(height: 150)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(kind.title)区间胶囊柱图，\(boundaries.count + 1) 个区间")
        .accessibilityValue(axis == .time ? "横轴为时间" : "横轴为路程")
        .accessibilityHint("按住横向拖动查看每一根的数值")
    }

    private func xLabel(_ x: Double) -> String {
        if axis == .time, let startDate = data.startDate {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "HH:mm"
            return formatter.string(from: startDate.addingTimeInterval(x))
        }
        return String(format: "%.1f km", x / 1000)
    }

    private var axisMinimum: Double {
        switch kind {
        case .heartRate: return 100
        case .power: return -115
        case .speed: return 0
        }
    }

    private static func makeZoneStops(colors: [Color], boundaries: [Double], axisMin: Double, axisMax: Double) -> [Gradient.Stop] {
        var stops: [Gradient.Stop] = [.init(color: colors.first ?? Color.gray, location: 0)]
        for (index, boundary) in boundaries.enumerated() {
            let color = colors.indices.contains(index + 1) ? colors[index + 1] : (colors.last ?? Color.gray)
            let location = (boundary - axisMin) / max(axisMax - axisMin, 1)
            stops.append(.init(color: color, location: CGFloat(min(max(location, 0), 1))))
        }
        if let last = stops.last {
            stops.append(.init(color: last.color, location: 1))
        }
        return stops
    }
}

// MARK: - Ride zone settings

struct RideZoneSettingsSheet: View {
    @Binding var preferences: RideZonePreferences
    let ride: RideSummary
    let restingHeartRate: Double?
    let syncedHeartRateBoundaries: [Double]
    let syncedPowerBoundaries: [Double]
    let syncedPowerFTP: Double?
    let focus: RideDetailZoneChartKind?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if let focus {
                    Section {
                        Text("正在调整：\(focus.title)图区间")
                            .font(.inraSystem(size: 15, weight: .semibold))
                    }
                }
                heartRateSection
                powerSection
                speedSection
                Section {
                    Button("恢复默认区间") {
                        preferences = RideZonePreferences()
                    }
                    .foregroundStyle(Color.inraText.opacity(0.7))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("区间设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var heartRateSection: some View {
        Section {
            Picker("划分方式", selection: heartRateMethodBinding) {
                ForEach(RideHeartRateZoneMethod.allCases) { method in
                    Text(method.title).tag(method.rawValue)
                }
            }
            if preferences.heartRateZoneMethod == .synced {
                Text(syncedHeartRateBoundaries.isEmpty
                     ? "暂未同步到 iGPSPORT 心率区间，将自动回退到储备心率。"
                     : "使用 iGPSPORT 同步的 \(syncedHeartRateBoundaries.count + 1) 个心率区间。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraText.opacity(0.55))
            }
            if preferences.heartRateZoneMethod == .reserve || preferences.heartRateZoneMethod == .maxHR {
                numberField("最大心率", placeholder: ride.maxHR.map { String(format: "%.0f", $0) } ?? "190", text: textBinding(\.maxHeartRate))
            }
            if preferences.heartRateZoneMethod == .reserve {
                numberField("静息心率", placeholder: restingHeartRate.map { String(format: "%.0f", $0) } ?? "60", text: textBinding(\.restingHeartRate))
            }
            if preferences.heartRateZoneMethod == .lthr {
                numberField("乳酸阈值心率", placeholder: "170", text: textBinding(\.lactateThreshold))
            }
            if preferences.heartRateZoneMethod == .custom {
                TextField("例如 120,140,155,170", text: textBinding(\.customHeartRate))
                    .keyboardType(.numbersAndPunctuation)
            }
            Text("当前分界：\(boundariesText(.heartRate))")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(Color.inraText.opacity(0.46))
            Text("储备心率 = 静息心率 + 最大心率与静息心率之差 × 60% / 70% / 80% / 90%；LTHR 使用 81% / 89% / 93% / 99%。")
                .font(.caption2)
                .foregroundStyle(Color.inraText.opacity(0.36))
        } header: {
            Text("心率区间")
        }
    }

    private var powerSection: some View {
        Section {
            Picker("划分方式", selection: powerMethodBinding) {
                ForEach(RidePowerZoneMethod.allCases) { method in
                    Text(method.title).tag(method.rawValue)
                }
            }
            if preferences.powerZoneMethod == .synced {
                Text(syncedPowerBoundaries.isEmpty
                     ? "暂未同步到 iGPSPORT 功率区间，将按 FTP 估算含区间 S · 甜区的 8 个区间。"
                     : "使用 iGPSPORT 同步区间，自动重切节奏/阈值边界并新增区间 S · 甜区，共 8 个功率区间。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraText.opacity(0.55))
            }
            if preferences.powerZoneMethod == .custom {
                TextField("例如 115,157,182,196,219,251,313", text: textBinding(\.customPower))
                    .keyboardType(.numbersAndPunctuation)
            }
            Text("当前分界：\(boundariesText(.power))")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(Color.inraText.opacity(0.46))
        } header: {
            Text("功率区间")
        } footer: {
            Text("第 4 段是区间 S · 甜区（约 FTP 的 88–94%）。同步表会保留其余边界并拆出 S；自定义可继续输入旧的 6 个分界自动拆出 S，或直接输入 7 个分界。")
        }
    }

    private var speedSection: some View {
        Section {
            Picker("划分方式", selection: speedMethodBinding) {
                ForEach(RideSpeedZoneMethod.allCases) { method in
                    Text(method.title).tag(method.rawValue)
                }
            }
            if preferences.speedZoneMethod == .custom {
                TextField("例如 20,25,30,35", text: textBinding(\.customSpeed))
                    .keyboardType(.numbersAndPunctuation)
            } else {
                Text("使用此骑行平均速度的 70% / 85% / 100% / 115% 作为 5 个区间分界。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraText.opacity(0.55))
            }
            Text("当前分界：\(boundariesText(.speed))")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(Color.inraText.opacity(0.46))
        } header: {
            Text("速度区间")
        } footer: {
            Text("自定义分界用逗号分隔，输入 1–8 个正数，自动按升序分为 2–9 个区间。图表中按住胶囊柱可查看数值。")
        }
    }

    private func numberField(_ title: String, placeholder: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer(minLength: 8)
            TextField(placeholder, text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 100)
        }
    }

    private func currentBoundaries(_ kind: RideDetailZoneChartKind) -> [Double] {
        RideZoneResolver.boundaries(
            for: kind,
            preferences: preferences,
            ride: ride,
            restingHeartRate: restingHeartRate,
            zoneSettings: WorkoutZoneSettings(
                heartRateBoundaries: syncedHeartRateBoundaries,
                powerBoundaries: syncedPowerBoundaries,
                ftp: syncedPowerFTP
            )
        )
    }

    private func boundariesText(_ kind: RideDetailZoneChartKind) -> String {
        currentBoundaries(kind).map { kind.formatValue($0) }.joined(separator: " / ")
    }

    private func textBinding(_ keyPath: WritableKeyPath<RideZonePreferences, String>) -> Binding<String> {
        Binding(
            get: { preferences[keyPath: keyPath] },
            set: { value in
                var updated = preferences
                updated[keyPath: keyPath] = value
                preferences = updated
            }
        )
    }

    private var heartRateMethodBinding: Binding<String> {
        Binding(get: { preferences.heartRateMethod }, set: { preferences.heartRateMethod = $0 })
    }
    private var powerMethodBinding: Binding<String> {
        Binding(get: { preferences.powerMethod }, set: { preferences.powerMethod = $0 })
    }
    private var speedMethodBinding: Binding<String> {
        Binding(get: { preferences.speedMethod }, set: { preferences.speedMethod = $0 })
    }
}

// MARK: - Interactive ride map editor

private struct StoredRideMapRegion: Codable {
    let latitude: Double
    let longitude: Double
    let latitudeDelta: Double
    let longitudeDelta: Double
}

enum RideMapRegionStore {
    private static func key(for rideID: Int64) -> String {
        "inra.ride.map_region.v1.\(rideID)"
    }

    static func load(for rideID: Int64) -> MKCoordinateRegion? {
        guard let data = UserDefaults.standard.data(forKey: key(for: rideID)),
              let stored = try? JSONDecoder().decode(StoredRideMapRegion.self, from: data),
              stored.latitude.isFinite, stored.longitude.isFinite,
              stored.latitudeDelta.isFinite, stored.longitudeDelta.isFinite,
              abs(stored.latitude) <= 90, abs(stored.longitude) <= 180,
              stored.latitudeDelta > 0, stored.longitudeDelta > 0 else { return nil }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: stored.latitude, longitude: stored.longitude),
            span: MKCoordinateSpan(latitudeDelta: stored.latitudeDelta, longitudeDelta: stored.longitudeDelta)
        )
    }

    static func save(_ region: MKCoordinateRegion, for rideID: Int64) {
        guard region.center.latitude.isFinite, region.center.longitude.isFinite,
              region.span.latitudeDelta.isFinite, region.span.longitudeDelta.isFinite,
              region.span.latitudeDelta > 0, region.span.longitudeDelta > 0 else { return }
        let stored = StoredRideMapRegion(
            latitude: region.center.latitude,
            longitude: region.center.longitude,
            latitudeDelta: region.span.latitudeDelta,
            longitudeDelta: region.span.longitudeDelta
        )
        guard let data = try? JSONEncoder().encode(stored) else { return }
        UserDefaults.standard.set(data, forKey: key(for: rideID))
    }
}

/// The actual ride location is independent from where the user pans the map.
/// Keep it for indoor rides that have no GPS route so the dot never follows the
/// viewport centre while the map is being edited.
enum RideMapAnchorStore {
    private static func latitudeKey(_ rideID: Int64) -> String { "inra.ride.map_anchor.v1.\(rideID).latitude" }
    private static func longitudeKey(_ rideID: Int64) -> String { "inra.ride.map_anchor.v1.\(rideID).longitude" }

    static func load(for rideID: Int64) -> CLLocationCoordinate2D? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: latitudeKey(rideID)) != nil,
              defaults.object(forKey: longitudeKey(rideID)) != nil else { return nil }
        let latitude = defaults.double(forKey: latitudeKey(rideID))
        let longitude = defaults.double(forKey: longitudeKey(rideID))
        guard latitude.isFinite, longitude.isFinite,
              abs(latitude) <= 90, abs(longitude) <= 180 else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    static func save(_ coordinate: CLLocationCoordinate2D, for rideID: Int64) {
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite,
              abs(coordinate.latitude) <= 90, abs(coordinate.longitude) <= 180 else { return }
        UserDefaults.standard.set(coordinate.latitude, forKey: latitudeKey(rideID))
        UserDefaults.standard.set(coordinate.longitude, forKey: longitudeKey(rideID))
    }
}

struct RideMapEditorView: View {
    let route: [CLLocationCoordinate2D]
    let initialRegion: MKCoordinateRegion
    let onCommit: (MKCoordinateRegion) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var position: MapCameraPosition
    @State private var editedRegion: MKCoordinateRegion

    init(
        route: [CLLocationCoordinate2D],
        initialRegion: MKCoordinateRegion,
        onCommit: @escaping (MKCoordinateRegion) -> Void
    ) {
        self.route = route
        self.initialRegion = initialRegion
        self.onCommit = onCommit
        _position = State(initialValue: .region(initialRegion))
        _editedRegion = State(initialValue: initialRegion)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Map(position: $position) {
                    if route.count >= 2 {
                        MapPolyline(coordinates: route)
                            .stroke(Color(red: 0.741, green: 0.992, blue: 0.310), lineWidth: 5)
                    } else {
                        Annotation("", coordinate: initialRegion.center) {
                            Circle()
                                .fill(Color(red: 0.741, green: 0.992, blue: 0.310))
                                .frame(width: 20, height: 20)
                                .overlay(Circle().stroke(Color.black.opacity(0.7), lineWidth: 3))
                                .overlay(Circle().stroke(Color.inraText.opacity(0.8), lineWidth: 1))
                        }
                    }
                }
                .mapStyle(.standard(elevation: .flat, emphasis: .muted))
                .mapControls {
                    MapCompass()
                    MapScaleView()
                }
                .onMapCameraChange(frequency: .onEnd) { context in
                    editedRegion = context.region
                }

                VStack(spacing: 9) {
                    Label("拖动调整位置 · 双指缩放", systemImage: "hand.draw")
                        .font(.inraSystem(size: 13, weight: .medium))
                        .foregroundStyle(Color.inraText.opacity(0.7))
                    Button {
                        dismiss()
                    } label: {
                        Text("使用此地图")
                            .font(.inraSystem(size: 17, weight: .semibold))
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color(red: 0.741, green: 0.992, blue: 0.310), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .background(
                    reduceTransparency
                        ? AnyShapeStyle(Color.inraCard.opacity(0.96))
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .navigationTitle("地图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .onDisappear {
                onCommit(editedRegion)
            }
        }
    }
}

// MARK: - Complete activity history

private struct ActivityHistoryEntryLink: View {
    let entry: ActivityRecentEntry

    @ViewBuilder
    var body: some View {
        switch entry.kind {
        case .ride(let ride):
            NavigationLink {
                RideDetailView(ride: ride)
                    .inraModuleDetailTheme(kind: .recentRide)
            } label: {
                RideSummaryCard(ride: ride)
                    .inraModuleDetailTheme(kind: .recentRide)
            }
            .buttonStyle(.plain)
        case .appleWorkout(let workout):
            NavigationLink {
                AppleWorkoutDetailView(workoutID: workout.id)
                    .inraModuleDetailTheme(kind: .appleWorkout)
            } label: {
                RecentHealthWorkoutCard(workout: workout)
                    .inraModuleDetailTheme(kind: .appleWorkout)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct ActivityHistoryScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct ActivitySportHistoryView: View {
    let sport: ActivitySportType
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Month IDs are year * 100 + month, so these two sentinel values cannot
    /// collide with a real month. Pending means the first render has not yet
    /// chosen the latest month; allCollapsed means the user closed it.
    private static let pendingExpansion = Int.min
    private static let allCollapsed = 0

    @State private var filter = ActivityHistoryFilter()
    @State private var showingFilterSheet = false
    @State private var expandedMonthID = ActivitySportHistoryView.pendingExpansion
    @State private var scrollDistance: CGFloat = 0
    @State private var initialContentOffset: CGFloat?

    var body: some View {
        let allEntries = model.activityHistoryEntries(for: sport)
        let records = allEntries.map { entry -> ActivityHistoryFilterRecord in
            let sample = model.activityHistorySample(for: entry)
            switch entry.kind {
            case .ride(let ride):
                return ActivityHistoryFilterRecord(
                    sample: sample,
                    title: ride.displayTitle,
                    isIndoorRide: ride.isIndoor
                )
            case .appleWorkout(let workout):
                return ActivityHistoryFilterRecord(
                    sample: sample,
                    title: workout.title,
                    isIndoorRide: nil
                )
            }
        }
        let years = ActivityHistoryFiltering.availableYears(from: records)
        let filteredRecords = ActivityHistoryFiltering.records(matching: filter, from: records)
        let entriesByID = Dictionary(allEntries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let samples = filteredRecords.map(\.sample)
        let months = ActivityHistoryMonthGrouping.months(from: samples)
        let totals = ActivityHistoryTotals(samples: samples)
        let sportTint = historySportTint(sport.id)
        let isFiltering = filter.isActive
        let revealedMonthID: Int? = expandedMonthID == Self.pendingExpansion
            ? months.first?.id
            : (expandedMonthID == Self.allCollapsed ? nil : expandedMonthID)

        GeometryReader { proxy in
            let topInset = max(proxy.safeAreaInsets.top, activityHistoryScreenTopInset())
            let width = proxy.size.width
            let progress = min(max(scrollDistance / 46, 0), 1)
            let eased = progress * progress * (3 - 2 * progress)

            ZStack(alignment: .topLeading) {
                InraAmbientBackground()

                historyObservingScroll(
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 18) {
                            if !(isFiltering && samples.isEmpty) {
                                historyTotalsCard(
                                    totals,
                                    monthCount: months.count,
                                    tint: sportTint,
                                    isFiltering: isFiltering
                                )
                            }

                            if !records.isEmpty {
                                historyFilterControls(
                                    years: years,
                                    totalCount: records.count,
                                    filteredCount: samples.count
                                )
                            }

                            if samples.isEmpty {
                                if isFiltering {
                                    historyNoMatchCard
                                } else if isHistoryLoading {
                                    historyLoadingCard
                                } else {
                                    historyEmptyCard
                                }
                            } else {
                                ForEach(months) { month in
                                    historyMonthSection(
                                        month,
                                        entriesByID: entriesByID,
                                        tint: sportTint,
                                        isExpanded: month.id == revealedMonthID
                                    )
                                }
                            }

                            historyStatusLine
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, topInset + 64)
                        .padding(.bottom, 40)
                        .background {
                            GeometryReader { contentProxy in
                                Color.clear.preference(
                                    key: ActivityHistoryScrollOffsetKey.self,
                                    value: contentProxy.frame(in: .named("activityHistoryScroll")).minY
                                )
                            }
                        }
                    }
                    .refreshable {
                        await refreshHistory(force: true)
                    }
                )
                .coordinateSpace(name: "activityHistoryScroll")

                // Same scroll-reactive frosted gradient as the main pages:
                // invisible at rest, then fades in with a soft bottom edge.
                InraFrostedGradientBackground(canvas: Color.inraCanvas)
                .frame(width: width, height: topInset + 84)
                .opacity(eased)
                .allowsHitTesting(false)

                historyTopBar(topInset: topInset)
            }
        }
        .ignoresSafeArea(edges: .top)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await loadHistoryIfNeeded()
        }
        .task(id: months.map(\.id)) {
            let ids = months.map(\.id)
            if expandedMonthID == Self.pendingExpansion
                || expandedMonthID == Self.allCollapsed
                || !ids.contains(expandedMonthID) {
                expandedMonthID = ids.first ?? Self.allCollapsed
            }
        }
        .sheet(isPresented: $showingFilterSheet) {
            ActivityHistoryFilterSheet(
                sport: sport,
                records: records,
                resultCount: samples.count,
                filter: $filter
            )
        }
    }

    private func historyTopBar(topInset: CGFloat) -> some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.inraSystem(size: 18, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                    .frame(width: 40, height: 40)
                    .background(
                        reduceTransparency
                            ? AnyShapeStyle(Color.inraCard.opacity(0.96))
                            : AnyShapeStyle(.ultraThinMaterial),
                        in: Circle()
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.22 : 0.42), lineWidth: 0.7)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("返回")

            Spacer(minLength: 0)
            Text(sport.title)
                .font(.inraSystem(size: 19, weight: .semibold))
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
            Spacer(minLength: 0)
            Color.clear
                .frame(width: 40, height: 40)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.top, topInset + 4)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func historyObservingScroll<ScrollContent: View>(_ view: ScrollContent) -> some View {
        if #available(iOS 26.0, *) {
            view
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top
                } action: { _, newValue in
                    updateHistoryScrollDistance(max(0, newValue))
                }
                .scrollEdgeEffectHidden(true, for: .top)
        } else if #available(iOS 18.0, *) {
            view
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.contentOffset.y + geometry.contentInsets.top
                } action: { _, newValue in
                    updateHistoryScrollDistance(max(0, newValue))
                }
        } else {
            view.onPreferenceChange(ActivityHistoryScrollOffsetKey.self) { value in
                if initialContentOffset == nil {
                    initialContentOffset = value
                }
                updateHistoryScrollDistance(max(0, (initialContentOffset ?? value) - value))
            }
        }
    }

    private func updateHistoryScrollDistance(_ updated: CGFloat) {
    if abs(updated - scrollDistance) > 0.05 {
        scrollDistance = updated
    }
    }

    /// GeometryReader with a top-ignoring parent can report zero safe-area inset;
    /// read the key window as the stable source for the status-bar height.
    @MainActor
    private func activityHistoryScreenTopInset() -> CGFloat {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow)
    return window?.safeAreaInsets.top ?? 0
    }

    private var isHistoryLoading: Bool {
        sport.id == "cycling" ? model.isSyncing : model.isRefreshingActivityHistory
    }

    private func historySportTint(_ id: String) -> Color {
        switch id {
        case "cycling", "indoorCycling": return ActivityPreviewPalette.distance
        case "strength": return ActivityPreviewPalette.tint(forTitle: "力量训练")
        case "running", "trailRunning": return ActivityPreviewPalette.tint(forTitle: "跑步")
        case "walking", "hiking": return ActivityPreviewPalette.tint(forTitle: "徒步")
        case "swimming": return ActivityPreviewPalette.tint(forTitle: "游泳")
        default: return Color.inraAccent
        }
    }

    private func historyTotalsCard(
    _ totals: ActivityHistoryTotals,
    monthCount: Int,
    tint: Color,
    isFiltering: Bool
    ) -> some View {
        InraCard {
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 10) {
                    Image(systemName: sport.symbol)
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 36, height: 36)
                        .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                Text(isFiltering ? "筛选结果" : "全部\(sport.title)")
                            .font(.inraSystem(size: 18, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text(monthCount > 0 ? "\(monthCount) 个月有训练记录" : "暂无历史记录")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                }

        if sport.id == "cycling", let distance = totals.distanceM {
            VStack(alignment: .leading, spacing: 2) {
                Text(isFiltering ? "筛选骑行里程" : "累计骑行里程")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        Text(historyDistanceText(distance))
                            .font(.inraSystem(size: 36, weight: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .accessibilityElement(children: .combine)
                } else {
            VStack(alignment: .leading, spacing: 2) {
                Text(isFiltering ? "筛选训练时长" : "累计训练时长")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        Text(historyDurationText(totals.durationSec))
                            .font(.inraSystem(size: 34, weight: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .accessibilityElement(children: .combine)
                }

        HStack(alignment: .top, spacing: 10) {
            historyTotalMetric(value: "\(totals.count)", label: isFiltering ? "匹配次数" : "累计次数")
                    if sport.id == "cycling" {
                        historyTotalMetric(value: historyDurationText(totals.durationSec), label: "总时长")
                    }
                    if let calories = totals.calories {
                        historyTotalMetric(value: historyCaloriesText(calories), label: "总热量")
                    }
                }
            }
        }
    }

    private func historyTotalMetric(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.inraSystem(size: 19, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func historyFilterControls(years: [Int], totalCount: Int, filteredCount: Int) -> some View {
    VStack(alignment: .leading, spacing: 11) {
        HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ActivityHistoryFilterChip(title: "全部", isSelected: filter.year == nil) {
                        filter.selectYear(nil)
                    }
                    ForEach(years, id: \.self) { year in
                        ActivityHistoryFilterChip(title: "\(year)年", isSelected: filter.year == year) {
                            filter.selectYear(year)
                        }
                    }
                }
                .padding(.vertical, 1)
            }
            Button {
                showingFilterSheet = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.inraSystem(size: 13, weight: .semibold))
                        .accessibilityHidden(true)
                    Text("筛选")
                        .font(.inraSystem(size: 14, weight: .semibold))
                }
                .foregroundStyle(Color.inraText)
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(Color.inraCard, in: Capsule())
                // Overlay instead of an inline HStack item so adding the
                // active-count badge never shrinks the year chip viewport.
                .overlay(alignment: .topTrailing) {
                    if filter.additionalCriteriaCount > 0 {
                        Text("\(filter.additionalCriteriaCount)")
                            .font(.inraSystem(size: 10, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(minWidth: 17, minHeight: 17)
                            .background(Color.inraAccent, in: Circle())
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("筛选训练")
            .accessibilityValue(
                filter.additionalCriteriaCount > 0
                    ? "已选 \(filter.additionalCriteriaCount) 项条件"
                    : "未选择附加条件"
            )
        }

        if filter.isActive {
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .font(.inraSystem(size: 13, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                    .padding(.top, 1)
                    .accessibilityHidden(true)
                Text(historyFilterSummary(totalCount: totalCount, filteredCount: filteredCount))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button {
                    withAnimation(.easeInOut(duration: reduceMotion ? 0.001 : 0.2)) {
                        filter = ActivityHistoryFilter()
                    }
                } label: {
                    Text("清除")
                        .font(.inraSystem(size: 13, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清除全部筛选")
            }
            .padding(.horizontal, 2)
        }
    }
    }

    private func historyFilterSummary(totalCount: Int, filteredCount: Int) -> String {
    var parts: [String] = []
    if let year = filter.year {
        let monthsText = filter.months.isEmpty
            ? "全年"
            : filter.months.sorted().map { "\($0)月" }.joined(separator: "、")
        parts.append("\(year)年 · \(monthsText)")
    }
    if filter.scene != .all {
        parts.append(filter.scene == .outdoor ? "户外骑行" : "室内骑行")
    }
    let query = filter.normalizedTitleQuery
    if !query.isEmpty {
        parts.append("标题含“\(query)”")
    }
    let conditions = parts.joined(separator: " · ")
    return conditions.isEmpty
        ? "\(filteredCount) / \(totalCount) 条"
        : "\(conditions) · \(filteredCount) / \(totalCount) 条"
    }

    private var historyNoMatchCard: some View {
    InraCard {
        VStack(alignment: .leading, spacing: 8) {
            Label("没有符合条件的训练", systemImage: "magnifyingglass")
                .font(.inraSystem(size: 17, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Text("换一个年份或月份，或者减少场景、关键词条件。原始历史没有被改动。")
                .font(.footnote)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                withAnimation(.easeInOut(duration: reduceMotion ? 0.001 : 0.2)) {
                    filter = ActivityHistoryFilter()
                }
            } label: {
                Text("清除筛选")
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                    .background(Color.inraAccent.opacity(0.2), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    }

    private func historyMonthSection(
    _ month: ActivityHistoryMonth,
    entriesByID: [String: ActivityRecentEntry],
    tint: Color,
    isExpanded: Bool
    ) -> some View {
    VStack(alignment: .leading, spacing: 0) {
        Button {
            let next = isExpanded ? Self.allCollapsed : month.id
            if reduceMotion {
                expandedMonthID = next
            } else {
                withAnimation(.easeInOut(duration: 0.22)) {
                    expandedMonthID = next
                }
            }
            InraHaptics.impact(.light, intensity: 0.55)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(month.month)月")
                            .font(.inraSystem(size: 26, weight: .bold))
                            .foregroundStyle(Color.inraText)
                        Text(verbatim: "\(month.year)年")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    if sport.id == "cycling", let distance = month.totalDistanceM {
                        Text(historyDistanceText(distance))
                            .font(.inraSystem(size: 24, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    } else {
                        Text(historyDurationText(month.totalDurationSec))
                            .font(.inraSystem(size: 24, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                }
                HStack(spacing: 8) {
                    Text("累计 \(month.count) 次 · 共 \(historyDurationText(month.totalDurationSec))")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(tint.inraAdaptiveInk(for: colorScheme))
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.inraSystem(size: 13, weight: .semibold))
                        .foregroundStyle(Color.inraSecondaryText)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isExpanded ? "已展开" : "已收起")
        .accessibilityHint(isExpanded ? "点按收起这个月" : "点按展开这个月")

        if isExpanded {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(month.samples) { sample in
                    if let entry = entriesByID[sample.id] {
                        ActivityHistoryEntryLink(entry: entry)
                    }
                }
            }
            .padding(.top, 12)
            .transition(.opacity)
        }
    }
    .padding(.top, 5)
    }

    private var historyLoadingCard: some View {
        InraCard {
            HStack(spacing: 12) {
                ProgressView()
                    .tint(Color.inraAccent)
                Text(sport.id == "cycling" ? "正在读取 iGPSPORT 历史并补齐本地记录…" : "正在读取全部 Apple 健康训练…")
                    .font(.subheadline)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var historyEmptyCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 6) {
                Text("还没有可显示的历史记录")
                    .font(.inraSystem(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text(sport.id == "cycling"
                     ? "连接 iGPSPORT 后打开这里，会从云端补齐全部骑行并保存在本地。"
                     : "在 Apple 健康中允许读取这一类训练后，这里会显示全部历史并按月整理。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var historyStatusLine: some View {
        let text = sport.id == "cycling" ? model.syncMessage : model.activityHistoryStatus
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: isHistoryLoading ? "arrow.triangle.2.circlepath" : "clock.arrow.circlepath")
                .font(.inraSystem(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
                .padding(.top, 1)
                .accessibilityHidden(true)
            Text(text)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private func loadHistoryIfNeeded() async {
        if sport.id == "cycling" {
            guard model.hasIGPSPORTCredentials else { return }
            await model.syncNow()
        } else {
            await model.refreshActivityHistory()
        }
    }

    private func refreshHistory(force: Bool) async {
        if sport.id == "cycling" {
            guard model.hasIGPSPORTCredentials else { return }
            await model.syncNow()
        } else {
            await model.refreshActivityHistory(force: force)
        }
    }

    private func historyDistanceText(_ meters: Double) -> String {
        String(format: "%.2f km", max(0, meters) / 1000)
    }

    private func historyDurationText(_ seconds: Double) -> String {
        let seconds = max(0, seconds)
        if seconds >= 3600 {
            return String(format: "%.1f 小时", seconds / 3600)
        }
        return "\(Int((seconds / 60).rounded())) 分钟"
    }

    private func historyCaloriesText(_ calories: Double) -> String {
        "\(Int(max(0, calories).rounded())) kcal"
    }
    }
