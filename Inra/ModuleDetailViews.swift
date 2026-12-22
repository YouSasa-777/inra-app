import SwiftUI

// MARK: - Shared pieces

private struct ModuleDetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(Color.inraSecondaryText)
            Spacer(minLength: 8)
            Text(value)
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .multilineTextAlignment(.trailing)
        }
    }
}

private func inraRecentRides(_ rides: [RideSummary], days: Int = 7) -> [RideSummary] {
    let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())
        ?? Date().addingTimeInterval(-Double(days) * 86_400)
    return rides
        .filter { ($0.startAt ?? .distantPast) >= cutoff }
        .sorted { ($0.startAt ?? .distantPast) > ($1.startAt ?? .distantPast) }
}

private struct CapacityRideListCard: View {
    let title: String
    let caption: String
    let rides: [RideSummary]
    let value: (RideSummary) -> String

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 0) {
                InraSectionTitle(title: title, caption: caption)
                ForEach(Array(rides.enumerated()), id: \.element.id) { index, ride in
                    if index > 0 {
                        Rectangle()
                            .fill(Color.inraSeparator)
                            .frame(height: 0.6)
                            .padding(.vertical, 10)
                    }
                    NavigationLink {
                        RideDetailView(ride: ride)
                    } label: {
                        HStack(alignment: .center, spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(ride.displayTitle)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                    .lineLimit(1)
                                Text(InraFormat.shortDate(ride.startAt))
                                    .font(.caption2)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 8)
                            Text(value(ride))
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                                .lineLimit(1)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.inraTertiaryText)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, index == 0 ? 12 : 0)
                }
            }
        }
    }
}

private struct CapacityEmptyDetailCard: View {
    let message: String

    var body: some View {
        InraCard {
            Text(message)
                .font(.footnote)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Recovery score

struct RecoveryScoreSummaryCard: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        let assessment = model.recovery
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("恢复程度")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("更新于 \(updatedTimeText)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(assessment.recoveryScore.map(String.init) ?? "—")
                        .font(.system(size: 56, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraText)
                    Text("/ 100")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    Spacer(minLength: 8)
                    Text(assessment.recoveryLabel)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
                if let score = assessment.recoveryScore {
                    ProgressView(value: Double(score), total: 100)
                        .tint(Color.accentColor)
                }
            }
        }
    }

    private var updatedTimeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: model.recovery.computedAt)
    }
}
// MARK: - Body battery

struct BodyBatteryDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showMethod = false

    private var assessment: RecoveryAssessment { model.recovery }

    private var battery: BodyBatteryPresentation? {
        BodyBatteryPresentation.make(
            assessment: assessment,
            health: model.health,
            rides: model.rides
        )
    }

    var body: some View {
        let battery = self.battery
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Label("身体电量", systemImage: "battery.75")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            Text("更新于 \(updatedTimeText)")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(Color.inraSecondaryText)
                        }

                        if let current = assessment.bodyBatteryCurrent {
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text("\(current)")
                                    .font(.system(size: 60, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inraText)
                                Text("/ 100")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            ProgressView(value: Double(current), total: 100)
                                .tint(Color.accentColor)
                        } else {
                            Text("还没有可用的身体电量估算")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Text("需要恢复分、昨夜睡眠和起床时间才能给出估算。下拉刷新后再看看。")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                if assessment.bodyBatteryTimeline.count >= 2 {
                    InraCard {
                        VStack(alignment: .leading, spacing: 8) {
                            InraSectionTitle(title: "全天电量")
                            SummaryBodyBatteryDayChart(
                                observed: assessment.bodyBatteryTimeline,
                                forecast: assessment.bodyBatteryForecast,
                                tint: Color.accentColor,
                                modeForDate: { battery?.mode(at: $0) }
                            )
                            .frame(height: 170)
                            if let bars = battery?.bars, bars.contains(where: { $0.drain > 0.01 }) {
                                BodyBatteryDrainBarChart(bars: bars)
                                    .frame(height: 46)
                            }
                        }
                    }
                }

                if let battery, assessment.bodyBatteryCurrent != nil {
                    InraCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("电量情况")
                                .font(.system(size: 20, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(Color.inraText)
                            ForEach(battery.entries) { entry in
                                HStack(spacing: 12) {
                                    Image(systemName: entry.symbol)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color.inraSecondaryText)
                                        .frame(width: 28, height: 28)
                                        .background(Color.inraField, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.title)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(Color.inraText)
                                        Text(entry.detail)
                                            .font(.footnote)
                                            .monospacedDigit()
                                            .foregroundStyle(Color.inraSecondaryText)
                                    }
                                    Spacer(minLength: 8)
                                    Text(entry.delta > 0 ? "+\(entry.delta)" : "\(entry.delta)")
                                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(entry.delta >= 0 ? Color.green : Color.inraText)
                                }
                            }
                        }
                    }
                }

                InraCard {
                    DisclosureGroup(isExpanded: $showMethod) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("实验性 v0 估算")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.inraText)
                            Text("晨间 = 恢复分 × 0.65 + 睡眠分 × 0.35（限制在 5–95）。当前 = 晨间 − min(55, 清醒小时 × 2 + 今日步数 × 0.002 + 今日 TSS × 0.2)。")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("只是粗略估算；白天的休息回充还没有计入。")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.top, 8)
                    } label: {
                        Label("估算方式", systemImage: "function")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                    }
                    .tint(Color.inraSecondaryText)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("身体电量")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var updatedTimeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: assessment.computedAt)
    }
}
// MARK: - Fatigue

struct FatigueDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showMethod = false

    private var assessment: RecoveryAssessment { model.recovery }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                meaningCard
                factorsCard
                methodCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("疲劳")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Label("疲劳估算", systemImage: "bolt.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("更新于 \(updatedTimeText)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if let score = assessment.fatigueScore {
                        Text("\(score)")
                            .font(.system(size: 56, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                        Text("/ 100")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.inraSecondaryText)
                    } else {
                        Text("—")
                            .font(.system(size: 56, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.inraText)
                        Text("/ 100")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    Text(assessment.fatigueLabel)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(assessment.fatigueScore == nil ? Color.inraSecondaryText : Color.accentColor)
                }
                if let score = assessment.fatigueScore {
                    ProgressView(value: Double(score), total: 100)
                        .tint(Color.accentColor)
                }
            }
        }
    }

    private var meaningCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: "lightbulb.max.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Text("这意味着什么")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                }
                Text(meaningText)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var meaningText: String {
        if let score = assessment.fatigueScore {
            return score >= 50 ? "今天可优先考虑恢复。" : "当前疲劳负担不高。"
        }
        return "还需要更多的晨间感受、训练负荷或 HRV 数据，才能给出疲劳估算。"
    }

    private var factorsCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 14) {
                InraSectionTitle(title: "疲劳由什么组成")
                InraFactorLine(
                    title: "晨间疲劳",
                    detail: model.todayCheckIn.map { "\($0.fatigue) / 5" } ?? "今天还没有打卡",
                    score: assessment.fatigueSubjectiveComponent
                )
                InraFactorLine(
                    title: "近 24 小时训练负荷",
                    detail: "\(Int(assessment.loadLast24hTSS.rounded())) TSS",
                    score: assessment.fatigueLoadComponent
                )
                InraFactorLine(
                    title: "HRV 下降",
                    detail: assessment.fatigueHRVDropComponent == nil
                        ? "基线不足或没有近期样本"
                        : "\(Int(((assessment.fatigueHRVDropComponent ?? 0) * 100).rounded()))%",
                    score: assessment.fatigueHRVDropComponent
                )
            }
        }
    }

    private var methodCard: some View {
        InraCard {
            DisclosureGroup(isExpanded: $showMethod) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("晨间疲劳 50% · 近 24 小时训练负荷 30% · HRV 相对基线下降 20%。按可用项归一化；权重覆盖不足 50% 时不给分。数值越高越疲劳。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("它和恢复分是两个不同的视角：疲劳高代表消耗/压力更大；恢复分还考虑睡眠和静息心率。两者都是估算值，不作为诊断依据。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    InraTrustStrip(
                        source: "Inra 疲劳估算",
                        updatedAt: InraFormat.shortDate(assessment.computedAt),
                        facts: [
                            InraTrustFact(label: "可用输入", value: "晨间感受 / 训练负荷 / HRV"),
                            InraTrustFact(label: "窗口", value: "晨间 + 近 24 小时"),
                        ],
                        badge: "实验性"
                    )
                }
                .padding(.top, 8)
            } label: {
                Label("估算方式", systemImage: "function")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
            }
            .tint(Color.inraSecondaryText)
        }
    }

    private var updatedTimeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: assessment.computedAt)
    }
}
// MARK: - Training load

struct TrainingLoadDetailView: View {
    @EnvironmentObject private var model: InraAppModel

    private var assessment: RecoveryAssessment { model.recovery }
    private var recentRides: [RideSummary] { inraRecentRides(model.rides) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        InraSectionTitle(title: "近 7 天训练负荷", caption: "已同步到 Inra 的 iGPSPORT 骑行")
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(Int(assessment.load7dTSS.rounded()))")
                                .font(.system(size: 54, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("TSS")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        HStack(alignment: .top, spacing: 12) {
                            loadMetric(title: "最近 24 小时", value: "\(Int(assessment.loadLast24hTSS.rounded()))", unit: "TSS")
                            loadMetric(title: "今日", value: "\(Int(assessment.todayLoadTSS.rounded()))", unit: "TSS")
                            loadMetric(
                                title: "恢复分修正",
                                value: assessment.loadPenalty > 0 ? "−\(String(format: "%.1f", assessment.loadPenalty))" : "0",
                                unit: "分"
                            )
                        }
                    }
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("训练负荷如何影响恢复")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("最近 24 小时已同步骑行的 TSS：\(Int(assessment.loadLast24hTSS.rounded())) → 扣 \(String(format: "%.1f", assessment.loadPenalty)) 分")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Color.inraText)
                        Text("每 120 TSS 约扣 8 分，最多扣 8 分。只使用已经同步到 Inra 的 iGPSPORT 骑行；M3 会用正式的 CTL / ATL / TSB 改进这里。")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if recentRides.isEmpty {
                    CapacityEmptyDetailCard(message: "近 7 天还没有已同步的骑行。")
                } else {
                    CapacityRideListCard(
                        title: "近 7 天骑行",
                        caption: "点按查看每次骑行详情",
                        rides: recentRides,
                        value: { ride in ride.tss.map { String(format: "%.0f TSS", $0) } ?? "—" }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("训练负荷")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func loadMetric(title: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 21, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(unit)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - HRV / resting heart rate / sleep

private enum HealthMetricDetailKind {
    case hrv
    case restingHeartRate
    case sleep

    var title: String {
        switch self {
        case .hrv: return "HRV"
        case .restingHeartRate: return "静息心率"
        case .sleep: return "昨夜睡眠"
        }
    }

    var icon: String {
        switch self {
        case .hrv: return "waveform.path.ecg"
        case .restingHeartRate: return "heart.fill"
        case .sleep: return "moon.stars.fill"
        }
    }

    var tint: Color {
        guard InraColorMode.current == .functional else { return Color.accentColor }
        switch self {
        case .hrv: return InraModulePalette.teal
        case .restingHeartRate: return InraModulePalette.red
        case .sleep: return InraModulePalette.purple
        }
    }

    var chartCaption: String {
        switch self {
        case .hrv: return "7 天滚动中位数 · ms"
        case .restingHeartRate: return "每日中位数 · 次/分"
        case .sleep: return "睡眠时长 · 小时"
        }
    }

    var explanation: String {
        switch self {
        case .hrv:
            return "HRV 不是越高越好，它需要和你自己的基线比较。先把每天的中位数作为一天的值，再画 7 天滚动中位数，避免单日波动把趋势画成锯齿。浅色区间是此前 60 天同一滚动值的 P10–P90 个人基线范围；只有连续 2 天低于下沿才标记为低于个人基线。缺失的日期不补点、不连线。"
        case .restingHeartRate:
            return "静息心率相对自己的基线更有意义。这里展示每日中位数与 60 天基线；缺失的日期不补点、不连线。"
        case .sleep:
            return "睡眠时长来自 Apple Watch 的睡眠阶段记录。缺失的日期不补点、不连线；参考时长只是一个通用参考，不是你的个人目标。"
        }
    }
}

struct HRVDetailView: View {
    var body: some View {
        HealthMetricDetailScreen(kind: .hrv)
    }
}

struct RestingHeartRateDetailView: View {
    var body: some View {
        HealthMetricDetailScreen(kind: .restingHeartRate)
    }
}

struct SleepDetailView: View {
    var body: some View {
        HealthMetricDetailScreen(kind: .sleep)
    }
}

private struct HealthMetricDetailScreen: View {
    @EnvironmentObject private var model: InraAppModel
    let kind: HealthMetricDetailKind
    @State private var range: TrendRange = .month
    @State private var showMethod = false

    private var assessment: RecoveryAssessment { model.recovery }

    private var allPoints: [TrendPoint] {
        switch kind {
        case .hrv: return model.trendData.hrvRollingMedian
        case .restingHeartRate: return model.trendData.restingHR
        case .sleep: return model.trendData.sleepHours
        }
    }

    private var points: [TrendPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
        return allPoints.filter { $0.date >= start }
    }

    private var baseline: Double? {
        switch kind {
        case .hrv: return assessment.hrvBaselineMedian
        case .restingHeartRate: return assessment.restingHRBaseline
        case .sleep: return nil
        }
    }

    private var primaryValue: String {
        switch kind {
        case .hrv:
            return assessment.hrvRecentMedian.map { String(format: "%.1f", $0) } ?? "—"
        case .restingHeartRate:
            return InraFormat.bpm(assessment.restingHR)
        case .sleep:
            return assessment.lastNightSleepSeconds.map { String(format: "%.1f", $0 / 3600) } ?? "—"
        }
    }

    private var primaryUnit: String {
        switch kind {
        case .hrv: return "ms"
        case .restingHeartRate: return "次/分"
        case .sleep: return "小时"
        }
    }

    private var primaryCaption: String {
        switch kind {
        case .hrv: return "近 7 天中位数"
        case .restingHeartRate: return "最近一次读数"
        case .sleep: return "昨夜睡眠"
        }
    }

    private var status: String? {
        switch kind {
        case .hrv:
            if assessment.hrvBelowBaselineStreak >= 2 { return "低于个人基线" }
            return assessment.hrvPosition == .insufficient ? nil : assessment.hrvPosition.label
        case .restingHeartRate:
            return assessment.restingHRPosition == .insufficient ? nil : assessment.restingHRPosition.label
        case .sleep:
            return nil
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                chartCard
                insightCard
                detailCard
                methodCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Label(kind.title, systemImage: kind.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("更新于 \(updatedTimeText)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(primaryValue)
                        .font(.system(size: 54, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraText)
                    Text(primaryUnit)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    Spacer(minLength: 8)
                    if let status {
                        Text(status)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.inraSecondaryText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.inraField, in: Capsule())
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(primaryCaption)
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                    if let relationLine {
                        Text("·")
                            .font(.footnote)
                            .foregroundStyle(Color.inraTertiaryText)
                        Text(relationLine)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inraText)
                            .lineLimit(2)
                    }
                }
            }
        }
    }

    private var updatedTimeText: String {
        guard let date = trustUpdatedDate else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    private var trustUpdatedDate: Date? {
        switch kind {
        case .hrv: return model.health.hrv?.date
        case .restingHeartRate: return model.health.restingHeartRate?.date
        case .sleep: return model.healthUpdatedAt
        }
    }

    private var trustFacts: [InraTrustFact] {
        let today = Calendar.current.startOfDay(for: Date())
        let recentStart = Calendar.current.date(byAdding: .day, value: -6, to: today) ?? today
        let recentCount = allPoints.filter { $0.date >= recentStart }.count
        switch kind {
        case .hrv:
            let missing = max(0, 7 - assessment.hrvRecentDays)
            return [
                InraTrustFact(label: "近 7 天", value: "\(assessment.hrvRecentDays)/7 天有效"),
                InraTrustFact(label: "基线", value: "\(assessment.hrvBaselineDays) 天有效"),
                InraTrustFact(label: "缺失", value: missing == 0 ? "无" : "\(missing) 天"),
            ]
        case .restingHeartRate:
            let missing = max(0, 7 - recentCount)
            return [
                InraTrustFact(label: "近 7 天", value: "\(recentCount)/7 天有效"),
                InraTrustFact(label: "基线", value: "\(assessment.restingHRBaselineDays) 天有效"),
                InraTrustFact(label: "缺失", value: missing == 0 ? "无" : "\(missing) 天"),
            ]
        case .sleep:
            return [
                InraTrustFact(label: "近 7 天", value: "\(recentCount)/7 晚有数据"),
                InraTrustFact(label: "缺失", value: recentCount >= 7 ? "无" : "\(7 - recentCount) 晚"),
            ]
        }
    }

    private var relationLine: String? {
        switch kind {
        case .hrv:
            guard let ratio = assessment.hrvRatio,
                  assessment.hrvPosition != .insufficient else { return nil }
            return String(format: "较 60 天基线 %+.0f%%", (ratio - 1) * 100)
        case .restingHeartRate:
            return assessment.restingHRDelta.map {
                String(format: "较 60 天基线 %+.1f 次/分", $0)
            }
        case .sleep:
            return String(format: "参考时长 %.0f 小时", assessment.sleepReferenceHours)
        }
    }

    private var insightCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: "lightbulb.max.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Text("这意味着什么")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                }
                Text(insightText)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var insightText: String {
        switch kind {
        case .hrv:
            if assessment.hrvBelowBaselineStreak >= 2 {
                return "近 7 天中位数已连续 \(assessment.hrvBelowBaselineStreak) 天低于个人基线。先观察恢复、睡眠和主观疲劳，训练安排可以保守一些；这不是医疗诊断。"
            }
            if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
                let direction = ratio >= 1 ? "高" : "低"
                return "近 7 天中位数比 60 天基线\(direction) \(String(format: "%.0f", abs(ratio - 1) * 100))%。HRV 更适合和自己的基线比较，单日波动不必过度解读。"
            }
            return "还需要更多连续天数，才能判断相对于个人基线的位置。"
        case .restingHeartRate:
            if let delta = assessment.restingHRDelta {
                let direction = delta >= 0 ? "高" : "低"
                return "近期静息心率比 60 天基线\(direction) \(String(format: "%.1f", abs(delta))) 次/分。持续变化更值得关注，单次读数可能受睡眠、压力和训练影响。"
            }
            return "还需要更多连续天数，才能判断相对于个人基线的位置。"
        case .sleep:
            return "昨夜睡眠 \(primaryValue) 小时，通用参考时长约 \(String(format: "%.0f", assessment.sleepReferenceHours)) 小时。它只是参考，不是你的个人目标。"
        }
    }

    private var detailCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("明细")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                detailRows
            }
        }
    }

    private var methodCard: some View {
        InraCard {
            DisclosureGroup(isExpanded: $showMethod) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(kind.explanation)
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    InraTrustStrip(
                        source: "Apple 健康",
                        updatedAt: trustUpdatedDate.map(InraFormat.shortDate),
                        facts: trustFacts,
                        badge: model.healthIsShowingCachedSnapshot ? "含快照值" : nil
                    )
                }
                .padding(.top, 8)
            } label: {
                Label("计算口径与数据说明", systemImage: "doc.text.magnifyingglass")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.inraText)
            }
            .tint(Color.inraSecondaryText)
        }
    }

    @ViewBuilder
    private var detailRows: some View {
        switch kind {
        case .hrv:
            ModuleDetailRow(
                title: "个人基线区间",
                value: assessment.hrvBaselineRange.map {
                    String(format: "%.1f–%.1f ms", $0.lowerBound, $0.upperBound)
                } ?? "—"
            )
            ModuleDetailRow(
                title: "近期 vs 基线",
                value: {
                    if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
                        return String(format: "%+.0f%%", (ratio - 1) * 100)
                    }
                    return "—"
                }()
            )
            ModuleDetailRow(
                title: "低于基线",
                value: assessment.hrvBaselineRange == nil
                    ? "—"
                    : (assessment.hrvBelowBaselineStreak > 0 ? "连续 \(assessment.hrvBelowBaselineStreak) 天" : "未出现")
            )
            ModuleDetailRow(
                title: "有效日",
                value: "近 7 天 \(assessment.hrvRecentDays) 天 · 基线 \(assessment.hrvBaselineDays) 天"
            )
            ModuleDetailRow(
                title: "最近一次读数",
                value: model.health.hrv.map { "\(String(format: "%.1f", $0.value)) ms · \(InraFormat.shortDate($0.date))" } ?? "—"
            )
        case .restingHeartRate:
            ModuleDetailRow(
                title: "60 天基线",
                value: assessment.restingHRBaseline.map { String(format: "%.1f 次/分", $0) } ?? "—"
            )
            ModuleDetailRow(
                title: "较基线",
                value: assessment.restingHRDelta.map { String(format: "%+.1f 次/分", $0) } ?? "—"
            )
            ModuleDetailRow(title: "基线有效日", value: "\(assessment.restingHRBaselineDays) 天")
            ModuleDetailRow(
                title: "最近一次读数",
                value: model.health.restingHeartRate.map { "\(InraFormat.bpm($0.value)) 次/分 · \(InraFormat.shortDate($0.date))" } ?? "—"
            )
        case .sleep:
            ModuleDetailRow(
                title: "昨夜睡眠",
                value: assessment.lastNightSleepSeconds.map { "\(Int(($0 / 60).rounded())) 分钟" } ?? "—"
            )
            ModuleDetailRow(
                title: "起床时间",
                value: assessment.wakeTime.map { $0.formatted(date: .omitted, time: .shortened) } ?? "—"
            )
            ModuleDetailRow(
                title: "参考时长",
                value: "\(String(format: "%.0f", assessment.sleepReferenceHours)) 小时"
            )
        }
    }

    private var chartCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                InraSectionTitle(title: "\(kind.title)趋势")
                Picker("范围", selection: $range) {
                    ForEach(TrendRange.allCases) { range in
                        Text(range.title).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                if points.isEmpty {
                    Text("这段时间还没有数据。可以切换更长的范围，或等待下一次 Apple 健康同步。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    chart
                        .frame(height: 190)
                }
            }
        }
    }

    @ViewBuilder
    private var chart: some View {
        if kind == .sleep {
            TrendSleepChart(points: points, range: range, valueFormat: "%.1f", unit: "小时")
                .accessibilityLabel("睡眠时长趋势，\(points.count) 天有数据")
        } else {
            TrendLineChart(
                points: points,
                baseline: baseline,
                color: Color.accentColor,
                range: range,
                baselineRange: kind == .hrv ? assessment.hrvBaselineRange : nil,
                valueFormat: kind == .restingHeartRate ? "%.0f" : "%.1f",
                unit: kind == .hrv ? "ms" : (kind == .restingHeartRate ? "次/分" : "小时"),
                baselineLabel: "60 天基线"
            )
                .accessibilityLabel("\(kind.title)趋势，\(points.count) 天有数据")
        }
    }
}

// MARK: - Morning check-in

struct MorningCheckInDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showSheet = false
    @State private var showDetails = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let checkIn = model.todayCheckIn {
                    InraCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(alignment: .firstTextBaseline) {
                                Text("今日晨间感受")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Spacer(minLength: 8)
                                Text("更新于 \(timeText(checkIn.updatedAt))")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            CheckInDetailValueRow(title: "精力", value: checkIn.energy)
                            CheckInDetailValueRow(title: "疲劳", value: checkIn.fatigue)
                            CheckInDetailValueRow(title: "酸痛", value: checkIn.soreness)
                            CheckInDetailValueRow(title: "压力", value: checkIn.stress)
                        }
                    }
                    Button {
                        showSheet = true
                    } label: {
                        Label("修改晨间感受", systemImage: "square.and.pencil")
                    }
                    .buttonStyle(InraGradientButtonStyle())
                } else {
                    InraCard {
                        VStack(alignment: .leading, spacing: 10) {
                            InraSectionTitle(title: "晨间打卡", caption: "还没有记录")
                            Text("凭第一感觉记录今天的起点，没有对错，也可以跳过。")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Button {
                        showSheet = true
                    } label: {
                        Label("记录晨间感受", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(InraGradientButtonStyle())
                }

                InraCard {
                    DisclosureGroup(isExpanded: $showDetails) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("晨间感受只会影响恢复估算中的「晨间感受」一项（15%）与疲劳估算中的「晨间疲劳」一项；保存打卡不会改动 Apple 健康里的任何数据。")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            InraTrustStrip(
                                source: "本机记录 · 晨间打卡",
                                updatedAt: model.todayCheckIn.map { InraFormat.shortDate($0.updatedAt) },
                                facts: [
                                    InraTrustFact(label: "类型", value: "主观记录"),
                                    InraTrustFact(label: "用途", value: "恢复与疲劳估算"),
                                ],
                                badge: "手动"
                            )
                        }
                        .padding(.top, 8)
                    } label: {
                        Label("数据说明", systemImage: "doc.text.magnifyingglass")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                    }
                    .tint(Color.inraSecondaryText)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("晨间感受")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showSheet) {
            MorningCheckInSheet(prefill: model.todayCheckIn)
                .environmentObject(model)
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

private struct CheckInDetailValueRow: View {
    let title: String
    let value: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.inraText)
                Spacer(minLength: 8)
                Text("\(value) / 5")
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraSecondaryText)
            }
            ProgressView(value: Double(value), total: 5)
                .tint(Color.accentColor)
        }
    }
}

// MARK: - Steps

struct StepsDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showDetails = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Label(model.healthIsShowingCachedSnapshot ? "步数快照" : "今日步数", systemImage: "figure.walk")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            Text("更新于 \(updatedTimeText)")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(model.health.stepsToday.map { Int($0.rounded()).formatted() } ?? "—")
                                .font(.system(size: 52, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                                .minimumScaleFactor(0.6)
                                .lineLimit(1)
                            Text("步")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                }

                InraCard {
                    DisclosureGroup(isExpanded: $showDetails) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("今天的步数是身体电量当前估算的消耗项之一，会与清醒时长、今日 TSS 一起作用。Inra 目前只读取今天累计的步数，不补造历史趋势。")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            InraTrustStrip(
                                source: "Apple 健康",
                                updatedAt: model.healthUpdatedAt.map(InraFormat.shortDate),
                                facts: [
                                    InraTrustFact(label: "口径", value: "今天累计"),
                                    InraTrustFact(label: "历史", value: "不补造趋势"),
                                ],
                                badge: model.healthIsShowingCachedSnapshot ? "快照" : nil
                            )
                        }
                        .padding(.top, 8)
                    } label: {
                        Label("数据说明", systemImage: "doc.text.magnifyingglass")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                    }
                    .tint(Color.inraSecondaryText)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("今日步数")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var updatedTimeText: String {
        guard let date = model.healthUpdatedAt else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Apple健身

struct AppleWorkoutDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showDetails = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let workout = model.health.latestWorkout {
                    InraCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(alignment: .firstTextBaseline) {
                                Label("Apple 健身", systemImage: "figure.highintensity.intervaltraining")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Spacer(minLength: 8)
                                Text("开始于 \(InraFormat.shortDate(workout.start))")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Text(workout.title)
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                                .fixedSize(horizontal: false, vertical: true)
                            ModuleDetailRow(title: "时长", value: InraFormat.compactDuration(workout.durationSec))
                            ModuleDetailRow(
                                title: "活动热量",
                                value: workout.calories.map { "\(Int($0.rounded())) kcal" } ?? "—"
                            )
                        }
                    }
                } else {
                    CapacityEmptyDetailCard(message: "还没有 Apple 健身训练。Apple Watch 或其他 App 写入 Apple 健康的训练，最近一次会显示在这里。")
                }

                InraCard {
                    DisclosureGroup(isExpanded: $showDetails) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("这里显示 Apple 健康里最近的一次训练。Inra 只读取并展示这条记录，不会修改 Apple 健康里的原始数据。")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            InraTrustStrip(
                                source: "Apple 健康",
                                updatedAt: model.health.latestWorkout.map { InraFormat.shortDate($0.start) },
                                facts: [
                                    InraTrustFact(label: "范围", value: "最近一次训练"),
                                    InraTrustFact(label: "口径", value: "阅读并展示原记录"),
                                ]
                            )
                        }
                        .padding(.top, 8)
                    } label: {
                        Label("数据说明", systemImage: "doc.text.magnifyingglass")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                    }
                    .tint(Color.inraSecondaryText)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("Apple 健身")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Capacity detail pages

struct CyclingCapacityDetailView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        let rides = model.rides
        let recent = inraRecentRides(rides)
        let totalDistance = rides.compactMap(\.distanceM).reduce(0, +)
        let totalDuration = rides.compactMap(\.durationSec).reduce(0, +)
        let recentTSS = recent.compactMap(\.tss).reduce(0, +)
        let longest = rides.compactMap(\.distanceM).max()
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("累计里程")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(String(format: "%.1f", totalDistance / 1000.0))
                                .font(.system(size: 52, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("km")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Text("已同步 \(rides.count) 次骑行")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        InraSectionTitle(title: "训练累积", caption: "已同步骑行汇总")
                        ModuleDetailRow(title: "累计时间", value: InraFormat.compactDuration(totalDuration))
                        ModuleDetailRow(title: "最近 7 天负荷", value: "\(Int(recentTSS.rounded())) TSS")
                        ModuleDetailRow(title: "单次最长", value: InraFormat.distance(longest))
                        ModuleDetailRow(title: "最近 7 天骑行", value: "\(recent.count) 次")
                    }
                }

                if rides.isEmpty {
                    CapacityEmptyDetailCard(message: "还没有足够的骑行。在 iGPSPORT 同步骑行后，这里会出现你的体能轮廓。")
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("体能的轮廓")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("这里先汇总已同步骑行里的里程、时长、TSS 和功率。FTP、峰值功率曲线以及 CTL / ATL / TSB，会在后续版本里用更完整的骑行历史来计算。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("骑行体能")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct RecentRidesCountDetailView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        let recent = inraRecentRides(model.rides)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("最近 7 天骑行")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(recent.count)")
                                .font(.system(size: 52, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("次")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Text("最近 7 天已同步的骑行次数")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
                if recent.isEmpty {
                    CapacityEmptyDetailCard(message: "最近 7 天还没有已同步的骑行。")
                } else {
                    CapacityRideListCard(
                        title: "最近 7 天",
                        caption: "点按查看每次骑行详情",
                        rides: recent,
                        value: { ride in InraFormat.compactDuration(ride.durationSec) }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("最近 7 天骑行")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct RecentDistanceDetailView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        let recent = inraRecentRides(model.rides)
        let distance = recent.compactMap(\.distanceM).reduce(0, +)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("最近 7 天里程")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", distance / 1000.0))
                                .font(.system(size: 52, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("km")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Text("最近 7 天已同步骑行累计")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
                if recent.isEmpty {
                    CapacityEmptyDetailCard(message: "最近 7 天还没有已同步的骑行。")
                } else {
                    CapacityRideListCard(
                        title: "里程明细",
                        caption: "最近 7 天已同步骑行",
                        rides: recent,
                        value: { ride in InraFormat.distance(ride.distanceM) }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("最近 7 天里程")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BestAveragePowerDetailView: View {
    @EnvironmentObject private var model: InraAppModel

    private var sortedRides: [RideSummary] {
        model.rides
            .filter { $0.avgPower != nil }
            .sorted { ($0.avgPower ?? 0) > ($1.avgPower ?? 0) }
    }

    var body: some View {
        let top = sortedRides.first
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("最高平均功率")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        Text(InraFormat.watts(top?.avgPower))
                            .font(.system(size: 52, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                        if let top {
                            Text("\(top.displayTitle) · \(InraFormat.shortDate(top.startAt))")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Text("已同步骑行中的单次最高值")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
                if sortedRides.isEmpty {
                    CapacityEmptyDetailCard(message: "已同步的骑行里还没有平均功率数据。")
                } else {
                    CapacityRideListCard(
                        title: "平均功率排行",
                        caption: "按平均功率从高到低",
                        rides: Array(sortedRides.prefix(5)),
                        value: { ride in InraFormat.watts(ride.avgPower) }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("最高平均功率")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BestNormalizedPowerDetailView: View {
    @EnvironmentObject private var model: InraAppModel

    private var sortedRides: [RideSummary] {
        model.rides
            .filter { $0.normalizedPower != nil }
            .sorted { ($0.normalizedPower ?? 0) > ($1.normalizedPower ?? 0) }
    }

    var body: some View {
        let top = sortedRides.first
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("最高标准化功率")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        Text(InraFormat.watts(top?.normalizedPower))
                            .font(.system(size: 52, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                        if let top {
                            Text("\(top.displayTitle) · \(InraFormat.shortDate(top.startAt))")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Text("已同步骑行中的单次最高值")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
                if sortedRides.isEmpty {
                    CapacityEmptyDetailCard(message: "已同步的骑行里还没有标准化功率数据。")
                } else {
                    CapacityRideListCard(
                        title: "标准化功率排行",
                        caption: "按标准化功率从高到低",
                        rides: Array(sortedRides.prefix(5)),
                        value: { ride in InraFormat.watts(ride.normalizedPower) }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("最高标准化功率")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - CTL / ATL / Form detail

struct TrainingLoadModelDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    let focus: SummaryModuleKind
    @State private var showUnderstanding = false

    private var analytics: TrainingLoadAnalytics {
        TrainingLoadAnalytics.compute(
            rides: model.rides,
            now: Date(),
            formDisplay: model.trainingLoadFormDisplay
        )
    }

    private var title: String {
        switch focus {
        case .trainingLoad: return "体能"
        case .fatigue: return "疲劳"
        default: return "状态"
        }
    }

    private var shortName: String {
        switch focus {
        case .trainingLoad: return "CTL"
        case .fatigue: return "ATL"
        default: return analytics.isPercent ? "Form" : "TSB"
        }
    }

    private var explanation: String {
        switch focus {
        case .trainingLoad:
            return "体能（CTL）是每日训练负荷的 42 天指数加权平均，反映长期训练基础。它变化慢，适合看趋势，不适合判断今天恢复得怎样。"
        case .fatigue:
            return "疲劳（ATL）是每日训练负荷的 7 天指数加权平均，反映近期训练压力。它变化快，疲劳高时不应只看长期体能。"
        default:
            return "状态有两种表示：绝对值 TSB = 体能 − 疲劳；百分比 Form% =（体能 − 疲劳）÷ 体能 × 100。两者描述的是同一个训练负荷平衡，但体能较低时百分比波动更明显，可以在体能设置中选择适合自己的显示方式。"
        }
    }

    private var value: String {
        guard analytics.hasEnoughHistory, let latest = analytics.latest else { return "—" }
        switch focus {
        case .trainingLoad: return String(format: "%.0f", latest.ctl)
        case .fatigue: return String(format: "%.0f", latest.atl)
        default: return trainingLoadFormText(analytics.currentFormValue, display: analytics.formDisplay)
        }
    }

    private var detail: String {
        switch focus {
        case .trainingLoad:
            return "42 天 · 长期训练积累"
        case .fatigue:
            return "7 天 · 近期训练压力"
        default:
            return analytics.isPercent
                ? "（体能 − 疲劳）÷ 体能 · Form%"
                : "体能 − 疲劳 · TSB"
        }
    }

    var body: some View {
        let analytics = self.analytics
        let latest = analytics.latest
        let points = Array(analytics.points.suffix(42))

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(title)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            Text("更新于 \(updatedTimeText(latest))")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(value)
                                .font(.system(size: 56, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text(shortName)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color.inraSecondaryText)
                            Spacer(minLength: 8)
                            Text(analytics.status.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(analytics.status.tint)
                        }
                    }
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 11) {
                        ModuleDetailRow(title: "体能 CTL", value: latest.map { String(format: "%.1f", $0.ctl) } ?? "—")
                        ModuleDetailRow(title: "疲劳 ATL", value: latest.map { String(format: "%.1f", $0.atl) } ?? "—")
                        ModuleDetailRow(title: "状态 TSB", value: latest.map { String(format: "%.1f", $0.tsb) } ?? "—")
                        ModuleDetailRow(title: "Form %", value: latest.map { String(format: "%.1f%%", $0.formPercent) } ?? "—")
                        ModuleDetailRow(title: "坡度", value: latest.map { String(format: "%.2f", $0.rampRate) } ?? "—")
                    }
                }

                if analytics.hasEnoughHistory, points.count >= 2 {
                    InraCard {
                        VStack(alignment: .leading, spacing: 10) {
                            InraSectionTitle(title: "近 42 天趋势")
                            TrainingLoadChart(
                                points: points,
                                series: chartSeries(points),
                                yDomain: chartDomain(points),
                                labelDigits: focus == .trainingLoad ? 0 : 0,
                                showsZeroLine: true,
                                height: 128,
                                tickSuffix: focus == .form && analytics.isPercent ? "%" : "",
                                zones: focus == .form ? TrainingLoadAnalytics.formZoneBands : []
                            )
                        }
                    }
                }

                InraCard {
                    DisclosureGroup(isExpanded: $showUnderstanding) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(explanation)
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(analytics.status.detail)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(analytics.status.tint)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("只使用已同步骑行中的 TSS；至少需要 14 天、3 次带 TSS 的骑行。")
                                .font(.caption)
                                .foregroundStyle(Color.inraTertiaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            InraTrustStrip(
                                source: "Inra 训练负荷模型",
                                updatedAt: latest.map { InraFormat.shortDate($0.date) },
                                facts: [
                                    InraTrustFact(label: "带 TSS 骑行", value: "\(analytics.tssRideCount) 次"),
                                    InraTrustFact(label: "同步骑行", value: "\(analytics.totalRideCount) 次"),
                                    InraTrustFact(label: "窗口", value: "42 天"),
                                ],
                                badge: analytics.hasEnoughHistory ? analytics.status.title : "数据积累中"
                            )
                        }
                        .padding(.top, 8)
                    } label: {
                        Label("怎么理解", systemImage: "doc.text.magnifyingglass")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                    }
                    .tint(Color.inraSecondaryText)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func updatedTimeText(_ latest: TrainingLoadPoint?) -> String {
        guard let date = latest?.date else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    private func chartSeries(_ points: [TrainingLoadPoint]) -> [TrainingLoadSeries] {
        switch focus {
        case .trainingLoad:
            return [TrainingLoadSeries(id: "ctl", title: "体能", values: points.map(\.ctl), color: TrainingLoadPalette.fitness, fillOpacity: 0.12)]
        case .fatigue:
            return [TrainingLoadSeries(id: "atl", title: "疲劳", values: points.map(\.atl), color: TrainingLoadPalette.fatigue, fillOpacity: 0.14)]
        default:
            return [TrainingLoadSeries(id: "form", title: "状态", values: points.map { analytics.formValue(for: $0) }, color: Color.inraText.opacity(0.88), fillOpacity: 0)]
        }
    }

    private func chartDomain(_ points: [TrainingLoadPoint]) -> ClosedRange<Double> {
        let values: [Double]
        switch focus {
        case .trainingLoad: values = points.map(\.ctl)
        case .fatigue: values = points.map(\.atl)
        default: values = points.map { analytics.formValue(for: $0) }
        }
        if focus == .form { return trainingLoadFormDomain(values, display: analytics.formDisplay) }
        let grid: Double = focus == .trainingLoad ? 5 : 10
        let minimum = values.min() ?? 0
        let maximum = values.max() ?? 1
        var low = floor(minimum / grid) * grid
        var high = ceil(maximum / grid) * grid
        low = min(low, 0)
        high = max(high, 0)
        if high <= low { high = low + grid }
        return low...high
    }
}

// MARK: - Training load settings

struct TrainingLoadSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    private var displayBinding: Binding<TrainingLoadFormDisplay> {
        Binding(
            get: { model.trainingLoadFormDisplay },
            set: { model.setTrainingLoadFormDisplay($0) }
        )
    }

    private var analysisBinding: Binding<Bool> {
        Binding(
            get: { model.trainingAnalysisEnabled },
            set: { model.setTrainingAnalysisEnabled($0) }
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                InraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("状态显示")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Picker("状态显示", selection: displayBinding) {
                            ForEach(TrainingLoadFormDisplay.allCases) { display in
                                Text(display.name).tag(display)
                            }
                        }
                        .pickerStyle(.segmented)

                        Text(model.trainingLoadFormDisplay.fullName)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.inraText)
                        Text(model.trainingLoadFormDisplay.subtitle)
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 12) {
                            Text("体能分析")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            Toggle("", isOn: analysisBinding)
                                .labelsHidden()
                                .tint(Color.accentColor)
                        }

                        Text(model.trainingAnalysisEnabled
                             ? "已开启。AI 分析还没有接入，目前不会生成请求；接入后也只会在你主动触发时使用。"
                             : "当前关闭。开启后可在后续版本中使用 AI 体能分析；现在不会向任何外部服务发送数据。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("模型原理")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)

                        VStack(alignment: .leading, spacing: 9) {
                            principleRow(
                                color: Color.inraSecondaryText,
                                name: "TSS",
                                detail: "每次骑行写入的训练负荷分数，是所有计算的基础。"
                            )
                            principleRow(
                                color: TrainingLoadPalette.fitness,
                                name: "体能 CTL",
                                detail: "42 天指数加权平均的训练负荷，代表长期积累。"
                            )
                            principleRow(
                                color: TrainingLoadPalette.fatigue,
                                name: "疲劳 ATL",
                                detail: "7 天指数加权平均的训练负荷，代表近期压力。"
                            )
                            principleRow(
                                color: Color.inraText,
                                name: "状态 TSB / Form%",
                                detail: "体能 − 疲劳；或这个差值占体能的比例。"
                            )
                            principleRow(
                                color: TrainingLoadPalette.ramp,
                                name: "坡度",
                                detail: "体能近 7 天每天的平均变化。"
                            )
                        }

                        VStack(alignment: .leading, spacing: 7) {
                            formulaRow(
                                "体能 CTL",
                                color: TrainingLoadPalette.fitness,
                                rest: "(n) = CTL(n−1) + (TSS(n) − CTL(n−1)) × (1 − e^(−1/42))"
                            )
                            formulaRow(
                                "疲劳 ATL",
                                color: TrainingLoadPalette.fatigue,
                                rest: "(n) = ATL(n−1) + (TSS(n) − ATL(n−1)) × (1 − e^(−1/7))"
                            )
                            formulaRow(
                                "状态 TSB",
                                color: Color.inraText,
                                rest: "= CTL − ATL"
                            )
                            formulaRow(
                                "Form%",
                                color: Color.inraText,
                                rest: "= (CTL − ATL) ÷ CTL × 100"
                            )
                            formulaRow(
                                "坡度",
                                color: TrainingLoadPalette.ramp,
                                rest: "= (CTL(n) − CTL(n−7)) ÷ 7"
                            )
                        }

                        Text("状态分区目前没有统一的生理学阈值。这里采用 Joe Friel（2015）给出的绝对 TSB 分区：低于 −30 为负荷偏高区，−30 到 −10 为适宜，−10 到 +5 为平衡，+5 到 +25 为有余力，高于 +25 为减量期。分区只是训练负荷参考，不是疾病风险诊断；个体差异很大，应结合自己的感受调整。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                InraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("参考文献与研究")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)

                        reference(
                            "Banister EW, Calvert TW, Savage MV, Bach T. A systems model of training for athletic performance. Australian Journal of Sports Medicine. 1975;7:57–61."
                        )
                        reference(
                            "Morton RH, Fitz-Clarke JR, Banister EW. Modeling human performance in running. Journal of Applied Physiology. 1990;69(3):1171–1177.",
                            linkTitle: "DOI",
                            url: "https://doi.org/10.1152/jappl.1990.69.3.1171"
                        )
                        reference(
                            "Hellard P, et al. Assessing the limitations of the Banister model in monitoring training. Journal of Sports Sciences. 2006;24(5):509–520.",
                            linkTitle: "PubMed",
                            url: "https://pubmed.ncbi.nlm.nih.gov/16608765/"
                        )
                        reference(
                            "Allen H, Coggan A. Training and Racing with a Power Meter. 3rd ed. VeloPress; 2019."
                        )
                        reference(
                            "Friel J. Managing Training Using TSB. 2015.",
                            linkTitle: "查看原文",
                            url: "https://joefrieltraining.com/managing-training-using-tsb/"
                        )
                        reference(
                            "Friel J. The CTL Ramp Rate. 2015.",
                            linkTitle: "查看原文",
                            url: "https://joefrieltraining.com/the-ctl-ramp-rate/"
                        )
                        reference(
                            "Impellizzeri FM, et al. Acute:Chronic Workload Ratio: Conceptual Issues and Fundamental Pitfalls. International Journal of Sports Physiology and Performance. 2020;15(6):907–913.",
                            linkTitle: "PubMed",
                            url: "https://pubmed.ncbi.nlm.nih.gov/32502973/"
                        )
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 42)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("体能设置")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func principleRow(color: Color, name: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                Text(name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(color)
            }
            Text(detail)
                .font(.footnote)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func formulaRow(_ label: String, color: Color, rest: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(label)
                .fontWeight(.semibold)
                .foregroundStyle(color)
                .fixedSize(horizontal: true, vertical: false)
            Text(rest)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
    }

    private func reference(_ citation: String, linkTitle: String? = nil, url: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(citation)
                .font(.system(size: 12.5))
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let linkTitle, let url, let destination = URL(string: url) {
                Link(destination: destination) {
                    Text(linkTitle)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }
}
