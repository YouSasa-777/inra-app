import SwiftUI

struct BodyView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "身体",
                onRefresh: { await model.refreshHealth(requestAuth: true) }
            ) {
                VStack(alignment: .leading, spacing: 18) {
                    InraEyebrow(text: model.healthIsShowingCachedSnapshot
                        ? "上次快照 · 等待 APPLE 健康更新"
                        : "来自 APPLE 健康")
                        .padding(.horizontal, 2)

                    baselineCard

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 12, alignment: .top),
                            GridItem(.flexible(), spacing: 12, alignment: .top),
                        ],
                        alignment: .leading,
                        spacing: 12
                    ) {
                        NavigationLink {
                            HRVDetailView()
                        } label: {
                            BodyMetricCard(
                                icon: "waveform.path.ecg",
                                title: "HRV",
                                value: InraFormat.decimal(model.health.hrv?.value),
                                unit: "ms",
                                caption: model.health.hrv?.date.map { "最近 \(InraFormat.shortDate($0))" } ?? "近 7 天暂无样本"
                            )
                        }
                        .buttonStyle(.plain)
                        NavigationLink {
                            RestingHeartRateDetailView()
                        } label: {
                            BodyMetricCard(
                                icon: "heart.fill",
                                title: "静息心率",
                                value: InraFormat.bpm(model.health.restingHeartRate?.value),
                                unit: "次/分",
                                caption: model.health.restingHeartRate?.date.map { "最近 \(InraFormat.shortDate($0))" } ?? "近 7 天暂无样本"
                            )
                        }
                        .buttonStyle(.plain)
                        NavigationLink {
                            SleepDetailView()
                        } label: {
                            BodyMetricCard(
                                icon: "moon.stars.fill",
                                title: model.healthIsShowingCachedSnapshot ? "睡眠" : "昨夜睡眠",
                                value: sleepValue,
                                unit: "",
                                caption: model.health.sleepSeconds == nil
                                    ? "暂无数据或未授权"
                                    : (model.healthIsShowingCachedSnapshot ? "来自上次快照" : "来自 Apple Watch 的睡眠阶段")
                            )
                        }
                        .buttonStyle(.plain)
                        NavigationLink {
                            StepsDetailView()
                        } label: {
                            BodyMetricCard(
                                icon: "figure.walk",
                                title: model.healthIsShowingCachedSnapshot ? "步数" : "今日步数",
                                value: stepsValue,
                                unit: "步",
                                caption: model.healthIsShowingCachedSnapshot ? "来自上次快照" : "今天累计"
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    if hasNoData {
                        Button {
                            Task { await model.refreshHealth(requestAuth: true) }
                        } label: {
                            Label("连接 Apple 健康", systemImage: "heart.fill")
                        }
                        .buttonStyle(InraGradientButtonStyle())
                    }

                    if let workout = model.health.latestWorkout {
                        NavigationLink {
                            AppleWorkoutDetailView()
                        } label: {
                            latestWorkoutCard(workout)
                        }
                        .buttonStyle(.plain)
                    }

                    InraCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("怎么读这些数字")
                                .font(.inraSystem(size: 17, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Text("HRV 不是越高越好，它需要和你自己的基线比较。睡眠和静息心率也只有放在连续几天里才有意义。M2 会把它们整合成恢复程度与身体电量，而不是给今天的你打分。")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Text(model.healthStatus)
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                        .padding(.horizontal, 4)
                    Text(model.healthHistoryStatus)
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                        .padding(.horizontal, 4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 40)
            }
        }
    }

    private var hasNoData: Bool {
        model.health.hrv == nil
            && model.health.restingHeartRate == nil
            && model.health.sleepSeconds == nil
            && model.health.latestWorkout == nil
    }

    private var baselineCard: some View {
        let assessment = model.recovery
        return InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    InraSectionTitle(title: "HRV 基线")
                    Spacer(minLength: 8)
                    Text(assessment.hrvPosition.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.inraSecondaryText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Color.inraField, in: Capsule())
                }

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("近 7 天")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(assessment.hrvRecentMedian.map { String(format: "%.1f", $0) } ?? "—")
                                .font(.inraSystem(size: 33, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("ms")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                    Spacer(minLength: 12)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("60 天基线")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(assessment.hrvBaselineMedian.map { String(format: "%.1f", $0) } ?? "—")
                                .font(.inraSystem(size: 24, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.inraText)
                            Text("ms")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                }

                if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
                    Text("\(String(format: "%+.0f", (ratio - 1) * 100))% · 近期水平相对此前 60 天基线")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Color.inraAccent)
                } else {
                    Text("正在积累基线：需要至少 14 个基线有效日和近 7 天至少 2 个有效日。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                }

                Text("近 7 天 \(assessment.hrvRecentDays) 个有效日 · 基线 \(assessment.hrvBaselineDays) 个有效日（每日中位数）")
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)

                if let delta = assessment.restingHRDelta {
                    Text("静息心率较基线 \(String(format: "%+.1f", delta)) bpm")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                }

                Rectangle()
                    .fill(Color.inraSeparator)
                    .frame(height: 0.6)

                NavigationLink {
                    RecoveryDetailView()
                } label: {
                    HStack {
                        Text("了解恢复分怎么算")
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.inraSystem(size: 11, weight: .semibold))
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inraAccent)
                }
                .buttonStyle(.plain)

                NavigationLink {
                    HRVDetailView()
                } label: {
                    HStack {
                        Text("查看 HRV 详情 · 7 / 30 / 90 天")
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.inraSystem(size: 11, weight: .semibold))
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inraAccent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var sleepValue: String {
        guard let seconds = model.health.sleepSeconds, seconds.isFinite, seconds > 0 else { return "—" }
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    private var stepsValue: String {
        "\(Int((model.health.stepsToday ?? 0).rounded()).formatted())"
    }

    private func latestWorkoutCard(_ workout: HealthWorkoutSummary) -> some View {
        InraCard {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.inraAccent.opacity(0.13))
                        .frame(width: 44, height: 44)
                    Image(systemName: "figure.highintensity.intervaltraining")
                        .font(.inraSystem(size: 18, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(workout.title)
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("Apple 健身 · 最近一次")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                    Text("\(InraFormat.shortDate(workout.start)) · \(InraFormat.duration(workout.durationSec))")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
                Spacer(minLength: 8)
                if let calories = workout.calories {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(InraFormat.decimal(calories))
                            .font(.inraSystem(size: 18, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.inraText)
                        Text("kcal")
                            .font(.caption2)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
            }
        }
    }
}

struct BodyMetricCard: View {
    let icon: String
    let title: String
    let value: String
    let unit: String
    let caption: String

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Image(systemName: icon)
                        .font(.inraSystem(size: 15, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                        .frame(width: 32, height: 32)
                        .background(Color.inraAccent.opacity(0.10), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    Spacer(minLength: 0)
                }
                .accessibilityHidden(true)

                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.inraSecondaryText)

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.inraSystem(size: 28, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraText)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                    if !unit.isEmpty {
                        Text(unit)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.inraSecondaryText)
                            .lineLimit(1)
                    }
                }

                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 142, alignment: .topLeading)
        }
    }
}
