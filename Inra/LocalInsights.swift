import SwiftUI

/// A deterministic, local-only observation. Every insight carries the exact
/// evidence values and the rule version that produced it so it can be checked
/// without asking a model or network service.
struct InraLocalInsight: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let summary: String
    let evidence: [String]
    let ruleTitle: String
    let ruleDetail: String
    let symbol: String
    let generatedAt: Date
}

enum InraLocalInsightEngine {
    static func candidates(
        assessment: RecoveryAssessment,
        load: TrainingLoadAnalytics,
        now: Date = Date()
    ) -> [InraLocalInsight] {
        var insights: [InraLocalInsight] = []

        if assessment.hrvBelowBaselineStreak >= 2,
           assessment.hrvRecentDays >= 3,
           assessment.hrvBaselineDays >= 14,
           let recent = assessment.hrvRecentMedian,
           let baseline = assessment.hrvBaselineMedian,
           baseline > 0,
           recent < baseline {
            let gap = (baseline - recent) / baseline * 100
            insights.append(InraLocalInsight(
                id: "hrv-below-baseline.v1",
                title: "HRV 连续低于个人基线",
                summary: "HRV 的 7 天滚动中位数已连续 \(assessment.hrvBelowBaselineStreak) 天低于个人基线，近 7 天中位数比基线低 \(Int(gap.rounded()))%。先留意睡眠和恢复感，不必用单日读数下结论。",
                evidence: [
                    "近 7 天中位数 \(String(format: "%.1f", recent)) ms",
                    "60 天基线 \(String(format: "%.1f", baseline)) ms",
                    "连续低于基线 \(assessment.hrvBelowBaselineStreak) 天",
                    "基线有效日 \(assessment.hrvBaselineDays) 天",
                ],
                ruleTitle: "规则 · hrv-below-baseline.v1",
                ruleDetail: "7 天滚动中位数连续至少 2 天低于 60 天基线中位数；至少 3 个近期有效日、14 个基线有效日。",
                symbol: "waveform.path.ecg",
                generatedAt: now
            ))
        }

        if assessment.hrvRecentDays >= 3,
           assessment.hrvBaselineDays >= 14,
           let recent = assessment.hrvRecentMedian,
           let baseline = assessment.hrvBaselineMedian,
           baseline > 0,
           recent > baseline * 1.1 {
            let gap = (recent - baseline) / baseline * 100
            insights.append(InraLocalInsight(
                id: "hrv-above-baseline.v1",
                title: "HRV 高于个人基线",
                summary: "近 7 天 HRV 中位数比 60 天基线高 \(Int(gap.rounded()))%。这表示近期读数高于自己的常态，不等于需要加量；仍要结合睡眠和主观感受。",
                evidence: [
                    "近 7 天中位数 \(String(format: "%.1f", recent)) ms",
                    "60 天基线 \(String(format: "%.1f", baseline)) ms",
                    "近期有效日 \(assessment.hrvRecentDays) 天",
                    "基线有效日 \(assessment.hrvBaselineDays) 天",
                ],
                ruleTitle: "规则 · hrv-above-baseline.v1",
                ruleDetail: "7 天滚动中位数高于 60 天基线中位数至少 10%；至少 3 个近期有效日、14 个基线有效日。",
                symbol: "waveform.path.ecg",
                generatedAt: now
            ))
        }

        if let seconds = assessment.lastNightSleepSeconds {
            let hours = seconds / 3600
            let reference = assessment.sleepReferenceHours
            if reference > 0, hours < reference - 1 {
                insights.append(InraLocalInsight(
                    id: "sleep-short.v1",
                    title: "昨夜睡眠偏短",
                    summary: "昨夜睡眠 \(String(format: "%.1f", hours)) 小时，比参考时长少 \(String(format: "%.1f", reference - hours)) 小时。今天如果要训练，先按自己的感受调整强度。",
                    evidence: [
                        "昨夜睡眠 \(String(format: "%.1f", hours)) 小时",
                        "参考时长 \(String(format: "%.1f", reference)) 小时",
                        "差值 \(String(format: "%.1f", reference - hours)) 小时",
                        "来源 Apple 健康 · 昨夜睡眠",
                    ],
                    ruleTitle: "规则 · sleep-short.v1",
                    ruleDetail: "昨夜睡眠时长比参考时长少至少 1 小时；参考时长来自当前恢复估算设置。",
                    symbol: "moon.zzz.fill",
                    generatedAt: now
                ))
            }
        }

        if assessment.restingHRBaselineDays >= 14,
           let delta = assessment.restingHRDelta,
           delta >= 4,
           let resting = assessment.restingHR,
           let baseline = assessment.restingHRBaseline {
            insights.append(InraLocalInsight(
                id: "resting-hr-high.v1",
                title: "静息心率高于平常",
                summary: "最近静息心率 \(String(format: "%.0f", resting)) 次/分，比 60 天基线高 \(String(format: "%.0f", delta)) 次/分。单次偏高可能受睡眠、饮酒或训练影响，先观察几天。",
                evidence: [
                    "最近静息心率 \(String(format: "%.0f", resting)) 次/分",
                    "60 天基线 \(String(format: "%.0f", baseline)) 次/分",
                    "差值 +\(String(format: "%.0f", delta)) 次/分",
                    "基线有效日 \(assessment.restingHRBaselineDays) 天",
                ],
                ruleTitle: "规则 · resting-hr-high.v1",
                ruleDetail: "静息心率比 60 天基线高至少 4 次/分；至少 14 个基线有效日。",
                symbol: "heart.fill",
                generatedAt: now
            ))
        }

        if load.hasEnoughHistory, load.status == .highRisk, let latest = load.latest {
            insights.append(InraLocalInsight(
                id: "training-high-risk.v1",
                title: "训练负荷偏高",
                summary: load.status.detail,
                evidence: [
                    "体力 CTL \(String(format: "%.1f", latest.ctl))",
                    "疲劳 ATL \(String(format: "%.1f", latest.atl))",
                    "状态 TSB \(String(format: "%.1f", latest.tsb))",
                    "带 TSS 骑行 \(load.tssRideCount) 次",
                ],
                ruleTitle: "规则 · training-high-risk.v1",
                ruleDetail: "至少 14 天、3 次带 TSS 骑行，且当前 form < −30（绝对 TSB 口径）。",
                symbol: "bolt.fill",
                generatedAt: now
            ))
        }

        if let score = assessment.recoveryScore,
           assessment.confidence != .insufficient,
           score <= 40 {
            insights.append(InraLocalInsight(
                id: "recovery-low.v1",
                title: "恢复程度偏低",
                summary: assessment.guidance,
                evidence: [
                    "恢复分 \(score) / 100",
                    "置信度 \(assessment.confidence.label)",
                    "可用因素 \(assessment.factors.filter { $0.score != nil }.count)/4",
                    "更新于 \(InraFormat.shortDate(assessment.computedAt))",
                ],
                ruleTitle: "规则 · recovery-low.v1",
                ruleDetail: "恢复分不高于 40，且置信度不是「数据不足」；恢复分是估算，不是诊断。",
                symbol: "heart.circle.fill",
                generatedAt: now
            ))
        }

        if let score = assessment.recoveryScore,
           assessment.confidence != .insufficient,
           score >= 80 {
            insights.append(InraLocalInsight(
                id: "recovery-high.v1",
                title: "今天的恢复估算偏高",
                summary: "恢复分 \(score) / 100，置信度「\(assessment.confidence.label)」。这是今天的估算，不代表可以忽略疲劳或疼痛。",
                evidence: [
                    "恢复分 \(score) / 100",
                    "置信度 \(assessment.confidence.label)",
                    "可用因素 \(assessment.factors.filter { $0.score != nil }.count)/4",
                    "更新于 \(InraFormat.shortDate(assessment.computedAt))",
                ],
                ruleTitle: "规则 · recovery-high.v1",
                ruleDetail: "恢复分不低于 80，且置信度不是「数据不足」；恢复分是估算，不是诊断。",
                symbol: "heart.circle.fill",
                generatedAt: now
            ))
        }

        return insights
    }
}

/// One insight at most per local calendar day and three in any rolling 7-day
/// window. Delivery history is stored only in local UserDefaults.
@MainActor
final class InraLocalInsightStore: ObservableObject {
    @Published private(set) var insight: InraLocalInsight?

    private struct Record: Codable {
        let date: Date
        let insight: InraLocalInsight
    }

    private let defaults: UserDefaults
    private let calendar: Calendar
    private let key = "inra.local_insights.records.v1"

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func refreshIfNeeded(
        assessment: RecoveryAssessment,
        load: TrainingLoadAnalytics,
        now: Date = Date()
    ) {
        let today = calendar.startOfDay(for: now)
        var records = loadRecords()
        if let existing = records.first(where: { calendar.isDate($0.date, inSameDayAs: today) }) {
            insight = existing.insight
            return
        }

        let windowStart = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let recent = records.filter { $0.date >= windowStart }
        guard recent.count < 3 else {
            insight = nil
            return
        }

        let usedRules = Set(recent.map(\.insight.id))
        let candidates = InraLocalInsightEngine.candidates(
            assessment: assessment,
            load: load,
            now: now
        )
        guard let chosen = candidates.first(where: { !usedRules.contains($0.id) }) else {
            insight = nil
            return
        }

        records.append(Record(date: today, insight: chosen))
        let keepFrom = calendar.date(byAdding: .day, value: -30, to: today) ?? today
        records.removeAll { $0.date < keepFrom }
        saveRecords(records)
        insight = chosen
    }

    private func loadRecords() -> [Record] {
        guard let data = defaults.data(forKey: key),
              let records = try? JSONDecoder().decode([Record].self, from: data) else {
            return []
        }
        return records.sorted { $0.date < $1.date }
    }

    private func saveRecords(_ records: [Record]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        defaults.set(data, forKey: key)
    }
}

struct InraLocalInsightCard: View {
    let insight: InraLocalInsight
    @State private var isExpanded = false

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Label("今日一条", systemImage: insight.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    Spacer(minLength: 6)
                    Text("本地规则 · 非诊断")
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                }
                Text(insight.title)
                    .font(.inraSystem(size: 19, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                    .fixedSize(horizontal: false, vertical: true)
                Text(insight.summary)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(isExpanded ? "收起依据与规则" : "查看依据与规则")
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.vertical, 3)
                }
                .buttonStyle(.plain)
                .accessibilityHint("展开查看引用的指标与规则版本")

                if isExpanded {
                    Divider()
                        .overlay(Color.inraSeparator)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("依据")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.inraText)
                        ForEach(insight.evidence, id: \.self) { line in
                            Text("· \(line)")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(insight.ruleTitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.inraText)
                        Text(insight.ruleDetail)
                            .font(.caption2)
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("生成于 \(InraFormat.shortDate(insight.generatedAt)) · 仅保存在本机")
                            .font(.caption2)
                            .foregroundStyle(Color.inraTertiaryText)
                    }
                }
            }
        }
    }
}
