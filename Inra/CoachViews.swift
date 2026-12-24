import SwiftUI

struct CoachView: View {
    private enum PresentedSheet: Identifiable {
        case profile
        case workout(CoachWorkout)

        var id: String {
            switch self {
            case .profile: return "profile"
            case let .workout(workout): return "workout-\(workout.id.uuidString)"
            }
        }
    }

    @EnvironmentObject private var model: InraAppModel
    @State private var state = CoachStore.load()
    @State private var displayedMonth = Date()
    @State private var selectedDate = Calendar.current.startOfDay(for: Date())
    @State private var activeSheet: PresentedSheet?
    @State private var showPlanConfirmation = false

    private let calendar = Calendar.current

    private var today: Date { calendar.startOfDay(for: Date()) }

    private var resolvedFTP: Double? {
        if let override = state.profile.ftpOverride, override > 0 { return override }
        if let ftp = model.zoneSettings?.ftp, ftp > 0 { return ftp }
        return nil
    }

    private var analytics: TrainingLoadAnalytics {
        TrainingLoadAnalytics.compute(
            rides: model.rides,
            now: Date(),
            formDisplay: model.trainingLoadFormDisplay
        )
    }

    private var todayWorkouts: [CoachWorkout] {
        state.workouts
            .filter { calendar.isDate($0.date, inSameDayAs: today) }
            .sorted { $0.date < $1.date }
    }

    private var selectedWorkouts: [CoachWorkout] {
        state.workouts
            .filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
            .sorted { $0.date < $1.date }
    }

    private var isAIConfigured: Bool {
        !(AIKeychainStore.load() ?? "").isEmpty
    }

    var body: some View {
        Group {
            switch ProcessInfo.processInfo.environment["INRA_COACH_DEBUG"] {
            case "minimal":
                Text("COACH MINIMAL")
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.red)
            case "header":
                ScrollView { coachHeader.padding(18) }
            case "today":
                ScrollView { todaySection.padding(18) }
            case "calendar":
                ScrollView { calendarSection.padding(18) }
            case "ai":
                ScrollView { aiSection.padding(18) }
            case "scaffold":
                scaffoldContent
            default:
                fullContent
            }
        }
    }

    private var fullContent: some View {
        scaffoldContent
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .profile:
                    CoachProfileEditor(
                        profile: state.profile,
                        detectedFTP: model.zoneSettings?.ftp
                    ) { profile in
                        state.profile = profile
                        CoachStore.save(state)
                    }
                case let .workout(workout):
                    CoachWorkoutEditor(workout: workout) { saved in
                        if let index = state.workouts.firstIndex(where: { $0.id == saved.id }) {
                            state.workouts[index] = saved
                        } else {
                            state.workouts.append(saved)
                        }
                        CoachStore.save(state)
                    } onDelete: { id in
                        state.workouts.removeAll { $0.id == id }
                        CoachStore.save(state)
                    }
                }
            }
            .confirmationDialog(
                "用新计划替换当前已安排的课表？",
                isPresented: $showPlanConfirmation,
                titleVisibility: .visible
            ) {
                Button("生成 / 更新计划", role: .destructive) {
                    generatePlan()
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("会保留教练档案，替换课表和周期路线。你手动添加但未在周期路线中的课表也会被替换。")
            }
    }

    private var scaffoldContent: some View {
        NavigationStack {
            InraPageScaffold(title: "教练") {
                VStack(alignment: .leading, spacing: 16) {
                    coachHeader
                    todaySection
                    calendarSection
                    if !state.weeks.isEmpty {
                        weekPlanSection
                    }
                    aiSection
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private var coachHeader: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Label("骑行教练", systemImage: "graduationcap.fill")
                        .font(.inraSystem(size: 20, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Button("教练档案") { activeSheet = .profile }
                        .font(.inraSystem(size: 13, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }

                Text(profileSummary)
                    .font(.inraSystem(size: 14))
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                if state.profile.goal == .event, let target = state.profile.targetDate {
                    Label(eventSummary(target), systemImage: "flag.checkered")
                        .font(.inraSystem(size: 13, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }

                HStack(spacing: 8) {
                    CoachMetric(title: "体能", value: metricText(analytics.latest?.ctl))
                    CoachMetric(title: "疲劳", value: metricText(analytics.latest?.atl))
                    CoachMetric(title: "状态", value: metricText(analytics.currentFormValue))
                    CoachMetric(title: "恢复", value: model.recovery.recoveryScore.map(String.init) ?? "—")
                }

                HStack(spacing: 10) {
                    Button {
                        if state.workouts.isEmpty {
                            generatePlan()
                        } else {
                            showPlanConfirmation = true
                        }
                    } label: {
                        Label(state.workouts.isEmpty ? "生成训练计划" : "更新训练计划", systemImage: "calendar.badge.plus")
                            .font(.inraSystem(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.inraAccent)

                    Button {
                        activeSheet = .workout(blankWorkout(on: selectedDate))
                    } label: {
                        Label("添加课表", systemImage: "plus")
                            .font(.inraSystem(size: 14, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.inraAccent)
                }
            }
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 9) {
            CoachSectionHeading(title: "今天")
            InraCard {
                VStack(alignment: .leading, spacing: 10) {
                    if let workout = todayWorkouts.first {
                        HStack(alignment: .firstTextBaseline) {
                            Text(workout.title)
                                .font(.inraSystem(size: 18, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Spacer(minLength: 8)
                            Text("\(workout.targetPercentLow)–\(workout.targetPercentHigh)% FTP")
                                .font(.inraSystem(size: 12, weight: .medium))
                                .foregroundStyle(Color.inraAccent)
                        }
                        Text(workout.structure)
                            .font(.inraSystem(size: 13))
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(workout.purpose)
                            .font(.inraSystem(size: 13))
                            .foregroundStyle(Color.inraText.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(state.workouts.isEmpty ? "还没有安排课表。先确认教练档案，再生成一个周期计划。" : "今天没有安排训练，按恢复状态自由活动。")
                            .font(.inraSystem(size: 15, weight: .medium))
                            .foregroundStyle(Color.inraText)
                        if state.workouts.isEmpty {
                            Button("打开教练档案") { activeSheet = .profile }
                                .font(.inraSystem(size: 14, weight: .medium))
                                .foregroundStyle(Color.inraAccent)
                        }
                    }

                    Divider().overlay(Color.inraSeparator.opacity(0.6))
                    Label(model.recovery.guidance, systemImage: "waveform.path.ecg")
                        .font(.inraSystem(size: 12))
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            CoachSectionHeading(title: "课表日历")
            InraCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Button { shiftMonth(-1) } label: {
                            Image(systemName: "chevron.left")
                                .frame(width: 34, height: 34)
                        }
                        .accessibilityLabel("上个月")
                        Spacer()
                        Text(monthTitle(displayedMonth))
                            .font(.inraSystem(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Spacer()
                        Button { shiftMonth(1) } label: {
                            Image(systemName: "chevron.right")
                                .frame(width: 34, height: 34)
                        }
                        .accessibilityLabel("下个月")
                    }
                    .foregroundStyle(Color.inraAccent)

                    CoachMonthCalendar(
                        month: displayedMonth,
                        selectedDate: $selectedDate,
                        workouts: state.workouts,
                        completedRideDates: rideDates
                    )

                    Divider().overlay(Color.inraSeparator.opacity(0.6))
                    HStack {
                        Text(selectedDateTitle)
                            .font(.inraSystem(size: 14, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Spacer()
                        Button {
                            activeSheet = .workout(blankWorkout(on: selectedDate))
                        } label: {
                            Label("添加", systemImage: "plus")
                                .font(.inraSystem(size: 13, weight: .medium))
                        }
                        .foregroundStyle(Color.inraAccent)
                    }

                    if selectedWorkouts.isEmpty {
                        Text("这一天还没有课表。")
                            .font(.inraSystem(size: 13))
                            .foregroundStyle(Color.inraSecondaryText)
                    } else {
                        ForEach(selectedWorkouts) { workout in
                            Button {
                                activeSheet = .workout(workout)
                            } label: {
                                CoachWorkoutRow(workout: workout)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if let ride = selectedRide {
                        Label("已完成：\(ride.title) · \(rideDurationText(ride))", systemImage: "checkmark.circle.fill")
                            .font(.inraSystem(size: 12, weight: .medium))
                            .foregroundStyle(Color.inraAccent)
                    }
                }
            }
        }
    }

    private var weekPlanSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            CoachSectionHeading(title: "周期路线")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(state.weeks) { week in
                        CoachWeekCard(week: week)
                    }
                }
                .padding(.horizontal, 1)
            }
            Text("周期路线是当前目标下的安排草案，会根据你之后完成的活动与恢复信号调整；不是医疗建议。")
                .font(.inraSystem(size: 11))
                .foregroundStyle(Color.inraTertiaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var aiSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            CoachSectionHeading(title: "教练对话")
            InraCard {
                if isAIConfigured {
                    NavigationLink {
                        CoachChatView(state: $state)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                .foregroundStyle(Color.inraAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("和教练聊聊")
                                    .font(.inraSystem(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text("解释今天的课表、训练负荷和下一步安排")
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            Spacer(minLength: 6)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color.inraTertiaryText)
                        }
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("教练对话尚未接入 AI")
                            .font(.inraSystem(size: 15, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("本地计划与日历已经可用。接入兼容的 AI 服务后，可以让教练用自然语言解释课表和回答训练问题。")
                            .font(.inraSystem(size: 13))
                            .foregroundStyle(Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        NavigationLink {
                            AISettingsView()
                        } label: {
                            Label("去接入 AI", systemImage: "sparkles")
                                .font(.inraSystem(size: 14, weight: .medium))
                                .foregroundStyle(Color.inraAccent)
                        }
                    }
                }
            }
        }
    }

    private var profileSummary: String {
        var parts: [String] = ["骑行 · \(state.profile.goal.title)"]
        parts.append("每周 \(state.profile.trainingWeekdays.count) 次")
        parts.append("共 \(state.profile.weeklyMinutes) 分钟")
        if let ftp = resolvedFTP {
            parts.append("FTP \(Int(ftp.rounded())) W")
        } else {
            parts.append("强度用 %FTP，FTP 尚未设置")
        }
        return parts.joined(separator: " · ")
    }

    private var rideDates: Set<Date> {
        Set(model.rides.compactMap { $0.startAt.map { calendar.startOfDay(for: $0) } })
    }

    private var selectedRide: RideSummary? {
        model.rides.first { ride in
            guard let start = ride.startAt else { return false }
            return calendar.isDate(start, inSameDayAs: selectedDate)
        }
    }

    private var selectedDateTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: selectedDate)
    }

    private func eventSummary(_ target: Date) -> String {
        let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: target)).day ?? 0
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        let name = state.profile.eventName.trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(name.isEmpty ? "目标比赛" : name) · \(formatter.string(from: target)) · 还有 \(max(days, 0)) 天"
    }

    private func metricText(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.0f", value)
    }

    private func monthTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月"
        return formatter.string(from: date)
    }

    private func shiftMonth(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
        }
    }

    private func rideDurationText(_ ride: RideSummary) -> String {
        rideZoneClock(ride.movingSec ?? ride.durationSec ?? 0)
    }

    private func blankWorkout(on date: Date) -> CoachWorkout {
        let intensity = CoachIntensity.endurance
        return CoachWorkout(
            date: date,
            title: "\(intensity.title) · 60 分钟",
            intensity: intensity,
            durationMinutes: 60,
            targetPercentLow: intensity.percentLow,
            targetPercentHigh: intensity.percentHigh,
            structure: intensity.structure,
            purpose: intensity.purpose
        )
    }

    private func generatePlan() {
        let draft = CoachPlanEngine.generate(
            profile: state.profile,
            startDate: today,
            now: Date(),
            ftp: resolvedFTP,
            ctl: analytics.hasEnoughHistory ? analytics.latest?.ctl : nil
        )
        state.weeks = draft.weeks
        state.workouts = draft.workouts
        state.generatedAt = Date()
        CoachStore.save(state)
        selectedDate = today
        displayedMonth = today
        InraHaptics.impact(.light, intensity: 0.8)
    }
}

private struct CoachMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.inraSystem(size: 11, weight: .medium))
                .foregroundStyle(Color.inraSecondaryText)
            Text(value)
                .font(.inraSystem(size: 20, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(Color.inraField.opacity(0.8), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct CoachSectionHeading: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.inraSystem(size: 18, weight: .semibold))
            .foregroundStyle(Color.inraText)
    }
}

private struct CoachWorkoutRow: View {
    let workout: CoachWorkout

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(color)
                .frame(width: 4, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.title)
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("\(workout.targetPercentLow)–\(workout.targetPercentHigh)% FTP · \(workout.structure)")
                    .font(.inraSystem(size: 11))
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.inraTertiaryText)
        }
        .padding(.vertical, 5)
    }

    private var color: Color {
        switch workout.intensity {
        case .recovery: return Color.inraSecondaryText
        case .endurance: return RideZonePalette.blue
        case .tempo: return RideZonePalette.lime
        case .sweetSpot: return RideZonePalette.sweetSpotGreen
        case .threshold: return RideZonePalette.orange
        case .vo2: return RideZonePalette.pink
        }
    }
}

private struct CoachWeekCard: View {
    let week: CoachPlanWeek

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(shortDate(week.weekStart))
                .font(.inraSystem(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraSecondaryText)
            Text(week.phase.title)
                .font(.inraSystem(size: 16, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Text("目标 \(week.targetTSS) TSS")
                .font(.inraSystem(size: 12, weight: .medium))
                .foregroundStyle(Color.inraAccent)
            Text(week.focus)
                .font(.inraSystem(size: 11))
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 145, alignment: .leading)
        .padding(12)
        .background(Color.inraField.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }
}

private struct CoachMonthCalendar: View {
    let month: Date
    @Binding var selectedDate: Date
    let workouts: [CoachWorkout]
    let completedRideDates: Set<Date>

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    private var days: [Date?] {
        let start = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
        guard let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        var result = Array<Date?>(repeating: nil, count: (calendar.component(.weekday, from: start) + 5) % 7)
        for day in range {
            result.append(calendar.date(byAdding: .day, value: day - 1, to: start))
        }
        while result.count % 7 != 0 { result.append(nil) }
        return result
    }

    var body: some View {
        VStack(spacing: 4) {
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { weekday in
                    Text(weekday)
                        .font(.inraSystem(size: 11, weight: .medium))
                        .foregroundStyle(Color.inraTertiaryText)
                        .frame(height: 20)
                }
                ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                    if let date {
                        dayCell(date)
                    } else {
                        Color.clear.frame(height: 38)
                    }
                }
            }
        }
    }

    private func dayCell(_ date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(date)
        let hasWorkout = workouts.contains { calendar.isDate($0.date, inSameDayAs: date) }
        let hasRide = completedRideDates.contains(calendar.startOfDay(for: date))
        return Button {
            selectedDate = calendar.startOfDay(for: date)
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.inraSystem(size: 14, weight: isSelected || isToday ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? Color.white : (isToday ? Color.inraAccent : Color.inraText))
                HStack(spacing: 2) {
                    if hasWorkout {
                        Circle().fill(Color.inraAccent).frame(width: 4, height: 4)
                    }
                    if hasRide {
                        Circle().fill(Color.green).frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(
                isSelected ? Color.inraAccent : Color.clear,
                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
            )
            .overlay {
                if isToday && !isSelected {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.inraAccent.opacity(0.6), lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel(date, hasWorkout: hasWorkout, hasRide: hasRide))
    }

    private func accessibilityLabel(_ date: Date, hasWorkout: Bool, hasRide: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        var parts = [formatter.string(from: date)]
        if hasWorkout { parts.append("已安排课表") }
        if hasRide { parts.append("已完成骑行") }
        return parts.joined(separator: "，")
    }
}
