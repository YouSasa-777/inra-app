import CoreLocation
import Foundation
import HealthKit

enum HealthKitWriterError: LocalizedError {
    case unavailable
    case missingStart
    case invalidDates
    case workoutNotSaved

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "此设备不支持 HealthKit"
        case .missingStart:
            return "这条骑行没有开始时间，无法写回 Apple 健康"
        case .invalidDates:
            return "这条骑行的开始和结束时间不合法"
        case .workoutNotSaved:
            return "HealthKit 没有返回保存后的 workout"
        }
    }
}

struct HealthKitWritebackOutcome: Sendable {
    let workoutUUID: UUID
    let samplesWritten: Int
    let routeSaved: Bool
    let warnings: [String]
}

/// Saves one Inra ride into Apple Health as a single cycling workout.
///
/// The whole point of Inra is that nothing writable is left behind: heart
/// rate, power, cadence, speed, distance deltas, active energy, elevation
/// metadata and (when GPS exists) the route are all attached to the workout.
final class HealthKitWriter {
    private let store: HKHealthStore

    init(store: HKHealthStore = HKHealthStore()) {
        self.store = store
    }

    private static let shareQuantityIDs: [HKQuantityTypeIdentifier] = [
        .heartRate,
        .activeEnergyBurned,
        .distanceCycling,
        .cyclingPower,
        .cyclingCadence,
        .cyclingSpeed,
    ]

    static var shareTypes: Set<HKSampleType> {
        var types: Set<HKSampleType> = [HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
        for identifier in shareQuantityIDs {
            if let type = HKQuantityType.quantityType(forIdentifier: identifier) {
                types.insert(type)
            }
        }
        return types
    }

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthKitWriterError.unavailable }
        let read = Set<HKObjectType>(Self.shareTypes.map { $0 as HKObjectType })
        _ = try await store.requestAuthorization(toShare: Self.shareTypes, read: read)
    }

    func write(
        _ detail: RideDetail,
        pauses: [RidePauseInterval] = [],
        timerStartAt: Date? = nil,
        zoneSettings: WorkoutZoneSettings? = nil,
        markerLocation: CLLocation? = nil
    ) async throws -> HealthKitWritebackOutcome {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthKitWriterError.unavailable }
        guard let recordedStart = detail.summary.startAt else { throw HealthKitWriterError.missingStart }

        // The FIT timer can start a beat before the first recorded sample. Use
        // that earlier moment so pause/resume math lands on total_timer_time.
        let start = timerStartAt.map { min($0, recordedStart) } ?? recordedStart

        let lastRecord = detail.records.last?.timestamp
        let fallbackEnd = recordedStart.addingTimeInterval(detail.summary.durationSec ?? 0)
        let endDate = max(lastRecord ?? fallbackEnd, start.addingTimeInterval(1))
        guard endDate > start else { throw HealthKitWriterError.invalidDates }

        try await requestAuthorization()

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .cycling
        configuration.locationType = detail.summary.isIndoor ? .indoor : .outdoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: nil)

        var warnings: [String] = []
        var samplesToAdd: [HKSample] = []
        for group in makeSampleGroups(detail: detail, start: start, end: endDate, pauses: pauses) {
            guard !group.samples.isEmpty else { continue }
            if store.authorizationStatus(for: group.type) == .sharingDenied {
                warnings.append("「\(group.title)」的写入权限被关闭，未写入 Apple 健康。")
                continue
            }
            samplesToAdd.append(contentsOf: group.samples)
        }

        if #available(iOS 27.0, *) {
            if let zoneSettings {
                do {
                    try await configureZones(builder, settings: zoneSettings)
                } catch {
                    warnings.append("训练区间没有写入：\(error.localizedDescription)")
                }
            } else {
                warnings.append("没有取得 iGPSPORT 的区间配置，本次未写入心率／功率区间。")
            }
        }

        try await begin(builder, at: start)
        if !samplesToAdd.isEmpty {
            try await addSamples(builder, samples: samplesToAdd)
        }
        try await addMetadata(builder, metadata: makeMetadata(detail.summary))
        let workoutEvents = makeWorkoutEvents(pauses: pauses, start: start, end: endDate)
        if !workoutEvents.isEmpty {
            try await addWorkoutEvents(builder, events: workoutEvents)
        }

        let recordedLocations = makeLocations(detail.records)
        let locations: [CLLocation]
        if !recordedLocations.isEmpty {
            locations = recordedLocations
        } else if let markerLocation {
            // Apple's guidance for developer-created indoor workouts is a
            // workout route containing the single place where it happened.
            // This is a marker, not a fabricated travelled path.
            let timestamp = min(max(markerLocation.timestamp, start), endDate)
            locations = [
                CLLocation(
                    coordinate: markerLocation.coordinate,
                    altitude: markerLocation.altitude,
                    horizontalAccuracy: max(markerLocation.horizontalAccuracy, 10),
                    verticalAccuracy: 10,
                    timestamp: timestamp
                ),
            ]
        } else {
            locations = []
        }
        var routeInserted = false
        if !locations.isEmpty,
           let candidate = builder.seriesBuilder(for: HKSeriesType.workoutRoute()) as? HKWorkoutRouteBuilder {
            do {
                try await insertRouteData(candidate, locations: locations)
                routeInserted = true
            } catch {
                warnings.append("路线没有写入：\(error.localizedDescription)")
            }
        }

        try await endCollection(builder, withEnd: endDate)
        guard let workout = try await finish(builder) else { throw HealthKitWriterError.workoutNotSaved }

        var routeSaved = false
        if routeInserted {
            // A route builder obtained from `workoutBuilder.seriesBuilder(for:)`
            // is finalized automatically with the workout builder. Calling
            // finishRoute on it again fails with "will be finished with the
            // workout builder"; just verify that the route object now exists.
            do {
                routeSaved = try await hasWorkoutRoute(for: workout)
                if !routeSaved { warnings.append("路线／地点没有保存成功。") }
            } catch {
                warnings.append("无法核对路线／地点：\(error.localizedDescription)")
            }
        }

        if let expected = detail.summary.durationSec, expected > 0 {
            let difference = abs(workout.duration - expected)
            if difference > 2 {
                warnings.append(
                    "Apple 健康记录的训练时长为 \(InraFormat.compactDuration(workout.duration))，与 FIT 计时 \(InraFormat.compactDuration(expected)) 不一致。"
                )
            }
        }

        if #available(iOS 27.0, *), let zoneSettings {
            let groups = workout.zoneGroupsByType ?? [:]
            if zoneSettings.hasHeartRateZones,
               let type = HKObjectType.quantityType(forIdentifier: .heartRate),
               groups[type] == nil {
                warnings.append("HealthKit 没有生成心率区间。")
            }
            if zoneSettings.hasPowerZones,
               let type = HKObjectType.quantityType(forIdentifier: .cyclingPower),
               groups[type] == nil {
                warnings.append("HealthKit 没有生成功率区间。")
            }
        }

        return HealthKitWritebackOutcome(
            workoutUUID: workout.uuid,
            samplesWritten: samplesToAdd.count,
            routeSaved: routeSaved,
            warnings: warnings
        )
    }

    // MARK: Sample construction

    private struct SampleGroup {
        let title: String
        let type: HKQuantityType
        let samples: [HKQuantitySample]
    }

    private func makeSampleGroups(
        detail: RideDetail,
        start: Date,
        end: Date,
        pauses: [RidePauseInterval]
    ) -> [SampleGroup] {
        let records = detail.records.sorted { $0.timestamp < $1.timestamp }
        let perMinute = HKUnit.count().unitDivided(by: .minute())
        let metersPerSecond = HKUnit.meter().unitDivided(by: .second())

        let heartRate = records.compactMap { record -> (HKQuantityTypeIdentifier, HKQuantitySample)? in
            guard let value = record.heartRate,
                  let sample = quantitySample(.heartRate, unit: perMinute, value: value, start: record.timestamp, end: record.timestamp) else { return nil }
            return (.heartRate, sample)
        }
        let power = records.compactMap { record -> (HKQuantityTypeIdentifier, HKQuantitySample)? in
            guard let value = record.power,
                  let sample = quantitySample(.cyclingPower, unit: .watt(), value: value, start: record.timestamp, end: record.timestamp) else { return nil }
            return (.cyclingPower, sample)
        }
        let cadence = records.compactMap { record -> (HKQuantityTypeIdentifier, HKQuantitySample)? in
            guard let value = record.cadence,
                  let sample = quantitySample(.cyclingCadence, unit: perMinute, value: value, start: record.timestamp, end: record.timestamp) else { return nil }
            return (.cyclingCadence, sample)
        }
        let speed = records.compactMap { record -> (HKQuantityTypeIdentifier, HKQuantitySample)? in
            guard let value = record.speedMPS,
                  let sample = quantitySample(.cyclingSpeed, unit: metersPerSecond, value: value, start: record.timestamp, end: record.timestamp) else { return nil }
            return (.cyclingSpeed, sample)
        }

        // FIT's distance is cumulative. HealthKit expects samples whose sum is
        // the total distance, so write the difference between each pair.
        var distanceSamples: [HKQuantitySample] = []
        var previous: (timestamp: Date, distance: Double)?
        for record in records {
            guard let distance = record.distanceMeters, distance.isFinite else { continue }
            if let previous {
                let delta = distance - previous.distance
                if delta > 0.005, record.timestamp > previous.timestamp,
                   let sample = quantitySample(
                       .distanceCycling,
                       unit: .meter(),
                       value: delta,
                       start: previous.timestamp,
                       end: record.timestamp
                   ) {
                    distanceSamples.append(sample)
                }
            } else if distance > 0.005,
                      let sample = quantitySample(.distanceCycling, unit: .meter(), value: distance, start: start, end: record.timestamp) {
                distanceSamples.append(sample)
            }
            previous = (record.timestamp, distance)
        }

        // HealthKit prorates an energy sample that spans a paused interval
        // against active time (e.g. 227 kcal over 1939 s became 210 kcal after
        // pauses were excluded). Keep the full FIT total by covering only the
        // active intervals, splitting the total proportionally by their length.
        var energySamples: [HKQuantitySample] = []
        if let calories = detail.summary.calories, calories > 0 {
            let active = activeIntervals(start: start, end: end, pauses: pauses)
            let activeDuration = active.reduce(0) { $0 + $1.duration }
            if active.count > 1, activeDuration > 0 {
                var remaining = calories
                for (index, interval) in active.enumerated() {
                    let value = index == active.count - 1
                        ? remaining
                        : calories * interval.duration / activeDuration
                    remaining -= value
                    if let sample = quantitySample(
                        .activeEnergyBurned,
                        unit: .kilocalorie(),
                        value: value,
                        start: interval.start,
                        end: interval.end
                    ) {
                        energySamples.append(sample)
                    }
                }
            } else if let sample = quantitySample(
                .activeEnergyBurned,
                unit: .kilocalorie(),
                value: calories,
                start: start,
                end: end
            ) {
                energySamples.append(sample)
            }
        }

        return [
            SampleGroup(title: "心率", type: HKQuantityType.quantityType(forIdentifier: .heartRate)!, samples: heartRate.map(\.1)),
            SampleGroup(title: "骑行功率", type: HKQuantityType.quantityType(forIdentifier: .cyclingPower)!, samples: power.map(\.1)),
            SampleGroup(title: "骑行踏频", type: HKQuantityType.quantityType(forIdentifier: .cyclingCadence)!, samples: cadence.map(\.1)),
            SampleGroup(title: "骑行速度", type: HKQuantityType.quantityType(forIdentifier: .cyclingSpeed)!, samples: speed.map(\.1)),
            SampleGroup(title: "骑行距离", type: HKQuantityType.quantityType(forIdentifier: .distanceCycling)!, samples: distanceSamples),
            SampleGroup(title: "活动能量", type: HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!, samples: energySamples),
        ]
    }

    private func quantitySample(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        value: Double,
        start: Date,
        end: Date
    ) -> HKQuantitySample? {
        guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else { return nil }
        return HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: unit, doubleValue: value),
            start: start,
            end: end
        )
    }

    private func makeMetadata(_ summary: RideSummary) -> [String: Any] {
        var metadata: [String: Any] = [
            HKMetadataKeyIndoorWorkout: summary.isIndoor,
            HKMetadataKeySyncIdentifier: "com.yousasa777.inra.igpsport.\(summary.sourceRideId)",
            HKMetadataKeySyncVersion: 1,
        ]
        if let ascent = summary.ascentM, ascent > 0 {
            metadata[HKMetadataKeyElevationAscended] = HKQuantity(unit: .meter(), doubleValue: ascent)
        }
        if let descent = summary.descentM, descent > 0 {
            metadata[HKMetadataKeyElevationDescended] = HKQuantity(unit: .meter(), doubleValue: descent)
        }
        return metadata
    }

    private func makeLocations(_ records: [RideRecordPoint]) -> [CLLocation] {
        records.compactMap { record in
            guard let latitude = record.latitude, let longitude = record.longitude,
                  latitude.isFinite, longitude.isFinite,
                  abs(latitude) > 0.0001, abs(longitude) > 0.0001 else { return nil }
            return CLLocation(
                coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                altitude: record.altitudeMeters ?? 0,
                horizontalAccuracy: 5,
                verticalAccuracy: 5,
                timestamp: record.timestamp
            )
        }
    }

    /// FIT timer stops become HealthKit pause events. With pause/resume pairs
    /// around each break, HKWorkoutBuilder calculates the "体能训练时间" from
    /// active time instead of wall-clock elapsed time.
    private func makeWorkoutEvents(
        pauses: [RidePauseInterval],
        start: Date,
        end: Date
    ) -> [HKWorkoutEvent] {
        var events: [HKWorkoutEvent] = []
        for pause in pauses.sorted(by: { $0.start < $1.start }) {
            let pauseStart = max(pause.start, start)
            let pauseEnd = min(pause.end, end)
            guard pauseEnd.timeIntervalSince(pauseStart) > 0.5 else { continue }
            events.append(HKWorkoutEvent(type: .pause, date: pauseStart, metadata: [:]))
            events.append(HKWorkoutEvent(type: .resume, date: pauseEnd, metadata: [:]))
        }
        return events
    }

    private func activeIntervals(
        start: Date,
        end: Date,
        pauses: [RidePauseInterval]
    ) -> [DateInterval] {
        guard end > start else { return [] }
        var result: [DateInterval] = []
        var cursor = start
        for pause in pauses.sorted(by: { $0.start < $1.start }) {
            let pauseStart = max(pause.start, start)
            let pauseEnd = min(pause.end, end)
            guard pauseEnd > pauseStart else { continue }
            if pauseStart > cursor {
                result.append(DateInterval(start: cursor, end: pauseStart))
            }
            cursor = max(cursor, pauseEnd)
        }
        if cursor < end {
            result.append(DateInterval(start: cursor, end: end))
        }
        return result
    }

    @available(iOS 27.0, *)
    private func configureZones(
        _ builder: HKWorkoutBuilder,
        settings: WorkoutZoneSettings
    ) async throws {
        let perMinute = HKUnit.count().unitDivided(by: .minute())
        if settings.hasHeartRateZones,
           let type = HKObjectType.quantityType(forIdentifier: .heartRate) {
            let boundaries = settings.heartRateBoundaries.sorted().map {
                HKQuantity(unit: perMinute, doubleValue: $0)
            }
            let zoneConfiguration = try HKWorkoutZoneConfiguration(
                quantityType: type,
                zoneBoundaries: boundaries
            )
            try await builder.setCustomZoneConfiguration(zoneConfiguration, for: type)
        }
        if settings.hasPowerZones,
           let type = HKObjectType.quantityType(forIdentifier: .cyclingPower) {
            let boundaries = settings.powerBoundaries.sorted().map {
                HKQuantity(unit: .watt(), doubleValue: $0)
            }
            let zoneConfiguration = try HKWorkoutZoneConfiguration(
                quantityType: type,
                zoneBoundaries: boundaries
            )
            try await builder.setCustomZoneConfiguration(zoneConfiguration, for: type)
        }
    }

    // MARK: Replacing a workout previously written by Inra

    /// Removes the workout and the samples Inra attached to it (but never
    /// touches samples from Apple Watch or other apps), so a corrected write
    /// does not leave duplicate records behind.
    func deleteWorkout(uuid: UUID) async throws {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthKitWriterError.unavailable }
        let predicate = HKQuery.predicateForObject(with: uuid)
        let workouts: [HKWorkout] = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[HKWorkout], Error>) in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: 1,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
                }
            }
            store.execute(query)
        }
        guard let workout = workouts.first else { return }

        let associated = try await objectsAssociated(with: workout)
        if !associated.isEmpty {
            try await deleteObjects(associated)
        }
        try await deleteObjects([workout])
    }

    private func objectsAssociated(with workout: HKWorkout) async throws -> [HKObject] {
        let predicate = HKQuery.predicateForObjects(from: workout)
        var types: [HKSampleType] = [
            HKQuantityType.quantityType(forIdentifier: .heartRate)!,
            HKQuantityType.quantityType(forIdentifier: .cyclingPower)!,
            HKQuantityType.quantityType(forIdentifier: .cyclingCadence)!,
            HKQuantityType.quantityType(forIdentifier: .cyclingSpeed)!,
            HKQuantityType.quantityType(forIdentifier: .distanceCycling)!,
            HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKSeriesType.workoutRoute(),
        ]
        types = Array(Set(types))
        var found: [HKObject] = []
        for type in types {
            let samples: [HKSample] = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[HKSample], Error>) in
                let query = HKSampleQuery(
                    sampleType: type,
                    predicate: predicate,
                    limit: HKObjectQueryNoLimit,
                    sortDescriptors: nil
                ) { _, samples, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: samples ?? [])
                    }
                }
                store.execute(query)
            }
            found.append(contentsOf: samples)
        }
        return found
    }

    private func deleteObjects(_ objects: [HKObject]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.delete(objects) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    // MARK: Continuation bridges around the completion-handler HealthKit API

    private func begin(_ builder: HKWorkoutBuilder, at date: Date) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.beginCollection(withStart: date) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    private func addSamples(_ builder: HKWorkoutBuilder, samples: [HKSample]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.add(samples) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    private func addMetadata(_ builder: HKWorkoutBuilder, metadata: [String: Any]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.addMetadata(metadata) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    private func addWorkoutEvents(_ builder: HKWorkoutBuilder, events: [HKWorkoutEvent]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.addWorkoutEvents(events) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    private func endCollection(_ builder: HKWorkoutBuilder, withEnd date: Date) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.endCollection(withEnd: date) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    private func finish(_ builder: HKWorkoutBuilder) async throws -> HKWorkout? {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<HKWorkout?, Error>) in
            builder.finishWorkout { workout, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume(returning: workout) }
            }
        }
    }

    private func insertRouteData(_ builder: HKWorkoutRouteBuilder, locations: [CLLocation]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.insertRouteData(locations) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    private func hasWorkoutRoute(for workout: HKWorkout) async throws -> Bool {
        let predicate = HKQuery.predicateForObjects(from: workout)
        let routes: [HKWorkoutRoute] = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[HKWorkoutRoute], Error>) in
            let query = HKSampleQuery(
                sampleType: HKSeriesType.workoutRoute(),
                predicate: predicate,
                limit: 1,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKWorkoutRoute]) ?? [])
                }
            }
            store.execute(query)
        }
        return !routes.isEmpty
    }
}
