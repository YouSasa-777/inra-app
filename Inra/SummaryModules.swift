import Foundation
import SwiftUI

// Summary tiles are intentionally laid out by their grid size, not by
// measuring the rendered rectangle. This keeps the four-column widget system
// predictable: every accepted size has a designed information contract.
//
//   1×1  label + value (no unit, no status, no chart)
//   1×2  vertical instrument: name, value + unit, bottom-open arc gauge
//   2×1  horizontal instrument: name, value + unit, arc gauge on the right
//   2×2  standard card: status, value, context, small trend
//   2×4  trend card: value, context, curve, evidence
//   4×1  wide strip: title + context + value + gauge
//   4×2  wide story: value/context on the left, trend or evidence on the right
//   4×4  only recentRide: a larger version of the same story

extension SummaryModuleKind {
    /// The range each module uses when its 4×2 story is first opened.
    var defaultTrendWindowDays: Int {
        switch self {
        case .hrv, .restingHR, .sleep:
            return 30
        case .fatigue, .trainingLoad, .form:
            return 42
        default:
            return 0
        }
    }

    var supportsTrendWindow: Bool {
        defaultTrendWindowDays > 0
    }
}

struct SummaryModuleBody: View {
    @EnvironmentObject private var model: InraAppModel
    let kind: SummaryModuleKind
    let style: SummaryTileStyle
    let size: GridSize
    @Binding var trendWindowDays: Int?
    @AppStorage("inra.chart_style.v1.recovery") private var recoveryStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.hrv") private var hrvStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.restingHR") private var restingHRStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.sleep") private var sleepStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.fatigue") private var fatigueStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.fitness") private var fitnessStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.form") private var formStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.bodyBattery") private var bodyBatteryStyleRaw = InraChartStyle.capsule.rawValue

    var body: some View {
        var snapshot = makeSnapshot()
        if let customTint = model.customModuleColor(for: kind) {
            snapshot.tint = customTint
        }
        snapshot.chartStyle = sparklineStyle
        return SummarySizedModuleContent(snapshot: snapshot, size: size)
    }

    private var sparklineStyle: InraChartStyle {
        let raw: String
        switch kind {
        case .recovery: raw = recoveryStyleRaw
        case .hrv: raw = hrvStyleRaw
        case .restingHR: raw = restingHRStyleRaw
        case .sleep: raw = sleepStyleRaw
        case .fatigue: raw = fatigueStyleRaw
        case .trainingLoad: raw = fitnessStyleRaw
        case .form: raw = formStyleRaw
        case .bodyBattery: raw = bodyBatteryStyleRaw
        default: return .capsule
        }
        return InraChartStyle(rawValue: raw) ?? .capsule
    }

    private func makeSnapshot() -> SummaryModuleSnapshot {
        let assessment = model.recovery
        let trend = model.trendData
        let load = TrainingLoadAnalytics.compute(
            rides: model.rides,
            now: Date(),
            formDisplay: model.trainingLoadFormDisplay
        )
        let functional = model.colorMode == .functional
        let trendWindow = (size.width == 4 && size.height == 2 && kind.supportsTrendWindow)
            ? (trendWindowDays ?? kind.defaultTrendWindowDays)
            : kind.defaultTrendWindowDays

        switch kind {
        case .recovery:
            let score = assessment.recoveryScore
            let statusRing = SummaryStatusRingModel.recovery(score: score)
            let facts = assessment.factors.prefix(4).map { factor in
                SummaryFact(
                    title: factor.name,
                    value: factor.score.map { "\(Int(($0 * 100).rounded()))" } ?? "—"
                )
            }
            let badge: String? = score.map { _ in
                "\(assessment.recoveryLabel) · \(assessment.confidence.label)"
            }
            return SummaryModuleSnapshot(
                title: "恢复程度",
                shortTitle: "恢复",
                icon: kind.icon,
                tint: functional ? InraModulePalette.recovery(score) : Color.inraAccent,
                value: score.map(String.init) ?? "—",
                unit: score == nil ? "" : "/100",
                badge: badge,
                context: "",
                gauge: score.map { Double($0) / 100.0 },
                ring: SummaryRingDescriptor(
                    kind: .status(statusRing),
                    valueText: score.map(String.init) ?? "—",
                    unit: score == nil ? "" : "/100",
                    accessibilityText: score.map { "恢复，\($0) 分，\(statusRing.statusLabel)" }
                        ?? "恢复，数据不足，待积累"
                ),
                facts: Array(facts)
            )

        case .hrv:
            let points = Array(trend.hrvRollingMedian.suffix(trendWindow))
            let baseline = assessment.hrvBaselineMedian
            let baselineRange = assessment.hrvBaselineRange
            let ringCurrent = assessment.hrvRecentMedian == nil ? nil : trend.hrv.last?.value
            let referenceRing = SummaryReferenceRingModel.make(
                current: ringCurrent,
                reference: assessment.hrvRecentMedian,
                validDays: assessment.hrvRecentDays,
                spanFraction: 0.15
            )
            let status: String? = assessment.hrvPosition == .insufficient ? nil : assessment.hrvPosition.label
            let ratioText: String? = {
                guard let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient else { return nil }
                return String(format: "%+.0f%%", (ratio - 1) * 100)
            }()
            let caption: String
            if let baselineRange, let latest = points.last?.value {
                if assessment.hrvBelowBaselineStreak >= 2 {
                    caption = "连续 \(assessment.hrvBelowBaselineStreak) 天低于个人基线"
                } else if latest < baselineRange.lowerBound {
                    caption = "低于个人基线 · 观察中"
                } else if latest > baselineRange.upperBound {
                    caption = ratioText.map { "\($0) · 高于个人基线区间" } ?? "高于个人基线区间"
                } else {
                    caption = ratioText.map { "\($0) · 在个人基线区间内" } ?? "在个人基线区间内"
                }
            } else if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
                caption = "\(String(format: "%+.0f", (ratio - 1) * 100))% · 对比此前 60 天基线"
            } else if let baseline {
                caption = "60 天基线 \(String(format: "%.1f", baseline)) ms · 还需 \(max(0, 14 - assessment.hrvBaselineDays)) 个有效日"
            } else {
                caption = "等待更多 HRV 样本"
            }
            let rangeText: String
            if let baselineRange {
                rangeText = String(format: "%.1f–%.1f ms", baselineRange.lowerBound, baselineRange.upperBound)
            } else {
                rangeText = "—"
            }
            let facts = [
                SummaryFact(title: "个人基线区间", value: rangeText),
                SummaryFact(title: "近期 vs 基线", value: assessment.hrvRatio.map { String(format: "%+.0f%%", ($0 - 1) * 100) } ?? "—"),
                SummaryFact(
                    title: "低于基线",
                    value: baselineRange == nil ? "—" : (assessment.hrvBelowBaselineStreak > 0 ? "连续 \(assessment.hrvBelowBaselineStreak) 天" : "未出现")
                ),
                SummaryFact(title: "基线有效日", value: "\(assessment.hrvBaselineDays) 天")
            ]
            return SummaryModuleSnapshot(
                title: "HRV",
                shortTitle: "HRV",
                icon: kind.icon,
                tint: functional ? InraModulePalette.teal : Color.inraAccent,
                value: assessment.hrvRecentMedian.map { String(format: "%.1f", $0) } ?? "—",
                unit: "ms",
                badge: status,
                context: caption,
                gauge: assessment.hrvRecentMedian.map { min(max($0 / 100.0, 0), 1) },
                ring: referenceRingDescriptor(
                    model: referenceRing,
                    current: ringCurrent,
                    currentText: ringCurrent.map { String(format: "%.1f", $0) } ?? "—",
                    unit: "ms",
                    metric: "HRV",
                    currentLongText: "当前日值",
                    referenceName: "近7日中位",
                    decimals: 1
                ),
                points: points,
                baseline: baseline,
                baselineRange: baselineRange,
                facts: facts,
                chartTitle: "HRV 趋势",
                chartMeta: "7 天滚动",
                chartStart: summaryShortDate(points.first?.date),
                chartEnd: summaryShortDate(points.last?.date)
            )

        case .restingHR:
            let points = Array(trend.restingHR.suffix(trendWindow))
            let baseline = assessment.restingHRBaseline
            let recentForRing = Array(trend.restingHR.suffix(7)).map(\.value)
            let ringCurrent = trend.restingHR.last?.value ?? assessment.restingHR
            let referenceRing = SummaryReferenceRingModel.make(
                current: ringCurrent,
                reference: SummaryReferenceStatistic.mean(recentForRing),
                validDays: SummaryReferenceStatistic.validValues(recentForRing).count,
                spanFraction: 0.12
            )
            let status: String? = assessment.restingHRPosition == .insufficient ? nil : assessment.restingHRPosition.label
            let caption: String
            if let delta = assessment.restingHRDelta, assessment.restingHRBaselineDays >= 14 {
                caption = "较基线 \(String(format: "%+.1f", delta)) 次/分"
            } else if let baseline {
                caption = "基线 \(String(format: "%.0f", baseline)) 次/分 · 还需 \(max(0, 14 - assessment.restingHRBaselineDays)) 天"
            } else {
                caption = "等待静息心率数据"
            }
            let facts = [
                SummaryFact(title: "60 天基线", value: baseline.map { String(format: "%.1f", $0) } ?? "—"),
                SummaryFact(title: "较基线", value: assessment.restingHRDelta.map { String(format: "%+.1f", $0) } ?? "—"),
                SummaryFact(title: "有效日", value: "\(assessment.restingHRBaselineDays) 天"),
                SummaryFact(title: "最近读数", value: assessment.restingHRDate.map { summaryTime($0) } ?? "—")
            ]
            return SummaryModuleSnapshot(
                title: "静息心率",
                shortTitle: "心率",
                icon: kind.icon,
                tint: functional ? InraModulePalette.red : Color.inraAccent,
                value: InraFormat.bpm(assessment.restingHR),
                unit: "次/分",
                badge: status,
                context: caption,
                gauge: assessment.restingHR.map { min(max($0 / 100.0, 0), 1) },
                ring: referenceRingDescriptor(
                    model: referenceRing,
                    current: ringCurrent,
                    currentText: ringCurrent.map { String(format: "%.0f", $0) } ?? "—",
                    unit: "次/分",
                    metric: "静息心率",
                    currentLongText: "当前",
                    referenceName: "近7日均值",
                    decimals: 1
                ),
                points: points,
                baseline: baseline,
                facts: facts,
                chartTitle: "静息心率",
                chartMeta: "近 30 天",
                chartStart: summaryShortDate(points.first?.date),
                chartEnd: summaryShortDate(points.last?.date)
            )

        case .sleep:
            let points = Array(trend.sleepHours.suffix(trendWindow))
            let seconds = assessment.lastNightSleepSeconds
            let recentForRing = Array(trend.sleepHours.suffix(7)).map(\.value)
            let ringCurrent = seconds.map { $0 / 3600.0 }
            let referenceRing = SummaryReferenceRingModel.make(
                current: ringCurrent,
                reference: SummaryReferenceStatistic.mean(recentForRing),
                validDays: SummaryReferenceStatistic.validValues(recentForRing).count,
                spanFraction: 0.15
            )
            var facts: [SummaryFact] = []
            if let seconds {
                facts.append(SummaryFact(title: "昨夜睡眠", value: InraFormat.duration(seconds)))
            }
            facts.append(SummaryFact(title: "参考时长", value: "8 小时"))
            facts.append(SummaryFact(title: "来源", value: "Apple Watch"))
            return SummaryModuleSnapshot(
                title: "昨夜睡眠",
                shortTitle: "睡眠",
                icon: kind.icon,
                tint: functional ? InraModulePalette.purple : Color.inraAccent,
                value: seconds.map { String(format: "%.1f", $0 / 3600.0) } ?? "—",
                unit: "小时",
                badge: "昨夜",
                context: "",
                gauge: seconds.map { min(max($0 / (8 * 3600.0), 0), 1) },
                ring: referenceRingDescriptor(
                    model: referenceRing,
                    current: ringCurrent,
                    currentText: ringCurrent.map { String(format: "%.1f", $0) } ?? "—",
                    unit: "小时",
                    metric: "昨夜睡眠",
                    currentLongText: "昨夜",
                    referenceName: "近7日均值",
                    decimals: 1
                ),
                points: points,
                baseline: 8,
                facts: facts,
                chartTitle: "睡眠时长",
                chartMeta: "近 30 天",
                chartStart: summaryShortDate(points.first?.date),
                chartEnd: summaryShortDate(points.last?.date)
            )

        case .bodyBattery:
            let morning = assessment.bodyBatteryMorning
            let current = assessment.bodyBatteryCurrent
            let value = current.map(String.init) ?? morning.map(String.init) ?? "—"
            let level = SummaryLevelRingModel(progress: (current ?? morning).map { Double($0) / 100.0 })
            let context: String
            if morning == nil && current == nil {
                context = "需要恢复分、昨夜睡眠与起床时间"
            } else {
                context = ""
            }
            let points = assessment.bodyBatteryTimeline
            let forecast = assessment.bodyBatteryForecast
            let facts = [
                SummaryFact(title: "晨间起点", value: assessment.bodyBatteryMorning.map(String.init) ?? "—"),
                SummaryFact(title: "清醒", value: assessment.batteryAwakeHours.map { String(format: "%.1f 小时", $0) } ?? "—"),
                SummaryFact(title: "今日步数", value: assessment.batterySteps.map { "\(Int($0.rounded()))" } ?? "—"),
                SummaryFact(title: "今日训练", value: "\(Int(assessment.batteryTodayTSS.rounded())) TSS")
            ]
            return SummaryModuleSnapshot(
                title: "身体电量",
                shortTitle: "电量",
                icon: kind.icon,
                tint: functional ? InraModulePalette.bodyBattery(current ?? morning) : Color.inraAccent,
                value: value,
                unit: value == "—" ? "" : "/100",
                badge: "实验性",
                context: context,
                gauge: current.map { Double($0) / 100.0 } ?? morning.map { Double($0) / 100.0 },
                ring: SummaryRingDescriptor(
                    kind: .level(level),
                    valueText: value,
                    unit: value == "—" ? "" : "/100",
                    accessibilityText: level.progress.map { _ in "身体电量，\(value) / 100，实验性估算" }
                        ?? "身体电量，数据不足"
                ),
                points: points,
                forecastPoints: forecast,
                facts: facts,
                chartTitle: "",
                chartMeta: "",
                chartStart: "",
                chartEnd: ""
            )

        case .fatigue:
            let ready = load.hasEnoughHistory
            let points = Array(load.points.suffix(trendWindow)).map {
                TrendPoint(date: $0.date, value: $0.atl, segment: 0)
            }
            let atl = load.latest?.atl
            return SummaryModuleSnapshot(
                title: "疲劳",
                shortTitle: "疲劳",
                icon: kind.icon,
                tint: functional ? InraModulePalette.orange : Color.inraAccent,
                value: ready ? atl.map { String(format: "%.0f", $0) } ?? "—" : "—",
                unit: "",
                badge: nil,
                context: "",
                gauge: ready ? atl.map { min(max($0 / 100.0, 0), 1) } : nil,
                points: points,
                chartTitle: "疲劳趋势",
                chartMeta: "近 42 天",
                chartStart: summaryShortDate(points.first?.date),
                chartEnd: summaryShortDate(points.last?.date)
            )

        case .steps:
            let steps = model.health.stepsToday ?? 0
            let usingCachedSnapshot = model.healthIsShowingCachedSnapshot
            var facts: [SummaryFact] = []
            facts.append(SummaryFact(
                title: usingCachedSnapshot ? "上次快照" : "今天累计",
                value: "\(Int(steps.rounded())) 步"
            ))
            facts.append(SummaryFact(title: "来源", value: "Apple 健康"))
            facts.append(SummaryFact(title: "用于", value: "身体电量估算"))
            return SummaryModuleSnapshot(
                title: usingCachedSnapshot ? "步数" : "今日步数",
                shortTitle: "步数",
                icon: kind.icon,
                tint: functional ? InraModulePalette.green : Color.inraAccent,
                value: "\(Int(steps.rounded()))",
                unit: "步",
                badge: usingCachedSnapshot ? "上次快照" : "今天",
                context: "",
                gauge: min(max(steps / 1000.0, 0), 1),
                facts: facts
            )

        case .trainingLoad:
            let ready = load.hasEnoughHistory
            let points = Array(load.points.suffix(trendWindow)).map {
                TrendPoint(date: $0.date, value: $0.ctl, segment: 0)
            }
            let ctl = load.latest?.ctl
            return SummaryModuleSnapshot(
                title: "体能",
                shortTitle: "体能",
                icon: kind.icon,
                tint: functional ? InraModulePalette.blue : Color.inraAccent,
                value: ready ? ctl.map { String(format: "%.0f", $0) } ?? "—" : "—",
                unit: "",
                badge: nil,
                context: "",
                gauge: ready ? ctl.map { min(max($0 / 100.0, 0), 1) } : nil,
                points: points,
                chartTitle: "体能趋势",
                chartMeta: "近 42 天",
                chartStart: summaryShortDate(points.first?.date),
                chartEnd: summaryShortDate(points.last?.date)
            )

        case .form:
            let ready = load.hasEnoughHistory
            let points = Array(load.points.suffix(trendWindow)).map {
                TrendPoint(date: $0.date, value: load.formValue(for: $0), segment: 0)
            }
            // The status word is decided from the number shown on the card.
            // Keeping one decimal prevents "-10 · 适宜" when the raw value is
            // just below the -10 threshold; it also agrees with the marker.
            let formValue = load.currentFormValue.map { ($0 * 10).rounded() / 10 }
            let gauge: Double? = formValue.map {
                min(max(0.5 + $0 / (load.isPercent ? 200 : 100), 0), 1)
            }
            let statusRing = SummaryStatusRingModel.form(
                value: formValue,
                ready: ready,
                isPercent: load.isPercent
            )
            let unit = ready ? (load.isPercent ? "%" : "") : ""
            let valueText = ready ? formValue.map { String(format: "%.1f", $0) } ?? "—" : "—"
            return SummaryModuleSnapshot(
                title: "状态",
                shortTitle: "状态",
                icon: kind.icon,
                tint: functional ? load.status.tint : Color.inraAccent,
                value: valueText,
                unit: unit,
                badge: nil,
                context: "",
                gauge: ready ? gauge : nil,
                ring: SummaryRingDescriptor(
                    kind: .status(statusRing),
                    valueText: valueText,
                    unit: unit,
                    accessibilityText: ready
                        ? "状态，\(valueText)\(unit)，\(statusRing.statusLabel)"
                        : "状态，\(statusRing.statusLabel)"
                ),
                points: points,
                chartTitle: "状态趋势",
                chartMeta: "近 42 天",
                chartStart: summaryShortDate(points.first?.date),
                chartEnd: summaryShortDate(points.last?.date)
            )

        case .checkIn:
            let checkIn = model.todayCheckIn
            let score = checkIn.map { Int(($0.subjectiveScore * 100).rounded()) }
            var facts: [SummaryFact] = []
            if let checkIn {
                facts = [
                    SummaryFact(title: "精力", value: "\(checkIn.energy) / 5"),
                    SummaryFact(title: "疲劳", value: "\(checkIn.fatigue) / 5"),
                    SummaryFact(title: "酸痛", value: "\(checkIn.soreness) / 5"),
                    SummaryFact(title: "压力", value: "\(checkIn.stress) / 5")
                ]
            }
            return SummaryModuleSnapshot(
                title: "晨间感受",
                shortTitle: "感受",
                icon: kind.icon,
                tint: functional ? InraModulePalette.yellow : Color.inraAccent,
                value: score.map(String.init) ?? "—",
                unit: score == nil ? "" : "/100",
                badge: checkIn == nil ? "未打卡" : "已记录",
                context: "",
                gauge: checkIn?.subjectiveScore,
                facts: facts
            )

        case .recentRide:
            guard let ride = model.rides.first else {
                return SummaryModuleSnapshot(
                    title: "最近骑行",
                    shortTitle: "骑行",
                    icon: kind.icon,
                    tint: functional ? InraModulePalette.green : Color.inraAccent,
                    value: "—",
                    unit: "",
                    badge: nil,
                    context: "还没有骑行记录 · 连接 iGPSPORT 后自动同步",
                    gauge: nil
                )
            }
            let value = ride.distanceM.map { String(format: "%.1f", $0 / 1000.0) } ?? "—"
            var facts: [SummaryFact] = []
            facts.append(SummaryFact(title: "时长", value: InraFormat.compactDuration(ride.durationSec)))
            facts.append(SummaryFact(title: "平均功率", value: InraFormat.watts(ride.avgPower)))
            facts.append(SummaryFact(title: "平均心率", value: ride.avgHR.map { "\(Int($0.rounded())) 次/分" } ?? "—"))
            facts.append(SummaryFact(title: "TSS", value: ride.tss.map { String(format: "%.1f", $0) } ?? "—"))
            return SummaryModuleSnapshot(
                title: "最近骑行",
                shortTitle: "骑行",
                icon: kind.icon,
                tint: functional ? InraModulePalette.green : Color.inraAccent,
                value: value,
                unit: value == "—" ? "" : "km",
                badge: summaryShortDate(ride.startAt),
                context: "\(summaryShortDate(ride.startAt)) · \(ride.displayTitle)",
                gauge: ride.durationSec.map { min(max($0 / 3600.0, 0), 1) },
                facts: facts
            )

        case .appleWorkout:
            guard let workout = model.health.latestWorkout else {
                return SummaryModuleSnapshot(
                    title: "Apple 健身",
                    shortTitle: "健身",
                    icon: kind.icon,
                    tint: functional ? InraModulePalette.pink : Color.inraAccent,
                    value: "—",
                    unit: "",
                    badge: nil,
                    context: "还没有 Apple 健身训练",
                    gauge: nil
                )
            }
            var facts: [SummaryFact] = [
                SummaryFact(title: "类型", value: workout.title),
                SummaryFact(title: "时长", value: InraFormat.compactDuration(workout.durationSec)),
                SummaryFact(title: "开始", value: summaryShortDate(workout.start))
            ]
            if let calories = workout.calories {
                facts.append(SummaryFact(title: "热量", value: String(format: "%.0f kcal", calories)))
            }
            return SummaryModuleSnapshot(
                title: "Apple 健身",
                shortTitle: "健身",
                icon: kind.icon,
                tint: functional ? InraModulePalette.pink : Color.inraAccent,
                value: InraFormat.compactDuration(workout.durationSec),
                unit: "",
                badge: summaryShortDate(workout.start),
                context: "\(summaryShortDate(workout.start)) · \(workout.title)",
                gauge: min(max(workout.durationSec / 3600.0, 0), 1),
                facts: facts
            )
        }
    }

    /// VoiceOver and first-use explanations carry the exact statistic name;
    /// the two-cell card itself never prints "7 日均值" or another caption.
    private func referenceRingDescriptor(
        model: SummaryReferenceRingModel?,
        current: Double?,
        currentText: String,
        unit: String,
        metric: String,
        currentLongText: String,
        referenceName: String,
        decimals: Int
    ) -> SummaryRingDescriptor {
        let shownUnit = current == nil ? "" : unit
        let accessibilityText: String
        if let model {
            let referenceText = String(format: "%.\(decimals)f", model.reference)
            let deltaText = String(format: "%.\(decimals)f", abs(model.delta))
            let relation: String
            switch model.direction {
            case .above: relation = "，高 \(deltaText) \(unit)"
            case .below: relation = "，低 \(deltaText) \(unit)"
            case .equal: relation = "，与参照相同"
            }
            accessibilityText = "\(metric)，\(currentLongText) \(currentText) \(unit)，\(referenceName) \(referenceText) \(unit)\(relation)"
        } else if current != nil {
            accessibilityText = "\(metric)，\(currentLongText) \(currentText) \(shownUnit)，近 7 日有效数据不足，暂不比较"
        } else {
            accessibilityText = "\(metric)，暂无有效数据"
        }
        return SummaryRingDescriptor(
            kind: .reference(model),
            valueText: currentText,
            unit: shownUnit,
            accessibilityText: accessibilityText
        )
    }
}

private struct SummaryFact {
    let title: String
    let value: String
}

private struct SummaryModuleSnapshot {
    let title: String
    let shortTitle: String
    let icon: String
    var tint: Color
    let value: String
    let unit: String
    var badge: String? = nil
    var context: String = ""
    var gauge: Double? = nil
    var ring: SummaryRingDescriptor? = nil
    var points: [TrendPoint] = []
    var forecastPoints: [TrendPoint] = []
    var baseline: Double? = nil
    var baselineRange: ClosedRange<Double>? = nil
    var facts: [SummaryFact] = []
    var chartTitle: String = ""
    var chartMeta: String = ""
    var chartStart: String = ""
    var chartEnd: String = ""
    var chartStyle: InraChartStyle = .capsule
}

private func summaryShortDate(_ date: Date?) -> String {
    guard let date else { return "" }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "zh_CN")
    formatter.dateFormat = "M/d"
    return formatter.string(from: date)
}

private func summaryTime(_ date: Date?) -> String {
    guard let date else { return "—" }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "zh_CN")
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}

private func summaryLoadPoints(rides: [RideSummary], now: Date) -> [TrendPoint] {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: now)
    var points: [TrendPoint] = []
    for offset in stride(from: 6, through: 0, by: -1) {
        guard let day = calendar.date(byAdding: .day, value: -offset, to: today),
              let next = calendar.date(byAdding: .day, value: 1, to: day) else { continue }
        let total = rides.reduce(0.0) { partial, ride in
            guard let start = ride.startAt, start >= day, start < next else { return partial }
            return partial + (ride.tss ?? 0)
        }
        points.append(TrendPoint(date: day, value: total, segment: 0))
    }
    return points
}

// MARK: - Size-specific layouts

private struct SummarySizedModuleContent: View {
    let snapshot: SummaryModuleSnapshot
    let size: GridSize

    var body: some View {
        Group {
            switch (size.width, size.height) {
            case (1, 1):
                tiny
            case (1, 2):
                verticalInstrument
            case (2, 1):
                horizontalInstrument(fullTitle: true, showsContext: false)
            case (4, 1):
                horizontalInstrument(fullTitle: true, showsContext: true)
            case (2, 2):
                standard
            case (2, 4):
                tall
            case (4, 2):
                wide
            case (4, 4):
                largeSquare
            default:
                standard
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: shared pieces

    private func header(fullTitle: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: snapshot.icon)
                .font(.inraSystem(size: 14, weight: .semibold))
                .foregroundStyle(snapshot.tint)
            Text(fullTitle ? snapshot.title : snapshot.shortTitle)
                .font(.inraSystem(size: 16, weight: .semibold))
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 4)
        }
    }

    private func valueLine(
        base: CGFloat,
        unitSize: CGFloat = 13,
        ringOverride: SummaryRingDescriptor? = nil
    ) -> some View {
        let valueText = ringOverride?.valueText ?? snapshot.value
        let unitText = ringOverride?.unit ?? snapshot.unit
        return HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(valueText)
                .font(.inraSystem(size: base, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            if !unitText.isEmpty {
                Text(unitText)
                    .font(.inraSystem(size: unitSize, weight: .regular))
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(1)
            }
        }
    }

    private func contextText(lineLimit: Int) -> some View {
        Text(snapshot.context)
            .font(.inraSystem(size: 11.5))
            .foregroundStyle(Color.inraSecondaryText)
            .lineLimit(lineLimit)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func chartBlock(height: CGFloat, lineWidth: CGFloat = 1.8) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(snapshot.chartTitle)
                    .font(.inraSystem(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.inraText)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(snapshot.chartMeta)
                    .font(.inraSystem(size: 10.5))
                    .foregroundStyle(Color.inraTertiaryText)
                    .lineLimit(1)
            }
    SummarySparkline(
        points: snapshot.points,
        style: snapshot.chartStyle,
        baseline: snapshot.baseline,
        tint: snapshot.tint,
        lineWidth: lineWidth,
        baselineRange: snapshot.baselineRange, valueFormat: snapshot.unit == "ms" || snapshot.unit == "小时" ? "%.1f" : "%.0f", unit: snapshot.unit
            )
            .frame(height: height)
            HStack {
                Text(snapshot.chartStart)
                Spacer(minLength: 4)
                Text(snapshot.chartEnd)
            }
            .font(.inraSystem(size: 10.5))
            .foregroundStyle(Color.inraTertiaryText)
        }
    }

    @ViewBuilder
    private func evidenceOrGauge(paddingTop: CGFloat = 8) -> some View {
        if snapshot.points.count >= 2 {
            chartBlock(height: 100)
                .padding(.top, paddingTop)
        }
    }

    // MARK: 1 × 1

    private var tiny: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(snapshot.title)
                .font(.inraSystem(size: 12.5, weight: .semibold))
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Spacer(minLength: 2)
            Text(snapshot.value)
                .font(.inraSystem(size: 30, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: 1 × 2 / 2 × 1 / 4 × 1 instruments

    private var verticalInstrument: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Image(systemName: snapshot.icon)
                    .font(.inraSystem(size: 12, weight: .semibold))
                    .foregroundStyle(snapshot.tint)
                Text(snapshot.shortTitle)
                    .font(.inraSystem(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(1)
            }
            if let ring = snapshot.ring {
                Spacer(minLength: 1)
                VStack(spacing: 2) {
                    SummaryRingGauge(
                        ring: ring,
                        tint: snapshot.tint,
                        style: snapshot.chartStyle,
                        size: 68,
                        showsCenterValue: true
                    )
                    if let label = ring.statusLabel {
                        Text(label)
                            .font(.inraSystem(size: 11, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 3)
                valueLine(base: 25, unitSize: 10.5)
                if let badge = snapshot.badge, !badge.isEmpty {
                    Text(badge)
                        .font(.inraSystem(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.inraSecondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func horizontalInstrument(fullTitle: Bool, showsContext: Bool) -> some View {
        // A status word shares the title line on the short 2×1 card. Use the
        // short name there so "恢复程度 · 平衡" never truncates the identity.
        let titleForWidth = snapshot.ring?.statusLabel == nil ? snapshot.title : snapshot.shortTitle
        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: snapshot.icon)
                        .font(.inraSystem(size: 13, weight: .semibold))
                        .foregroundStyle(snapshot.tint)
                    Text(fullTitle ? titleForWidth : snapshot.shortTitle)
                        .font(.inraSystem(size: 14, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    if let label = snapshot.ring?.statusLabel {
                        Text("· \(label)")
                            .font(.inraSystem(size: 11, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                if showsContext, !snapshot.context.isEmpty {
                    Text(snapshot.context)
                        .font(.inraSystem(size: 11.5))
                        .foregroundStyle(Color.inraSecondaryText)
                        .lineLimit(1)
                }
                if !showsContext {
                    Spacer(minLength: 0)
                    valueLine(
                        base: snapshot.ring == nil ? 30 : 28,
                        ringOverride: snapshot.ring
                    )
                }
            }
            if showsContext {
                Spacer(minLength: 4)
                valueLine(base: 30, ringOverride: snapshot.ring)
            } else {
                Spacer(minLength: 4)
            }
            if let ring = snapshot.ring {
                SummaryRingGauge(
                    ring: ring,
                    tint: snapshot.tint,
                    style: snapshot.chartStyle,
                    size: 52,
                    showsCenterValue: false
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    // MARK: 2 × 2

    private var standard: some View {
        VStack(alignment: .leading, spacing: 4) {
            header()
            if snapshot.points.count >= 2 {
                valueLine(base: 38)
                if !snapshot.context.isEmpty {
                    contextText(lineLimit: 3)
                }
                Spacer(minLength: 2)
    SummarySparkline(
        points: snapshot.points,
        style: snapshot.chartStyle,
        baseline: snapshot.baseline,
        tint: snapshot.tint,
        baselineRange: snapshot.baselineRange, valueFormat: snapshot.unit == "ms" || snapshot.unit == "小时" ? "%.1f" : "%.0f", unit: snapshot.unit
                )
                .frame(height: 35)
                .padding(.top, 2)
            } else {
                Spacer(minLength: 2)
                valueLine(base: 38)
                if !snapshot.context.isEmpty {
                    contextText(lineLimit: 3)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: 2 × 4

    private var tall: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(fullTitle: true)
            valueLine(base: 42)
                .padding(.top, 10)
            if !snapshot.context.isEmpty {
                contextText(lineLimit: 2)
                    .padding(.top, 4)
            }
            if snapshot.forecastPoints.count >= 2 {
                SummaryBodyBatteryDayChart(
                    observed: snapshot.points,
                    forecast: snapshot.forecastPoints,
                    tint: snapshot.tint,
                    allowsScrubbing: false
                )
                .frame(height: 140)
                .padding(.top, 10)
            } else {
                evidenceOrGauge(paddingTop: 10)
            }
            Spacer(minLength: 8)
            if !snapshot.facts.isEmpty {
                SummaryFactGrid(facts: snapshot.facts)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: 4 × 2

    @ViewBuilder
    private var wide: some View {
        if snapshot.forecastPoints.count >= 2 {
            bodyBatteryWide
        } else if snapshot.points.count >= 2 {
            trendWide
        } else {
            regularWide
        }
    }

    private var bodyBatteryWide: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                header(fullTitle: true)
                Spacer(minLength: 2)
                valueLine(base: 44)
            }
            .frame(width: 108, alignment: .topLeading)

            SummaryBodyBatteryDayChart(
                observed: snapshot.points,
                forecast: snapshot.forecastPoints,
                tint: snapshot.tint,
                allowsScrubbing: false
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var trendWide: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                header(fullTitle: true)
                Spacer(minLength: 2)
                valueLine(base: 44)
                if !snapshot.context.isEmpty {
                    contextText(lineLimit: 3)
                        .padding(.top, 3)
                }
            }
            .frame(width: 126, alignment: .topLeading)

            VStack(alignment: .leading, spacing: 2) {
    SummarySparkline(
        points: snapshot.points,
        style: snapshot.chartStyle,
        baseline: snapshot.baseline,
        tint: snapshot.tint,
        lineWidth: 2.0,
        baselineRange: snapshot.baselineRange, valueFormat: snapshot.unit == "ms" || snapshot.unit == "小时" ? "%.1f" : "%.0f", unit: snapshot.unit
                )
                .frame(maxHeight: .infinity)
                HStack {
                    Text(snapshot.chartStart)
                    Spacer(minLength: 4)
                    Text(snapshot.chartEnd)
                }
                .font(.inraSystem(size: 10.5))
                .foregroundStyle(Color.inraTertiaryText)
            }
            .padding(.top, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var regularWide: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                header(fullTitle: true)
                Spacer(minLength: 2)
                valueLine(base: 44)
                if !snapshot.context.isEmpty {
                    contextText(lineLimit: 3)
                        .padding(.top, 3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)

            SummaryFactList(facts: snapshot.facts)
            .frame(width: 142, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: 4 × 4 (recentRide only)

    private var largeSquare: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(fullTitle: true)
            valueLine(base: 54)
                .padding(.top, 12)
            if !snapshot.context.isEmpty {
                contextText(lineLimit: 3)
                    .padding(.top, 4)
            }
            evidenceOrGauge(paddingTop: 12)
            Spacer(minLength: 10)
            if !snapshot.facts.isEmpty {
                SummaryFactGrid(facts: snapshot.facts)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct SummaryFactGrid: View {
    let facts: [SummaryFact]

    private let columns = [
        GridItem(.flexible(minimum: 0), spacing: 12, alignment: .leading),
        GridItem(.flexible(minimum: 0), spacing: 0, alignment: .leading)
    ]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 7) {
            ForEach(Array(facts.prefix(4).enumerated()), id: \.offset) { _, fact in
                VStack(alignment: .leading, spacing: 2) {
                    Text(fact.title)
                        .font(.inraSystem(size: 11, weight: .medium))
                        .foregroundStyle(Color.inraTertiaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(fact.value)
                        .font(.inraSystem(size: 13, weight: .medium))
                        .foregroundStyle(Color.inraText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct SummaryFactList: View {
    let facts: [SummaryFact]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(facts.prefix(4).enumerated()), id: \.offset) { index, fact in
                if index > 0 {
                    Rectangle()
                        .fill(Color.inraSeparator.opacity(0.75))
                        .frame(height: 0.6)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(fact.title)
                        .font(.inraSystem(size: 12))
                        .foregroundStyle(Color.inraSecondaryText)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(fact.value)
                        .font(.inraSystem(size: 13, weight: .medium))
                        .foregroundStyle(Color.inraText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Body Battery full-day chart

/// 00:00 → 24:00 chart. Solid: model-backed history up to now. Dashed: a
/// projection from now to midnight using the current average drain rate.
struct SummaryBodyBatteryDayChart: View {
    let observed: [TrendPoint]
    let forecast: [TrendPoint]
    let tint: Color
    /// Summary tiles keep normal vertical scrolling; the detail page remains
    /// scrubbable through the shared direction-locked chart gesture.
    var allowsScrubbing: Bool = true
    var modeForDate: ((Date) -> String?)? = nil
    @State private var selectedDate: Date?
    @AppStorage("inra.chart_style.v1.bodyBattery") private var chartStyleRaw = InraChartStyle.capsule.rawValue

    var body: some View {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: observed.first?.date ?? forecast.first?.date ?? Date())
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
        let daySpan = max(dayEnd.timeIntervalSince(dayStart), 1)

        VStack(spacing: 2) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                let activeReading = selectedReading
                let sortedObserved = observed.sorted { $0.date < $1.date }
                let sortedForecast = forecast.sorted { $0.date < $1.date }

                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        let topPad: CGFloat = 28
                        let bottomPad: CGFloat = 2
                        let plotHeight = max(20, size.height - topPad - bottomPad)
                        let plotWidth = max(20, size.width - 4)
                        let left: CGFloat = 2
                        let all = sortedObserved + sortedForecast
                        let typicalGap = zip(all, all.dropFirst()).map { max($1.date.timeIntervalSince($0.date), 1) }.sorted()
                        let medianGap = typicalGap.isEmpty ? daySpan / 48 : typicalGap[typicalGap.count / 2]
                        let slotWidth = plotWidth * CGFloat(medianGap / daySpan)
                        let barWidth = min(5.2, max(2.2, slotWidth * 0.38))

                        func x(_ date: Date) -> CGFloat {
                            let fraction = min(max(date.timeIntervalSince(dayStart) / daySpan, 0), 1)
                            return left + plotWidth * CGFloat(fraction)
                        }
                        func y(_ value: Double) -> CGFloat {
                            let level = min(max(value / 100.0, 0), 1)
                            return topPad + plotHeight * CGFloat(1 - level)
                        }
                        func draw(_ point: TrendPoint, isForecast: Bool) {
                            let xx = x(point.date)
                            let valueTop = y(point.value)
                            // Keep the capsule shape, but use two thirds of the
                            // previous length so the full-day chart reads as a
                            // lighter trail rather than heavy columns.
                            let capsuleLength = min(18, max(8, size.height * 0.12)) * (2.0 / 3.0)
                            let rect = CGRect(
                                x: xx - barWidth / 2,
                                y: valueTop,
                                width: barWidth,
                                height: max(3, min(capsuleLength, size.height - bottomPad - valueTop))
                            )
                            let palette = capsuleColors(for: point.value, isForecast: isForecast)
                            context.fill(
                                Path(roundedRect: rect, cornerRadius: barWidth / 2),
                                with: .linearGradient(
                                    Gradient(colors: palette),
                                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                                )
                            )
                            if let activeReading, activeReading.point.date == point.date, activeReading.isForecast == isForecast {
                                context.stroke(
                                    Path(roundedRect: rect.insetBy(dx: -1.3, dy: -1.3), cornerRadius: barWidth / 2 + 1.3),
                                    with: .color(Color.white.opacity(0.82)),
                                    style: StrokeStyle(lineWidth: 1.1)
                                )
                            }
                        }

                        if InraChartStyle(rawValue: chartStyleRaw) == .line {
                            let visibleForecast = sortedForecast.filter {
                                $0.date > (sortedObserved.last?.date ?? .distantPast)
                            }
                            for (index, series) in [sortedObserved, visibleForecast].enumerated() {
                                guard series.count >= 2 else { continue }
                                let isForecast = index == 1
                                var line = Path()
                                for (pointIndex, point) in series.enumerated() {
                                    let position = CGPoint(x: x(point.date), y: y(point.value))
                                    if pointIndex == 0 { line.move(to: position) } else { line.addLine(to: position) }
                                }
                                context.stroke(
                                    line,
                                    with: lineShading(
                                        isForecast: isForecast,
                                        top: topPad,
                                        bottom: topPad + plotHeight
                                    ),
                                    style: StrokeStyle(
                                        lineWidth: isForecast ? 1.6 : 2.0,
                                        lineCap: .round,
                                        lineJoin: .round,
                                        dash: isForecast ? [4, 4] : []
                                    )
                                )
                            }
                            if let activeReading {
                                let px = x(activeReading.point.date)
                                let py = y(activeReading.point.value)
                                let dot = Path(ellipseIn: CGRect(x: px - 2.8, y: py - 2.8, width: 5.6, height: 5.6))
                                context.fill(dot, with: .color(tint))
                                context.stroke(dot, with: .color(Color.white.opacity(0.85)), style: StrokeStyle(lineWidth: 1))
                            }
                        } else {
                            for point in sortedObserved { draw(point, isForecast: false) }
                            for point in sortedForecast where point.date > (sortedObserved.last?.date ?? .distantPast) {
                                draw(point, isForecast: true)
                            }
                        }

                        if let activeReading {
                            let xx = x(activeReading.point.date)
                            var guide = Path()
                            guide.move(to: CGPoint(x: xx, y: topPad))
                            guide.addLine(to: CGPoint(x: xx, y: size.height - bottomPad))
                            context.stroke(
                                guide,
                                with: .color(Color.white.opacity(0.24)),
                                style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                            )
                        }
                    }

                    // Keep only three meaningful labels: start, peak, forecast end.
                    let firstPoint = sortedObserved.first
                    let peakPoint = sortedObserved.max(by: { $0.value < $1.value })
                    if let first = firstPoint, !isDuplicateLabel(first, peakPoint) {
                        let point = position(first.date, value: first.value, width: width, height: height, dayStart: dayStart, daySpan: daySpan)
                        Text("\(Int(first.value.rounded()))")
                            .font(.inraSystem(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraSecondaryText)
                            .frame(width: 26, alignment: .center)
                            .position(x: max(15, point.x), y: max(12, point.y - 11))
                            .allowsHitTesting(false)
                    }
                    if let peak = peakPoint {
                        let point = position(peak.date, value: peak.value, width: width, height: height, dayStart: dayStart, daySpan: daySpan)
                        Text("\(Int(peak.value.rounded()))")
                            .font(.inraSystem(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraText)
                            .frame(width: 26, alignment: .center)
                            .position(x: point.x, y: max(12, point.y - 12))
                            .allowsHitTesting(false)
                    }
                    if let last = sortedForecast.last ?? sortedObserved.last,
                       !isDuplicateLabel(last, peakPoint),
                       !isDuplicateLabel(last, firstPoint) {
                        let point = position(last.date, value: last.value, width: width, height: height, dayStart: dayStart, daySpan: daySpan)
                        Text("\(Int(last.value.rounded()))")
                            .font(.inraSystem(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraSecondaryText)
                            .frame(width: 26, alignment: .center)
                            .position(x: min(max(15, width - 14), point.x), y: max(12, point.y - 11))
                            .allowsHitTesting(false)
                    }
                }
                .overlay(alignment: .topLeading) {
                    if let activeReading {
                        let point = position(
                            activeReading.point.date,
                            value: activeReading.point.value,
                            width: width,
                            height: height,
                            dayStart: dayStart,
                            daySpan: daySpan
                        )
                        ChartScrubReadout(
                            date: activeReading.point.date,
                            value: "\(Int(activeReading.point.value.rounded()))",
                            comparison: activeReading.isForecast
                                ? "预测"
                                : (modeForDate?(activeReading.point.date) ?? "日常清醒"),
                            timeOnly: true
                        )
                        .position(
                            x: min(max(point.x, 88), max(88, width - 88)),
                            y: 18
                        )
                        .allowsHitTesting(false)
                    }
                }
                .contentShape(Rectangle())
                .chartScrubGesture(enabled: allowsScrubbing, onEnded: { selectedDate = nil }) { location in
                    let fraction = min(max(location.x / max(width, 1), 0), 1)
                    let target = dayStart.addingTimeInterval(daySpan * Double(fraction))
                    let candidates = sortedObserved.map { ($0, false) } + sortedForecast.map { ($0, true) }
                    guard let nearest = candidates.min(by: { lhs, rhs in
                        let ld = abs(lhs.0.date.timeIntervalSince(target))
                        let rd = abs(rhs.0.date.timeIntervalSince(target))
                        if ld == rd { return !lhs.1 && rhs.1 }
                        return ld < rd
                    }) else { return }
                    if selectedDate != nearest.0.date {
                        selectedDate = nearest.0.date
                        InraHaptics.selection()
                    }
                }
            }
            HStack {
                Text("00")
                Spacer(minLength: 2)
                Text("12")
                Spacer(minLength: 2)
                Text("24")
            }
            .font(.inraSystem(size: 10))
            .foregroundStyle(Color.inraTertiaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("全天身体电量胶囊柱。实心柱为按时间分段的已有估算，淡色柱为之后按日常清醒速率的外推。")
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住横向拖动可查看某个时间点的电量")
    }

    private var selectedReading: (point: TrendPoint, isForecast: Bool)? {
        guard let selectedDate else { return nil }
        let candidates = observed.map { ($0, false) } + forecast.map { ($0, true) }
        return candidates.min { lhs, rhs in
            let ld = abs(lhs.0.date.timeIntervalSince(selectedDate))
            let rd = abs(rhs.0.date.timeIntervalSince(selectedDate))
            if ld == rd { return !lhs.1 && rhs.1 }
            return ld < rd
        }
    }

    private var accessibilitySelection: String {
        guard let selectedReading else { return "未选择时间点，可按住横向拖动查看" }
        let mode = selectedReading.isForecast
            ? "预测"
            : (modeForDate?(selectedReading.point.date) ?? "日常清醒")
        let time = selectedReading.point.date.formatted(date: .omitted, time: .shortened)
        return "已选 \(time)，\(Int(selectedReading.point.value.rounded()))，\(mode)"
    }

    private func capsuleColors(for value: Double, isForecast: Bool) -> [Color] {
        let top: Color
        if value >= 60 {
            top = tint
        } else if value >= 35 {
            top = Color(red: 1.0, green: 0.76, blue: 0.35)
        } else {
            top = Color(red: 1.0, green: 0.47, blue: 0.38)
        }
        return [top.opacity(isForecast ? 0.44 : 0.96), top.opacity(isForecast ? 0.16 : 0.52)]
    }

    private func isDuplicateLabel(_ point: TrendPoint, _ other: TrendPoint?) -> Bool {
        guard let other else { return false }
        return BodyBatteryDayChartLabels.duplicates(
            date: point.date,
            value: point.value,
            otherDate: other.date,
            otherValue: other.value
        )
    }

    private func lineShading(isForecast: Bool, top: CGFloat, bottom: CGFloat) -> GraphicsContext.Shading {
        let topAlpha = isForecast ? 0.44 : 0.96
        let bottomAlpha = isForecast ? 0.16 : 0.52
        func alpha(_ progress: Double) -> Double {
            bottomAlpha + (topAlpha - bottomAlpha) * progress
        }
        let low = Color(red: 1.0, green: 0.47, blue: 0.38)
        let medium = Color(red: 1.0, green: 0.76, blue: 0.35)
        let stops: [Gradient.Stop] = [
            .init(color: low.opacity(alpha(0)), location: 0),
            .init(color: medium.opacity(alpha(0.35)), location: 0.35),
            .init(color: tint.opacity(alpha(0.60)), location: 0.60),
            .init(color: tint.opacity(topAlpha), location: 1),
        ]
        return .linearGradient(
            Gradient(stops: stops),
            startPoint: CGPoint(x: 0, y: bottom),
            endPoint: CGPoint(x: 0, y: top)
        )
    }

    private func position(
        _ date: Date,
        value: Double,
        width: CGFloat,
        height: CGFloat,
        dayStart: Date,
        daySpan: TimeInterval
    ) -> CGPoint {
        let fraction = min(max(date.timeIntervalSince(dayStart) / daySpan, 0), 1)
        let level = min(max(value / 100.0, 0), 1)
        let topPad: CGFloat = 28
        let bottomPad: CGFloat = 2
        return CGPoint(
            x: 2 + max(20, width - 4) * CGFloat(fraction),
            y: topPad + (height - topPad - bottomPad) * CGFloat(1 - level)
        )
    }
}
// MARK: - Sparkline

struct SummarySparkline: View {
    let points: [TrendPoint]
    var style: InraChartStyle = .capsule
    let baseline: Double?
    let tint: Color
    var lineWidth: CGFloat = 1.7
    var baselineRange: ClosedRange<Double>? = nil
    var valueFormat: String = "%.1f"
    var unit: String = ""
    var baselineLabel: String = "基线"
    @State private var selectedDate: Date?

    private var selectedPoint: TrendPoint? {
        guard let selectedDate else { return nil }
        return points.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let activePoint = selectedPoint

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let allValues = points.map(\.value)
                        + (baseline.map { [$0] } ?? [])
                        + (baselineRange.map { [$0.lowerBound, $0.upperBound] } ?? [])
                    guard let minimum = allValues.min(),
                          let maximum = allValues.max() else { return }
                    let rawSpan = max(maximum - minimum, max(abs(maximum) * 0.02, 0.0001))
                    let low = minimum - rawSpan * 0.1
                    let high = maximum + rawSpan * 0.1
                    let span = max(high - low, 0.0001)
                    let sortedPoints = points.sorted { $0.date < $1.date }
                    let firstDate = sortedPoints.first?.date ?? Date()
                    let lastDate = sortedPoints.last?.date ?? firstDate
                    let dateSpan = max(lastDate.timeIntervalSince(firstDate), 1)

                    func xFor(_ date: Date) -> CGFloat {
                        guard sortedPoints.count >= 2 else { return size.width / 2 }
                        let fraction = date.timeIntervalSince(firstDate) / dateSpan
                        return size.width * CGFloat(min(max(fraction, 0), 1))
                    }
                    func yFor(_ value: Double) -> CGFloat {
                        size.height * (1 - CGFloat(min(max((value - low) / span, 0), 1)))
                    }

                    if let baselineRange, baselineRange.upperBound > baselineRange.lowerBound {
                        let upperY = yFor(baselineRange.upperBound)
                        let lowerY = yFor(baselineRange.lowerBound)
                        context.fill(
                            Path(CGRect(x: 0, y: upperY, width: size.width, height: max(1, lowerY - upperY))),
                            with: .color(tint.opacity(0.10))
                        )
                    }

                    if style == .line {
                        var line = Path()
                        for (index, point) in sortedPoints.enumerated() {
                            let location = CGPoint(x: xFor(point.date), y: yFor(point.value))
                            if index == 0 { line.move(to: location) } else { line.addLine(to: location) }
                        }
                        context.stroke(
                            line,
                            with: .linearGradient(
                                Gradient(colors: [tint.opacity(0.42), tint.opacity(0.90)]),
                                startPoint: CGPoint(x: 0, y: size.height),
                                endPoint: CGPoint(x: 0, y: 0)
                            ),
                            style: StrokeStyle(lineWidth: max(1.4, lineWidth), lineCap: .round, lineJoin: .round)
                        )
                        if let activePoint {
                            let px = xFor(activePoint.date)
                            let py = yFor(activePoint.value)
                            let dot = Path(ellipseIn: CGRect(x: px - 2.8, y: py - 2.8, width: 5.6, height: 5.6))
                            context.fill(dot, with: .color(tint))
                            context.stroke(dot, with: .color(Color.white.opacity(0.85)), style: StrokeStyle(lineWidth: 1))
                        }
                    } else {
                        let gaps = zip(sortedPoints, sortedPoints.dropFirst()).map { max($1.date.timeIntervalSince($0.date), 1) }.sorted()
                        let medianGap = gaps.isEmpty ? dateSpan : gaps[gaps.count / 2]
                        let barWidth = min(4.6, max(1.8, size.width * CGFloat(medianGap / dateSpan) * 0.34))
                        for point in sortedPoints {
                            let xx = xFor(point.date)
                            let top = yFor(point.value)
                            let capsuleLength = min(16, max(9, size.height * 0.28))
                            let rect = CGRect(
                                x: xx - barWidth / 2,
                                y: top,
                                width: barWidth,
                                height: max(2.5, min(capsuleLength, size.height - top))
                            )
                            let opacity = activePoint?.date == point.date ? 1.0 : 0.88
                            context.fill(
                                Path(roundedRect: rect, cornerRadius: barWidth / 2),
                                with: .linearGradient(
                                    Gradient(colors: [tint.opacity(opacity), tint.opacity(opacity * 0.42)]),
                                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                                )
                            )
                            if activePoint?.date == point.date {
                                context.stroke(
                                    Path(roundedRect: rect.insetBy(dx: -1.1, dy: -1.1), cornerRadius: barWidth / 2 + 1.1),
                                    with: .color(Color.white.opacity(0.78)),
                                    style: StrokeStyle(lineWidth: 1)
                                )
                            }
                        }
                    }

                    if let activePoint {
                        let px = xFor(activePoint.date)
                        var guide = Path()
                        guide.move(to: CGPoint(x: px, y: 0))
                        guide.addLine(to: CGPoint(x: px, y: size.height))
                        context.stroke(
                            guide,
                            with: .color(Color.white.opacity(0.3)),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                        )
                    }
                }

                if let activePoint {
                    ChartScrubReadout(
                        date: activePoint.date,
                        value: valueText(activePoint.value),
                        comparison: comparisonText(activePoint.value)
                    )
                    .position(
                        x: min(max(xPosition(for: activePoint.date, width: width), 86), max(86, width - 86)),
                        y: height > 60 ? 18 : height / 2
                    )
                    .allowsHitTesting(false)
                }
            }
            .frame(width: width, height: height, alignment: .topLeading)
            .contentShape(Rectangle())
            .chartScrubGesture(inNavigationLink: true, onEnded: { selectedDate = nil }) { location in
                let sortedPoints = points.sorted { $0.date < $1.date }
                guard sortedPoints.count >= 2 else { return }
                let firstDate = sortedPoints.first?.date ?? Date()
                let dateSpan = max(sortedPoints.last?.date.timeIntervalSince(firstDate) ?? 1, 1)
                let fraction = min(max(location.x / max(width, 1), 0), 1)
                let target = firstDate.addingTimeInterval(dateSpan * Double(fraction))
                guard let nearest = sortedPoints.min(by: {
                    abs($0.date.timeIntervalSince(target)) < abs($1.date.timeIntervalSince(target))
                }) else { return }
                if selectedDate != nearest.date {
                    selectedDate = nearest.date
                    InraHaptics.selection()
                }
            }
        }
        .onChange(of: points.count) { _, _ in selectedDate = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("胶囊趋势图")
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住拖动可查看某天的数值")
    }

    private func xPosition(for date: Date, width: CGFloat) -> CGFloat {
        let sorted = points.sorted { $0.date < $1.date }
        guard sorted.count >= 2 else { return width / 2 }
        let firstDate = sorted.first?.date ?? Date()
        let dateSpan = max(sorted.last?.date.timeIntervalSince(firstDate) ?? 1, 1)
        let fraction = date.timeIntervalSince(firstDate) / dateSpan
        return width * CGFloat(min(max(fraction, 0), 1))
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
        guard let selectedPoint else { return "未选择数据点，可按住横向拖动查看" }
        let comparison = comparisonText(selectedPoint.value).map { "，\($0)" } ?? ""
        return "已选 \(InraFormat.shortDate(selectedPoint.date))，\(valueText(selectedPoint.value))\(comparison)"
    }
}
