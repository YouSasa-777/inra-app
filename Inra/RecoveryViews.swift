import Foundation
import SwiftUI

enum TrendRange: Int, CaseIterable, Identifiable {
    case week = 7
    case fortnight = 14
    case month = 30
    case quarter = 90

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .week: return "7 天"
        case .fortnight: return "14 天"
        case .month: return "30 天"
        case .quarter: return "90 天"
        }
    }
}

// MARK: - Today hero

struct RecoveryHeroCard: View {
    @EnvironmentObject private var model: InraAppModel
    let showsDetailLink: Bool

    init(showsDetailLink: Bool = true) {
        self.showsDetailLink = showsDetailLink
    }

    var body: some View {
        let assessment = model.recovery
        InraHeroCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("内在天气")
                        .font(.inraSystem(size: 15, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.72))
                    Spacer(minLength: 8)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(confidenceColor(assessment.confidence))
                            .frame(width: 6, height: 6)
                        Text(assessment.confidence.label)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Color.white.opacity(0.6))
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(assessment.recoveryScore.map(String.init) ?? "—")
                        .font(.inraSystem(size: 64, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .tracking(-2)
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("恢复")
                            .font(.inraSystem(size: 13, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.55))
                        Text(assessment.recoveryLabel)
                            .font(.inraSystem(size: 21, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("身体电量")
                            .font(.inraSystem(size: 11, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.5))
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(batteryValueText)
                                .font(.inraSystem(size: 28, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.white)
                                .contentTransition(.numericText())
                            Text("/ 100")
                                .font(.inraSystem(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.45))
                        }
                        Text("实验性估算")
                            .font(.inraSystem(size: 10, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.38))
                    }
                }
                .padding(.top, 8)

                Text(assessment.guidance)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(3)
                    .padding(.top, 6)

                Rectangle()
                    .fill(Color.white.opacity(0.13))
                    .frame(height: 0.7)
                    .padding(.top, 16)
                    .padding(.bottom, 14)

                HStack(alignment: .top, spacing: 12) {
                    heroMetric(title: "HRV 与基线", value: hrvValueText, unit: hrvUnitText)
                    heroDivider
                    heroMetric(title: "静息心率", value: InraFormat.bpm(assessment.restingHR), unit: "次/分")
                    heroDivider
                    heroMetric(title: "昨夜睡眠", value: sleepText, unit: "")
                }

                if showsDetailLink {
                    NavigationLink {
                        RecoveryDetailView()
                    } label: {
                        HStack {
                            Text("为什么是这个分数？")
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.inraSystem(size: 11, weight: .semibold))
                        }
                        .font(.inraSystem(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .padding(.top, 16)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var heroDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 0.6, height: 34)
            .padding(.top, 4)
    }

    private func heroMetric(title: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.inraSystem(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.50))
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.inraSystem(size: 21, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.inraSystem(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.46))
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var batteryValueText: String {
        if let current = model.recovery.bodyBatteryCurrent { return "\(current)" }
        if let morning = model.recovery.bodyBatteryMorning { return "\(morning)" }
        return "—"
    }

    private var hrvValueText: String {
        let assessment = model.recovery
        if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
            return String(format: "%+.0f%%", (ratio - 1) * 100)
        }
        if let median = assessment.hrvRecentMedian {
            return String(format: "%.1f", median)
        }
        return "—"
    }

    private var hrvUnitText: String {
        let assessment = model.recovery
        if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
            return "较基线"
        }
        return assessment.hrvRecentMedian == nil ? "" : "ms"
    }

    private var sleepText: String {
        guard let seconds = model.recovery.lastNightSleepSeconds, seconds > 0 else { return "—" }
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    private func confidenceColor(_ confidence: RecoveryConfidence) -> Color {
        switch confidence {
        case .high: return Color(red: 0.52, green: 0.9, blue: 0.72)
        case .medium: return Color.white.opacity(0.72)
        case .low: return Color(red: 1.0, green: 0.72, blue: 0.4)
        case .insufficient: return Color.white.opacity(0.36)
        }
    }
}

// MARK: - Morning check-in

struct MorningCheckInCard: View {
    @EnvironmentObject private var model: InraAppModel
    let open: () -> Void

    var body: some View {
        if let checkIn = model.todayCheckIn {
            InraCard {
                HStack(alignment: .center, spacing: 12) {
                    iconTile
                    VStack(alignment: .leading, spacing: 3) {
                        Text("晨间感受已记录")
                            .font(.inraSystem(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("精力 \(checkIn.energy) · 疲劳 \(checkIn.fatigue) · 酸痛 \(checkIn.soreness) · 压力 \(checkIn.stress)")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    Button("修改") { open() }
                        .font(.inraSystem(size: 14, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
        } else {
            Button(action: open) {
                InraCard {
                    HStack(alignment: .center, spacing: 12) {
                        iconTile
                        VStack(alignment: .leading, spacing: 3) {
                            Text("记录晨间感受")
                                .font(.inraSystem(size: 17, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Text("15 秒 · 精力、疲劳、酸痛、压力")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.inraSystem(size: 12, weight: .semibold))
                            .foregroundStyle(Color.inraTertiaryText)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var iconTile: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.accentColor.opacity(0.12))
                .frame(width: 42, height: 42)
            Image(systemName: "sun.horizon.fill")
                .font(.inraSystem(size: 17, weight: .medium))
                .foregroundStyle(Color.accentColor)
        }
        .accessibilityHidden(true)
    }
}

struct MorningCheckInSheet: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.dismiss) private var dismiss
    @State private var energy: Int
    @State private var fatigue: Int
    @State private var soreness: Int
    @State private var stress: Int

    init(prefill: DailyCheckIn?) {
        _energy = State(initialValue: prefill?.energy ?? 3)
        _fatigue = State(initialValue: prefill?.fatigue ?? 3)
        _soreness = State(initialValue: prefill?.soreness ?? 3)
        _stress = State(initialValue: prefill?.stress ?? 3)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("凭第一感觉选就好，不用想太久。感受没有好坏，它只是今天的起点。")
                        .font(.subheadline)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    CheckInRatingRow(title: "精力", hint: "现在的精神有多足", lowLabel: "很低", highLabel: "充沛", selection: $energy)
                    CheckInRatingRow(title: "疲劳", hint: "身体有多累", lowLabel: "没有", highLabel: "很重", selection: $fatigue)
                    CheckInRatingRow(title: "酸痛", hint: "肌肉或关节有多酸痛", lowLabel: "没有", highLabel: "很重", selection: $soreness)
                    CheckInRatingRow(title: "压力", hint: "此刻心里有多紧", lowLabel: "轻松", highLabel: "很重", selection: $stress)

                    Text("可跳过；打卡只会影响恢复估算中的「晨间感受」一项，不会改动 Apple 健康里的任何数据。")
                        .font(.caption)
                        .foregroundStyle(Color.inraTertiaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            .background(InraAmbientBackground())
            .navigationTitle("晨间感受")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        model.saveCheckIn(energy: energy, fatigue: fatigue, soreness: soreness, stress: stress)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct CheckInRatingRow: View {
    let title: String
    let hint: String
    let lowLabel: String
    let highLabel: String
    @Binding var selection: Int

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("\(selection)")
                        .font(.inraSystem(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.accentColor)
                }

                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { value in
                        Button {
                            selection = value
                        } label: {
                            Text("\(value)")
                                .font(.inraSystem(size: 15, weight: .semibold, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .foregroundStyle(selection == value ? Color.white : Color.inraText)
                                .background(
                                    selection == value ? Color.accentColor : Color.inraField,
                                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(title) \(value) 分")
                    }
                }

                HStack {
                    Text(lowLabel)
                    Spacer()
                    Text(highLabel)
                }
                .font(.caption2)
                .foregroundStyle(Color.inraTertiaryText)
                Text(hint)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
    }
}

// MARK: - Recovery detail

struct RecoveryDetailView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showExplanation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                RecoveryScoreSummaryCard()
                factorsCard
                loadCard
                explanationCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("恢复程度")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var factorsCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 14) {
                InraSectionTitle(title: "恢复分由什么组成")
                ForEach(Array(model.recovery.factors.enumerated()), id: \.element.id) { index, factor in
                    if index > 0 {
                        Rectangle()
                            .fill(Color.inraSeparator)
                            .frame(height: 0.6)
                    }
                    RecoveryFactorRow(factor: factor)
                }
            }
        }
    }

    private var loadCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("训练负荷修正")
                    .font(.inraSystem(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("最近 24 小时已同步骑行的 TSS：\(Int(model.recovery.loadLast24hTSS.rounded())) → 扣 \(String(format: "%.1f", model.recovery.loadPenalty)) 分")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.inraText)
                Text("每 120 TSS 约扣 8 分，最多扣 8 分。只使用已经同步到 Inra 的 iGPSPORT 骑行；M3 会用正式的 CTL / ATL / TSB 改进这里。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var batteryCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("身体电量 v0")
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("实验性估算")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color.inraTertiaryText)
                    Spacer(minLength: 8)
                }

                if let morning = model.recovery.bodyBatteryMorning,
                   let current = model.recovery.bodyBatteryCurrent {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("晨间起点")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                            Text("\(morning)")
                                .font(.inraSystem(size: 32, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.inraText)
                        }
                        Image(systemName: "arrow.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inraTertiaryText)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("当前估算")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                            Text("\(current)")
                                .font(.inraSystem(size: 32, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.accentColor)
                        }
                        Spacer(minLength: 8)
                        Text("/ 100")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Text("清醒约 \(String(format: "%.1f", model.recovery.batteryAwakeHours ?? 0)) 小时 · 今日步数 \(Int((model.recovery.batterySteps ?? 0).rounded())) · 今日 TSS \(Int(model.recovery.batteryTodayTSS.rounded()))")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                } else {
                    Text("需要恢复分、昨夜睡眠和起床时间才能给出身体电量估算。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                }

                Text("晨间 = 恢复分 × 0.65 + 睡眠分 × 0.35（限制在 5–95）。当前 = 晨间 − min(55, 清醒小时 × 2 + 今日步数 × 0.002 + 今日 TSS × 0.2)。只是粗略估算；白天的休息回充还没有计入。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var fatigueCard: some View {
        let assessment = model.recovery
        return InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("疲劳估算")
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("实验性")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color.inraTertiaryText)
                    Spacer(minLength: 8)
                    Text(assessment.fatigueLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(assessment.fatigueScore == nil ? Color.inraTertiaryText : Color.accentColor)
                }

                if let score = assessment.fatigueScore {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(score)")
                            .font(.inraSystem(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                        Text("/ 100")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.inraSecondaryText)
                        Spacer(minLength: 8)
                        Text(score >= 50 ? "今天可优先考虑恢复" : "当前疲劳负担不高")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    ProgressView(value: Double(score) / 100)
                        .tint(Color(red: 0.95, green: 0.56, blue: 0.26))
                } else {
                    Text("— · 数据还不够")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                }

                Text("晨间疲劳 50% · 近 24 小时训练负荷 30% · HRV 相对基线下降 20%。按可用项归一化；权重覆盖不足 50% 时不给分。数值越高越疲劳。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)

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
                    detail: assessment.fatigueHRVDropComponent == nil ? "基线不足或没有近期样本" : "\(Int(((assessment.fatigueHRVDropComponent ?? 0) * 100).rounded()))%",
                    score: assessment.fatigueHRVDropComponent
                )

                Text("它和恢复分是两个不同的视角：疲劳高代表消耗/压力更大；恢复分还考虑睡眠和静息心率。两者都是估算值，不作为诊断依据。")
                    .font(.caption)
                    .foregroundStyle(Color.inraTertiaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var explanationCard: some View {
        InraCard {
            DisclosureGroup(isExpanded: $showExplanation) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("恢复分 = Σ（各项 0–100 × 权重）÷ 可用权重 − 训练负荷修正。HRV 40%、静息心率 20%、昨夜睡眠 25%、晨间感受 15%。HRV 和静息心率都用「最近 7 天中位数 vs 此前 60 天中位数」，每天先取中位数。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("缺失项不会补默认值：不参与加权，但会降低置信度；可用权重不足 40% 时暂不给分。置信度：覆盖 ≥90% 且 HRV 基线 ≥42 个有效日 → 较可信；覆盖 ≥70% 且基线 ≥14 天 → 中等可信；其余为初步估算。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    if !model.recovery.missingInputs.isEmpty {
                        Text("本次缺失：\(model.recovery.missingInputs.joined(separator: "、"))")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.accentColor)
                    }
                    Text("注意：HRV 降低、静息心率升高也可能来自酒精、压力、睡眠不足、疾病或测量时间。Inra 只描述身体信号，不做医疗诊断。如果持续不适，请咨询专业人士。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    InraTrustStrip(
                        source: "Apple 健康 + 晨间感受",
                        updatedAt: model.recovery.computedAt.formatted(date: .omitted, time: .shortened),
                        facts: [
                            InraTrustFact(label: "置信度", value: model.recovery.confidence.label),
                            InraTrustFact(label: "可用因素", value: "\(model.recovery.factors.filter { $0.score != nil }.count)/4"),
                        ],
                        badge: "估算"
                    )
                }
                .padding(.top, 8)
            } label: {
                Label("怎么算的", systemImage: "doc.text.magnifyingglass")
                    .font(.inraSystem(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
            }
            .tint(Color.inraSecondaryText)
        }
    }
}

struct InraFactorLine: View {
    let title: String
    let detail: String
    let score: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                Spacer(minLength: 6)
                Text(detail)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.inraText)
                    .lineLimit(1)
            }
            ProgressView(value: score ?? 0)
                .tint(Color.accentColor)
        }
    }
}

struct RecoveryFactorRow: View {
    let factor: RecoveryFactor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(factor.name)
                    .font(.inraSystem(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("权重 \(Int((factor.weight * 100).rounded()))%")
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
                Spacer(minLength: 8)
                Text(factor.score == nil ? "未计入" : "\(Int(((factor.score ?? 0) * 100).rounded())) / 100")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(factor.score == nil ? Color.inraTertiaryText : Color.accentColor)
            }
            if let score = factor.score {
                ProgressView(value: score)
                    .tint(Color.accentColor)
            }
            Text(factor.valueText)
                .font(.footnote)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(factor.detail)
                .font(.caption2)
                .foregroundStyle(Color.inraTertiaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Trends

struct RecoveryTrendsView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var range: TrendRange = .month
    @AppStorage("inra.chart_style.v1.hrv") private var hrvStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.restingHR") private var restingHRStyleRaw = InraChartStyle.capsule.rawValue

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("范围", selection: $range) {
                    ForEach(TrendRange.allCases) { range in
                        Text(range.title).tag(range)
                    }
                }
                .pickerStyle(.segmented)

                lineCard(
                    title: "HRV",
                    caption: "7 天滚动中位数 · ms",
                    points: filtered(model.trendData.hrvRollingMedian),
                    color: Color.accentColor,
                    baseline: model.recovery.hrvBaselineMedian,
                    baselineLabel: "60 天基线",
                    baselineRange: model.recovery.hrvBaselineRange,
                    unit: "ms",
                    style: InraChartStyle(rawValue: hrvStyleRaw) ?? .capsule
                )

                lineCard(
                    title: "静息心率",
                    caption: "每日中位数 · 次/分",
                    points: filtered(model.trendData.restingHR),
                    color: Color.accentColor.opacity(0.55),
                    baseline: model.recovery.restingHRBaseline,
                    baselineLabel: "60 天基线",
                    valueFormat: "%.0f",
                    unit: "次/分",
                    style: InraChartStyle(rawValue: restingHRStyleRaw) ?? .capsule
                )

                sleepCard(points: filtered(model.trendData.sleepHours))

                InraCard {
                    Text("缺失的日期不补点、不连线。样本较少时，趋势可能只是噪声；请结合你当时的感受、训练和睡眠一起看。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("身体趋势")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func filtered(_ points: [TrendPoint]) -> [TrendPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
        return points.filter { $0.date >= start }
    }

    private func lineCard(
        title: String,
        caption: String,
        points: [TrendPoint],
        color: Color,
        baseline: Double?,
        baselineLabel: String,
        baselineRange: ClosedRange<Double>? = nil,
        valueFormat: String = "%.1f",
        unit: String = "",
        style: InraChartStyle = .capsule
    ) -> some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.inraSystem(size: 18, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text(caption)
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    Text("\(points.count) 天有数据")
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                }

                if points.isEmpty {
                    Text("这段时间还没有数据。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    TrendLineChart(
                        points: points,
                        baseline: baseline,
                        color: color,
                        range: range,
                        baselineRange: baselineRange,
                        valueFormat: valueFormat,
                        unit: unit,
                        baselineLabel: baselineLabel,
                        style: style
                    )
                    .frame(height: 180)
                    .accessibilityLabel("\(title)趋势，\(points.count) 天有数据")
                }
            }
        }
    }

    private func sleepCard(points: [TrendPoint]) -> some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("昨夜睡眠")
                            .font(.inraSystem(size: 18, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("睡眠时长 · 小时")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    Text("\(points.count) 晚有数据")
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                }

                if points.isEmpty {
                    Text("这段时间还没有睡眠数据。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    TrendSleepChart(points: points, range: range, valueFormat: "%.1f", unit: "小时")
                        .frame(height: 170)
                        .accessibilityLabel("昨夜睡眠趋势，\(points.count) 晚有数据")
                }
            }
        }
    }
}

/// Lightweight line chart drawn directly with Canvas. Replacing Swift Charts
/// here avoids a runtime assertion in Charts on iOS 27 while still drawing
/// each contiguous data segment separately, so gaps never get connected.
struct TrendLineChart: View {
    let points: [TrendPoint]
    let baseline: Double?
    let color: Color
    let range: TrendRange
    var baselineRange: ClosedRange<Double>? = nil
    var valueFormat: String = "%.1f"
    var unit: String = ""
    var baselineLabel: String = "基线"
    var style: InraChartStyle = .capsule
    @State private var selectedDate: Date?

    private var selectedPoint: TrendPoint? {
        guard let selectedDate else { return nil }
        return points.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let activePoint = selectedPoint
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let calendar = Calendar.current
                    let today = calendar.startOfDay(for: Date())
                    let domainStart = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
                    let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
                    let plot = CGRect(x: 34, y: 8, width: max(20, size.width - 42), height: max(20, size.height - 32))
                    let allValues = points.map(\.value)
                        + (baseline.map { [$0] } ?? [])
                        + (baselineRange.map { [$0.lowerBound, $0.upperBound] } ?? [])
                    guard let minimum = allValues.min(), let maximum = allValues.max() else { return }
                    let rawSpan = max(maximum - minimum, 0.1)
                    let low = minimum - rawSpan * 0.12
                    let high = maximum + rawSpan * 0.12
                    let domain = domainEnd.timeIntervalSince(domainStart)

                    func x(_ date: Date) -> CGFloat {
                        let fraction = date.timeIntervalSince(domainStart) / max(domain, 1)
                        return plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
                    }
                    func y(_ value: Double) -> CGFloat {
                        plot.maxY - plot.height * CGFloat((value - low) / (high - low))
                    }

                    for index in 0...2 {
                        let value = low + (high - low) * Double(index) / 2
                        let yy = y(value)
                        var grid = Path()
                        grid.move(to: CGPoint(x: plot.minX, y: yy))
                        grid.addLine(to: CGPoint(x: plot.maxX, y: yy))
                        context.stroke(
                            grid,
                            with: .color(Color.inraSeparator.opacity(0.55)),
                            style: StrokeStyle(lineWidth: 0.6)
                        )
                        context.draw(
                            Text(String(format: "%.0f", value))
                                .font(.inraSystem(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: plot.minX - 5, y: yy),
                            anchor: .trailing
                        )
                    }

                    if let baselineRange, baselineRange.upperBound > baselineRange.lowerBound {
                        let top = y(baselineRange.upperBound)
                        let bottom = y(baselineRange.lowerBound)
                        var band = Path()
                        band.addRect(CGRect(
                            x: plot.minX,
                            y: top,
                            width: plot.width,
                            height: max(1, bottom - top)
                        ))
                        context.fill(band, with: .color(color.opacity(0.11)))
                    }

                    if let baseline {
                        var line = Path()
                        let yy = y(baseline)
                        line.move(to: CGPoint(x: plot.minX, y: yy))
                        line.addLine(to: CGPoint(x: plot.maxX, y: yy))
                        context.stroke(
                            line,
                            with: .color(color.opacity(0.38)),
                            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                        )
                    }

                    let groups = Dictionary(grouping: points, by: \.segment)
                        .values
                        .map { $0.sorted { $0.date < $1.date } }
                    if style == .line {
                        let lineShading = GraphicsContext.Shading.linearGradient(
                            Gradient(colors: [color.opacity(0.58), color]),
                            startPoint: CGPoint(x: plot.minX, y: plot.maxY),
                            endPoint: CGPoint(x: plot.minX, y: plot.minY)
                        )
                        for group in groups {
                            if group.count >= 2 {
                                var line = Path()
                                for (index, point) in group.enumerated() {
                                    let position = CGPoint(x: x(point.date), y: y(point.value))
                                    if index == 0 { line.move(to: position) } else { line.addLine(to: position) }
                                }
                                context.stroke(
                                    line,
                                    with: lineShading,
                                    style: StrokeStyle(lineWidth: 2.3, lineCap: .round, lineJoin: .round)
                                )
                            }
                            for point in group {
                                let position = CGPoint(x: x(point.date), y: y(point.value))
                                let dot = Path(ellipseIn: CGRect(
                                    x: position.x - 2.6, y: position.y - 2.6, width: 5.2, height: 5.2
                                ))
                                context.fill(dot, with: .color(color))
                            }
                        }
                    } else {
                        let capsuleWidth = min(4.8, max(2.2, plot.width / CGFloat(max(range.rawValue, 1)) * 0.26))
                        let capsuleLength = min(13, max(6, plot.height * 0.16))
                        for group in groups {
                            for point in group {
                                let top = min(y(point.value), plot.maxY - capsuleLength)
                                let rect = CGRect(x: x(point.date) - capsuleWidth / 2, y: top, width: capsuleWidth, height: capsuleLength)
                                context.fill(
                                    Path(roundedRect: rect, cornerRadius: capsuleWidth / 2),
                                    with: .linearGradient(
                                        Gradient(colors: [color, color.opacity(0.58)]),
                                        startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                        endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                                    )
                                )
                            }
                        }
                    }

                    if let activePoint {
                        let position = CGPoint(x: x(activePoint.date), y: y(activePoint.value))
                        var guide = Path()
                        guide.move(to: CGPoint(x: position.x, y: plot.minY))
                        guide.addLine(to: CGPoint(x: position.x, y: plot.maxY))
                        context.stroke(
                            guide,
                            with: .color(color.opacity(0.50)),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                        )
                        let ring = Path(ellipseIn: CGRect(
                            x: position.x - 5.5,
                            y: position.y - 5.5,
                            width: 11,
                            height: 11
                        ))
                        context.stroke(ring, with: .color(color), style: StrokeStyle(lineWidth: 1.6))
                        let dot = Path(ellipseIn: CGRect(
                            x: position.x - 2.4,
                            y: position.y - 2.4,
                            width: 4.8,
                            height: 4.8
                        ))
                        context.fill(dot, with: .color(color))
                    }

                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "M/d"
                    context.draw(
                        Text(formatter.string(from: domainStart))
                            .font(.inraSystem(size: 9, weight: .medium))
                            .foregroundColor(Color.inraTertiaryText),
                        at: CGPoint(x: plot.minX, y: size.height - 8),
                        anchor: .leading
                    )
                    context.draw(
                        Text(formatter.string(from: today))
                            .font(.inraSystem(size: 9, weight: .medium))
                            .foregroundColor(Color.inraTertiaryText),
                        at: CGPoint(x: plot.maxX, y: size.height - 8),
                        anchor: .trailing
                    )
                }

                if let activePoint {
                    let anchorX = xPosition(for: activePoint.date, in: proxy.size)
                    ChartScrubReadout(
                        date: activePoint.date,
                        value: valueText(activePoint.value),
                        comparison: comparisonText(activePoint.value)
                    )
                    .position(
                        x: min(max(anchorX, 92), max(92, proxy.size.width - 92)),
                        y: 17
                    )
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedDate = nil }) { location in
                guard let nearest = chartNearestPoint(
                    points: points,
                    atX: location.x,
                    in: proxy.size,
                    range: range
                ) else { return }
                if nearest.date != selectedDate {
                    selectedDate = nearest.date
                    InraHaptics.selection()
                }
            }
        }
        .onChange(of: range.rawValue) { _, _ in selectedDate = nil }
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住拖动可查看某天的数值")
    }

    private func xPosition(for date: Date, in size: CGSize) -> CGFloat {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let domainStart = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
        let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
        let plot = CGRect(x: 34, y: 8, width: max(20, size.width - 42), height: max(20, size.height - 32))
        let fraction = date.timeIntervalSince(domainStart) / max(domainEnd.timeIntervalSince(domainStart), 1)
        return plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
    }

    private func valueText(_ value: Double) -> String {
        String(format: valueFormat, value) + (unit.isEmpty ? "" : " \(unit)")
    }

    private func comparisonText(_ value: Double) -> String? {
        guard let baseline else { return nil }
        let signedFormat = valueFormat.replacingOccurrences(of: "%", with: "%+")
        let delta = String(format: signedFormat, value - baseline)
        return "较\(baselineLabel) \(delta)" + (unit.isEmpty ? "" : " \(unit)")
    }

    private var accessibilitySelection: String {
        guard let selectedPoint else { return "未选择数据点，可按住拖动查看" }
        let comparison = comparisonText(selectedPoint.value).map { "，\($0)" } ?? ""
        return "已选 \(InraFormat.shortDate(selectedPoint.date))，\(valueText(selectedPoint.value))\(comparison)"
    }
}

struct TrendSleepChart: View {
    let points: [TrendPoint]
    let range: TrendRange
    var valueFormat: String = "%.1f"
    var unit: String = "小时"
    @State private var selectedDate: Date?
    @AppStorage("inra.chart_style.v1.sleep") private var chartStyleRaw = InraChartStyle.capsule.rawValue

    private var selectedPoint: TrendPoint? {
        guard let selectedDate else { return nil }
        return points.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let activePoint = selectedPoint
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let calendar = Calendar.current
                    let today = calendar.startOfDay(for: Date())
                    let domainStart = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
                    let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
                    let plot = CGRect(x: 32, y: 8, width: max(20, size.width - 40), height: max(20, size.height - 30))
                    let maxValue = max((points.map(\.value).max() ?? 0) * 1.16, 8)
                    let domain = domainEnd.timeIntervalSince(domainStart)
                    let barWidth = max(1.8, min(5.0, plot.width / CGFloat(max(range.rawValue, 1)) * 0.32))
                    let capsuleLength = min(13, max(6, plot.height * 0.15))
                    let color = Color.accentColor.opacity(0.55)
                    let selectedColor = Color.accentColor

                    for index in 0...2 {
                        let value = maxValue * Double(index) / 2
                        let yy = plot.maxY - plot.height * CGFloat(value / maxValue)
                        var grid = Path()
                        grid.move(to: CGPoint(x: plot.minX, y: yy))
                        grid.addLine(to: CGPoint(x: plot.maxX, y: yy))
                        context.stroke(
                            grid,
                            with: .color(Color.inraSeparator.opacity(0.55)),
                            style: StrokeStyle(lineWidth: 0.6)
                        )
                        context.draw(
                            Text(String(format: "%.0f", value))
                                .font(.inraSystem(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: plot.minX - 5, y: yy),
                            anchor: .trailing
                        )
                    }

                    if InraChartStyle(rawValue: chartStyleRaw) == .line {
                        let sorted = points.sorted { $0.date < $1.date }
                        if sorted.count >= 2 {
                            var line = Path()
                            for (index, point) in sorted.enumerated() {
                                let fraction = point.date.timeIntervalSince(domainStart) / max(domain, 1)
                                let centerX = plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
                                let height = plot.height * CGFloat(min(point.value, maxValue) / maxValue)
                                let position = CGPoint(x: centerX, y: plot.maxY - height)
                                if index == 0 { line.move(to: position) } else { line.addLine(to: position) }
                            }
                            context.stroke(
                                line,
                                with: .linearGradient(
                                    Gradient(colors: [selectedColor.opacity(0.55), selectedColor]),
                                    startPoint: CGPoint(x: plot.minX, y: plot.maxY),
                                    endPoint: CGPoint(x: plot.minX, y: plot.minY)
                                ),
                                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                            )
                        }
                    } else {
                        for point in points {
                            let fraction = point.date.timeIntervalSince(domainStart) / max(domain, 1)
                            let centerX = plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
                            let height = plot.height * CGFloat(min(point.value, maxValue) / maxValue)
                            let rect = CGRect(
                                x: centerX - barWidth / 2,
                                y: min(plot.maxY - height, plot.maxY - capsuleLength),
                                width: barWidth,
                                height: capsuleLength
                            )
                            let bar = Path(roundedRect: rect, cornerRadius: barWidth / 2)
                            let isActive = activePoint?.date == point.date
                            context.fill(bar, with: .color(isActive ? selectedColor : color.opacity(0.78)))
                        }
                    }

                    if let activePoint {
                        let fraction = activePoint.date.timeIntervalSince(domainStart) / max(domain, 1)
                        let centerX = plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
                        var guide = Path()
                        guide.move(to: CGPoint(x: centerX, y: plot.minY))
                        guide.addLine(to: CGPoint(x: centerX, y: plot.maxY))
                        context.stroke(
                            guide,
                            with: .color(selectedColor.opacity(0.45)),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                        )
                        let height = plot.height * CGFloat(min(activePoint.value, maxValue) / maxValue)
                        let topY = min(plot.maxY - height, plot.maxY - capsuleLength)
                        let ring = Path(ellipseIn: CGRect(x: centerX - 4.5, y: topY - 4.5, width: 9, height: 9))
                        context.stroke(ring, with: .color(selectedColor), style: StrokeStyle(lineWidth: 1.6))
                    }

                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "M/d"
                    context.draw(
                        Text(formatter.string(from: domainStart))
                            .font(.inraSystem(size: 9, weight: .medium))
                            .foregroundColor(Color.inraTertiaryText),
                        at: CGPoint(x: plot.minX, y: size.height - 8),
                        anchor: .leading
                    )
                    context.draw(
                        Text(formatter.string(from: today))
                            .font(.inraSystem(size: 9, weight: .medium))
                            .foregroundColor(Color.inraTertiaryText),
                        at: CGPoint(x: plot.maxX, y: size.height - 8),
                        anchor: .trailing
                    )
                }

                if let activePoint {
                    let anchorX = xPosition(for: activePoint.date, in: proxy.size)
                    ChartScrubReadout(
                        date: activePoint.date,
                        value: valueText(activePoint.value)
                    )
                    .position(
                        x: min(max(anchorX, 70), max(70, proxy.size.width - 70)),
                        y: 17
                    )
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedDate = nil }) { location in
                guard let nearest = chartNearestPoint(
                    points: points,
                    atX: location.x,
                    in: proxy.size,
                    range: range,
                    plotLeading: 32,
                    plotInset: 40
                ) else { return }
                if nearest.date != selectedDate {
                    selectedDate = nearest.date
                    InraHaptics.selection()
                }
            }
        }
        .onChange(of: range.rawValue) { _, _ in selectedDate = nil }
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住拖动可查看某晚的睡眠时长")
    }

    private func xPosition(for date: Date, in size: CGSize) -> CGFloat {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let domainStart = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
        let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
        let plot = CGRect(x: 32, y: 8, width: max(20, size.width - 40), height: max(20, size.height - 30))
        let fraction = date.timeIntervalSince(domainStart) / max(domainEnd.timeIntervalSince(domainStart), 1)
        return plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
    }

    private func valueText(_ value: Double) -> String {
        String(format: valueFormat, value) + (unit.isEmpty ? "" : " \(unit)")
    }

    private var accessibilitySelection: String {
        guard let selectedPoint else { return "未选择数据点，可按住拖动查看" }
        return "已选 \(InraFormat.shortDate(selectedPoint.date))，\(valueText(selectedPoint.value))"
    }
}


struct CapsuleTrendPoint: Identifiable, Equatable {
    let date: Date
    let value: Double
    var id: Date { date }
}

/// Image-two-style capsule bars for a single daily series. Each capsule is one
/// real observation; height maps to value, color maps to the value position on
/// the same scale, and gaps remain gaps. Readout is shown only while dragging.
struct CapsuleTrendChart: View {
    let points: [CapsuleTrendPoint]
    let rangeDays: Int
    var valueFormat: String = "%.1f"
    var unit: String = ""
    var baseline: Double? = nil
    var baselineRange: ClosedRange<Double>? = nil
    var baselineLabel: String = "基线"
    var baseValue: Double? = nil
    var style: InraChartStyle = .capsule
    @State private var selectedDate: Date?

    private var selectedPoint: CapsuleTrendPoint? {
        guard let selectedDate else { return nil }
        return points.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let activePoint = selectedPoint
            let stats = statistics
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    guard stats.high > stats.low else { return }
                    let calendar = Calendar.current
                    let today = calendar.startOfDay(for: Date())
                    let domainStart = calendar.date(byAdding: .day, value: -(rangeDays - 1), to: today) ?? today
                    let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
                    let plot = CGRect(x: 34, y: 8, width: max(20, size.width - 42), height: max(20, size.height - 32))
                    let domain = max(domainEnd.timeIntervalSince(domainStart), 1)

                    func x(_ date: Date) -> CGFloat {
                        let fraction = date.timeIntervalSince(domainStart) / domain
                        return plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
                    }
                    func y(_ value: Double) -> CGFloat {
                        plot.maxY - plot.height * CGFloat((value - stats.low) / (stats.high - stats.low))
                    }

                    for index in 0...2 {
                        let value = stats.low + (stats.high - stats.low) * Double(index) / 2
                        let yy = y(value)
                        var grid = Path()
                        grid.move(to: CGPoint(x: plot.minX, y: yy))
                        grid.addLine(to: CGPoint(x: plot.maxX, y: yy))
                        context.stroke(
                            grid,
                            with: .color(Color.inraSeparator.opacity(0.55)),
                            style: StrokeStyle(lineWidth: 0.6)
                        )
                        context.draw(
                            Text(String(format: "%.0f", value))
                                .font(.inraSystem(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: plot.minX - 5, y: yy),
                            anchor: .trailing
                        )
                    }

                    if let baselineRange, baselineRange.upperBound > baselineRange.lowerBound {
                        let top = y(baselineRange.upperBound)
                        let bottom = y(baselineRange.lowerBound)
                        var band = Path()
                        band.addRect(CGRect(x: plot.minX, y: top, width: plot.width, height: max(1, bottom - top)))
                        context.fill(band, with: .color(Color.white.opacity(0.055)))
                    }

                    if let baseline {
                        let yy = y(baseline)
                        var line = Path()
                        line.move(to: CGPoint(x: plot.minX, y: yy))
                        line.addLine(to: CGPoint(x: plot.maxX, y: yy))
                        context.stroke(
                            line,
                            with: .color(Color.white.opacity(0.28)),
                            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                        )
                    }

                    if style == .line {
                        let sorted = points.sorted { $0.date < $1.date }
                        let mid = stats.low + (stats.high - stats.low) / 2
                        let lineColor = colors(for: mid, in: stats).first ?? Color.accentColor
                        let lineShading = GraphicsContext.Shading.linearGradient(
                            Gradient(stops: [
                                .init(color: colors(for: stats.low, in: stats).first ?? lineColor, location: 0),
                                .init(color: lineColor, location: 0.5),
                                .init(color: colors(for: stats.high, in: stats).first ?? lineColor, location: 1),
                            ]),
                            startPoint: CGPoint(x: plot.minX, y: plot.maxY),
                            endPoint: CGPoint(x: plot.minX, y: plot.minY)
                        )
                        if sorted.count >= 2 {
                            var line = Path()
                            for (index, point) in sorted.enumerated() {
                                let position = CGPoint(x: x(point.date), y: y(point.value))
                                if index == 0 { line.move(to: position) } else { line.addLine(to: position) }
                            }
                            context.stroke(
                                line,
                                with: lineShading,
                                style: StrokeStyle(lineWidth: 2.1, lineCap: .round, lineJoin: .round)
                            )
                        }
                        if let activePoint {
                            let position = CGPoint(x: x(activePoint.date), y: y(activePoint.value))
                            let dot = Path(ellipseIn: CGRect(x: position.x - 3.2, y: position.y - 3.2, width: 6.4, height: 6.4))
                            context.fill(
                                dot,
                                with: .color(colors(for: activePoint.value, in: stats).first ?? lineColor)
                            )
                            context.stroke(dot, with: .color(Color.white.opacity(0.85)), style: StrokeStyle(lineWidth: 1.2))
                        }
                    } else {
                        let slotWidth = plot.width / CGFloat(max(rangeDays, 1))
                        let barWidth = min(4.8, max(1.8, slotWidth * 0.32))
                        let capsuleLength = min(14, max(6, plot.height * 0.15))
                        for point in points {
                            let valueY = y(point.value)
                            let top = min(valueY, plot.maxY - capsuleLength)
                            let rect = CGRect(
                                x: x(point.date) - barWidth / 2,
                                y: top,
                                width: barWidth,
                                height: capsuleLength
                            )
                            context.fill(
                                Path(roundedRect: rect, cornerRadius: barWidth / 2),
                                with: .linearGradient(
                                    Gradient(colors: colors(for: point.value, in: stats)),
                                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                                )
                            )
                            if let activePoint, activePoint.date == point.date {
                                context.stroke(
                                    Path(roundedRect: rect.insetBy(dx: -1.4, dy: -1.4), cornerRadius: barWidth / 2 + 1.4),
                                    with: .color(Color.white.opacity(0.78)),
                                    style: StrokeStyle(lineWidth: 1.1)
                                )
                            }
                        }
                    }

                    if let activePoint {
                        let xx = x(activePoint.date)
                        var guide = Path()
                        guide.move(to: CGPoint(x: xx, y: plot.minY))
                        guide.addLine(to: CGPoint(x: xx, y: plot.maxY))
                        context.stroke(
                            guide,
                            with: .color(Color.white.opacity(0.32)),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                        )
                    }

                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "M/d"
                    let midDate = domainStart.addingTimeInterval(domainEnd.timeIntervalSince(domainStart) / 2)
                    let labels: [(Date, CGFloat, UnitPoint)] = [
                        (domainStart, plot.minX, .leading),
                        (midDate, plot.midX, .center),
                        (today, plot.maxX, .trailing),
                    ]
                    for (date, xx, anchor) in labels {
                        context.draw(
                            Text(formatter.string(from: date))
                                .font(.inraSystem(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: xx, y: size.height - 8),
                            anchor: anchor
                        )
                    }
                }

                if let activePoint {
                    let anchorX = xPosition(for: activePoint.date, in: proxy.size)
                    ChartScrubReadout(
                        date: activePoint.date,
                        value: valueText(activePoint.value),
                        comparison: comparisonText(activePoint.value)
                    )
                    .position(
                        x: min(max(anchorX, 92), max(92, proxy.size.width - 92)),
                        y: 17
                    )
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedDate = nil }) { location in
                guard let nearest = points.min(by: {
                    abs(xPosition(for: $0.date, in: proxy.size) - location.x)
                        < abs(xPosition(for: $1.date, in: proxy.size) - location.x)
                }) else { return }
                if nearest.date != selectedDate {
                    selectedDate = nearest.date
                    InraHaptics.selection()
                }
            }
        }
        .onChange(of: rangeDays) { _, _ in selectedDate = nil }
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住拖动可查看某天的数值")
    }

    private var statistics: (low: Double, high: Double) {
        var values = points.map(\.value)
        if let baseline { values.append(baseline) }
        if let baselineRange { values.append(baselineRange.lowerBound); values.append(baselineRange.upperBound) }
        if let baseValue { values.append(baseValue) }
        guard let minimum = values.min(), let maximum = values.max() else { return (0, 1) }
        let span = max(maximum - minimum, max(abs(maximum) * 0.02, 0.1))
        var low = minimum - span * 0.1
        var high = maximum + span * 0.1
        if let baseValue {
            low = min(low, baseValue)
            high = max(high, baseValue)
        }
        if high <= low { high = low + 1 }
        return (low, high)
    }

    private func colors(for value: Double, in stats: (low: Double, high: Double)) -> [Color] {
        let t = min(max((value - stats.low) / (stats.high - stats.low), 0), 1)
        if t < 0.33 {
            return [
                Color(red: 0.46, green: 0.90, blue: 0.78),
                Color(red: 0.32, green: 0.58, blue: 0.95),
            ]
        }
        if t < 0.66 {
            return [
                Color(red: 0.54, green: 0.48, blue: 0.98),
                Color(red: 0.34, green: 0.56, blue: 0.96),
            ]
        }
        return [
            Color(red: 0.97, green: 0.41, blue: 0.75),
            Color(red: 0.55, green: 0.39, blue: 0.97),
        ]
    }

    private func xPosition(for date: Date, in size: CGSize) -> CGFloat {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let domainStart = calendar.date(byAdding: .day, value: -(rangeDays - 1), to: today) ?? today
        let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
        let plot = CGRect(x: 34, y: 8, width: max(20, size.width - 42), height: max(20, size.height - 32))
        let fraction = date.timeIntervalSince(domainStart) / max(domainEnd.timeIntervalSince(domainStart), 1)
        return plot.minX + plot.width * CGFloat(min(max(fraction, 0), 1))
    }

    private func valueText(_ value: Double) -> String {
        String(format: valueFormat, value) + (unit.isEmpty ? "" : " \(unit)")
    }

    private func comparisonText(_ value: Double) -> String? {
        guard let baseline else { return nil }
        let signedFormat = valueFormat.replacingOccurrences(of: "%", with: "%+")
        let delta = String(format: signedFormat, value - baseline)
        return "较\(baselineLabel) \(delta)" + (unit.isEmpty ? "" : " \(unit)")
    }

    private var accessibilitySelection: String {
        guard let selectedPoint else { return "未选择数据点，可按住拖动查看" }
        let comparison = comparisonText(selectedPoint.value).map { "，\($0)" } ?? ""
        return "已选 \(InraFormat.shortDate(selectedPoint.date))，\(valueText(selectedPoint.value))\(comparison)"
    }
}
