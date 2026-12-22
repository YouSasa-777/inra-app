import SwiftUI
import UIKit

struct TrainingView: View {
    @EnvironmentObject private var model: InraAppModel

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
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                    .padding(.horizontal, 17)
                    .frame(height: 38)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.82), Color.white.opacity(0.15)],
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
                    switch entry.kind {
                    case .ride(let ride):
                        NavigationLink {
                            RideDetailView(ride: ride)
                                .inraModuleDetailTheme(kind: .recentRide)
                        } label: {
                            RideSummaryCard(ride: ride)
                        }
                        .buttonStyle(.plain)
                    case .appleWorkout(let workout):
                        NavigationLink {
                            AppleWorkoutDetailView()
                                .inraModuleDetailTheme(kind: .appleWorkout)
                        } label: {
                            RecentHealthWorkoutCard(workout: workout)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var sportTypesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeading("运动类型", trailing: "\(model.enabledActivitySports.count) 种")

            InraCard {
                let enabled = model.enabledActivitySports
                if enabled.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("还没有开启运动类型")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("点右上角「编辑」，在「运动类型」里选择要显示的运动。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 86), spacing: 10)],
                        alignment: .leading,
                        spacing: 16
                    ) {
                        ForEach(enabled) { sport in
                            VStack(spacing: 6) {
                                Image(systemName: sport.symbol)
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(Color.inraAccent)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        Color.inraAccent.opacity(0.12),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                    .accessibilityHidden(true)
                                Text(sport.title)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                Text(sportRecordLabel(for: sport))
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(Color.inraSecondaryText)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    private var hiddenCardsCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Label("运动页暂无卡片", systemImage: "rectangle.stack.badge.minus")
                    .font(.system(size: 17, weight: .semibold))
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
                .font(.system(size: 22, weight: .bold))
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
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .accessibilityHidden(true)

                Text("还没有运动记录")
                    .font(.system(size: 20, weight: .semibold))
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
                .font(.system(size: 12, weight: .semibold))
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

private struct RecentHealthWorkoutCard: View {
    let workout: HealthWorkoutSummary

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 8) {
                    Text(InraFormat.dayAndTime(workout.start))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    Spacer(minLength: 8)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.inraAccent)
                            .frame(width: 5, height: 5)
                        Text("Apple 健康")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.inraField, in: Capsule())
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(workout.title)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraTertiaryText)
                        .accessibilityHidden(true)
                }

                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(InraFormat.compactDuration(workout.durationSec))
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                        Text("时长")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    if let calories = workout.calories {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(Int(calories.rounded())) kcal")
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("活动热量")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, 2)
            }
        }
    }
}
/// One ride card, shared by Today and Training.
struct RideSummaryCard: View {
    let ride: RideSummary

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    Text(InraFormat.shortDate(ride.startAt))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    Spacer(minLength: 8)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.inraAccent)
                            .frame(width: 5, height: 5)
                        Text(ride.isIndoor ? "室内" : "户外")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.inraField, in: Capsule())
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(ride.displayTitle)
                        .font(.system(size: 21, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraTertiaryText)
                        .accessibilityHidden(true)
                }

                HStack(alignment: .top, spacing: 8) {
                    RideStatBlock(value: InraFormat.compactDuration(ride.durationSec), label: "时间")
                    RideStatBlock(value: InraFormat.distance(ride.distanceM), label: "距离")
                    RideStatBlock(value: InraFormat.watts(ride.avgPower), label: "平均功率")
                    RideStatBlock(value: InraFormat.bpm(ride.avgHR), label: "平均心率")
                }
                .padding(.top, 2)
            }
        }
    }
}

struct RideStatBlock: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            Text(label)
                .font(.system(size: 10, weight: .medium))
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
    @State private var preferences = RideDetailPreferences.load()
    @State private var showConfiguration = false
    @State private var showShareOptions = false
    @State private var analysis = RidePerformanceAnalysis()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                if preferences.showsSection(.effort) {
                    rpeCard
                }
                if preferences.showsSection(.coreMetrics),
                   RideMetricKey.allCases.contains(where: { preferences.showsMetric($0) }) {
                    metricsCard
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
                if preferences.showsSection(.laps) {
                    parsedCard
                }
                if preferences.showsSection(.source) {
                    sourceCard
                }
                if preferences.showsSection(.health) {
                    writebackCard
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showConfiguration = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(Color.white)
                }
                .accessibilityLabel("选择显示的数据和卡片")
                Button {
                    showShareOptions = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(Color.white)
                }
                .accessibilityLabel("分享长图")
            }
        }
        .tint(Color.white)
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
        }
        .sheet(isPresented: $showShareOptions) {
            RideShareOptionsSheet(
                ride: ride,
                detail: detail,
                rpe: model.workoutRPEs[WorkoutRPEStore.rideKey(ride.id)],
                preferences: preferences
            )
        }
        .onChange(of: preferences) { _, newValue in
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
            loadError = nil
            do {
                let files = try RideExporter.export(detail: loaded)
                exportCSV = files.csv
                exportJSON = files.json
                exportError = nil
            } catch {
                exportError = "导出文件生成失败：\(error.localizedDescription)"
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ride.displayTitle)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Color.white)
            Text(distanceLineText)
                .font(.system(size: 40, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color(red: 0.63, green: 0.98, blue: 0.08))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(dateRangeText)
                .font(.system(size: 15, weight: .regular))
                .monospacedDigit()
                .foregroundStyle(Color.white.opacity(0.54))
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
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
    private var rpeCard: some View {
        let rpe = model.workoutRPEs[WorkoutRPEStore.rideKey(ride.id)]
        let seconds = currentSummary.durationSec ?? ride.durationSec ?? 0
        let load = rpe.map { Int((Double($0) * max(0, seconds) / 60).rounded()) }
        let purple = Color(red: 0.68, green: 0.52, blue: 1.0)
        return RideAppleCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("运动后 RPE")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(Color.white.opacity(0.6))
                    Spacer(minLength: 8)
                    Button(rpe == nil ? "设置 RPE" : "修改") {
                        showRPE = true
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(red: 0.04, green: 0.52, blue: 1.0))
                    .buttonStyle(.plain)
                }
                if let rpe, let load {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(rpe)")
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(purple)
                            .frame(width: 46, height: 46)
                            .background(purple.opacity(0.28), in: Circle())
                        Text(rpeLabel(rpe))
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(purple)
                        Spacer(minLength: 6)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("sRPE")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.white.opacity(0.5))
                            Text("\(load)")
                                .font(.system(size: 26, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.white)
                        }
                    }
                } else {
                    Text("这次骑行有多吃力？")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.86))
                }
            }
        }
    }

    private func rpeLabel(_ rpe: Int) -> String {
        switch rpe {
        case 1: return "很轻"
        case 2: return "轻"
        case 3: return "轻松"
        case 4: return "适中"
        case 5: return "有点吃力"
        case 6: return "吃力"
        case 7: return "很吃力"
        case 8: return "困难"
        case 9: return "非常困难"
        case 10: return "极限"
        default: return "—"
        }
    }
    private var distanceNumber: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "—" }
        return String(format: "%.2f", meters / 1000.0)
    }

    private var metricsCard: some View {
        let visible = RideMetricKey.allCases.filter { preferences.showsMetric($0) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text("体能训练详细信息")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.white)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.5))
                Spacer(minLength: 0)
            }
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

    private var rideTimeChartsCard: some View {
        let selected = RideChartMetric.allCases.filter {
            preferences.showsChartMetric($0) && !(analysis.series[$0] ?? []).isEmpty
        }
        return RideAppleCard {
            VStack(alignment: .leading, spacing: 16) {
                RideAppleSectionTitle(title: "多图表")
                if selected.isEmpty {
                    Text("在右上角设置里选择要显示的图表指标。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                } else {
                    ForEach(selected) { metric in
                        RideTimeSeriesCapsuleChart(
                            metric: metric,
                            buckets: analysis.series[metric] ?? []
                        )
                    }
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
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(Color.white.opacity(0.88))
                    if let first = detail.records.first, let last = detail.records.last {
                        Text("\(InraFormat.shortDate(first.timestamp)) – \(InraFormat.shortDate(last.timestamp))")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.56))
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
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.white)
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
        .foregroundStyle(Color.inraAccent)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.inraField, in: Capsule())
    }

    private var writebackCard: some View {
        RideAppleCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Apple 健康")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.white)
                    Spacer(minLength: 8)
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                        .accessibilityHidden(true)
                }
                Text(writebackText)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.6))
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
                        .foregroundStyle(Color.inraAccent)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.58))
            Text(value)
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(valueColor)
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
        case .heartRate: return Color(red: 1.0, green: 0.30, blue: 0.23)
        case .power: return Color(red: 0.82, green: 0.96, blue: 0.10)
        case .cadence: return Color(red: 0.24, green: 0.80, blue: 0.86)
        case .speed: return Color(red: 0.14, green: 0.62, blue: 1.0)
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
        return [5, 60, 300, 1200].compactMap { seconds in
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
    case timeCharts
    case decoupling
    case powerCurve
    case laps
    case source
    case health

    var id: String { rawValue }
    var title: String {
        switch self {
        case .effort: return "运动后 RPE / sRPE"
        case .coreMetrics: return "核心数据"
        case .timeCharts: return "心率 / 功率 / 多图表"
        case .decoupling: return "解耦与漂移"
        case .powerCurve: return "最佳功率"
        case .laps: return "逐段数据与导出"
        case .source: return "数据来源"
        case .health: return "Apple 健康写回"
        }
    }
    var detail: String {
        switch self {
        case .effort: return "RPE、sRPE 与修改入口"
        case .coreMetrics: return "功率、心率、踏频、速度等数值网格"
        case .timeCharts: return "按时间聚合的胶囊柱多图表"
        case .decoupling: return "功率心率散点、效率解耦、心率漂移"
        case .powerCurve: return "5 秒 / 1 / 5 / 20 分钟最佳平均功率"
        case .laps: return "记录数、lap 数、逐段浏览、CSV / JSON"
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
        case .duration: return Color(red: 1.0, green: 0.86, blue: 0.22)
        case .distance: return Color(red: 0.18, green: 0.65, blue: 1.0)
        case .avgPower, .maxPower, .normalizedPower: return Color(red: 0.82, green: 0.96, blue: 0.10)
        case .avgHR, .maxHR: return Color(red: 1.0, green: 0.40, blue: 0.27)
        case .avgCadence, .maxCadence: return Color(red: 0.24, green: 0.80, blue: 0.86)
        case .avgSpeed, .maxSpeed: return Color(red: 0.14, green: 0.62, blue: 1.0)
        case .calories: return Color(red: 1.0, green: 0.24, blue: 0.44)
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
    mutating func setSection(_ section: RideDetailSection, enabled: Bool) {
        if enabled { hiddenSections.remove(section.rawValue) } else { hiddenSections.insert(section.rawValue) }
    }
    mutating func setMetric(_ metric: RideMetricKey, enabled: Bool) {
        if enabled { hiddenMetrics.remove(metric.rawValue) } else { hiddenMetrics.insert(metric.rawValue) }
    }
    mutating func setChartMetric(_ metric: RideChartMetric, enabled: Bool) {
        if enabled { chartMetrics.insert(metric.rawValue) } else { chartMetrics.remove(metric.rawValue) }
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

    private var selectedBucket: RideTimeBucket? {
        guard let selectedIndex, buckets.indices.contains(selectedIndex) else { return nil }
        return buckets[selectedIndex]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Circle().fill(metric.color).frame(width: 7, height: 7)
                Text(metric.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white)
                Spacer(minLength: 6)
                if let selectedBucket {
                    Text("\(Self.timeText(selectedBucket.date)) · \(Self.valueText(selectedBucket.value, metric: metric))")
                        .font(.system(size: 13, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(metric.color)
                } else {
                    let average = buckets.isEmpty ? 0 : buckets.map(\.value).reduce(0, +) / Double(buckets.count)
                    Text("平均 \(Self.valueText(average, metric: metric))")
                        .font(.system(size: 13, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.56))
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
                                    with: .color(Color.white.opacity(0.8)),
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
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(Color.white.opacity(0.4)),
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
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.4)),
                            at: CGPoint(x: plot.minX - 5, y: yy),
                            anchor: .trailing
                        )
                    }
                    for index in 0...2 {
                        let value = xLow + xSpan * Double(index) / 2
                        let xx = plot.minX + plot.width * CGFloat(index) / 2
                        context.draw(
                            Text("\(Int(value.rounded()))W")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.4)),
                            at: CGPoint(x: xx, y: size.height - 8),
                            anchor: index == 0 ? .leading : (index == 2 ? .trailing : .center)
                        )
                    }

                    let firstColor = Color(red: 0.67, green: 0.52, blue: 1.0)
                    let secondColor = Color(red: 1.0, green: 0.47, blue: 0.48)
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
                            .foregroundStyle(Color(red: 0.67, green: 0.52, blue: 1.0))
                        Label("后半段", systemImage: "circle.fill")
                            .foregroundStyle(Color(red: 1.0, green: 0.47, blue: 0.48))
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

    var body: some View {
        let maximum = max(points.map(\.watts).max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(points) { point in
                    VStack(spacing: 6) {
                        Text("\(Int(point.watts.rounded()))")
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.white)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.80, green: 0.45, blue: 1.0), Color(red: 0.38, green: 0.62, blue: 0.98)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 20, height: max(10, 92 * CGFloat(point.watts / maximum)))
                        Text(point.label)
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.58))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text("W · 按已记录功率样本估算")
                .font(.system(size: 12))
                .foregroundStyle(Color.white.opacity(0.4))
        }
    }
}

struct RideDecouplingCard: View {
    let analysis: RidePerformanceAnalysis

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
                    decouplingStat(title: "有氧解耦", value: signedPercent(analysis.decouplingPercent), color: Color(red: 1.0, green: 0.50, blue: 0.62))
                    decouplingStat(title: "心率漂移", value: signedPercent(analysis.heartRateDriftPercent), color: Color(red: 1.0, green: 0.61, blue: 0.36))
                    decouplingStat(title: "功率 / 心率", value: analysis.powerHeartRateRatio.map { String(format: "%.2f", $0) } ?? "—", color: Color(red: 0.75, green: 0.58, blue: 1.0))
                }
                Text("前半 / 后半各取平均功率与平均心率。解耦 =（前半效率 ÷ 后半效率 − 1）× 100%，正值表示后半效率下降；漂移为后半心率相对前半的变化。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.white.opacity(0.42))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func decouplingStat(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.58))
            Text(value)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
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
                    settingsGroup(title: "显示哪些卡片") {
                        ForEach(RideDetailSection.allCases) { section in
                            Toggle(isOn: sectionBinding(section)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(section.title)
                                        .font(.system(size: 15, weight: .medium))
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
                    settingsGroup(title: "核心数据里显示哪些数值") {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 4) {
                            ForEach(RideMetricKey.allCases) { metric in
                                Toggle(metric.title, isOn: metricBinding(metric))
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                    .tint(Color.accentColor)
                                    .padding(.vertical, 3)
                            }
                        }
                    }
                    settingsGroup(title: "多图表里显示哪些指标") {
                        ForEach(RideChartMetric.allCases) { metric in
                            Toggle(isOn: chartMetricBinding(metric)) {
                                Label(metric.title, systemImage: "circle.fill")
                                    .font(.system(size: 15, weight: .medium))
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
                    .font(.system(size: 17, weight: .semibold))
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
}

struct RideShareOptions: Equatable {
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
    @Environment(\.dismiss) private var dismiss
    @State private var options = RideShareOptions()
    @State private var preview: UIImage?
    @State private var showSystemShare = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("选择要出现在长图里的数据")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    RideAppleCard {
                        VStack(alignment: .leading, spacing: 4) {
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
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6))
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
            .font(.system(size: 15, weight: .medium))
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
            options: options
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

    private var metrics: [RideMetricKey] {
        RideMetricKey.allCases.filter { preferences.showsMetric($0) }
    }

    private var rpeLoad: Int? {
        guard let rpe, let duration = ride.durationSec, duration > 0 else { return nil }
        return Int((Double(rpe) * duration / 60).rounded())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            if options.includeMetrics, !metrics.isEmpty {
                shareBlock(title: "核心数据") {
                    LazyVGrid(columns: [GridItem(.flexible(), alignment: .topLeading), GridItem(.flexible(), alignment: .topLeading)], alignment: .leading, spacing: 12) {
                        ForEach(metrics) { metric in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(metric.title).font(.caption2).foregroundStyle(Color.white.opacity(0.5))
                                Text(metric.value(for: ride)).font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(Color.white)
                            }
                        }
                    }
                }
            }
            if options.includeEffort, let rpe, let rpeLoad {
                shareBlock(title: "运动后 RPE") {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("RPE \(rpe)").font(.system(size: 25, weight: .semibold, design: .rounded)).foregroundStyle(Color(red: 0.78, green: 0.55, blue: 1.0))
                        Text("· sRPE \(rpeLoad)").font(.system(size: 15, weight: .medium)).foregroundStyle(Color.white.opacity(0.75))
                        Spacer()
                    }
                }
            }
            if options.includeTimeCharts, detail != nil {
                let selected = RideChartMetric.allCases.filter { preferences.showsChartMetric($0) && !(analysis.series[$0] ?? []).isEmpty }
                if !selected.isEmpty {
                    shareBlock(title: "多图表") {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(selected) { metric in
                                RideTimeSeriesCapsuleChart(metric: metric, buckets: analysis.series[metric] ?? [], allowsScrub: false)
                            }
                        }
                    }
                }
            }
            if options.includeDecoupling, !analysis.scatter.isEmpty {
                shareBlock(title: "解耦与漂移") {
                    VStack(alignment: .leading, spacing: 10) {
                        RideHRPowerScatterChart(points: analysis.scatter).frame(height: 170)
                        HStack(alignment: .top, spacing: 12) {
                            shareStat(title: "有氧解耦", value: signedPercent(analysis.decouplingPercent))
                            shareStat(title: "心率漂移", value: signedPercent(analysis.heartRateDriftPercent))
                            shareStat(title: "功率 / 心率", value: analysis.powerHeartRateRatio.map { String(format: "%.2f", $0) } ?? "—")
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
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.64))
                }
            }
            HStack {
                Text("Inra · 运动详情")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.35))
                Spacer()
                Text(InraFormat.shortDate(Date()))
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.35))
            }
        }
        .padding(20)
        .frame(width: 390, alignment: .leading)
        .background(Color(red: 0.045, green: 0.045, blue: 0.05))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "figure.indoor.cycle").foregroundStyle(Color(red: 0.55, green: 0.95, blue: 0.28))
                Text(ride.displayTitle).font(.system(size: 25, weight: .bold)).foregroundStyle(.white)
            }
            Text(InraFormat.dayAndTime(ride.startAt))
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.55))
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(distanceText).font(.system(size: 46, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(Color(red: 0.55, green: 0.95, blue: 0.28))
                Text("公里").font(.system(size: 15, weight: .medium)).foregroundStyle(Color.white.opacity(0.55))
                Spacer()
                Text(InraFormat.compactDuration(ride.durationSec)).font(.system(size: 20, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
            }
        }
    }

    private var distanceText: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "—" }
        return String(format: "%.1f", meters / 1000)
    }

    private func shareBlock<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.065), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func shareStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(Color.white.opacity(0.55))
            Text(value).font(.system(size: 19, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func signedPercent(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%+.1f%%", value)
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

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                Color(red: 0.110, green: 0.110, blue: 0.118),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
    }
}

struct RideAppleSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(Color.white)
    }
}
