import Foundation

// MARK: - Rides

struct RideSummary: Identifiable, Hashable, Codable {
    let id: Int64
    let source: String
    let sourceRideId: String
    let title: String
    let startAt: Date?
    let durationSec: Double?
    let movingSec: Double?
    let distanceM: Double?
    let calories: Double?
    let avgHR: Double?
    let maxHR: Double?
    let avgPower: Double?
    let maxPower: Double?
    let normalizedPower: Double?
    let avgCadence: Double?
    let maxCadence: Double?
    let avgSpeedMPS: Double?
    let maxSpeedMPS: Double?
    let ascentM: Double?
    let descentM: Double?
    let avgTemperatureC: Double?
    let tss: Double?
    let intensityFactor: Double?
    let subSport: Int?
    let rawRelativePath: String?
    let rawSHA256: String?
    let importedAt: Date
    let hkWorkoutUUID: String?
    let writebackStatus: String
    let writebackError: String?

    var isIndoor: Bool {
        subSport == 6 || subSport == 5
    }

    var displayTitle: String {
        title.isEmpty ? "骑行" : title
    }
}

struct RideRecordPoint: Codable, Hashable {
    var timestamp: Date
    var distanceMeters: Double?
    var speedMPS: Double?
    var heartRate: Double?
    var cadence: Double?
    var power: Double?
    var altitudeMeters: Double?
    var temperatureC: Double?
    var latitude: Double?
    var longitude: Double?

    var latitudeDegrees: Double? { latitude }
    var longitudeDegrees: Double? { longitude }
}

struct RideLapSummary: Codable, Hashable {
    var startAt: Date?
    var endAt: Date?
    var durationSec: Double?
    var distanceM: Double?
    var avgHR: Double?
    var maxHR: Double?
    var avgPower: Double?
    var maxPower: Double?
    var normalizedPower: Double?
    var avgCadence: Double?
    var maxCadence: Double?
    var avgSpeedMPS: Double?
    var maxSpeedMPS: Double?
    var ascentM: Double?
    var descentM: Double?
    var avgAltitudeM: Double?
    var avgTemperatureC: Double?
}

struct RideSessionSummary: Codable, Hashable {
    var startAt: Date?
    var endAt: Date?
    var elapsedSec: Double?
    var timerSec: Double?
    var movingSec: Double?
    var distanceM: Double?
    var calories: Double?
    var avgHR: Double?
    var maxHR: Double?
    var avgPower: Double?
    var maxPower: Double?
    var normalizedPower: Double?
    var avgCadence: Double?
    var maxCadence: Double?
    var avgSpeedMPS: Double?
    var maxSpeedMPS: Double?
    var ascentM: Double?
    var descentM: Double?
    var avgAltitudeM: Double?
    var minAltitudeM: Double?
    var maxAltitudeM: Double?
    var avgTemperatureC: Double?
    var maxTemperatureC: Double?
    var tss: Double?
    var intensityFactor: Double?
    var sport: Int?
    var subSport: Int?
}

struct ParsedFit {
    var records: [RideRecordPoint] = []
    var laps: [RideLapSummary] = []
    var session: RideSessionSummary?
    var timerStartAt: Date?
    var pauses: [RidePauseInterval] = []
    var timerEvents: [RideTimerEvent] = []
    var manufacturerID: Int?
    var productID: Int?
    var softwareVersion: String?
    var fileCreatedAt: Date?
}

/// A period during which the bike computer's timer was stopped. FIT stores
/// this separately from the wall-clock elapsed time; HealthKit represents the
/// same idea with pause/resume workout events.
struct RidePauseInterval: Codable, Hashable {
    let start: Date
    let end: Date
}

struct RideTimerEvent: Hashable {
    let timestamp: Date
    let type: Int
}

struct RideDetail {
    let summary: RideSummary
    let records: [RideRecordPoint]
    let laps: [RideLapSummary]
}

// MARK: - Health

struct HealthMetric: Equatable, Hashable, Codable {
    let value: Double
    let unit: String
    let date: Date?
}

struct HealthWorkoutSummary: Equatable, Hashable, Identifiable, Codable {
    let id: UUID
    let title: String
    let start: Date
    let durationSec: Double
    let calories: Double?
    var isStrengthTraining: Bool? = nil
    var averageHeartRate: Double? = nil
}

enum ActivityPreviewMetric: String, CaseIterable, Identifiable, Codable {
    case duration
    case heartRate
    case calories
    case distance
    case power

    var id: String { rawValue }

    var title: String {
        switch self {
        case .duration: return "时长"
        case .heartRate: return "平均心率"
        case .calories: return "活动热量"
        case .distance: return "距离"
        case .power: return "平均功率"
        }
    }
}

struct HealthStepBucket: Equatable, Codable {
    let hourStart: Date
    let count: Double
}

struct HealthSnapshot: Equatable, Codable {
    var hrv: HealthMetric?
    var restingHeartRate: HealthMetric?
    var sleepSeconds: Double?
    var stepsToday: Double?
    var latestWorkout: HealthWorkoutSummary?
    var hourlySteps: [HealthStepBucket]? = nil
    var vo2Max: HealthMetric? = nil
    var recentWorkouts: [HealthWorkoutSummary]? = nil

    static let empty = HealthSnapshot()

    var hasAnyValue: Bool {
        hrv != nil
            || restingHeartRate != nil
            || (sleepSeconds ?? 0) > 0
            || (stepsToday ?? 0) > 0
            || latestWorkout != nil
            || (hourlySteps?.contains { $0.count > 0 } ?? false)
            || vo2Max != nil
            || !(recentWorkouts ?? []).isEmpty
    }

    /// Fill fields that a fresh HealthKit read did not return with the last
    /// known values. The UI marks the result as partially cached.
    func fillingMissing(
        from cached: HealthSnapshot,
        cachedAt: Date?,
        now: Date = Date()
    ) -> HealthSnapshot {
        var merged = self
        let cacheIsFromToday = cachedAt.map {
            Calendar.current.isDate($0, inSameDayAs: now)
        } ?? false
        let usableCache = cacheIsFromToday ? cached : cached.clearingDayScopedValues()
        if merged.hrv == nil { merged.hrv = usableCache.hrv }
        if merged.restingHeartRate == nil { merged.restingHeartRate = usableCache.restingHeartRate }
        if merged.sleepSeconds == nil { merged.sleepSeconds = usableCache.sleepSeconds }
        if merged.stepsToday == nil { merged.stepsToday = usableCache.stepsToday }
        if merged.latestWorkout == nil { merged.latestWorkout = usableCache.latestWorkout }
        if merged.hourlySteps == nil { merged.hourlySteps = usableCache.hourlySteps }
        if merged.vo2Max == nil { merged.vo2Max = usableCache.vo2Max }
        if merged.recentWorkouts == nil { merged.recentWorkouts = usableCache.recentWorkouts }
        return merged
    }

    /// The step total belongs to today, so a new calendar day starts at zero.
    /// Sleep is different: it means the most recent completed sleep, which is
    /// still valid data after midnight until a newer sleep is recorded.
    func clearingDayScopedValues() -> HealthSnapshot {
        var copy = self
        copy.stepsToday = 0
        copy.hourlySteps = nil
        return copy
    }
}

struct HealthSnapshotCache: Codable {
    let snapshot: HealthSnapshot
    let updatedAt: Date
}

/// Small on-device fallback for the dashboard snapshot. Health history lives
/// in SQLite; this only keeps the latest values that HealthKit may not expose
/// yet after opening the app.
enum HealthSnapshotCacheStore {
    private static let key = "inra.health_snapshot_cache.v1"

    static func load(now: Date = Date()) -> HealthSnapshotCache? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let cache = try? JSONDecoder().decode(HealthSnapshotCache.self, from: data) else {
            return nil
        }
        let sameDay = Calendar.current.isDate(cache.updatedAt, inSameDayAs: now)
        let snapshot = sameDay ? cache.snapshot : cache.snapshot.clearingDayScopedValues()
        guard snapshot.hasAnyValue else { return nil }
        return HealthSnapshotCache(snapshot: snapshot, updatedAt: cache.updatedAt)
    }

    static func save(_ snapshot: HealthSnapshot, updatedAt: Date) {
        let cache = HealthSnapshotCache(snapshot: snapshot, updatedAt: updatedAt)
        guard let data = try? JSONEncoder().encode(cache) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

/// History of Apple Health workouts beyond the 42-day dashboard window.
/// Kept separately so long history never changes load, readiness or sRPE
/// calculations that intentionally use only recent records.
struct HealthWorkoutHistoryCache: Codable {
    let workouts: [HealthWorkoutSummary]
    let updatedAt: Date
}

enum HealthWorkoutHistoryCacheStore {
    private static let key = "inra.health_workout_history_cache.v1"

    static func load() -> HealthWorkoutHistoryCache? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(HealthWorkoutHistoryCache.self, from: data)
    }

    static func save(_ workouts: [HealthWorkoutSummary], updatedAt: Date) {
        let cache = HealthWorkoutHistoryCache(workouts: workouts, updatedAt: updatedAt)
        guard let data = try? JSONEncoder().encode(cache) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

/// Calendar-independent data needed to group cycling rides or Apple Health
/// workouts into month sections and compute their totals.
struct ActivityHistorySample: Identifiable, Equatable, Sendable {
    let id: String
    let start: Date
    let durationSec: Double
    let distanceM: Double?
    let calories: Double?
}

struct ActivityHistoryMonth: Identifiable, Equatable, Sendable {
    let year: Int
    let month: Int
    let samples: [ActivityHistorySample]

    var id: Int { year * 100 + month }
    var count: Int { samples.count }

    var totalDurationSec: Double {
        samples.reduce(0) { $0 + max(0, $1.durationSec.isFinite ? $1.durationSec : 0) }
    }

    var totalDistanceM: Double? {
        let values = samples.compactMap(\.distanceM).filter(\.isFinite)
        return values.isEmpty ? nil : values.reduce(0, +)
    }

    var totalCalories: Double? {
        let values = samples.compactMap(\.calories).filter(\.isFinite)
        return values.isEmpty ? nil : values.reduce(0, +)
    }
}

struct ActivityHistoryTotals: Equatable, Sendable {
    let count: Int
    let durationSec: Double
    let distanceM: Double?
    let calories: Double?

    init(samples: [ActivityHistorySample]) {
        count = samples.count
        durationSec = samples.reduce(0) { $0 + max(0, $1.durationSec.isFinite ? $1.durationSec : 0) }
        let distances = samples.compactMap(\.distanceM).filter(\.isFinite)
        distanceM = distances.isEmpty ? nil : distances.reduce(0, +)
        let calories = samples.compactMap(\.calories).filter(\.isFinite)
        self.calories = calories.isEmpty ? nil : calories.reduce(0, +)
    }
}

enum ActivityHistoryMonthGrouping {
    static func months(
        from samples: [ActivityHistorySample],
        calendar: Calendar = .current
    ) -> [ActivityHistoryMonth] {
        var grouped: [Int: (year: Int, month: Int, samples: [ActivityHistorySample])] = [:]
        for sample in samples {
            let parts = calendar.dateComponents([.year, .month], from: sample.start)
            guard let year = parts.year, let month = parts.month else { continue }
            let key = year * 100 + month
            grouped[key, default: (year, month, [])].samples.append(sample)
        }
        return grouped.keys.sorted(by: >).compactMap { key in
            guard let group = grouped[key] else { return nil }
            return ActivityHistoryMonth(
                year: group.year,
                month: group.month,
                samples: group.samples.sorted { lhs, rhs in
                    if lhs.start != rhs.start { return lhs.start > rhs.start }
                    return lhs.id < rhs.id
                }
            )
        }
    }
}

/// User-facing filters for one sport's complete local history. Months are
/// meaningful only together with a selected year; an empty month set means
/// the whole year. Scene is only used for cycling (other workouts have nil).
enum ActivityHistoryScene: String, CaseIterable, Identifiable, Sendable {
    case all
    case outdoor
    case indoor

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .outdoor: return "户外"
        case .indoor: return "室内"
        }
    }
}

struct ActivityHistoryFilter: Equatable, Sendable {
    var year: Int?
    var months: Set<Int>
    var scene: ActivityHistoryScene
    var titleQuery: String

    init(
        year: Int? = nil,
        months: Set<Int> = [],
        scene: ActivityHistoryScene = .all,
        titleQuery: String = ""
    ) {
        self.year = year
        self.months = months
        self.scene = scene
        self.titleQuery = titleQuery
    }

    var normalizedTitleQuery: String {
        titleQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isActive: Bool {
        year != nil || !months.isEmpty || scene != .all || !normalizedTitleQuery.isEmpty
    }

    /// Number of facets chosen inside the filter sheet beyond the quick year.
    var additionalCriteriaCount: Int {
        var count = months.isEmpty ? 0 : 1
        if scene != .all { count += 1 }
        if !normalizedTitleQuery.isEmpty { count += 1 }
        return count
    }

    mutating func selectYear(_ newYear: Int?) {
        year = newYear
        months = []
    }
}

/// The fields needed to filter an entry before grouping its training sample.
/// `isIndoorRide` is optional because Apple Health workouts have no cycling
/// indoor/outdoor setting here.
struct ActivityHistoryFilterRecord: Identifiable, Equatable, Sendable {
    let sample: ActivityHistorySample
    let title: String
    let isIndoorRide: Bool?

    var id: String { sample.id }
}

enum ActivityHistoryFiltering {
    static func availableYears(
        from records: [ActivityHistoryFilterRecord],
        calendar: Calendar = .current
    ) -> [Int] {
        Set(records.compactMap {
            calendar.dateComponents([.year], from: $0.sample.start).year
        }).sorted(by: >)
    }

    static func records(
        matching filter: ActivityHistoryFilter,
        from records: [ActivityHistoryFilterRecord],
        calendar: Calendar = .current
    ) -> [ActivityHistoryFilterRecord] {
        let query = filter.normalizedTitleQuery
        return records.filter { record in
            let parts = calendar.dateComponents([.year, .month], from: record.sample.start)
            if let year = filter.year {
                guard parts.year == year else { return false }
                if !filter.months.isEmpty, let month = parts.month, !filter.months.contains(month) {
                    return false
                }
            }
            switch filter.scene {
            case .all:
                break
            case .outdoor:
                guard record.isIndoorRide == false else { return false }
            case .indoor:
                guard record.isIndoorRide == true else { return false }
            }
            if !query.isEmpty {
                let matched = record.title.range(
                    of: query,
                    options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                    locale: .current
                ) != nil
                guard matched else { return false }
            }
            return true
        }
    }

    /// Counts per month used by the year/month picker. Month choices are
    /// intentionally ignored here so all selectable months remain visible.
    static func monthCounts(
        in year: Int,
        from records: [ActivityHistoryFilterRecord],
        filter: ActivityHistoryFilter,
        calendar: Calendar = .current
    ) -> [Int: Int] {
        var base = filter
        base.year = year
        base.months = []
        var counts: [Int: Int] = [:]
        for record in self.records(matching: base, from: records, calendar: calendar) {
            guard let month = calendar.dateComponents([.month], from: record.sample.start).month else { continue }
            counts[month, default: 0] += 1
        }
        return counts
    }
}

/// The iGPSPORT zones that were active when a ride was recorded. HealthKit 27
/// uses "upper bound of each zone except the last" when creating a custom
/// workout-zone configuration, which is exactly the shape stored here.
struct WorkoutZoneSettings: Codable, Equatable {
    let heartRateBoundaries: [Double]
    let powerBoundaries: [Double]
    /// iGPSPORT's member FTP. Optional so existing cached settings and older
    /// responses still decode; new responses populate it for Sweet Spot.
    var ftp: Double? = nil

    var hasHeartRateZones: Bool {
        (2...8).contains(heartRateBoundaries.count)
    }

    var hasPowerZones: Bool {
        (2...8).contains(powerBoundaries.count)
    }
}

/// The power model adds a Sweet Spot band (commonly 88–94% FTP) between
/// Tempo and Threshold. The old iGPSPORT/Coggan seven-zone table only needs
/// the Tempo upper boundary adjusted and the Sweet Spot upper boundary
/// inserted; the other boundaries stay untouched.
enum RidePowerZoneLayout {
    static let sweetSpotIndex = 3
    static let tempoUpperRatio = 0.87
    static let sweetSpotUpperRatio = 0.94
    static let standardRatios: [Double] = [0.55, 0.75, 0.87, 0.94, 1.05, 1.20, 1.50]

    static func derivedFTP(from boundaries: [Double]) -> Double? {
        guard boundaries.count >= 4 else { return nil }
        let estimates = [
            boundaries[2] / 0.90,
            boundaries[3] / 1.05,
        ].filter { $0.isFinite && $0 > 0 }
        guard !estimates.isEmpty else { return nil }
        return estimates.reduce(0, +) / Double(estimates.count)
    }

    static func addingSweetSpot(to boundaries: [Double], ftp: Double) -> [Double]? {
        guard boundaries.count == 6, ftp > 0 else { return nil }
        let lower = ftp * tempoUpperRatio
        let upper = ftp * sweetSpotUpperRatio
        guard lower > boundaries[1], lower < boundaries[3], upper > lower, upper < boundaries[3] else {
            return nil
        }
        var result = boundaries
        result[2] = lower
        result.insert(upper, at: sweetSpotIndex)
        return result
    }

    static func standard(ftp: Double) -> [Double] {
        standardRatios.map { $0 * ftp }
    }
}

/// Shared scale for the time bars in a zone list: every zone is drawn
/// relative to the same total recorded zone time, so a 1h zone is exactly
/// half the width of a 2h zone in the same ride.
enum RideZoneDurationBarLayout {
    static func fractions(for durations: [Double]) -> [Double] {
        let total = durations.reduce(0.0) { $0 + max(0, $1) }
        guard total > 0 else { return Array(repeating: 0, count: durations.count) }
        return durations.map { max(0, $0) / total }
    }
}

struct StoredHealthSample {
    let kind: String
    let uuid: String
    let startAt: Date
    let endAt: Date
    let value: Double
    let unit: String?
    let sourceName: String?
    let sourceBundleID: String?
}

struct HealthHistorySummary: Equatable {
    let hrvCount: Int
    let restingHeartRateCount: Int
    let sleepCount: Int
    let warning: String?
}

struct DailyCheckIn: Codable, Equatable, Hashable, Identifiable {
    let dateKey: String
    let energy: Int
    let fatigue: Int
    let soreness: Int
    let stress: Int
    let updatedAt: Date

    var id: String { dateKey }

    /// Energy is positive; fatigue, soreness and stress are inverted.
    var subjectiveScore: Double {
        let energyPart = Double(energy) / 5.0
        let fatiguePart = Double(6 - fatigue) / 5.0
        let sorenessPart = Double(6 - soreness) / 5.0
        let stressPart = Double(6 - stress) / 5.0
        return (energyPart + fatiguePart + sorenessPart + stressPart) / 4.0
    }
}

// MARK: - Formatting helpers

enum InraFormat {
    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func duration(_ seconds: Double?) -> String {
        guard let seconds, seconds.isFinite, seconds >= 0 else { return "—" }
        let total = Int(seconds.rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours > 0 {
            return "\(hours) 小时 \(minutes) 分"
        }
        if minutes > 0 {
            return "\(minutes) 分钟"
        }
        return "\(total) 秒"
    }

    static func compactDuration(_ seconds: Double?) -> String {
        guard let seconds, seconds.isFinite, seconds >= 0 else { return "—" }
        let total = Int(seconds.rounded())
        if total >= 3600 {
            return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
        }
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func distance(_ meters: Double?) -> String {
        guard let meters, meters.isFinite else { return "—" }
        return String(format: "%.1f km", meters / 1000.0)
    }

    static func watts(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return String(format: "%.0f W", value)
    }

    static func bpm(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return String(format: "%.0f", value)
    }

    static func decimal(_ value: Double?, digits: Int = 1) -> String {
        guard let value, value.isFinite else { return "—" }
        return String(format: "%.\(digits)f", value)
    }

    static func shortDate(_ date: Date?) -> String {
        guard let date else { return "时间未知" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter.string(from: date)
    }

    static func dayAndTime(_ date: Date?) -> String {
        guard let date else { return "时间未知" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 EEE HH:mm"
        return formatter.string(from: date)
    }
}
