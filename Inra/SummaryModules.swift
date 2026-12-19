import Foundation
import SwiftUI

struct SummaryModuleBody: View {
    @EnvironmentObject private var model: InraAppModel
    let kind: SummaryModuleKind
    let style: SummaryTileStyle

    var body: some View {
        switch kind {
        case .recovery:
            RecoveryModuleContent(style: style)
        case .bodyBattery:
            BodyBatteryModuleContent(style: style)
        case .fatigue:
            FatigueModuleContent(style: style)
        case .checkIn:
            CheckInModuleContent(style: style)
        case .recentRide:
            RecentRideModuleContent(style: style)
        case .appleWorkout:
            AppleWorkoutModuleContent(style: style)
        case .hrv, .restingHR, .sleep, .steps, .trainingLoad:
            MetricModuleContent(
                presentation: metricPresentation(),
                style: style
            )
        }
    }

    private func metricPresentation() -> MetricPresentation {
        let assessment = model.recovery
        switch kind {
        case .hrv:
            let status = assessment.hrvPosition == .insufficient ? nil : assessment.hrvPosition.label
            let caption: String
            if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
                caption = "\(String(format: "%+.0f", (ratio - 1) * 100))% · 对比此前 60 天基线"
            } else if let baseline = assessment.hrvBaselineMedian {
                caption = "60 天基线 \(String(format: "%.1f", baseline)) ms · 还需 \(max(0, 14 - assessment.hrvBaselineDays)) 个有效日"
            } else {
                caption = "等待更多 HRV 样本"
            }
            return MetricPresentation(
                title: kind.title,
                icon: kind.icon,
                value: assessment.hrvRecentMedian.map { String(format: "%.1f", $0) } ?? "—",
                unit: "ms",
                caption: caption,
                status: status,
                tint: Color.inraAccent,
                points: Array(model.trendData.hrv.suffix(30)),
                baseline: assessment.hrvBaselineMedian
            )
        case .restingHR:
            let status = assessment.restingHRPosition == .insufficient ? nil : assessment.restingHRPosition.label
            let caption: String
            if let delta = assessment.restingHRDelta, assessment.restingHRBaselineDays >= 14 {
                caption = "较基线 \(String(format: "%+.1f", delta)) 次/分"
            } else if let baseline = assessment.restingHRBaseline {
                caption = "基线 \(String(format: "%.0f", baseline)) 次/分 · 还需 \(max(0, 14 - assessment.restingHRBaselineDays)) 天"
            } else {
                caption = "等待静息心率数据"
            }
            return MetricPresentation(
                title: kind.title,
                icon: kind.icon,
                value: InraFormat.bpm(assessment.restingHR),
                unit: "次/分",
                caption: caption,
                status: status,
                tint: Color.inraAccentSecondary,
                points: Array(model.trendData.restingHR.suffix(30)),
                baseline: assessment.restingHRBaseline
            )
        case .sleep:
            let caption: String
            if let seconds = assessment.lastNightSleepSeconds {
                caption = "昨夜 · \(Int((seconds / 60).rounded())) 分钟，按 8 小时参考"
            } else {
                caption = "等待昨夜睡眠数据"
            }
            return MetricPresentation(
                title: kind.title,
                icon: kind.icon,
                value: assessment.lastNightSleepSeconds.map { String(format: "%.1f", $0 / 3600) } ?? "—",
                unit: "小时",
                caption: caption,
                status: nil,
                tint: Color.inraAccentSecondary,
                points: Array(model.trendData.sleepHours.suffix(30)),
                baseline: nil
            )
        case .steps:
            return MetricPresentation(
                title: kind.title,
                icon: kind.icon,
                value: model.health.stepsToday.map { "\(Int($0.rounded()))" } ?? "—",
                unit: "步",
                caption: "今天 · 来自 Apple 健康",
                status: nil,
                tint: Color.inraAccent,
                points: [],
                baseline: nil
            )
        case .trainingLoad:
            return MetricPresentation(
                title: kind.title,
                icon: kind.icon,
                value: "\(Int(assessment.load7dTSS.rounded()))",
                unit: "TSS",
                caption: "近 7 天已同步骑行 · 最近 24h \(Int(assessment.loadLast24hTSS.rounded()))",
                status: nil,
                tint: Color.inraAccentSecondary,
                points: [],
                baseline: nil
            )
        default:
            return MetricPresentation(
                title: kind.title,
                icon: kind.icon,
                value: "—",
                unit: "",
                caption: "",
                status: nil,
                tint: Color.inraAccent,
                points: [],
                baseline: nil
            )
        }
    }
}

struct MetricPresentation {
    let title: String
    let icon: String
    let value: String
    let unit: String
    let caption: String
    let status: String?
    let tint: Color
    let points: [TrendPoint]
    let baseline: Double?
}

struct MetricModuleContent: View {
    let presentation: MetricPresentation
    let style: SummaryTileStyle

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            if width < 110 || height < 92 {
                micro(width: width, height: height)
            } else if width > height * 1.45 {
                wide(width: width, height: height)
            } else {
                regular(width: width, height: height)
            }
        }
    }

    private func micro(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: presentation.icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(presentation.tint)
                Text(presentation.title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(presentation.value)
                    .font(.system(size: min(34, max(20, width * 0.32)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                if width > 84 {
                    Text(presentation.unit)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                        .lineLimit(1)
                }
            }
            if height > 104 {
                Text(presentation.caption)
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(height > 150 ? 4 : 2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if height > 170, presentation.points.count >= 2 {
                SummarySparkline(
                    points: presentation.points,
                    baseline: presentation.baseline,
                    tint: presentation.tint
                )
                .frame(height: 34)
                .padding(.top, 2)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func wide(width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Image(systemName: presentation.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(presentation.tint)
                    Text(presentation.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(style.primary)
                        .lineLimit(1)
                }
                if let status = presentation.status {
                    Text(status)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 5)
            if width > 270, height > 95, presentation.points.count >= 2 {
                SummarySparkline(
                    points: presentation.points,
                    baseline: presentation.baseline,
                    tint: presentation.tint
                )
                .frame(width: min(95, width * 0.27), height: 38)
            }
            VStack(alignment: .trailing, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(presentation.value)
                        .font(.system(size: 29, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(style.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Text(presentation.unit)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                        .lineLimit(1)
                }
                Text(presentation.caption)
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(width: width, height: height, alignment: .leading)
    }

    private func regular(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: presentation.icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(presentation.tint)
                Text(presentation.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let status = presentation.status {
                    Text(status)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(presentation.value)
                    .font(.system(size: min(40, max(24, width * 0.26)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(presentation.unit)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(style.tertiary)
                    .lineLimit(1)
            }
            Text(presentation.caption)
                .font(.system(size: 10.5))
                .foregroundStyle(style.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            if height > 172, presentation.points.count >= 2 {
                SummarySparkline(
                    points: presentation.points,
                    baseline: presentation.baseline,
                    tint: presentation.tint
                )
                .frame(height: min(58, max(30, height * 0.23)))
                .padding(.top, 2)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }
}

struct SummarySparkline: View {
    let points: [TrendPoint]
    let baseline: Double?
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let allValues = points.map(\.value) + (baseline.map { [$0] } ?? [])
            let minimum = allValues.min() ?? 0
            let maximum = allValues.max() ?? 1
            let span = max(maximum - minimum, 0.0001)
            let groups = Dictionary(grouping: points, by: \.segment).sorted { $0.key < $1.key }

            ZStack {
                if let baseline {
                    let y = height * (1 - CGFloat((baseline - minimum) / span))
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: width, y: y))
                    }
                    .stroke(tint.opacity(0.32), style: StrokeStyle(lineWidth: 0.7, dash: [3, 3]))
                }

                ForEach(Array(groups.enumerated()), id: \.offset) { _, entry in
                    let group = entry.value
                    if group.count >= 2 {
                        Path { path in
                            for (index, point) in group.enumerated() {
                                let x = group.count > 1
                                    ? width * CGFloat(index) / CGFloat(group.count - 1)
                                    : width / 2
                                let y = height * (1 - CGFloat((point.value - minimum) / span))
                                if index == 0 {
                                    path.move(to: CGPoint(x: x, y: y))
                                } else {
                                    path.addLine(to: CGPoint(x: x, y: y))
                                }
                            }
                        }
                        .stroke(
                            tint.opacity(0.9),
                            style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round)
                        )
                    } else if let point = group.first {
                        Circle()
                            .fill(tint.opacity(0.9))
                            .frame(width: 4, height: 4)
                            .position(
                                x: width / 2,
                                y: height * (1 - CGFloat((point.value - minimum) / span))
                            )
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Recovery module

struct RecoveryModuleContent: View {
    @EnvironmentObject private var model: InraAppModel
    let style: SummaryTileStyle

    var body: some View {
        GeometryReader { proxy in
            let assessment = model.recovery
            let width = proxy.size.width
            let height = proxy.size.height
            if width < 105 || height < 82 || (height > width * 1.3 && width < 150) {
                micro(assessment, width: width, height: height)
            } else if height < 95 {
                compact(assessment, width: width)
            } else if width > height * 1.45 {
                wide(assessment, width: width, height: height)
            } else if height > width * 1.45 {
                tall(assessment, width: width)
            } else {
                regular(assessment, width: width, height: height)
            }
        }
    }

    private var scoreText: String {
        if let score = model.recovery.recoveryScore { return "\(score)" }
        return "—"
    }

    private func header(_ assessment: RecoveryAssessment) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: "heart.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(style.primary)
            Text("恢复程度")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(style.primary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(assessment.confidence.label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(style.secondary)
                .lineLimit(1)
        }
    }

    private func micro(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.primary)
                Text("恢复")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            Spacer(minLength: 0)
            Text(scoreText)
                .font(.system(size: min(38, max(24, width * 0.40)), weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(assessment.recoveryLabel)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            if height > 120 {
                Text("/ 100 · \(assessment.confidence.label)")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
            if height > 220, width > 100 {
                Text(assessment.guidance)
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 5)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func compact(_ assessment: RecoveryAssessment, width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text("恢复程度")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(scoreText)
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(style.primary)
                    Text("/100")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(style.tertiary)
                    Text(assessment.recoveryLabel)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(style.primary)
                        .padding(.leading, 2)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 5)
            if width > 240 {
                Text(assessment.guidance)
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            } else {
                Text(assessment.confidence.label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private func regular(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            header(assessment)
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(scoreText)
                    .font(.system(size: min(48, max(36, width * 0.29)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text("/100")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
                Spacer(minLength: 4)
                Text(assessment.recoveryLabel)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
            }
            Text(assessment.guidance)
                .font(.system(size: 10.5))
                .foregroundStyle(style.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func wide(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                header(assessment)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(scoreText)
                        .font(.system(size: 48, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(style.primary)
                        .lineLimit(1)
                    Text("/100")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                    Text(assessment.recoveryLabel)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(style.primary)
                        .padding(.leading, 2)
                        .lineLimit(1)
                }
                Text(assessment.guidance)
                    .font(.system(size: 10.5))
                    .foregroundStyle(style.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(assessment.factors.prefix(4))) { factor in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(factor.name)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(style.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 3)
                            Text(factor.score.map { "\(Int(($0 * 100).rounded()))" } ?? "—")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(style.primary)
                        }
                        ProgressView(value: factor.score ?? 0)
                            .tint(style.primary.opacity(0.88))
                    }
                }
            }
            .frame(width: min(128, width * 0.38))
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func tall(_ assessment: RecoveryAssessment, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            header(assessment)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(scoreText)
                    .font(.system(size: 48, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                Text("/100")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
                Spacer(minLength: 4)
                Text(assessment.recoveryLabel)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.primary)
            }
            Text(assessment.guidance)
                .font(.system(size: 11))
                .foregroundStyle(style.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            VStack(alignment: .leading, spacing: 9) {
                ForEach(assessment.factors) { factor in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(factor.name)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(style.secondary)
                            Spacer(minLength: 4)
                            Text(factor.score.map { "\(Int(($0 * 100).rounded()))" } ?? "—")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                .foregroundStyle(style.primary)
                        }
                        ProgressView(value: factor.score ?? 0)
                            .tint(style.primary.opacity(0.88))
                    }
                }
            }
        }
        .frame(width: width, alignment: .topLeading)
    }
}

// MARK: - Body Battery module

struct BodyBatteryModuleContent: View {
    @EnvironmentObject private var model: InraAppModel
    let style: SummaryTileStyle

    var body: some View {
        GeometryReader { proxy in
            let assessment = model.recovery
            let width = proxy.size.width
            let height = proxy.size.height
            if width < 105 || height < 92 || (height > width * 1.3 && width < 150) {
                compact(assessment, width: width, height: height)
            } else if height < 100 && width > 240 {
                wideRow(assessment, width: width)
            } else if width > 250 && height >= 100 {
                wideBig(assessment, width: width, height: height)
            } else {
                regular(assessment, width: width, height: height)
            }
        }
    }

    private func valueText(_ assessment: RecoveryAssessment) -> String {
        if let current = assessment.bodyBatteryCurrent { return "\(current)" }
        if let morning = assessment.bodyBatteryMorning { return "\(morning)" }
        return "—"
    }

    private func compact(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "battery.75percent")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                Text("身体电量")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(valueText(assessment))
                    .font(.system(size: min(36, max(22, width * 0.34)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if width > 86 {
                    Text("/100")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(style.tertiary)
                }
            }
            if height > 110 {
                Text("晨间 \(assessment.bodyBatteryMorning.map(String.init) ?? "—")")
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func wideRow(_ assessment: RecoveryAssessment, width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Image(systemName: "battery.75percent")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                    Text("身体电量")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(style.primary)
                }
                Text("实验性估算 · 不是医疗指标")
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(valueText(assessment))
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                Text("/100")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
            }
        }
        .frame(width: width, alignment: .leading)
    }

    private func wideBig(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: "battery.75percent")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                    Text("身体电量")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(style.primary)
                    Text("实验性")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                }
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(valueText(assessment))
                        .font(.system(size: 48, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(style.primary)
                    Text("/100")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                }
                if let current = assessment.bodyBatteryCurrent {
                    ProgressView(value: Double(current) / 100)
                        .tint(Color.inraAccent)
                }
                if let morning = assessment.bodyBatteryMorning, let current = assessment.bodyBatteryCurrent {
                    Text("晨间 \(morning) → 当前 \(current)")
                        .font(.system(size: 11))
                        .foregroundStyle(style.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 7) {
                detailRow("晨间起点", assessment.bodyBatteryMorning.map(String.init) ?? "—")
                detailRow("清醒", assessment.batteryAwakeHours.map { String(format: "%.1f 小时", $0) } ?? "—")
                detailRow("今日步数", assessment.batterySteps.map { "\(Int($0.rounded()))" } ?? "—")
                detailRow("今日训练", "\(Int(assessment.batteryTodayTSS.rounded())) TSS")
            }
            .frame(width: min(132, width * 0.38))
        }
        .frame(width: width, height: height, alignment: .leading)
    }

    private func regular(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: "battery.75percent")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                Text("身体电量")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("实验性")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(valueText(assessment))
                    .font(.system(size: min(48, max(34, width * 0.29)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text("/100")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
            }
            if let current = assessment.bodyBatteryCurrent {
                ProgressView(value: Double(current) / 100)
                    .tint(Color.inraAccent)
            }
            Text(
                assessment.bodyBatteryMorning == nil
                ? "需要恢复分、昨夜睡眠与起床时间"
                : "晨间 \(assessment.bodyBatteryMorning.map(String.init) ?? "—") → 当前 \(assessment.bodyBatteryCurrent.map(String.init) ?? "—") · 估算值"
            )
            .font(.system(size: 10.5))
            .foregroundStyle(style.secondary)
            .lineLimit(3)
            .fixedSize(horizontal: false, vertical: true)
            if height > 190, let awake = assessment.batteryAwakeHours {
                VStack(alignment: .leading, spacing: 5) {
                    detailRow("已清醒", String(format: "%.1f 小时", awake))
                    detailRow("今日步数", "\(Int((assessment.batterySteps ?? 0).rounded()))")
                    detailRow("今日训练", "\(Int(assessment.batteryTodayTSS.rounded())) TSS")
                }
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(style.secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

// MARK: - Fatigue module

struct FatigueModuleContent: View {
    @EnvironmentObject private var model: InraAppModel
    let style: SummaryTileStyle
    private let tint = Color(red: 0.95, green: 0.56, blue: 0.26)

    var body: some View {
        GeometryReader { proxy in
            let assessment = model.recovery
            let width = proxy.size.width
            let height = proxy.size.height
            if width < 105 || height < 92 || (height > width * 1.3 && width < 150) {
                compact(assessment, width: width, height: height)
            } else if height < 100 && width > 240 {
                wideRow(assessment, width: width)
            } else if width > 250 && height >= 100 {
                wideBig(assessment, width: width, height: height)
            } else {
                regular(assessment, width: width, height: height)
            }
        }
    }

    private func scoreText(_ assessment: RecoveryAssessment) -> String {
        assessment.fatigueScore.map(String.init) ?? "—"
    }

    private func compact(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(tint)
                Text("疲劳")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(scoreText(assessment))
                    .font(.system(size: min(36, max(22, width * 0.34)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                if width > 86 {
                    Text("/100")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(style.tertiary)
                }
            }
            if height > 104 {
                Text(assessment.fatigueLabel)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func wideRow(_ assessment: RecoveryAssessment, width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tint)
                    Text("疲劳")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(style.primary)
                }
                Text("晨间感受 × 负荷 × HRV · 估算")
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Text(assessment.fatigueLabel)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(style.secondary)
            Text(scoreText(assessment))
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
        }
        .frame(width: width, alignment: .leading)
    }

    private func wideBig(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(tint)
                    Text("疲劳")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(style.primary)
                    Text("估算")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                }
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(scoreText(assessment))
                        .font(.system(size: 48, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(style.primary)
                    Text("/100")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(style.tertiary)
                    Text(assessment.fatigueLabel)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(style.primary)
                        .padding(.leading, 3)
                }
                if let score = assessment.fatigueScore {
                    ProgressView(value: Double(score) / 100)
                        .tint(tint)
                }
                Text("数值越高越疲劳；是估算，不是疾病判断。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                fatigueRow("晨间疲劳", assessment.fatigueSubjectiveComponent, detail: model.todayCheckIn.map { "\($0.fatigue)/5" } ?? "未打卡")
                fatigueRow("近 24h 负荷", assessment.fatigueLoadComponent, detail: "\(Int(assessment.loadLast24hTSS.rounded())) TSS")
                fatigueRow("HRV 下降", assessment.fatigueHRVDropComponent, detail: assessment.fatigueHRVDropComponent == nil ? "—" : "\(Int(((assessment.fatigueHRVDropComponent ?? 0) * 100).rounded()))%")
            }
            .frame(width: min(144, width * 0.42))
        }
        .frame(width: width, height: height, alignment: .leading)
    }

    private func regular(_ assessment: RecoveryAssessment, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
                Text("疲劳")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text("实验性")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(scoreText(assessment))
                    .font(.system(size: min(48, max(34, width * 0.29)), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                Text("/100")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.tertiary)
                Spacer(minLength: 4)
                Text(assessment.fatigueLabel)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.primary)
            }
            if let score = assessment.fatigueScore {
                ProgressView(value: Double(score) / 100)
                    .tint(tint)
            }
            Text("晨间疲劳 50% · 近 24h 训练负荷 30% · HRV 下降 20%。缺项会降低覆盖度，不会硬补。")
                .font(.system(size: 10.5))
                .foregroundStyle(style.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            if height > 190 {
                VStack(alignment: .leading, spacing: 6) {
                    fatigueRow("晨间疲劳", assessment.fatigueSubjectiveComponent, detail: model.todayCheckIn.map { "\($0.fatigue)/5" } ?? "未打卡")
                    fatigueRow("近 24h 负荷", assessment.fatigueLoadComponent, detail: "\(Int(assessment.loadLast24hTSS.rounded())) TSS")
                    fatigueRow("HRV 下降", assessment.fatigueHRVDropComponent, detail: assessment.fatigueHRVDropComponent == nil ? "—" : "\(Int(((assessment.fatigueHRVDropComponent ?? 0) * 100).rounded()))%")
                }
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func fatigueRow(_ title: String, _ value: Double?, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 10.5))
                    .foregroundStyle(style.secondary)
                Spacer(minLength: 4)
                Text(detail)
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
            }
            ProgressView(value: value ?? 0)
                .tint(tint)
        }
    }
}

// MARK: - Check-in module

struct CheckInModuleContent: View {
    @EnvironmentObject private var model: InraAppModel
    let style: SummaryTileStyle

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            if width < 105 || (height < 95 && width < 160) {
                micro(width: width, height: height)
            } else if height < 95 {
                compact(width: width)
            } else if width > 250 {
                wide(width: width, height: height)
            } else {
                regular(width: width, height: height)
            }
        }
    }

    private var iconTile: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.inraAccent.opacity(0.13))
                .frame(width: 34, height: 34)
            Image(systemName: "sun.horizon.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.inraAccent)
        }
    }

    private var statusLine: String {
        guard let checkIn = model.todayCheckIn else { return "15 秒 · 精力、疲劳、酸痛、压力" }
        return "精力 \(checkIn.energy) · 疲劳 \(checkIn.fatigue) · 酸痛 \(checkIn.soreness) · 压力 \(checkIn.stress)"
    }

    private var titleLine: String {
        model.todayCheckIn == nil ? "记录晨间感受" : "晨间感受已记录"
    }

    private func micro(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "sun.horizon.fill")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.inraAccent)
            Spacer(minLength: 0)
            Text(model.todayCheckIn == nil ? "晨间打卡" : "已记录")
                .font(.system(size: height > 120 ? 13 : 11, weight: .semibold))
                .foregroundStyle(style.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.65)
            if height > 120 {
                Text(model.todayCheckIn == nil ? "15 秒" : "点按修改")
                    .font(.system(size: 9))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func compact(width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8) {
            iconTile
            VStack(alignment: .leading, spacing: 2) {
                Text(titleLine)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text(model.todayCheckIn == nil ? "15 秒 · 可跳过" : "已记录 · 点按修改")
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 5)
            Image(systemName: model.todayCheckIn == nil ? "plus.circle.fill" : "chevron.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
        }
        .frame(width: width, alignment: .leading)
    }

    private func wide(width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 12) {
            iconTile
            VStack(alignment: .leading, spacing: 4) {
                Text(titleLine)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(style.primary)
                Text(model.todayCheckIn == nil ? "凭第一感觉，记录今天的起点。没有对错，也可以跳过。" : statusLine)
                    .font(.footnote)
                    .foregroundStyle(style.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            if let checkIn = model.todayCheckIn {
                HStack(spacing: 10) {
                    checkInStat("精力", checkIn.energy)
                    checkInStat("疲劳", checkIn.fatigue)
                    checkInStat("酸痛", checkIn.soreness)
                    checkInStat("压力", checkIn.stress)
                }
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(style.tertiary)
            }
        }
        .frame(width: width, height: height, alignment: .leading)
    }

    private func checkInStat(_ title: String, _ value: Int) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.system(size: 21, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(style.secondary)
        }
    }

    private func regular(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "sun.horizon.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                Text("晨间感受")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(style.primary)
                Spacer(minLength: 4)
                Text(model.todayCheckIn == nil ? "未打卡" : "已记录")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.secondary)
            }
            Spacer(minLength: 0)
            if let checkIn = model.todayCheckIn {
                VStack(alignment: .leading, spacing: 5) {
                    checkInLine("精力", checkIn.energy)
                    checkInLine("疲劳", checkIn.fatigue)
                    checkInLine("酸痛", checkIn.soreness)
                    checkInLine("压力", checkIn.stress)
                }
            } else {
                Text("记录今天的起点")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.primary)
                Text("15 秒 · 没有对错 · 可跳过")
                    .font(.system(size: 11))
                    .foregroundStyle(style.secondary)
            }
            if height > 190 {
                Text("打卡只保存在本机，并只影响恢复与疲劳估算中的主观一项。")
                    .font(.system(size: 10))
                    .foregroundStyle(style.tertiary)
                    .lineLimit(3)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func checkInLine(_ title: String, _ value: Int) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(style.secondary)
            Spacer(minLength: 4)
            Text("\(value)")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
        }
    }
}

// MARK: - Recent ride module

struct RecentRideModuleContent: View {
    @EnvironmentObject private var model: InraAppModel
    let style: SummaryTileStyle

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            if let ride = model.rides.first {
                if width < 105 {
                    micro(ride, width: width, height: height)
                } else if height < 95 {
                    compact(ride, width: width)
                } else if width > 250 && height >= 100 {
                    wide(ride, width: width, height: height)
                } else if height > width * 1.35 {
                    tall(ride, width: width, height: height)
                } else {
                    regular(ride, width: width, height: height)
                }
            } else {
                emptyState(width: width, height: height)
            }
        }
    }

    private func emptyState(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: "bicycle")
                    .foregroundStyle(Color.inraAccent)
                Text("最近骑行")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(style.primary)
            }
            Spacer(minLength: 0)
            Text("还没有骑行记录")
                .font(.system(size: width < 160 ? 13 : 17, weight: .semibold))
                .foregroundStyle(style.primary)
            Text("连接 iGPSPORT 后自动同步")
                .font(.system(size: 10))
                .foregroundStyle(style.secondary)
                .lineLimit(2)
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func compact(_ ride: RideSummary, width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ride.displayTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text(InraFormat.shortDate(ride.startAt))
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 5)
            VStack(alignment: .trailing, spacing: 1) {
                Text(InraFormat.distance(ride.distanceM))
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(InraFormat.compactDuration(ride.durationSec))
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
            }
        }
        .frame(width: width, alignment: .leading)
    }

    private func micro(_ ride: RideSummary, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 3) {
                Image(systemName: "bicycle")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                Text("骑行")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(InraFormat.distance(ride.distanceM))
                .font(.system(size: height > 120 ? 19 : 15, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            if height > 120 {
                Text(InraFormat.compactDuration(ride.durationSec))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func header(_ ride: RideSummary) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: "bicycle")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
            Text("最近骑行")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(style.primary)
            Spacer(minLength: 4)
            Text(InraFormat.shortDate(ride.startAt))
                .font(.system(size: 10))
                .foregroundStyle(style.secondary)
                .lineLimit(1)
        }
    }

    private func regular(_ ride: RideSummary, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            header(ride)
            Spacer(minLength: 0)
            Text(InraFormat.distance(ride.distanceM))
                .font(.system(size: min(37, max(25, width * 0.23)), weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(ride.displayTitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(style.secondary)
                .lineLimit(2)
            HStack(spacing: 8) {
                statChip("时长", InraFormat.compactDuration(ride.durationSec))
                if let power = ride.avgPower {
                    statChip("功率", InraFormat.watts(power))
                }
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func wide(_ ride: RideSummary, width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                header(ride)
                Text(ride.displayTitle)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text(InraFormat.distance(ride.distanceM))
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text("距离")
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                detailPair("时长", InraFormat.compactDuration(ride.durationSec))
                detailPair("平均功率", InraFormat.watts(ride.avgPower))
                detailPair("平均心率", InraFormat.bpm(ride.avgHR))
                detailPair("TSS", ride.tss.map { String(format: "%.1f", $0) } ?? "—")
                if height > 170 {
                    detailPair("踏频", ride.avgCadence.map { String(format: "%.0f rpm", $0) } ?? "—")
                    detailPair("热量", ride.calories.map { String(format: "%.0f kcal", $0) } ?? "—")
                }
            }
            .frame(width: min(132, width * 0.38))
        }
        .frame(width: width, height: height, alignment: .leading)
    }

    private func tall(_ ride: RideSummary, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            header(ride)
            Text(ride.displayTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(style.primary)
                .lineLimit(2)
            Text(InraFormat.distance(ride.distanceM))
                .font(.system(size: 38, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text("距离")
                .font(.system(size: 10))
                .foregroundStyle(style.secondary)
            Spacer(minLength: 4)
            VStack(alignment: .leading, spacing: 6) {
                detailPair("时长", InraFormat.compactDuration(ride.durationSec))
                detailPair("平均功率", InraFormat.watts(ride.avgPower))
                detailPair("平均心率", InraFormat.bpm(ride.avgHR))
                detailPair("TSS", ride.tss.map { String(format: "%.1f", $0) } ?? "—")
                detailPair("踏频", ride.avgCadence.map { String(format: "%.0f rpm", $0) } ?? "—")
                detailPair("热量", ride.calories.map { String(format: "%.0f kcal", $0) } ?? "—")
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func statChip(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(style.secondary)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(style.primary)
                .lineLimit(1)
        }
    }

    private func detailPair(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(style.secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

// MARK: - Apple workout module

struct AppleWorkoutModuleContent: View {
    @EnvironmentObject private var model: InraAppModel
    let style: SummaryTileStyle

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            if let workout = model.health.latestWorkout {
                if width < 105 {
                    micro(workout, width: width, height: height)
                } else if height < 95 {
                    compact(workout, width: width)
                } else if width > 250 && height >= 100 {
                    wide(workout, width: width, height: height)
                } else {
                    regular(workout, width: width, height: height)
                }
            } else {
                if width < 105 {
                    microEmpty(width: width, height: height)
                } else {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Apple 健身")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(style.primary)
                        Spacer(minLength: 0)
                        Text("还没有 Apple 健身训练")
                            .font(.system(size: width < 160 ? 13 : 16, weight: .semibold))
                            .foregroundStyle(style.primary)
                        Text("Apple Watch 或其他 App 写入的训练会显示在这里")
                            .font(.system(size: 10))
                            .foregroundStyle(style.secondary)
                            .lineLimit(3)
                    }
                    .frame(width: width, height: height, alignment: .topLeading)
                }
            }
        }
    }

    private func micro(_ workout: HealthWorkoutSummary, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "figure.run")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraAccentSecondary)
            Spacer(minLength: 0)
            Text(InraFormat.compactDuration(workout.durationSec))
                .font(.system(size: height > 120 ? 17 : 14, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(style.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if height > 120 {
                Text("时长")
                    .font(.system(size: 9))
                    .foregroundStyle(style.secondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func microEmpty(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "figure.run")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraAccentSecondary)
            Spacer(minLength: 0)
            Text("Apple 健身")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(style.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            if height > 120 {
                Text("暂无训练")
                    .font(.system(size: 9))
                    .foregroundStyle(style.secondary)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func compact(_ workout: HealthWorkoutSummary, width: CGFloat) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text(InraFormat.shortDate(workout.start))
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
            }
            Spacer(minLength: 5)
            VStack(alignment: .trailing, spacing: 1) {
                Text(InraFormat.compactDuration(workout.durationSec))
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(style.primary)
                    .lineLimit(1)
                Text("时长")
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
            }
        }
        .frame(width: width, alignment: .leading)
    }

    private func regular(_ workout: HealthWorkoutSummary, width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "figure.run")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inraAccentSecondary)
                Text("Apple 健身")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(style.primary)
                Spacer(minLength: 4)
                Text(InraFormat.shortDate(workout.start))
                    .font(.system(size: 10))
                    .foregroundStyle(style.secondary)
            }
            Spacer(minLength: 0)
            Text(workout.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(style.primary)
                .lineLimit(2)
            Text(InraFormat.compactDuration(workout.durationSec))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(style.primary)
            Text("时长")
                .font(.system(size: 10))
                .foregroundStyle(style.secondary)
            if let calories = workout.calories {
                Text("\(String(format: "%.0f", calories)) kcal")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(style.secondary)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    private func wide(_ workout: HealthWorkoutSummary, width: CGFloat, height: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: "figure.run")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraAccentSecondary)
                    Text("Apple 健身")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(style.primary)
                }
                Text(workout.title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(style.primary)
                    .lineLimit(2)
                Text(InraFormat.shortDate(workout.start))
                    .font(.system(size: 11))
                    .foregroundStyle(style.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 8) {
                appleDetail("时长", InraFormat.compactDuration(workout.durationSec))
                appleDetail("卡路里", workout.calories.map { String(format: "%.0f kcal", $0) } ?? "—")
            }
            .frame(width: min(132, width * 0.38))
        }
        .frame(width: width, height: height, alignment: .leading)
    }

    private func appleDetail(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(style.secondary)
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(style.primary)
                .lineLimit(1)
        }
    }
}
