import Foundation
import HealthKit

enum HealthKitHistoryError: LocalizedError {
    case unavailable

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "此设备不支持 HealthKit"
        }
    }
}

/// Anchored, resumable HealthKit history for the signals M2 needs:
/// HRV (SDNN), resting heart rate and sleep stages.
///
/// The first sync fetches the previous 90 days. Each type keeps its own
/// HKQueryAnchor, so later syncs only fetch additions, changes and deletions.
final class HealthKitSyncService {
    private enum Kind: String, CaseIterable {
        case hrv = "hrv_sdnn"
        case restingHeartRate = "resting_heart_rate"
        case sleep = "sleep_analysis"

        var label: String {
            switch self {
            case .hrv: return "HRV"
            case .restingHeartRate: return "静息心率"
            case .sleep: return "睡眠"
            }
        }
    }

    private static let historyStartKey = "inra.health.history_start.v1"
    private static let anchorPrefix = "inra.health.anchor.v1."

    private let store: HKHealthStore

    init(store: HKHealthStore = HKHealthStore()) {
        self.store = store
    }

    func sync(database: RideDatabase) async throws -> HealthHistorySummary {
        guard HKHealthStore.isHealthDataAvailable() else { throw HealthKitHistoryError.unavailable }
        let predicate = HKQuery.predicateForSamples(
            withStart: historyStartDate(),
            end: nil,
            options: []
        )

        var warnings: [String] = []
        let candidates: [(Kind, HKSampleType?)] = [
            (.hrv, HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)),
            (.restingHeartRate, HKObjectType.quantityType(forIdentifier: .restingHeartRate)),
            (.sleep, HKObjectType.categoryType(forIdentifier: .sleepAnalysis)),
        ]
        let samplesTypes: [(Kind, HKSampleType)] = candidates.compactMap { kind, type in
            guard let type else { return nil }
            return (kind, type)
        }

        for (kind, type) in samplesTypes {
            do {
                let anchor = loadAnchor(kind)
                let result = try await anchoredQuery(
                    type: type,
                    predicate: predicate,
                    anchor: anchor
                )
                let records = result.samples.compactMap { normalize($0, kind: kind) }
                try database.upsertHealthSamples(records)
                try database.deleteHealthSamples(uuids: result.deleted.map { $0.uuid.uuidString })
                if let newAnchor = result.anchor {
                    saveAnchor(newAnchor, kind: kind)
                }
            } catch {
                warnings.append("\(kind.label)：\(error.localizedDescription)")
            }
        }

        let counts = try database.healthSampleCounts()
        return HealthHistorySummary(
            hrvCount: counts[Kind.hrv.rawValue] ?? 0,
            restingHeartRateCount: counts[Kind.restingHeartRate.rawValue] ?? 0,
            sleepCount: counts[Kind.sleep.rawValue] ?? 0,
            warning: warnings.isEmpty ? nil : warnings.joined(separator: "；")
        )
    }

    // MARK: Anchors

    private func historyStartDate() -> Date {
        if let saved = UserDefaults.standard.object(forKey: Self.historyStartKey) as? Date {
            return saved
        }
        let start = Calendar.current.date(byAdding: .day, value: -90, to: Date())
            ?? Date().addingTimeInterval(-90 * 86_400)
        UserDefaults.standard.set(start, forKey: Self.historyStartKey)
        return start
    }

    private func anchorKey(_ kind: Kind) -> String {
        Self.anchorPrefix + kind.rawValue
    }

    private func loadAnchor(_ kind: Kind) -> HKQueryAnchor? {
        guard let data = UserDefaults.standard.data(forKey: anchorKey(kind)) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private func saveAnchor(_ anchor: HKQueryAnchor, kind: Kind) {
        if let data = try? NSKeyedArchiver.archivedData(
            withRootObject: anchor,
            requiringSecureCoding: true
        ) {
            UserDefaults.standard.set(data, forKey: anchorKey(kind))
        }
    }

    // MARK: Queries

    private struct AnchoredResult {
        let samples: [HKSample]
        let deleted: [HKDeletedObject]
        let anchor: HKQueryAnchor?
    }

    private func anchoredQuery(
        type: HKSampleType,
        predicate: NSPredicate,
        anchor: HKQueryAnchor?
    ) async throws -> AnchoredResult {
        try await withCheckedThrowingContinuation { continuation in
            let query = HKAnchoredObjectQuery(
                type: type,
                predicate: predicate,
                anchor: anchor,
                limit: HKObjectQueryNoLimit
            ) { _, samples, deleted, newAnchor, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(
                        returning: AnchoredResult(
                            samples: samples ?? [],
                            deleted: deleted ?? [],
                            anchor: newAnchor
                        )
                    )
                }
            }
            store.execute(query)
        }
    }

    // MARK: Normalisation

    private func normalize(_ sample: HKSample, kind: Kind) -> StoredHealthSample? {
        let source = sample.sourceRevision.source
        var value: Double?
        var unit: String?

        if let quantity = sample as? HKQuantitySample {
            switch kind {
            case .hrv:
                value = quantity.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                unit = "ms"
            case .restingHeartRate:
                value = quantity.quantity.doubleValue(
                    for: HKUnit.count().unitDivided(by: .minute())
                )
                unit = "bpm"
            case .sleep:
                return nil
            }
        } else if let category = sample as? HKCategorySample, kind == .sleep {
            value = Double(category.value)
            unit = "sleep_stage"
        }

        guard let value, value.isFinite else { return nil }
        return StoredHealthSample(
            kind: kind.rawValue,
            uuid: sample.uuid.uuidString,
            startAt: sample.startDate,
            endAt: sample.endDate,
            value: value,
            unit: unit,
            sourceName: source.name,
            sourceBundleID: source.bundleIdentifier
        )
    }
}
