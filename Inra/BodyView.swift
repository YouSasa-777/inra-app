import SwiftUI

struct BodyView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    InraEyebrow(text: "来自 APPLE 健康")
                        .padding(.horizontal, 2)

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 12, alignment: .top),
                            GridItem(.flexible(), spacing: 12, alignment: .top),
                        ],
                        alignment: .leading,
                        spacing: 12
                    ) {
                        BodyMetricCard(
                            icon: "waveform.path.ecg",
                            title: "HRV",
                            value: InraFormat.decimal(model.health.hrv?.value),
                            unit: "ms",
                            caption: model.health.hrv?.date.map { "最近 \(InraFormat.shortDate($0))" } ?? "近 7 天暂无样本"
                        )
                        BodyMetricCard(
                            icon: "heart.fill",
                            title: "静息心率",
                            value: InraFormat.bpm(model.health.restingHeartRate?.value),
                            unit: "次/分",
                            caption: model.health.restingHeartRate?.date.map { "最近 \(InraFormat.shortDate($0))" } ?? "近 7 天暂无样本"
                        )
                        BodyMetricCard(
                            icon: "moon.stars.fill",
                            title: "昨夜睡眠",
                            value: sleepValue,
                            unit: "",
                            caption: model.health.sleepSeconds == nil ? "暂无数据或未授权" : "来自 Apple Watch 的睡眠阶段"
                        )
                        BodyMetricCard(
                            icon: "figure.walk",
                            title: "今日步数",
                            value: stepsValue,
                            unit: "步",
                            caption: "今天累计"
                        )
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
                        latestWorkoutCard(workout)
                    }

                    InraCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("怎么读这些数字")
                                .font(.system(size: 17, weight: .semibold))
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
            .background(InraAmbientBackground())
            .navigationTitle("身体")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.refreshHealth(requestAuth: true) }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .tint(Color.inraAccent)
                    .accessibilityLabel("刷新 Apple 健康")
                }
            }
            .refreshable {
                await model.refreshHealth(requestAuth: true)
            }
        }
    }

    private var hasNoData: Bool {
        model.health.hrv == nil
            && model.health.restingHeartRate == nil
            && model.health.sleepSeconds == nil
            && model.health.latestWorkout == nil
    }

    private var sleepValue: String {
        guard let seconds = model.health.sleepSeconds, seconds.isFinite, seconds > 0 else { return "—" }
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    private var stepsValue: String {
        model.health.stepsToday.map { Int($0.rounded()).formatted() } ?? "—"
    }

    private func latestWorkoutCard(_ workout: HealthWorkoutSummary) -> some View {
        InraCard {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.inraAccentSecondary.opacity(0.13))
                        .frame(width: 44, height: 44)
                    Image(systemName: "figure.highintensity.intervaltraining")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Color.inraAccentSecondary)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(workout.title)
                        .font(.system(size: 17, weight: .semibold))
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
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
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
                        .font(.system(size: 15, weight: .semibold))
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
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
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
