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
        snapshot.sleepSeconds = try? await sleepSecondsLastNight()
        snapshot.stepsToday = try? await stepsToday()
        snapshot.hourlySteps = try? await hourlyStepsToday()
        snapshot.latestWorkout = try? await latestWorkout()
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
            return HealthWorkoutSummary(
                id: workout.uuid,
                title: Self.workoutTitle(workout.workoutActivityType),
                start: workout.startDate,
                durationSec: workout.duration,
                calories: workout.totalEnergyBurned?.doubleValue(for: .kilocalorie())
            )
        }
        return nil
    }

    // MARK: Sleep and steps

    private func sleepSecondsLastNight() async throws -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let windowStart = calendar.date(byAdding: .hour, value: -6, to: startOfToday)
            ?? startOfToday.addingTimeInterval(-21_600)
        let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: Date(), options: .strictStartDate)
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
        var total: TimeInterval = 0
        var currentStart = intervals[0].start
        var currentEnd = intervals[0].end
        for interval in intervals.dropFirst() {
            if interval.start <= currentEnd {
                currentEnd = max(currentEnd, interval.end)
            } else {
                total += max(0, currentEnd.timeIntervalSince(currentStart))
                currentStart = interval.start
                currentEnd = interval.end
            }
        }
        total += max(0, currentEnd.timeIntervalSince(currentStart))
        return total > 0 ? total : nil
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
                    continuation.resume(returning: statistics?.sumQuantity()?.doubleValue(for: .count()))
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
