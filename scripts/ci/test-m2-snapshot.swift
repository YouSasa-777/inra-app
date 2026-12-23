import Foundation

@main
struct M2SnapshotTests {
    static func main() {
        let calendar = Calendar.current
        let now = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now)!

        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if !condition() {
                print("FAILED: \(message)")
                exit(1)
            }
        }

        var cached = HealthSnapshot()
        cached.hrv = HealthMetric(value: 42, unit: "ms", date: yesterday)
        cached.restingHeartRate = HealthMetric(value: 55, unit: "次/分", date: yesterday)
        cached.sleepSeconds = 36_000
        cached.stepsToday = 1_234
        cached.hourlySteps = [HealthStepBucket(hourStart: yesterday, count: 1_234)]
        cached.latestWorkout = HealthWorkoutSummary(
            id: UUID(),
            title: "骑行",
            start: yesterday,
            durationSec: 3_600,
            calories: 300
        )

        var fresh = HealthSnapshot.empty
        fresh.hrv = HealthMetric(value: 61, unit: "ms", date: now)
        fresh.stepsToday = 300

        // A new calendar day starts at zero steps, but the most recent sleep
        // remains the valid "last sleep" until a newer sleep is recorded.
        let crossedDay = fresh.fillingMissing(from: cached, cachedAt: yesterday, now: now)
        check(crossedDay.stepsToday == 300, "fresh steps win over yesterday's steps")
        check(crossedDay.sleepSeconds == 36_000, "yesterday's sleep remains the most recent sleep on a new day")
        check(crossedDay.hrv?.value == 61, "fresh HRV wins")
        check(crossedDay.restingHeartRate?.value == 55, "yesterday's latest RHR is still a dated reading")
        check(crossedDay.latestWorkout?.title == "骑行", "yesterday's latest workout is still dated history")
        check(crossedDay.hourlySteps == nil, "yesterday's hourly step buckets must be dropped on a new day")

        // On the same day missing fields may fall back to the cached snapshot.
        let sameDay = fresh.fillingMissing(from: cached, cachedAt: now.addingTimeInterval(-3_600), now: now)
        check(sameDay.stepsToday == 300, "fresh steps remain preferred")
        check(sameDay.sleepSeconds == 36_000, "same-day sleep may fill a missing field")
        check(sameDay.restingHeartRate?.value == 55, "same-day RHR may fill a missing field")
        check(sameDay.hourlySteps?.first?.count == 1_234, "same-day hourly step buckets may fill a missing field")

        // A fresh new-day snapshot with no step samples normalizes to zero,
        // while the previous night's sleep remains available as the latest sleep.
        var emptyNewDay = HealthSnapshot.empty
        emptyNewDay.stepsToday = nil
        let zeroStepDay = emptyNewDay.fillingMissing(from: cached, cachedAt: yesterday, now: now)
        check(zeroStepDay.stepsToday == 0, "a new day with no steps normalizes to zero, not nil")
        check(zeroStepDay.sleepSeconds == 36_000, "a new day keeps the latest sleep")

        // No cache timestamp cannot supply today's step buckets, but sleep is
        // still the most recent completed sleep rather than a "today" value.
        let noTimestamp = fresh.fillingMissing(from: cached, cachedAt: nil, now: now)
        check(noTimestamp.sleepSeconds == 36_000, "cache without a timestamp may still supply the latest sleep")
        check(noTimestamp.hourlySteps == nil, "cache without a timestamp must not supply hourly steps")

        let key = "inra.health_snapshot_cache.v1"
        defer { UserDefaults.standard.removeObject(forKey: key) }

        HealthSnapshotCacheStore.save(cached, updatedAt: yesterday)
        guard let stale = HealthSnapshotCacheStore.load(now: now) else {
            print("FAILED: stale cache with persistent readings should still load")
            exit(1)
        }
        check(stale.snapshot.stepsToday == 0, "cache load resets yesterday's steps to zero")
        check(stale.snapshot.sleepSeconds == 36_000, "cache load keeps the most recent sleep")
        check(stale.snapshot.hrv?.value == 42, "cache load keeps dated HRV")
        check(stale.updatedAt == yesterday, "cache load preserves original snapshot timestamp")

        HealthSnapshotCacheStore.save(cached, updatedAt: now)
        guard let same = HealthSnapshotCacheStore.load(now: now) else {
            print("FAILED: same-day cache should load")
            exit(1)
        }
        check(same.snapshot.stepsToday == 1_234, "same-day cache keeps steps")
        check(same.snapshot.sleepSeconds == 36_000, "same-day cache keeps sleep")

        var onlyDayScoped = HealthSnapshot()
        onlyDayScoped.stepsToday = 9
        HealthSnapshotCacheStore.save(onlyDayScoped, updatedAt: yesterday)
        check(HealthSnapshotCacheStore.load(now: now) == nil, "a stale day-only cache is rejected entirely")

        print("M2 snapshot tests passed: day-boundary cache safety and merge rules")
    }
}
