import Foundation

enum ExternalFitImportError: LocalizedError {
    case unsupportedFile
    case storeUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedFile: return "目前只支持导入 .fit 文件。请先在来源 App 里导出 FIT。"
        case let .storeUnavailable(message): return "本机骑行仓库不可用：\(message)"
        }
    }
}

enum BridgeEndpoint: String, CaseIterable, Identifiable, Codable {
    case inra
    case appleHealth
    case igpsport
    case garmin
    case coros
    case magene
    case strava
    case intervalsICU
    case trainingPeaks
    case outbase

    var id: String { rawValue }

    var title: String {
        if self == .inra { return "Inra 本机" }
        return BridgePlatform(rawValue: rawValue)?.title ?? rawValue
    }

    var symbol: String {
        if self == .inra { return "iphone" }
        return BridgePlatform(rawValue: rawValue)?.symbol ?? "app"
    }
}

enum BridgeDataKind: String, CaseIterable, Identifiable, Codable {
    case activity
    case plannedWorkout
    case healthSummary

    var id: String { rawValue }

    var title: String {
        switch self {
        case .activity: return "骑行活动"
        case .plannedWorkout: return "教练课表"
        case .healthSummary: return "健康摘要"
        }
    }

    var symbol: String {
        switch self {
        case .activity: return "bicycle"
        case .plannedWorkout: return "calendar.badge.plus"
        case .healthSummary: return "heart.text.square"
        }
    }
}

struct BridgeFlow: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var source: BridgeEndpoint
    var destination: BridgeEndpoint
    var dataKind: BridgeDataKind
    var isEnabled: Bool = true
    var lastRunAt: Date? = nil
    var lastResult: String? = nil

    var title: String {
        "\(source.title) → \(destination.title)"
    }
}

enum BridgeFlowStore {
    private static let key = "inra.bridge.flows.v1"

    static func load() -> [BridgeFlow] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode([BridgeFlow].self, from: data) else {
            return []
        }
        return value
    }

    static func save(_ flows: [BridgeFlow]) {
        guard let data = try? JSONEncoder().encode(flows) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

/// Delivery ledger for idempotent outbound bridges. A given source record is
/// delivered to a destination at most once unless a future "force resend"
/// action explicitly clears that key.
enum BridgeDeliveryStore {
    private static let key = "inra.bridge.delivered.v1"

    static func hasDelivered(_ delivery: String) -> Bool {
        Set(UserDefaults.standard.stringArray(forKey: key) ?? []).contains(delivery)
    }

    static func markDelivered(_ delivery: String) {
        var values = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        values.insert(delivery)
        UserDefaults.standard.set(Array(values).sorted(), forKey: key)
    }
}
