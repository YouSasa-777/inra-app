import Foundation

/// A sport that can be shown in the Activity tab's “运动类型” card.
struct ActivitySportType: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String

    /// Chinese titles are transliterated to pinyin so the disabled section can
    /// be ordered alphabetically instead of by Unicode code point.
    var pinyinSortKey: String {
        let latin = title.applyingTransform(.toLatin, reverse: false) ?? title
        return latin.folding(
            options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive],
            locale: Locale(identifier: "en_US")
        )
    }
}

enum ActivitySportCatalog {
    /// 35 popular sports, starting with the common ones used by the Activity
    /// page's default layout.
    static let all: [ActivitySportType] = [
        ActivitySportType(id: "strength", title: "力量训练", symbol: "dumbbell.fill"),
        ActivitySportType(id: "running", title: "跑步", symbol: "figure.run"),
        ActivitySportType(id: "cycling", title: "骑行", symbol: "figure.outdoor.cycle"),
        ActivitySportType(id: "swimming", title: "游泳", symbol: "figure.pool.swim"),
        ActivitySportType(id: "basketball", title: "篮球", symbol: "basketball.fill"),
        ActivitySportType(id: "badminton", title: "羽毛球", symbol: "figure.badminton"),
        ActivitySportType(id: "walking", title: "步行", symbol: "figure.walk"),
        ActivitySportType(id: "hiking", title: "徒步", symbol: "figure.hiking"),
        ActivitySportType(id: "mountaineering", title: "登山", symbol: "mountain.2.fill"),
        ActivitySportType(id: "trailRunning", title: "越野跑", symbol: "figure.run"),
        ActivitySportType(id: "jumpRope", title: "跳绳", symbol: "figure.jumprope"),
        ActivitySportType(id: "yoga", title: "瑜伽", symbol: "figure.mind.and.body"),
        ActivitySportType(id: "pilates", title: "普拉提", symbol: "figure.pilates"),
        ActivitySportType(id: "hiit", title: "高强度间歇训练", symbol: "figure.highintensity.intervaltraining"),
        ActivitySportType(id: "elliptical", title: "椭圆机", symbol: "figure.elliptical"),
        ActivitySportType(id: "rowing", title: "划船机", symbol: "figure.rower"),
        ActivitySportType(id: "indoorCycling", title: "动感单车", symbol: "figure.indoor.cycle"),
        ActivitySportType(id: "football", title: "足球", symbol: "soccerball"),
        ActivitySportType(id: "tennis", title: "网球", symbol: "tennisball.fill"),
        ActivitySportType(id: "tableTennis", title: "乒乓球", symbol: "figure.table.tennis"),
        ActivitySportType(id: "volleyball", title: "排球", symbol: "volleyball.fill"),
        ActivitySportType(id: "golf", title: "高尔夫", symbol: "figure.golf"),
        ActivitySportType(id: "boxing", title: "拳击", symbol: "figure.boxing"),
        ActivitySportType(id: "taekwondo", title: "跆拳道", symbol: "figure.martial.arts"),
        ActivitySportType(id: "martialArts", title: "武术", symbol: "figure.martial.arts"),
        ActivitySportType(id: "dance", title: "舞蹈", symbol: "figure.dance"),
        ActivitySportType(id: "zumba", title: "尊巴", symbol: "figure.dance"),
        ActivitySportType(id: "frisbee", title: "飞盘", symbol: "figure.disc.sports"),
        ActivitySportType(id: "skateboarding", title: "滑板", symbol: "figure.skateboarding"),
        ActivitySportType(id: "skiing", title: "滑雪", symbol: "figure.skiing.downhill"),
        ActivitySportType(id: "snowboarding", title: "单板滑雪", symbol: "figure.snowboarding"),
        ActivitySportType(id: "climbing", title: "攀岩", symbol: "figure.climbing"),
        ActivitySportType(id: "bowling", title: "保龄球", symbol: "figure.bowling"),
        ActivitySportType(id: "billiards", title: "台球", symbol: "8.circle.fill"),
        ActivitySportType(id: "surfing", title: "冲浪", symbol: "figure.surfing"),
    ]

    static let defaultEnabledIDs = [
        "strength", "running", "cycling", "swimming", "basketball", "badminton",
    ]

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func sport(id: String) -> ActivitySportType? {
        byID[id]
    }

    static func sport(matchingTitle title: String) -> ActivitySportType? {
        all.first { $0.title == title }
    }
}

enum ActivityRecentKind {
    case ride(RideSummary)
    case appleWorkout(HealthWorkoutSummary)
}

struct ActivityRecentEntry: Identifiable {
    let id: String
    let date: Date
    let kind: ActivityRecentKind
}

extension InraAppModel {
    var enabledActivitySports: [ActivitySportType] {
        activityEnabledSportIDs.compactMap(ActivitySportCatalog.sport(id:))
    }

    var disabledActivitySports: [ActivitySportType] {
        let enabled = Set(activityEnabledSportIDs)
        return ActivitySportCatalog.all
            .filter { !enabled.contains($0.id) }
            .sorted { lhs, rhs in
                let order = lhs.pinyinSortKey.localizedStandardCompare(rhs.pinyinSortKey)
                if order == .orderedSame {
                    return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
                }
                return order == .orderedAscending
            }
    }

    /// All recent iGPSPORT rides plus all Apple Health workouts from the recent
    /// window (excluding cycling so rides are not counted twice).
    var recentActivityEntries: [ActivityRecentEntry] {
        var entries = rides.map {
            ActivityRecentEntry(
                id: "ride-\($0.id)",
                date: $0.startAt ?? .distantPast,
                kind: .ride($0)
            )
        }
        var workoutsByID: [UUID: HealthWorkoutSummary] = [:]
        for workout in health.recentWorkouts ?? [] {
            workoutsByID[workout.id] = workout
        }
        if let latest = health.latestWorkout, latest.title != "骑行" {
            workoutsByID[latest.id] = latest
        }
        for workout in workoutsByID.values {
            entries.append(
                ActivityRecentEntry(
                    id: "workout-\(workout.id.uuidString)",
                    date: workout.start,
                    kind: .appleWorkout(workout)
                )
            )
        }
        return entries.sorted { $0.date > $1.date }
    }

    func activityRecordCount(for sport: ActivitySportType) -> Int {
        recentActivityEntries.filter { entry in
            switch entry.kind {
            case .ride:
                return sport.id == "cycling"
            case .appleWorkout(let workout):
                return ActivitySportCatalog.sport(matchingTitle: workout.title)?.id == sport.id
            }
        }.count
    }

    func activityEntries(for sport: ActivitySportType) -> [ActivityRecentEntry] {
        recentActivityEntries.filter { entry in
            switch entry.kind {
            case .ride:
                return sport.id == "cycling"
            case .appleWorkout(let workout):
                return ActivitySportCatalog.sport(matchingTitle: workout.title)?.id == sport.id
            }
        }
    }

    /// All Apple Health workouts read on demand, merged with the fresh recent
    /// window so newly recorded sessions appear even before the full cache is
    /// refreshed again. Recent copies win when they have heart-rate data.
    var allActivityHistoryWorkouts: [HealthWorkoutSummary] {
        var byID: [UUID: HealthWorkoutSummary] = [:]
        for workout in activityHistoryWorkouts {
            byID[workout.id] = workout
        }
        for workout in health.recentWorkouts ?? [] {
            if let existing = byID[workout.id], existing.averageHeartRate != nil,
               workout.averageHeartRate == nil {
                continue
            }
            byID[workout.id] = workout
        }
        if let latest = health.latestWorkout, latest.title != "骑行" {
            if byID[latest.id]?.averageHeartRate == nil || latest.averageHeartRate != nil {
                byID[latest.id] = latest
            }
        }
        return Array(byID.values)
    }

    func activityHistoryWorkout(id: UUID) -> HealthWorkoutSummary? {
        allActivityHistoryWorkouts.first { $0.id == id }
    }

    /// Entries for a sport's complete local history. Cycling comes from every
    /// synced iGPSPORT ride; other sports come from the all-history Apple
    /// Health cache. Unlike `recentActivityEntries`, this is not a 42-day list.
    func activityHistoryEntries(for sport: ActivitySportType) -> [ActivityRecentEntry] {
        var entries: [ActivityRecentEntry] = []
        if sport.id == "cycling" {
            entries = rides.map { ride in
                ActivityRecentEntry(
                    id: "ride-\(ride.id)",
                    date: ride.startAt ?? ride.importedAt,
                    kind: .ride(ride)
                )
            }
        } else {
            entries = allActivityHistoryWorkouts.compactMap { workout in
                guard ActivitySportCatalog.sport(matchingTitle: workout.title)?.id == sport.id else { return nil }
                return ActivityRecentEntry(
                    id: "workout-\(workout.id.uuidString)",
                    date: workout.start,
                    kind: .appleWorkout(workout)
                )
            }
        }
        return entries.sorted { lhs, rhs in
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            return lhs.id < rhs.id
        }
    }

    func activityHistorySample(for entry: ActivityRecentEntry) -> ActivityHistorySample {
        switch entry.kind {
        case .ride(let ride):
            return ActivityHistorySample(
                id: entry.id,
                start: entry.date,
                durationSec: ride.durationSec ?? ride.movingSec ?? 0,
                distanceM: ride.distanceM,
                calories: ride.calories
            )
        case .appleWorkout(let workout):
            return ActivityHistorySample(
                id: entry.id,
                start: entry.date,
                durationSec: workout.durationSec,
                distanceM: nil,
                calories: workout.calories
            )
        }
    }
}
