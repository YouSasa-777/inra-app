import Foundation
import HealthKit

/// Read-only, opt-in diagnostic used only when Inra is launched with
/// `--rhr-coverage-audit`. It never writes to HealthKit and never changes
/// settings, scores, summaries, databases or AI context.
///
/// The produced local report deliberately contains raw sample timestamps so
/// coverage and candidate 30-minute windows can be audited honestly. It stays
/// in the app's own Application Support directory and is not uploaded.
enum RHRAuditRunner {
    private struct AuditQuantity: Codable {
        let time: Double
        let value: Double
        let sourceBundle: String?
        let productType: String?
        let motionContext: Int?
    }

    private struct AuditSleep: Codable {
        let start: Double
        let end: Double
        let stage: Int
        let sourceBundle: String?
        let productType: String?
    }

    private struct AuditReport: Codable {
        let schemaVersion: Int
        let generatedAt: Double
        let windowStart: Double
        let windowEnd: Double
        let timeZoneIdentifier: String
        let timeZoneSecondsFromGMT: Int
        let heartRate: [AuditQuantity]
        let restingHeartRate: [AuditQuantity]
        let hrvSDNN: [AuditQuantity]
        let hrvRMSSD: [AuditQuantity]
        let sleep: [AuditSleep]
        let errors: [String]
    }

    private static let reportFilename = "rhr-coverage-audit.json"
    private static let statusFilename = "rhr-coverage-audit-status.json"

    static func run() async {
        let fm = FileManager.default
        do {
            let directory = try RideDatabase.dataDirectory()
                .appendingPathComponent("audits", isDirectory: true)
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            let statusURL = directory.appendingPathComponent(statusFilename)
            try writeStatus(["state": "starting"], to: statusURL)

            guard HKHealthStore.isHealthDataAvailable() else {
                try writeStatus(["state": "error", "message": "HealthKit unavailable"], to: statusURL)
                return
            }

            let store = HKHealthStore()
            let now = Date()
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: now)
            // 28 complete local days before today, plus today's partial day.
            let start = calendar.date(byAdding: .day, value: -28, to: today) ?? now.addingTimeInterval(-28 * 86_400)
            let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: .strictStartDate)

            var readTypes: Set<HKObjectType> = []
            let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate)
            let restingType = HKObjectType.quantityType(forIdentifier: .restingHeartRate)
            let sdnnType = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)
            let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
            for type in [heartRateType, restingType, sdnnType, sleepType].compactMap({ $0 }) {
                readTypes.insert(type)
            }

            // iOS 27 adds an explicit RMSSD HealthKit identifier. It may be
            // absent on older watches even when the OS knows the type. Read
            // only: asking for new read types can show the normal Health
            // permission sheet, never a write/share request.
            var rmssdType: HKQuantityType?
            if #available(iOS 27.0, *) {
                if let type = HKObjectType.quantityType(forIdentifier: .heartRateVariabilityRMSSD) {
                    rmssdType = type
                    readTypes.insert(type)
                }
            }

            do {
                _ = try await store.requestAuthorization(toShare: [], read: readTypes)
            } catch {
                try writeStatus([
                    "state": "authorization_error",
                    "message": String(describing: error),
                ], to: statusURL)
                // Read attempts below can still succeed if an earlier
                // authorization is already effective.
            }
            try writeStatus(["state": "reading"], to: statusURL)

            let bpm = HKUnit.count().unitDivided(by: .minute())
            let ms = HKUnit.secondUnit(with: .milli)
            var errors: [String] = []

            let heartRate = await readQuantities(type: heartRateType, predicate: predicate, store: store, unit: bpm, motion: true)
            if let error = heartRate.1 { errors.append(error) }
            let resting = await readQuantities(type: restingType, predicate: predicate, store: store, unit: bpm, motion: false)
            if let error = resting.1 { errors.append(error) }
            let sdnn = await readQuantities(type: sdnnType, predicate: predicate, store: store, unit: ms, motion: false)
            if let error = sdnn.1 { errors.append(error) }
            let sleep = await readSleep(predicate: predicate, store: store)
            if let error = sleep.1 { errors.append(error) }
            let rmssd: ([AuditQuantity], String?)
            if let rmssdType {
                rmssd = await readQuantities(type: rmssdType, predicate: predicate, store: store, unit: ms, motion: false)
                if let error = rmssd.1 { errors.append(error) }
            } else {
                rmssd = ([], nil)
            }

            let report = AuditReport(
                schemaVersion: 1,
                generatedAt: now.timeIntervalSince1970,
                windowStart: start.timeIntervalSince1970,
                windowEnd: now.timeIntervalSince1970,
                timeZoneIdentifier: TimeZone.current.identifier,
                timeZoneSecondsFromGMT: TimeZone.current.secondsFromGMT(for: now),
                heartRate: heartRate.0,
                restingHeartRate: resting.0,
                hrvSDNN: sdnn.0,
                hrvRMSSD: rmssd.0,
                sleep: sleep.0,
                errors: errors
            )
            let encoder = JSONEncoder()
            let data = try encoder.encode(report)
            try data.write(to: directory.appendingPathComponent(reportFilename), options: .atomic)
            try writeStatus([
                "state": "complete",
                "generatedAt": String(now.timeIntervalSince1970),
                "heartRateCount": String(heartRate.0.count),
                "restingHeartRateCount": String(resting.0.count),
                "hrvSDNNCount": String(sdnn.0.count),
                "hrvRMSSDCount": String(rmssd.0.count),
                "sleepCount": String(sleep.0.count),
                "errors": errors.joined(separator: " | "),
            ], to: statusURL)
        } catch {
            if let directory = try? RideDatabase.dataDirectory().appendingPathComponent("audits", isDirectory: true) {
                try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
                try? writeStatus([
                    "state": "error",
                    "message": String(describing: error),
                ], to: directory.appendingPathComponent(statusFilename))
            }
        }
    }

    private static func readQuantities(
        type: HKQuantityType?,
        predicate: NSPredicate,
        store: HKHealthStore,
        unit: HKUnit,
        motion: Bool
    ) async -> ([AuditQuantity], String?) {
        guard let type else { return ([], "quantity type unavailable") }
        do {
            let sort = [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
            let samples: [HKQuantitySample] = try await withCheckedThrowingContinuation { continuation in
                let query = HKSampleQuery(
                    sampleType: type,
                    predicate: predicate,
                    limit: HKObjectQueryNoLimit,
                    sortDescriptors: sort
                ) { _, samples, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: (samples as? [HKQuantitySample]) ?? [])
                    }
                }
                store.execute(query)
            }
            let rows = samples.map { sample -> AuditQuantity in
                let context: Int?
                if motion,
                   let number = sample.metadata?[HKMetadataKeyHeartRateMotionContext] as? NSNumber {
                    context = number.intValue
                } else {
                    context = nil
                }
                return AuditQuantity(
                    time: sample.startDate.timeIntervalSince1970,
                    value: sample.quantity.doubleValue(for: unit),
                    sourceBundle: sample.sourceRevision.source.bundleIdentifier,
                    productType: sample.sourceRevision.productType,
                    motionContext: context
                )
            }
            return (rows, nil)
        } catch {
            return ([], "\(type.identifier): \(error.localizedDescription)")
        }
    }

    private static func readSleep(
        predicate: NSPredicate,
        store: HKHealthStore
    ) async -> ([AuditSleep], String?) {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return ([], "sleepAnalysis type unavailable")
        }
        do {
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
            return (samples.map {
                AuditSleep(
                    start: $0.startDate.timeIntervalSince1970,
                    end: $0.endDate.timeIntervalSince1970,
                    stage: $0.value,
                    sourceBundle: $0.sourceRevision.source.bundleIdentifier,
                    productType: $0.sourceRevision.productType
                )
            }, nil)
        } catch {
            return ([], "\(type.identifier): \(error.localizedDescription)")
        }
    }

    private static func writeStatus(_ object: [String: String], to url: URL) throws {
        let data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: url, options: .atomic)
    }
}
