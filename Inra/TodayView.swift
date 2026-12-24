import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var showCheckInSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    InraEyebrow(text: dateLine)
                        .padding(.horizontal, 2)

                    RecoveryHeroCard()

                    MorningCheckInCard {
                        showCheckInSheet = true
                    }

                    Text(model.healthStatus)
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                        .padding(.horizontal, 4)
                        .padding(.top, -8)

                    if !model.hasIGPSPORTCredentials {
                        IGPSPORTLoginCard()
                    }

                    if let ride = model.rides.first {
                        latestRideSection(ride)
                    }

                    if let workout = model.health.latestWorkout {
                        appleWorkoutSection(workout)
                    }

                    if model.hasIGPSPORTCredentials || !model.rides.isEmpty {
                        syncFooter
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
            .background(InraAmbientBackground())
            .navigationTitle("今日")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.refreshAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.inraSystem(size: 15, weight: .semibold))
                    }
                    .tint(Color.inraAccent)
                    .disabled(model.isSyncing)
                    .accessibilityLabel("刷新健康数据并同步骑行")
                }
            }
            .refreshable {
                await model.refreshAll()
            }
            .sheet(isPresented: $showCheckInSheet) {
                MorningCheckInSheet(prefill: model.todayCheckIn)
                    .environmentObject(model)
            }
        }
    }

    private var dateLine: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 · EEEE"
        return formatter.string(from: Date())
    }

    // MARK: - Inner weather

    private var innerWeatherCard: some View {
        InraHeroCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("内在天气")
                        .font(.inraSystem(size: 15, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.72))
                    Spacer(minLength: 8)
                    Image(systemName: "waveform.path.ecg")
                        .font(.inraSystem(size: 16, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.42))
                        .accessibilityHidden(true)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(hrvValue)
                        .font(.inraSystem(size: 64, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .tracking(-2)
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("ms")
                        .font(.inraSystem(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.52))
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("HRV")
                            .font(.inraSystem(size: 12, weight: .semibold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(Color.white.opacity(0.45))
                        Text("最近一次")
                            .font(.inraSystem(size: 11, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.36))
                    }
                }
                .padding(.top, 8)

                Text(hrvCaption)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.48))
                    .padding(.top, 2)

                Rectangle()
                    .fill(Color.white.opacity(0.13))
                    .frame(height: 0.7)
                    .padding(.top, 16)
                    .padding(.bottom, 14)

                HStack(alignment: .top, spacing: 12) {
                    heroMetric(title: "静息心率", value: rhrValue, unit: "次/分")
                    heroDivider
                    heroMetric(title: "昨夜睡眠", value: sleepText, unit: "")
                    heroDivider
                    heroMetric(title: "今日步数", value: stepsValue, unit: "步")
                }

                if hasNoHealthData {
                    Button {
                        Task { await model.refreshHealth(requestAuth: true) }
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "heart.fill")
                            Text("连接 Apple 健康")
                        }
                        .font(.inraSystem(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Color.white.opacity(0.13), in: Capsule())
                    }
                    .padding(.top, 16)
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
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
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

    private var hrvValue: String {
        InraFormat.decimal(model.health.hrv?.value)
    }

    private var hrvCaption: String {
        if let date = model.health.hrv?.date {
            return "最近 HRV · \(InraFormat.shortDate(date))"
        }
        return "近 7 天暂无 HRV 样本"
    }

    private var rhrValue: String {
        InraFormat.bpm(model.health.restingHeartRate?.value)
    }

    private var stepsValue: String {
        "\(Int((model.health.stepsToday ?? 0).rounded()).formatted())"
    }

    private var hasNoHealthData: Bool {
        model.health.hrv == nil
            && model.health.restingHeartRate == nil
            && model.health.sleepSeconds == nil
            && model.health.latestWorkout == nil
    }

    private func sleepValue(_ seconds: Double?) -> String {
        guard let seconds, seconds.isFinite, seconds > 0 else { return "—" }
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes)m"
    }

    private var sleepText: String {
        sleepValue(model.health.sleepSeconds)
    }

    // MARK: - Recent activity

    private func latestRideSection(_ ride: RideSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                InraSectionTitle(title: "最近骑行")
                Spacer(minLength: 8)
                if model.visibleTabs.contains(.activity) {
                    Button("全部运动") {
                        model.selectedTab = .activity
                    }
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                }
            }

            NavigationLink {
                RideDetailView(ride: ride)
                    .inraModuleDetailTheme(kind: .recentRide)
            } label: {
                RideSummaryCard(ride: ride)
                    .inraModuleDetailTheme(kind: .recentRide)
            }
            .buttonStyle(.plain)
        }
    }

    private func appleWorkoutSection(_ workout: HealthWorkoutSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            InraSectionTitle(title: "Apple 健身", caption: "最近一次体能训练")
            InraCard {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.inraAccent.opacity(0.13))
                            .frame(width: 44, height: 44)
                        Image(systemName: workoutIcon(workout.title))
                            .font(.inraSystem(size: 19, weight: .medium))
                            .foregroundStyle(Color.inraAccent)
                    }
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(workout.title)
                            .font(.inraSystem(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("\(InraFormat.shortDate(workout.start)) · \(InraFormat.duration(workout.durationSec))")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    if let calories = workout.calories {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(InraFormat.decimal(calories))
                                .font(.inraSystem(size: 17, weight: .semibold, design: .rounded))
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

    private var syncFooter: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: model.isSyncing ? "arrow.triangle.2.circlepath" : "checkmark.circle.fill")
                .font(.inraSystem(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
                .padding(.top, 1)
                .accessibilityHidden(true)
            Text(model.syncMessage)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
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
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.inraAccent, Color.inraAccentSecondary],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.inraSystem(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("连接 iGPSPORT")
                            .font(.inraSystem(size: 19, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("登录一次，之后的骑行会自动同步到 Inra。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 0)
                }

                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: "person.fill")
                            .font(.inraSystem(size: 14, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                            .frame(width: 18)
                        TextField("手机号或邮箱", text: $username)
                            .textContentType(.username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.inraSystem(size: 16))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 48)
                    .background(Color.inraField, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill")
                            .font(.inraSystem(size: 14, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                            .frame(width: 18)
                        SecureField("密码", text: $password)
                            .textContentType(.password)
                            .font(.inraSystem(size: 16))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 48)
                    .background(Color.inraField, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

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
                    }
                }
                .buttonStyle(InraGradientButtonStyle())
                .disabled(
                    model.isSyncing
                        || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || password.isEmpty
                )
                .opacity(
                    model.isSyncing
                        || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || password.isEmpty ? 0.55 : 1
                )

                Label("账号和密码只保存在这台设备的 Keychain 里。Inra 没有自己的服务器。", systemImage: "lock.shield")
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
