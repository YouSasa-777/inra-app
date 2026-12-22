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

        // A new calendar day must not carry yesterday's step total or "last night" sleep.
        let crossedDay = fresh.fillingMissing(from: cached, cachedAt: yesterday, now: now)
        check(crossedDay.stepsToday == 300, "fresh steps win over yesterday's steps")
        check(crossedDay.sleepSeconds == nil, "yesterday's sleep is dropped on a new day")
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

        // No cache timestamp is treated as untrusted for day-scoped values.
        let noTimestamp = fresh.fillingMissing(from: cached, cachedAt: nil, now: now)
        check(noTimestamp.sleepSeconds == nil, "cache without a timestamp must not supply sleep")
        check(noTimestamp.hourlySteps == nil, "cache without a timestamp must not supply hourly steps")

        let key = "inra.health_snapshot_cache.v1"
        defer { UserDefaults.standard.removeObject(forKey: key) }

        HealthSnapshotCacheStore.save(cached, updatedAt: yesterday)
        guard let stale = HealthSnapshotCacheStore.load(now: now) else {
            print("FAILED: stale cache with persistent readings should still load")
            exit(1)
        }
        check(stale.snapshot.stepsToday == nil, "cache load drops yesterday's steps")
        check(stale.snapshot.sleepSeconds == nil, "cache load drops yesterday's sleep")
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
