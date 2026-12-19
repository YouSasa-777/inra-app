import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(Date().formatted(.dateTime.weekday(.wide).month().day()))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)

                    if !model.hasIGPSPORTCredentials {
                        IGPSPORTLoginCard()
                    }

                    healthCard

                    if let ride = model.rides.first {
                        latestRideSection(ride)
                    }

                    if let workout = model.health.latestWorkout {
                        appleWorkoutSection(workout)
                    }

                    if model.hasIGPSPORTCredentials || !model.rides.isEmpty {
                        syncFooter
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 36)
            }
            .background(Color.inraBackground)
            .navigationTitle("今日")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.refreshAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(model.isSyncing)
                    .accessibilityLabel("刷新健康数据并同步骑行")
                }
            }
        }
    }

    private var healthCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    InraSectionTitle(title: "身体", caption: model.healthStatus)
                    Spacer(minLength: 8)
                    Image(systemName: "heart.fill")
                        .font(.title3)
                        .foregroundStyle(Color.inraAccent)
                        .accessibilityHidden(true)
                }

                HStack(alignment: .top, spacing: 16) {
                    InraMetricCell(
                        title: "HRV",
                        value: InraFormat.decimal(model.health.hrv?.value),
                        unit: model.health.hrv?.unit ?? "ms",
                        footnote: model.health.hrv?.date.map { "最近 \(InraFormat.shortDate($0))" } ?? "近 7 天暂无样本"
                    )
                    Divider().frame(height: 56)
                    InraMetricCell(
                        title: "静息心率",
                        value: InraFormat.bpm(model.health.restingHeartRate?.value),
                        unit: "次/分",
                        footnote: model.health.restingHeartRate?.date.map { "最近 \(InraFormat.shortDate($0))" } ?? "近 7 天暂无样本"
                    )
                }

                Divider()

                HStack(alignment: .top, spacing: 16) {
                    InraMetricCell(
                        title: "昨夜睡眠",
                        value: sleepText(model.health.sleepSeconds),
                        unit: "",
                        footnote: model.health.sleepSeconds == nil ? "暂无数据或未授权" : "来自 Apple Watch 的睡眠阶段"
                    )
                    Divider().frame(height: 56)
                    InraMetricCell(
                        title: "今日步数",
                        value: model.health.stepsToday.map { Int($0.rounded()).formatted() } ?? "—",
                        unit: "步",
                        footnote: model.health.stepsToday == nil ? "暂无数据或未授权" : "Apple 健康"
                    )
                }

                if model.health.hrv == nil && model.health.restingHeartRate == nil && model.health.latestWorkout == nil {
                    Button("授权并读取 Apple 健康") {
                        Task { await model.refreshHealth(requestAuth: true) }
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.inraAccent)
                }

                Text("这里是 Apple 健康的原始读数。Inra 不会把它们当成评判，而会慢慢学会它们和你的感受、训练之间的关系。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
    }

    private func latestRideSection(_ ride: RideSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                InraSectionTitle(title: "最近骑行", caption: "iGPSPORT 自动同步")
                Spacer(minLength: 8)
                Button("全部训练") {
                    model.selectedTab = .training
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.inraAccent)
            }

            NavigationLink {
                RideDetailView(ride: ride)
            } label: {
                InraCard {
                    RideRowView(ride: ride)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func appleWorkoutSection(_ workout: HealthWorkoutSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            InraSectionTitle(title: "Apple 健身", caption: "最近一次体能训练")
            InraCard {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: workoutIcon(workout.title))
                        .font(.title2)
                        .foregroundStyle(Color.inraAccentSecondary)
                        .frame(width: 38, height: 38)
                        .background(Color.inraAccentSecondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(workout.title)
                            .font(.headline)
                            .foregroundStyle(Color.inraText)
                        Text("\(InraFormat.shortDate(workout.start)) · \(InraFormat.duration(workout.durationSec))")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    if let calories = workout.calories {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(InraFormat.decimal(calories))
                                .font(.headline)
                                .foregroundStyle(Color.inraText)
                            Text("kcal")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                }
            }
        }
    }

    private var syncFooter: some View {
        InraCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: model.isSyncing ? "arrow.triangle.2.circlepath" : "checkmark.circle")
                    .foregroundStyle(Color.inraSecondaryText)
                    .accessibilityHidden(true)
                Text(model.syncMessage)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(3)
            }
        }
    }

    private func sleepText(_ seconds: Double?) -> String {
        guard let seconds, seconds.isFinite, seconds > 0 else { return "—" }
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    private func workoutIcon(_ title: String) -> String {
        switch title {
        case "骑行": return "figure.outdoor.cycle"
        case "力量训练": return "dumbbell.fill"
        case "跑步": return "figure.run"
        case "步行": return "figure.walk"
        case "游泳": return "figure.pool.swim"
        case "瑜伽": return "figure.mind.and.body"
        default: return "figure.highintensity.intervaltraining"
        }
    }
}

struct IGPSPORTLoginCard: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var username = ""
    @State private var password = ""

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 14) {
                InraSectionTitle(
                    title: "连接 iGPSPORT",
                    caption: "登录一次，之后的骑行会自动同步到 Inra。"
                )

                TextField("账号（手机号或邮箱）", text: $username)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                SecureField("密码", text: $password)
                    .textContentType(.password)
                    .padding(12)
                    .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                if let error = model.signInError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    Task {
                        await model.signInIGPSPORT(username: username, password: password)
                    }
                } label: {
                    HStack(spacing: 8) {
                        if model.isSyncing { ProgressView().tint(.white) }
                        Text(model.isSyncing ? "正在连接…" : "连接并同步")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.inraAccent)
                .disabled(
                    model.isSyncing
                        || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || password.isEmpty
                )

                Text("账号和密码只保存在这台设备的 Keychain 里。Inra 没有自己的服务器。")
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
