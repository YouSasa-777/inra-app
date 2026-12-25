import Foundation
import HealthKit

enum HealthSummaryError: LocalizedError {
    case unavailable

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "此设备不支持 HealthKit"
        }
    }
}

/// Minimal HealthKit read layer for the first Today screen. Scoring and the
/// longer baselines live in M2; this only fetches the raw facts.
final class HealthSummaryService {
    let store = HKHealthStore()

    private let readQuantityIDs: [HKQuantityTypeIdentifier] = [
        .heartRateVariabilitySDNN,
        .restingHeartRate,
        .heartRate,
        .activeEnergyBurned,
        .stepCount,
        .bodyMass,
        .distanceCycling,
        .cyclingPower,
        .cyclingCadence,
        .cyclingSpeed,
        .vo2Max,
    ]

    private let writeQuantityIDs: [HKQuantityTypeIdentifier] = [
        .heartRate,
        .activeEnergyBurned,
        .distanceCycling,
        .cyclingPower,
        .cyclingCadence,
        .cyclingSpeed,
    ]

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthSummaryError.unavailable }
        var read: Set<HKObjectType> = [HKObjectType.workoutType()]
        for identifier in readQuantityIDs {
            if let type = HKObjectType.quantityType(forIdentifier: identifier) { read.insert(type) }
        }
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) { read.insert(sleep) }
        read.insert(HKSeriesType.workoutRoute())

        var share: Set<HKSampleType> = [HKObjectType.workoutType()]
        for identifier in writeQuantityIDs {
            if let type = HKObjectType.quantityType(forIdentifier: identifier) { share.insert(type) }
        }
        share.insert(HKSeriesType.workoutRoute())
        _ = try await store.requestAuthorization(toShare: share, read: read)
    }

    func readSnapshot() async throws -> HealthSnapshot {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthSummaryError.unavailable }
        var snapshot = HealthSnapshot.empty
        let perMinute = HKUnit.count().unitDivided(by: .minute())
        let milliseconds = HKUnit.secondUnit(with: .milli)

        snapshot.hrv = try? await latestQuantity(
            .heartRateVariabilitySDNN,
            unit: milliseconds,
            label: "ms",
            days: 7
        )
        snapshot.restingHeartRate = try? await latestQuantity(
            .restingHeartRate,
            unit: perMinute,
            label: "次/分",
            days: 7
        )
        snapshot.sleepSeconds = try? await sleepSecondsMostRecent()
        // A new day with no samples yet is zero steps, not an unknown value.
        snapshot.stepsToday = (try? await stepsToday()) ?? 0
        snapshot.hourlySteps = try? await hourlyStepsToday()
        snapshot.latestWorkout = try? await latestWorkout()
        snapshot.vo2Max = try? await latestQuantity(
            .vo2Max,
            unit: HKUnit.literUnit(with: .milli).unitDivided(by: HKUnit.gramUnit(with: .kilo)).unitDivided(by: .minute()),
            label: "mL/kg·min",
            days: 90
        )
        snapshot.recentWorkouts = try? await recentWorkouts()
        return snapshot
    }

    // MARK: Quantity lookups

    private func latestQuantity(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        label: String,
        days: Int
    ) async throws -> HealthMetric? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let start = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date().addingTimeInterval(-86_400 * Double(days))
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]

        let samples: [HKSample] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: 1,
                sortDescriptors: sort
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: samples ?? [])
                }
            }
            store.execute(query)
        }
        guard let sample = samples.first as? HKQuantitySample else { return nil }
        return HealthMetric(value: sample.quantity.doubleValue(for: unit), unit: label, date: sample.endDate)
    }

    private func latestWorkout() async throws -> HealthWorkoutSummary? {
        let start = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date().addingTimeInterval(-7_776_000)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
        let ownBundle = Bundle.main.bundleIdentifier

        let workouts: [HKWorkout] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: 12,
                sortDescriptors: sort
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
                }
            }
            store.execute(query)
        }
        for workout in workouts where workout.sourceRevision.source.bundleIdentifier != ownBundle {
            let heartRate = await averageHeartRate(for: workout)
            return HealthWorkoutSummary(
                id: workout.uuid,
                title: Self.workoutTitle(workout.workoutActivityType),
                start: workout.startDate,
                durationSec: workout.duration,
                calories: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
                isStrengthTraining: Self.isStrengthTraining(workout.workoutActivityType),
                averageHeartRate: heartRate
            )
        }
        return nil
    }

    /// Apple Health workouts used by the non-cycling sRPE log. Workouts written
    /// by Inra itself and cycling rides are excluded so TSS and sRPE do not
    /// count the same ride twice.
    private func recentWorkouts() async throws -> [HealthWorkoutSummary] {
        let start = Calendar.current.date(byAdding: .day, value: -42, to: Date()) ?? Date().addingTimeInterval(-3_628_800)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
        let ownBundle = Bundle.main.bundleIdentifier
        let workouts: [HKWorkout] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: 120,
                sortDescriptors: sort
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
                }
            }
            store.execute(query)
        }
        var summaries: [HealthWorkoutSummary] = []
        for (index, workout) in workouts.enumerated() {
            guard workout.sourceRevision.source.bundleIdentifier != ownBundle,
                  workout.workoutActivityType != .cycling,
                  workout.duration > 0 else { continue }
            // Recent preview cards can show average HR. Only the newest
            // workouts need the extra HealthKit statistics query.
            let heartRate = index < 24 ? await averageHeartRate(for: workout) : nil
            summaries.append(HealthWorkoutSummary(
                id: workout.uuid,
                title: Self.workoutTitle(workout.workoutActivityType),
                start: workout.startDate,
                durationSec: workout.duration,
                calories: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
                isStrengthTraining: Self.isStrengthTraining(workout.workoutActivityType),
                averageHeartRate: heartRate
            ))
        }
        return summaries
    }

    /// Reads every eligible non-cycling workout, not just the 42-day window
    /// used by the dashboard. This is deliberately a separate query so older
    /// history cannot alter recent load/readiness calculations. Inra's own
    /// HealthKit copies are excluded exactly like in `recentWorkouts()` to
    /// avoid showing the same training twice.
    func readAllActivityHistoryWorkouts() async throws -> [HealthWorkoutSummary] {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthSummaryError.unavailable }
        let predicate = HKQuery.predicateForSamples(withStart: nil, end: Date(), options: [])
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]
        let ownBundle = Bundle.main.bundleIdentifier
        let workouts: [HKWorkout] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: sort
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
                }
            }
            store.execute(query)
        }
        var summaries: [HealthWorkoutSummary] = []
        summaries.reserveCapacity(workouts.count)
        for workout in workouts {
            guard workout.sourceRevision.source.bundleIdentifier != ownBundle,
                  workout.workoutActivityType != .cycling,
                  workout.duration > 0 else { continue }
            let heartRate = await averageHeartRate(for: workout)
            summaries.append(HealthWorkoutSummary(
                id: workout.uuid,
                title: Self.workoutTitle(workout.workoutActivityType),
                start: workout.startDate,
                durationSec: workout.duration,
                calories: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()),
                isStrengthTraining: Self.isStrengthTraining(workout.workoutActivityType),
                averageHeartRate: heartRate
            ))
        }
        return summaries
    }

    private func averageHeartRate(for workout: HKWorkout) async -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: .heartRate) else { return nil }
        let unit = HKUnit.count().unitDivided(by: .minute())
        let predicate = HKQuery.predicateForSamples(
            withStart: workout.startDate,
            end: workout.endDate,
            options: .strictStartDate
        )
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .discreteAverage
            ) { _, statistics, _ in
                continuation.resume(returning: statistics?.averageQuantity()?.doubleValue(for: unit))
            }
            store.execute(query)
        }
    }

    private static func isStrengthTraining(_ type: HKWorkoutActivityType) -> Bool {
        switch type {
        case .traditionalStrengthTraining, .functionalStrengthTraining, .coreTraining:
            return true
        default:
            return false
        }
    }

    // MARK: Sleep and steps

    private func sleepSecondsMostRecent() async throws -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let now = Date()
        let windowStart = now.addingTimeInterval(-48 * 3_600)
        let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: now, options: .strictStartDate)
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]

        let samples: [HKCategorySample] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: sort
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKCategorySample]) ?? [])
                }
            }
            store.execute(query)
        }
        // Apple's sleep-analysis values: inBed=0, awake=2; asleep variants are
        // 1 (legacy asleep), 3 (core), 4 (deep), 5 (REM), 6 (unspecified).
        let asleepValues: Set<Int> = [1, 3, 4, 5, 6]
        let intervals = samples
            .filter { asleepValues.contains($0.value) }
            .map { (start: $0.startDate, end: $0.endDate) }
            .sorted { $0.start < $1.start }

        guard !intervals.isEmpty else { return nil }
        // Several stage segments form one sleep session. Use the most recent
        // session (the last group before a gap of 4+ hours) instead of a
        // calendar-day window, so just after midnight it still shows the last
        // night's complete sleep rather than becoming empty.
        var sessions: [[(start: Date, end: Date)]] = []
        for interval in intervals {
            if let lastEnd = sessions.last?.map({ $0.end }).max(),
               interval.start.timeIntervalSince(lastEnd) > 4 * 3_600 {
                sessions.append([interval])
            } else if sessions.isEmpty {
                sessions.append([interval])
            } else {
                sessions[sessions.count - 1].append(interval)
            }
        }
        guard let latest = sessions.last else { return nil }
        let total = mergedDuration(latest)
        return total > 0 ? total : nil
    }

    private func mergedDuration(_ intervals: [(start: Date, end: Date)]) -> TimeInterval {
        var merged: [(start: Date, end: Date)] = []
        for interval in intervals.sorted(by: { $0.start < $1.start }) {
            if let last = merged.last, interval.start <= last.end {
                merged[merged.count - 1].end = max(last.end, interval.end)
            } else {
                merged.append(interval)
            }
        }
        return merged.reduce(0) { $0 + max(0, $1.end.timeIntervalSince($1.start)) }
    }

    private func stepsToday() async throws -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: .stepCount) else { return nil }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: statistics?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
                }
            }
            store.execute(query)
        }
    }

    /// Hourly cumulative step buckets for today. Body Battery uses these to
    /// place the walking share in the hour it actually happened instead of
    /// spreading today's total evenly across every awake hour.
    private func hourlyStepsToday() async throws -> [HealthStepBucket]? {
        guard let type = HKObjectType.quantityType(forIdentifier: .stepCount) else { return nil }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let now = Date()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: .strictStartDate)
        var interval = DateComponents()
        interval.hour = 1
        let query = HKStatisticsCollectionQuery(
            quantityType: type,
            quantitySamplePredicate: predicate,
            options: .cumulativeSum,
            anchorDate: start,
            intervalComponents: interval
        )
        return try await withCheckedThrowingContinuation { continuation in
            query.initialResultsHandler = { _, results, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                var buckets: [HealthStepBucket] = []
                results?.enumerateStatistics(from: start, to: now) { statistics, _ in
                    let count = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
                    buckets.append(HealthStepBucket(hourStart: statistics.startDate, count: count))
                }
                continuation.resume(returning: buckets.isEmpty ? nil : buckets)
            }
            store.execute(query)
        }
    }

    private static func workoutTitle(_ activityType: HKWorkoutActivityType) -> String {
        switch activityType {
        case .cycling:
            return "骑行"
        case .traditionalStrengthTraining, .functionalStrengthTraining:
            return "力量训练"
        case .highIntensityIntervalTraining:
            return "高强度间歇训练"
        case .running:
            return "跑步"
        case .walking:
            return "步行"
        case .hiking:
            return "徒步"
        case .swimming:
            return "游泳"
        case .yoga:
            return "瑜伽"
        default:
            return "体能训练"
        }
    }
}


// MARK: - General (non-cycling) sRPE training load

struct GeneralWorkoutLoad: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let durationSec: Double
    let isStrength: Bool
    let isRide: Bool
    let rpe: Int?
    let load: Int?
}

struct GeneralDailyTrainingLoad: Identifiable, Equatable {
    let date: Date
    let load: Int
    var id: Date { date }
}

struct GeneralTrainingLoadSummary: Equatable {
    var entries: [GeneralWorkoutLoad] = []
    var dailyLoads: [GeneralDailyTrainingLoad] = []
    var load7d: Int = 0
    var aerobicLoad7d: Int = 0
    var strengthLoad7d: Int = 0
    var average28d: Double = 0
    var ratedCount: Int = 0
    var totalWorkoutCount: Int = 0

    static let empty = GeneralTrainingLoadSummary()

    var hasAnyWorkout: Bool { totalWorkoutCount > 0 }
    var hasRatedLoad: Bool { ratedCount > 0 }
}

enum GeneralTrainingLoadCalculator {
    static func make(
        workouts: [HealthWorkoutSummary],
        rides: [RideSummary],
        rpes: [String: Int],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> GeneralTrainingLoadSummary {
        let today = calendar.startOfDay(for: now)
        guard let windowStart = calendar.date(byAdding: .day, value: -27, to: today),
              let recentStart = calendar.date(byAdding: .day, value: -6, to: today) else {
            return .empty
        }

        var unique: [UUID: HealthWorkoutSummary] = [:]
        for workout in workouts where workout.start >= windowStart && workout.start <= now.addingTimeInterval(300) {
            unique[workout.id] = workout
        }
        let healthEntries = unique.values.map { workout -> GeneralWorkoutLoad in
            let rawRPE = rpes[workout.id.uuidString]
            let rpe = rawRPE.flatMap { (1...10).contains($0) ? $0 : nil }
            let load = rpe.map { Int((Double($0) * max(0, workout.durationSec) / 60).rounded()) }
            return GeneralWorkoutLoad(
                id: workout.id.uuidString,
                title: workout.title,
                start: workout.start,
                durationSec: workout.durationSec,
                isStrength: workout.isStrengthTraining ?? false,
                isRide: false,
                rpe: rpe,
                load: load
            )
        }
        let rideEntries = rides.compactMap { ride -> GeneralWorkoutLoad? in
            guard let start = ride.startAt,
                  start >= windowStart,
                  start <= now.addingTimeInterval(300),
                  let duration = ride.durationSec,
                  duration > 0 else { return nil }
            let key = WorkoutRPEStore.rideKey(ride.id)
            let rpe = rpes[key].flatMap { (1...10).contains($0) ? $0 : nil }
            let load = rpe.map { Int((Double($0) * duration / 60).rounded()) }
            return GeneralWorkoutLoad(
                id: key,
                title: ride.displayTitle,
                start: start,
                durationSec: duration,
                isStrength: false,
                isRide: true,
                rpe: rpe,
                load: load
            )
        }
        let entries = (healthEntries + rideEntries)
        .sorted { $0.start > $1.start }

        var daily: [Date: Int] = [:]
        for entry in entries {
            guard let load = entry.load else { continue }
            let day = calendar.startOfDay(for: entry.start)
            daily[day, default: 0] += load
        }
        let dailyLoads = daily.keys.sorted().map { GeneralDailyTrainingLoad(date: $0, load: daily[$0] ?? 0) }

        let recent = entries.filter { $0.start >= recentStart }
        let recentLoad = recent.compactMap(\.load).reduce(0, +)
        let aerobic = recent.filter { !$0.isStrength }.compactMap(\.load).reduce(0, +)
        let strength = recent.filter(\.isStrength).compactMap(\.load).reduce(0, +)
        let total = entries.compactMap(\.load).reduce(0, +)

        return GeneralTrainingLoadSummary(
            entries: entries,
            dailyLoads: dailyLoads,
            load7d: recentLoad,
            aerobicLoad7d: aerobic,
            strengthLoad7d: strength,
            average28d: Double(total) / 28.0,
            ratedCount: entries.filter { $0.rpe != nil }.count,
            totalWorkoutCount: entries.count
        )
    }
}

enum WorkoutRPEStore {
    private static let key = "inra.workout_rpe.v1"

    static func load() -> [String: Int] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let values = try? JSONDecoder().decode([String: Int].self, from: data) else { return [:] }
        return values
    }

    static func save(_ values: [String: Int]) {
        guard let data = try? JSONEncoder().encode(values) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func rideKey(_ rideID: Int64) -> String {
        "ride-\(rideID)"
    }
}
