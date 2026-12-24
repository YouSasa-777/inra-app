import SwiftUI

/// The "我的" tab. It is a personal home, not a second training dashboard:
/// identity first, a small cross-sport health snapshot second, and settings
/// last. Cycling-specific numbers stay in cycling/coach surfaces.
struct SettingsView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var profile = UserProfileStore.load()
    private let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "我的"
            ) {
                    VStack(alignment: .leading, spacing: 0) {
                        identity

                        sectionHeader("健康与活动", trailing: "本周概览")
                        healthCard

                        profileSectionHeader
                        profileCard

                        sectionHeader("设置", trailing: "让 Inra 更像你")
                        settingsCard

                        brandFooter

                        if let error = model.storeError {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(Color.red)
                                .padding(.horizontal, 4)
                                .padding(.top, 10)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        NavigationLink {
                            AppSettingsView()
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.inraSystem(size: 17, weight: .medium))
                                .foregroundStyle(Color.inraText)
                                .frame(width: 34, height: 34)
                                .contentShape(Rectangle())
                                .background(
                                    Circle()
                                        .fill(Color.inraCard.opacity(0.82))
                                        .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 0.6))
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("全部设置")
                        .offset(y: -57)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 2)
                    .padding(.bottom, 40)
            }
        }
    }

    // MARK: Identity

    private var identity: some View {
        VStack(spacing: 0) {
            ProfileAvatarView(
                theme: profile.avatarTheme,
                initial: profile.initial,
                size: 90
            )
            .overlay(alignment: .bottomTrailing) {
                NavigationLink {
                    profileEditor
                } label: {
                    Image(systemName: "pencil")
                        .font(.inraSystem(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            LinearGradient(
                                colors: [Color.inraAccent, Color.inraAccentSecondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: Circle()
                        )
                        .overlay(Circle().strokeBorder(Color.inraCard, lineWidth: 2))
                        .frame(width: 44, height: 44, alignment: .bottomTrailing)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("编辑个人资料")
                .offset(x: 4, y: 4)
            }

            Text(profile.trimmedName)
                .font(.inraSystem(size: 24, weight: .bold))
                .foregroundStyle(Color.inraText)
                .padding(.top, 8)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(profile.trimmedBio)
                .font(.inraSystem(size: 13))
                .foregroundStyle(Color.inraSecondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .padding(.horizontal, 20)

            HStack(spacing: 7) {
                Text("保持运动")
                    .font(.inraSystem(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.inraAccent.opacity(0.13), in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.inraAccent.opacity(0.2), lineWidth: 0.6))

                Text(weeklyMovementChip)
                    .font(.inraSystem(size: 11, weight: .medium))
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.inraField, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.inraSeparator.opacity(0.7), lineWidth: 0.6))
            }
            .padding(.top, 9)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Health & movement

    private var healthCard: some View {
        InraCard {
            HStack(spacing: 0) {
                ProfileHealthStat(value: "\(weeklyMetrics.count)", unit: "次", label: "本周活动")
                healthDivider
                ProfileHealthStat(value: "\(activeMinutes)", unit: "分钟", label: "活跃时长")
                healthDivider
                ProfileHealthStat(value: sleepHoursText, unit: "h", label: "昨夜睡眠")
            }
        }
    }

    private var healthDivider: some View {
        Rectangle()
            .fill(Color.inraSeparator.opacity(0.7))
            .frame(width: 0.6, height: 34)
    }

    // MARK: Movement profile

    private var profileSectionHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("运动档案")
                .font(.inraSystem(size: 18, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Spacer(minLength: 8)
            NavigationLink {
                profileEditor
            } label: {
                Text("编辑资料")
                    .font(.inraSystem(size: 12, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 19)
        .padding(.bottom, 9)
        .padding(.horizontal, 2)
    }

    private var profileCard: some View {
        InraCard {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ProfileInfoCell(icon: resolvedSportSymbol, tint: ProfileHomePalette.rose, label: "运动偏好", value: resolvedSportTitle)
                    profileCellDivider
                    ProfileInfoCell(icon: "target", tint: ProfileHomePalette.gold, label: "当前目标", value: resolvedGoalText)
                }
                Divider().overlay(Color.inraSeparator.opacity(0.55))
                    .padding(.vertical, 2)
                HStack(spacing: 0) {
                    ProfileInfoCell(icon: "calendar", tint: ProfileHomePalette.violet, label: "每周活动", value: resolvedWeeklyText)
                    profileCellDivider
                    ProfileInfoCell(icon: "chart.line.uptrend.xyaxis", tint: ProfileHomePalette.aqua, label: "运动经验", value: profile.experience.title)
                }
            }
        }
    }

    private var profileCellDivider: some View {
        Rectangle()
            .fill(Color.inraSeparator.opacity(0.65))
            .frame(width: 0.6, height: 38)
            .padding(.horizontal, 8)
    }

    // MARK: Settings

    private var settingsCard: some View {
        InraCard {
            VStack(spacing: 0) {
                NavigationLink {
                    AppearanceSettingsView()
                } label: {
                    ProfileSettingsRow(icon: "paintpalette.fill", tint: ProfileHomePalette.gold, title: "外观", subtitle: "氛围背景 · 配色 · 模块")
                }
                .buttonStyle(.plain)
                settingsDivider

                NavigationLink {
                    NavigationBarSettingsView()
                } label: {
                    ProfileSettingsRow(icon: "square.grid.2x2.fill", tint: ProfileHomePalette.violet, title: "导航栏", subtitle: "\(model.visibleTabs.count) 个标签 · 可关闭或排序")
                }
                .buttonStyle(.plain)
                settingsDivider

                NavigationLink {
                    AppConnectionsView()
                } label: {
                    ProfileSettingsRow(icon: "link", tint: ProfileHomePalette.aqua, title: "关联应用", subtitle: connectionsSubtitle)
                }
                .buttonStyle(.plain)
                settingsDivider

                NavigationLink {
                    AISettingsView()
                } label: {
                    ProfileSettingsRow(
                        icon: "sparkles",
                        tint: ProfileHomePalette.rose,
                        title: "接入 AI",
                        subtitle: aiSubtitle,
                        trailing: isAIConfigured ? nil : "去配置"
                    )
                }
                .buttonStyle(.plain)
                settingsDivider

                NavigationLink {
                    HealthDataCoverageView()
                } label: {
                    ProfileSettingsRow(icon: "heart.fill", tint: ProfileHomePalette.rose, title: "Apple 健康与隐私", subtitle: "读取与写回的权限 · 本机数据说明")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var settingsDivider: some View {
        Divider()
            .overlay(Color.inraSeparator.opacity(0.55))
            .padding(.leading, 43)
    }

    private func sectionHeader(_ title: String, trailing: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.inraSystem(size: 18, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Spacer(minLength: 8)
            Text(trailing)
                .font(.inraSystem(size: 12))
                .foregroundStyle(Color.inraSecondaryText)
        }
        .padding(.top, 19)
        .padding(.bottom, 9)
        .padding(.horizontal, 2)
    }

    private var brandFooter: some View {
        VStack(spacing: 4) {
            Text("Inra")
                .font(.inraSystem(size: 26, weight: .semibold, design: .serif))
                .foregroundStyle(Color.inraText)
            Text("向内探索")
                .font(.inraSystem(size: 11, weight: .medium))
                .tracking(1.5)
                .foregroundStyle(Color.inraSecondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 25)
        .padding(.bottom, 6)
    }

    // MARK: Live data

    private var weeklyMetrics: (count: Int, seconds: Double) {
        let start = calendar.dateInterval(of: .weekOfYear, for: Date())?.start
            ?? calendar.startOfDay(for: Date())
        let now = Date()
        let rides = model.rides.filter {
            guard let date = $0.startAt else { return false }
            return date >= start && date <= now
        }
        let workouts = (model.health.recentWorkouts ?? []).filter {
            $0.start >= start && $0.start <= now
        }
        let rideSeconds = rides.reduce(0.0) { partial, ride in
            partial + (ride.movingSec ?? ride.durationSec ?? 0)
        }
        let workoutSeconds = workouts.reduce(0.0) { $0 + $1.durationSec }
        return (rides.count + workouts.count, rideSeconds + workoutSeconds)
    }

    private var activeMinutes: Int {
        Int((weeklyMetrics.seconds / 60).rounded())
    }

    private var sleepHoursText: String {
        guard let seconds = model.recovery.lastNightSleepSeconds ?? model.health.sleepSeconds,
              seconds > 0 else { return "—" }
        return String(format: "%.1f", seconds / 3600)
    }

    private var weeklyMovementChip: String {
        weeklyMetrics.count > 0 ? "这周已动 \(weeklyMetrics.count) 次" : "这周还没记录"
    }

    private var resolvedSportTitle: String {
        if profile.primarySport != .automatic { return profile.primarySport.title }
        let cutoff = calendar.date(byAdding: .day, value: -42, to: Date()) ?? .distantPast
        let recentRides = model.rides.filter {
            ($0.startAt ?? .distantPast) >= cutoff
        }.count
        let workouts = model.health.recentWorkouts ?? []
        guard !workouts.isEmpty || recentRides > 0 else { return "综合运动" }

        if let top = Dictionary(grouping: workouts, by: { $0.title })
            .max(by: { $0.value.count < $1.value.count }),
           top.value.count > recentRides {
            return normalizedSport(top.key)
        }
        if recentRides > 0 { return "骑行" }
        return normalizedSport(workouts.first?.title ?? "综合运动")
    }

    private var resolvedSportSymbol: String {
        let sport = resolvedSportTitle
        if sport.contains("跑") { return "figure.run" }
        if sport.contains("骑行") { return "bicycle" }
        if sport.contains("力量") { return "dumbbell.fill" }
        if sport.contains("游泳") { return "figure.pool.swim" }
        if sport.contains("步行") || sport.contains("徒步") { return "figure.walk" }
        return "figure.mixed.cardio"
    }

    private func normalizedSport(_ raw: String) -> String {
        if raw.contains("跑") { return "跑步" }
        if raw.contains("骑行") || raw.contains("单车") || raw.lowercased().contains("cycl") { return "骑行" }
        if raw.contains("力量") || raw.lowercased().contains("strength") { return "力量与体能" }
        if raw.contains("游泳") || raw.lowercased().contains("swim") { return "游泳" }
        if raw.contains("徒步") || raw.contains("步行") || raw.lowercased().contains("walk") || raw.lowercased().contains("hik") {
            return "步行与徒步"
        }
        return raw
    }

    private var resolvedGoalText: String {
        let custom = profile.personalGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        let state = CoachStore.load()
        if state.generatedAt != nil || !state.weeks.isEmpty {
            return state.profile.goal.title
        }
        return "保持规律运动"
    }

    private var resolvedWeeklyText: String {
        let custom = profile.weeklyActivityGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        let state = CoachStore.load()
        if state.generatedAt != nil || !state.weeks.isEmpty {
            let days = state.profile.trainingWeekdays.count
            if days > 0, state.profile.weeklyMinutes > 0 {
                return "\(days) 天 · \(state.profile.weeklyMinutes) 分钟"
            }
        }
        return "按自己的节奏"
    }

    private var connectionsSubtitle: String {
        if IntervalsICUConnectionStore.isConnected { return "Intervals.icu 已连接 · 数据流与课表桥" }
        if model.hasIGPSPORTCredentials { return "iGPSPORT 已连接 · 数据流与课表桥" }
        if model.health.hasAnyValue { return "Apple 健康已连接 · 数据流与课表桥" }
        return "数据导入、导出与课表桥"
    }

    private var isAIConfigured: Bool {
        !(AIKeychainStore.load() ?? "").isEmpty
    }

    private var aiSubtitle: String {
        let provider = AIConnectionStore.load().provider.title
        return isAIConfigured ? "\(provider) · 已配置" : "\(provider) · 尚未配置 API Key"
    }

    private var profileEditor: some View {
        UserProfileEditor(profile: profile) { updated in
            profile = updated
            UserProfileStore.save(updated)
            InraHaptics.impact(.light, intensity: 0.7)
        }
    }
}

private enum ProfileHomePalette {
    static let rose = Color(red: 1.0, green: 0.57, blue: 0.72)
    static let gold = Color(red: 1.0, green: 0.74, blue: 0.44)
    static let violet = Color(red: 0.75, green: 0.63, blue: 1.0)
    static let aqua = Color(red: 0.43, green: 0.80, blue: 0.93)
}

private struct ProfileHealthStat: View {
    let value: String
    let unit: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.inraSystem(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inraText)
                    .monospacedDigit()
                Text(unit)
                    .font(.inraSystem(size: 10, weight: .medium))
                    .foregroundStyle(Color.inraSecondaryText)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)

            Text(label)
                .font(.inraSystem(size: 10))
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct ProfileInfoCell: View {
    let icon: String
    let tint: Color
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.13))
                    .frame(width: 31, height: 31)
                Image(systemName: icon)
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.inraSystem(size: 10))
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(1)
                Text(value)
                    .font(.inraSystem(size: 13, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

private struct ProfileSettingsRow: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    var trailing: String? = nil

    var body: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.13))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.inraSystem(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text(subtitle)
                    .font(.inraSystem(size: 12))
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 5)

            if let trailing {
                Text(trailing)
                    .font(.inraSystem(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                    .lineLimit(1)
            }

            Image(systemName: "chevron.right")
                .font(.inraSystem(size: 11, weight: .semibold))
                .foregroundStyle(Color.inraTertiaryText)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

private struct UserProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: UserProfile
    let onSave: (UserProfile) -> Void

    init(profile: UserProfile, onSave: @escaping (UserProfile) -> Void) {
        _draft = State(initialValue: profile)
        self.onSave = onSave
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    ProfileAvatarView(theme: draft.avatarTheme, initial: draft.initial, size: 76)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("头像颜色")
                            .font(.inraSystem(size: 12, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                        HStack(spacing: 10) {
                            ForEach(ProfileAvatarTheme.allCases) { theme in
                                Button {
                                    draft.avatarTheme = theme
                                } label: {
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: theme.gradientColors,
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 32, height: 32)
                                        .overlay(
                                            Circle().strokeBorder(
                                                draft.avatarTheme == theme ? Color.white.opacity(0.95) : Color.white.opacity(0.16),
                                                lineWidth: draft.avatarTheme == theme ? 2 : 1
                                            )
                                        )
                                        .padding(2)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(theme.title)
                                .accessibilityAddTraits(draft.avatarTheme == theme ? .isSelected : [])
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 2)
            } header: {
                Text("头像")
            } footer: {
                Text("目前使用渐变底色和名字首字；不读取相册，也不会上传头像。")
            }
            .listRowBackground(Color.inraCard)

            Section("个人资料") {
                VStack(alignment: .leading, spacing: 5) {
                    Text("昵称")
                        .font(.inraSystem(size: 12, weight: .medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    TextField("输入昵称", text: $draft.displayName)
                }
                .padding(.vertical, 3)
                VStack(alignment: .leading, spacing: 5) {
                    Text("签名")
                        .font(.inraSystem(size: 12, weight: .medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    TextField("写一句给自己的话", text: $draft.bio)
                }
                .padding(.vertical, 3)
            }
            .listRowBackground(Color.inraCard)

            Section {
                Picker("主要运动", selection: $draft.primarySport) {
                    ForEach(ProfileSport.allCases) { sport in
                        Text(sport.title).tag(sport)
                    }
                }
                Picker("运动经验", selection: $draft.experience) {
                    ForEach(ProfileExperience.allCases) { experience in
                        Text(experience.title).tag(experience)
                    }
                }
                TextField("当前目标（可选）", text: $draft.personalGoal)
                TextField("每周活动目标（可选）", text: $draft.weeklyActivityGoal)
            } header: {
                Text("运动与目标")
            } footer: {
                Text("不填写目标和周计划时，会优先沿用现有教练档案；没有教练计划则显示中性默认，不影响健康与活动概览。")
            }
            .listRowBackground(Color.inraCard)
        }
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("编辑资料")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("取消") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") { save() }
            }
        }
    }

    private func save() {
        draft.displayName = String(draft.displayName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20))
        if draft.displayName.isEmpty { draft.displayName = "我" }
        draft.bio = String(draft.bio.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        draft.personalGoal = String(draft.personalGoal.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        draft.weeklyActivityGoal = String(draft.weeklyActivityGoal.trimmingCharacters(in: .whitespacesAndNewlines).prefix(28))
        onSave(draft)
        dismiss()
    }
}
