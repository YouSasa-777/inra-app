import SwiftUI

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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                rpeCard
                metricsCard
                parsedCard
                sourceCard
                writebackCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle(ride.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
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
        .task(id: ride.id) {
            guard let loaded = model.rideDetail(id: ride.id) else {
                detail = nil
                loadError = model.storeError ?? "无法读取这条骑行的本地详情。"
                return
            }
            detail = loaded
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
        InraHeroCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(ride.displayTitle)
                        .font(.system(size: 29, weight: .bold))
                        .tracking(-0.6)
                        .foregroundStyle(.white)
                    Spacer(minLength: 8)
                    Text(InraFormat.shortDate(ride.startAt))
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.62))
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(distanceNumber)
                        .font(.system(size: 50, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .tracking(-1.5)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("km")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                    Spacer(minLength: 8)
                    Text(InraFormat.compactDuration(ride.durationSec))
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.9))
                }
                .padding(.top, 14)
            }
        }
    }

    private var rpeCard: some View {
        let rpe = model.workoutRPEs[WorkoutRPEStore.rideKey(ride.id)]
        let seconds = currentSummary.durationSec ?? ride.durationSec ?? 0
        let load = rpe.map { Int((Double($0) * max(0, seconds) / 60).rounded()) }
        return InraCard {
            HStack(spacing: 12) {
                Image(systemName: "gauge.with.dots.needle.50percent")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .frame(width: 30, height: 30)
                    .background(Color.inraField, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("运动后 RPE")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    if let rpe, let load {
                        Text("RPE \(rpe) · sRPE \(load)")
                            .font(.footnote.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraSecondaryText)
                    } else {
                        Text("这次骑行有多吃力？")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
                Spacer(minLength: 8)
                Button(rpe == nil ? "设置 RPE" : "修改") {
                    showRPE = true
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .buttonStyle(.plain)
            }
        }
    }
    private var distanceNumber: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "—" }
        return String(format: "%.1f", meters / 1000.0)
    }

    private var metricsCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 18) {
                InraSectionTitle(title: "这次骑行")
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                        GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                    ],
                    alignment: .leading,
                    spacing: 18
                ) {
                    
                    
                    RideMetricView(title: "活动热量", value: ride.calories.map { "\(Int($0.rounded())) kcal" } ?? "—")
                    RideMetricView(title: "平均功率", value: InraFormat.watts(ride.avgPower))
                    RideMetricView(title: "最大功率", value: InraFormat.watts(ride.maxPower))
                    RideMetricView(title: "标准化功率", value: InraFormat.watts(ride.normalizedPower))
                    RideMetricView(title: "平均心率", value: ride.avgHR.map { "\(InraFormat.bpm($0)) 次/分" } ?? "—")
                    RideMetricView(title: "最大心率", value: ride.maxHR.map { "\(InraFormat.bpm($0)) 次/分" } ?? "—")
                    RideMetricView(title: "平均踏频", value: ride.avgCadence.map { "\(Int($0.rounded())) rpm" } ?? "—")
                    RideMetricView(title: "TSS", value: InraFormat.decimal(ride.tss))
                    RideMetricView(title: "强度系数 IF", value: InraFormat.decimal(ride.intensityFactor, digits: 2))
                    RideMetricView(title: "爬升", value: ride.ascentM.map { "\(Int($0.rounded())) m" } ?? "—")
                }
            }
        }
    }

    private var parsedCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("逐段数据")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                if let detail {
                    Text("\(detail.records.count) 个 record · \(detail.laps.count) 个 lap")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraText)
                    if let first = detail.records.first, let last = detail.records.last {
                        Text("\(InraFormat.shortDate(first.timestamp)) – \(InraFormat.shortDate(last.timestamp))")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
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
        InraCard {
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
                    .font(.system(size: 16, weight: .semibold))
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
        .foregroundStyle(Color.inraAccent)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.inraField, in: Capsule())
    }

    private var writebackCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Apple 健康")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                        .accessibilityHidden(true)
                }
                Text(writebackText)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
            Text(value)
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
