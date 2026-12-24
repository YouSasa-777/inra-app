import Foundation

enum CoachGoalKind: String, CaseIterable, Codable, Identifiable {
    case event
    case aerobic
    case fitness
    case consistency
    case recovery

    var id: String { rawValue }

    var title: String {
        switch self {
        case .event: return "比赛备赛"
        case .aerobic: return "提升有氧"
        case .fitness: return "增强体能"
        case .consistency: return "养成习惯"
        case .recovery: return "恢复调整"
        }
    }

    var subtitle: String {
        switch self {
        case .event: return "围绕一个目标日期倒推训练周期"
        case .aerobic: return "提高持续骑行与有氧底座"
        case .fitness: return "提高甜区、阈值和整体训练量"
        case .consistency: return "用可持续的节奏稳定训练"
        case .recovery: return "降低压力，先把恢复和规律找回来"
        }
    }

    var symbol: String {
        switch self {
        case .event: return "flag.checkered"
        case .aerobic: return "heart.fill"
        case .fitness: return "bolt.fill"
        case .consistency: return "calendar.badge.checkmark"
        case .recovery: return "leaf.fill"
        }
    }
}

enum CoachExperience: String, CaseIterable, Codable, Identifiable {
    case beginner
    case regular
    case experienced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: return "刚开始系统训练"
        case .regular: return "规律训练一段时间"
        case .experienced: return "有长期训练经验"
        }
    }
}

struct CoachProfile: Codable, Equatable {
    var primarySport: String = "cycling"
    var goal: CoachGoalKind = .aerobic
    var eventName: String = ""
    var targetDate: Date? = nil
    var weeklyMinutes: Int = 300
    /// Calendar weekday numbers: 1 = Sunday, 2 = Monday … 7 = Saturday.
    var trainingWeekdays: [Int] = [2, 4, 6, 1]
    var experience: CoachExperience = .regular
    var ftpOverride: Double? = nil
    var notes: String = ""
}

enum CoachIntensity: String, CaseIterable, Codable, Identifiable {
    case recovery
    case endurance
    case tempo
    case sweetSpot
    case threshold
    case vo2

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recovery: return "恢复骑"
        case .endurance: return "有氧耐力"
        case .tempo: return "节奏骑"
        case .sweetSpot: return "甜区耐力"
        case .threshold: return "阈值课"
        case .vo2: return "VO₂max 间歇"
        }
    }

    var percentLow: Int {
        switch self {
        case .recovery: return 45
        case .endurance: return 60
        case .tempo: return 78
        case .sweetSpot: return 88
        case .threshold: return 95
        case .vo2: return 108
        }
    }

    var percentHigh: Int {
        switch self {
        case .recovery: return 55
        case .endurance: return 72
        case .tempo: return 86
        case .sweetSpot: return 94
        case .threshold: return 104
        case .vo2: return 118
        }
    }

    var purpose: String {
        switch self {
        case .recovery: return "放松踩踏，帮助腿部循环和恢复，不追求功率。"
        case .endurance: return "稳定有氧，提高长时间骑行的底座和脂肪供能效率。"
        case .tempo: return "提高持续中高强度输出的能力，同时保持动作稳定。"
        case .sweetSpot: return "用高性价比的甜区时间提高有氧功率和阈值耐力。"
        case .threshold: return "提高接近阈值时的耐受能力，让比赛节奏更轻松。"
        case .vo2: return "用短间歇刺激最大摄氧量，提高高功率区间的能力。"
        }
    }

    var structure: String {
        switch self {
        case .recovery: return "全程轻松踩踏；可以说话的强度。"
        case .endurance: return "热身 10 分 → 稳定有氧骑行 → 放松 10 分。"
        case .tempo: return "热身 15 分 → 2 × 15 分节奏，组间放松 5 分 → 放松 10 分。"
        case .sweetSpot: return "热身 15 分 → 3 × 12 分甜区，组间放松 5 分 → 放松 10 分。"
        case .threshold: return "热身 15 分 → 3 × 8 分阈值，组间放松 4 分 → 放松 10 分。"
        case .vo2: return "热身 15 分 → 5 × 4 分 VO₂max，组间轻松骑 4 分 → 放松 10 分。"
        }
    }
}

struct CoachWorkout: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date
    var title: String
    var intensity: CoachIntensity
    var durationMinutes: Int
    var targetPercentLow: Int
    var targetPercentHigh: Int
    var structure: String
    var purpose: String
    var notes: String = ""
    var source: String = "Inra"

    var targetSummary: String {
        "\(targetPercentLow)–\(targetPercentHigh)% FTP"
    }
}

enum CoachPhase: String, Codable {
    case base
    case build
    case peak
    case taper
    case recovery

    var title: String {
        switch self {
        case .base: return "基础期"
        case .build: return "强化期"
        case .peak: return "巅峰期"
        case .taper: return "减量期"
        case .recovery: return "恢复周"
        }
    }

    var focus: String {
        switch self {
        case .base: return "建立有氧底座，保持动作经济性。"
        case .build: return "在恢复允许的范围内增加甜区 / 阈值时间。"
        case .peak: return "围绕比赛强度做专项，保留新鲜感。"
        case .taper: return "减少总量，保留少量强度，让身体变新鲜。"
        case .recovery: return "主动降量，吸收前几周的训练。"
        }
    }
}

struct CoachPlanWeek: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var weekStart: Date
    var phase: CoachPhase
    var focus: String
    var targetTSS: Int
}

struct CoachState: Codable, Equatable {
    var profile = CoachProfile()
    var weeks: [CoachPlanWeek] = []
    var workouts: [CoachWorkout] = []
    var messages: [AIChatMessage] = []
    var generatedAt: Date? = nil
}

enum CoachStore {
    private static let key = "inra.coach.state.v1"

    static func load() -> CoachState {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode(CoachState.self, from: data) else {
            return CoachState()
        }
        return value
    }

    static func save(_ state: CoachState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

enum CoachCalendar {
    private static let weekdayOrder = [2, 3, 4, 5, 6, 7, 1]

    static func orderedWeekdays(_ weekdays: [Int]) -> [Int] {
        let set = Set(weekdays.filter { (1...7).contains($0) })
        return weekdayOrder.filter { set.contains($0) }
    }

    static func weekdayLabel(_ weekday: Int) -> String {
        switch weekday {
        case 1: return "日"
        case 2: return "一"
        case 3: return "二"
        case 4: return "三"
        case 5: return "四"
        case 6: return "五"
        case 7: return "六"
        default: return ""
        }
    }

    static func mondayStart(of date: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: start)
        let daysSinceMonday = (weekday + 5) % 7
        return calendar.date(byAdding: .day, value: -daysSinceMonday, to: start) ?? start
    }

    static func date(forWeekday weekday: Int, weekStart: Date, calendar: Calendar = .current) -> Date {
        let offset = (weekday - 2 + 7) % 7
        return calendar.date(byAdding: .day, value: offset, to: weekStart) ?? weekStart
    }
}

struct CoachPlanDraft: Equatable {
    var weeks: [CoachPlanWeek]
    var workouts: [CoachWorkout]
}

/// Deterministic first-pass cycling plan. It never calls an LLM: the plan
/// depends only on the user's goal, availability, FTP and current training
/// load. AI is layered on top later for explanation and conversation.
enum CoachPlanEngine {
    static func generate(
        profile: CoachProfile,
        startDate: Date = Date(),
        now: Date = Date(),
        ftp: Double?,
        ctl: Double?,
        calendar: Calendar = .current
    ) -> CoachPlanDraft {
        let today = calendar.startOfDay(for: startDate)
        let horizon = horizonWeeks(profile: profile, start: today, calendar: calendar)
        var weeks: [CoachPlanWeek] = []
        var workouts: [CoachWorkout] = []
        var weeklyTarget = max(90, (ctl ?? Double(profile.weeklyMinutes) * 0.9))
        let weekdays = CoachCalendar.orderedWeekdays(profile.trainingWeekdays)
        let firstMonday = CoachCalendar.mondayStart(of: today, calendar: calendar)

        for weekIndex in 0..<horizon {
            let weekStart = calendar.date(byAdding: .day, value: weekIndex * 7, to: firstMonday) ?? firstMonday
            let phase = phase(for: profile, weekIndex: weekIndex, total: horizon, calendar: calendar)
            let isRecovery = phase == .recovery
            let isTaper = phase == .taper
            if weekIndex > 0 {
                let growth: Double
                switch phase {
                case .recovery: growth = 0.75
                case .taper: growth = 0.60
                case .base: growth = 1.015
                case .build: growth = 1.04
                case .peak: growth = 1.02
                }
                weeklyTarget = min(weeklyTarget + 35, weeklyTarget * growth)
            }
            let targetTSS = max(40, Int(weeklyTarget.rounded()))
            weeks.append(CoachPlanWeek(
                weekStart: weekStart,
                phase: phase,
                focus: phase.focus,
                targetTSS: targetTSS
            ))
            guard !weekdays.isEmpty else { continue }
            let weights = slotWeights(count: weekdays.count)
            let weightSum = weights.reduce(0, +)
            for (slot, weekday) in weekdays.enumerated() {
                let date = CoachCalendar.date(forWeekday: weekday, weekStart: weekStart, calendar: calendar)
                guard date >= today else { continue }
                let isLong = slot == weekdays.count - 1
                let intensity: CoachIntensity
                if isRecovery {
                    intensity = .recovery
                } else if isLong {
                    intensity = .endurance
                } else {
                    intensity = qualityIntensity(
                        for: profile.goal,
                        phase: phase,
                        slot: slot,
                        weekIndex: weekIndex
                    )
                }
                let weekdayBudget = profile.weeklyMinutes > 0
                    ? Double(profile.weeklyMinutes) * weights[slot] / weightSum
                    : 60
                let taperFactor = isTaper ? 0.62 : 1.0
                let recoveryFactor = isRecovery ? 0.75 : 1.0
                let minutes = max(25, Int((weekdayBudget * taperFactor * recoveryFactor / 5).rounded()) * 5)
                let title = "\(intensity.title) · \(minutes) 分钟"
                workouts.append(CoachWorkout(
                    date: date,
                    title: title,
                    intensity: intensity,
                    durationMinutes: minutes,
                    targetPercentLow: intensity.percentLow,
                    targetPercentHigh: intensity.percentHigh,
                    structure: intensity.structure,
                    purpose: intensity.purpose
                ))
            }
        }
        _ = ftp // target ranges stay in %FTP until the view resolves current FTP.
        _ = now
        return CoachPlanDraft(weeks: weeks, workouts: workouts)
    }

    private static func horizonWeeks(profile: CoachProfile, start: Date, calendar: Calendar) -> Int {
        guard profile.goal == .event, let targetDate = profile.targetDate else { return 4 }
        let end = calendar.startOfDay(for: targetDate)
        let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        guard days > 0 else { return 4 }
        return min(24, max(1, Int((Double(days) / 7.0).rounded(.up))))
    }

    private static func phase(
        for profile: CoachProfile,
        weekIndex: Int,
        total: Int,
        calendar: Calendar
    ) -> CoachPhase {
        if profile.goal == .recovery { return .recovery }
        if profile.goal == .event, profile.targetDate != nil, weekIndex == total - 1, total >= 2 {
            return .taper
        }
        if profile.goal == .event, profile.targetDate != nil, total >= 6 {
            if weekIndex == total - 2 || weekIndex == total - 3 { return .peak }
        }
        if weekIndex > 0, weekIndex % 4 == 3, weekIndex < total - 1 { return .recovery }
        if profile.goal == .event, profile.targetDate != nil {
            return weekIndex < max(1, total / 2) ? .base : .build
        }
        switch weekIndex {
        case 0, 1: return .base
        case 2: return .build
        default: return .recovery
        }
    }

    private static func qualityIntensity(
        for goal: CoachGoalKind,
        phase: CoachPhase,
        slot: Int,
        weekIndex: Int
    ) -> CoachIntensity {
        if goal == .recovery { return .recovery }
        if goal == .consistency { return slot % 2 == 0 ? .tempo : .endurance }
        let rotation: [CoachIntensity]
        switch phase {
        case .base:
            rotation = goal == .aerobic
                ? [.endurance, .sweetSpot, .endurance, .tempo, .sweetSpot]
                : [.tempo, .sweetSpot, .tempo, .endurance, .sweetSpot]
        case .build:
            rotation = [.sweetSpot, .threshold, .sweetSpot, .tempo, .threshold]
        case .peak:
            rotation = goal == .aerobic
                ? [.threshold, .sweetSpot, .vo2, .threshold, .tempo]
                : [.threshold, .vo2, .sweetSpot, .threshold, .vo2]
        case .taper:
            rotation = [.sweetSpot, .endurance, .tempo, .endurance, .threshold]
        case .recovery:
            rotation = [.recovery]
        }
        return rotation[(slot + weekIndex) % rotation.count]
    }

    private static func slotWeights(count: Int) -> [Double] {
        guard count > 0 else { return [] }
        var weights = Array(repeating: 1.0, count: count)
        if count >= 2 { weights[count - 1] = 1.8 }
        if count >= 3 { weights[count - 2] = 1.25 }
        return weights
    }
}
