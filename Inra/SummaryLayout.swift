import Foundation
import SwiftUI

struct GridSize: Codable, Equatable, Hashable {
    var width: Int
    var height: Int

    var label: String { "\(width)×\(height)" }
}

enum SummaryModuleKind: String, Codable, CaseIterable, Identifiable {
    case recovery
    case bodyBattery
    case fatigue
    case hrv
    case restingHR
    case sleep
    case steps
    case checkIn
    case recentRide
    case appleWorkout
    case trainingLoad
    case form

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recovery: return "恢复程度"
        case .bodyBattery: return "身体电量"
        case .fatigue: return "疲劳"
        case .hrv: return "HRV"
        case .restingHR: return "静息心率"
        case .sleep: return "昨夜睡眠"
        case .steps: return "今日步数"
        case .checkIn: return "晨间感受"
        case .recentRide: return "最近骑行"
        case .appleWorkout: return "Apple 健身"
        case .trainingLoad: return "体能"
        case .form: return "状态"
        }
    }

    var icon: String {
        switch self {
        case .recovery: return "heart.fill"
        case .bodyBattery: return "battery.75percent"
        case .fatigue: return "bolt.fill"
        case .hrv: return "waveform.path.ecg"
        case .restingHR: return "heart.text.square.fill"
        case .sleep: return "bed.double.fill"
        case .steps: return "figure.walk"
        case .checkIn: return "sun.horizon.fill"
        case .recentRide: return "bicycle"
        case .appleWorkout: return "figure.run"
        case .trainingLoad: return "chart.line.uptrend.xyaxis"
        case .form: return "arrow.up.arrow.down"
        }
    }

    var allowedSizes: [GridSize] {
        let oneByOne = GridSize(width: 1, height: 1)
        let oneByTwo = GridSize(width: 1, height: 2)
        let twoByOne = GridSize(width: 2, height: 1)
        let twoByTwo = GridSize(width: 2, height: 2)
        let twoByFour = GridSize(width: 2, height: 4)
        let fourByOne = GridSize(width: 4, height: 1)
        let fourByTwo = GridSize(width: 4, height: 2)
        let fourByFour = GridSize(width: 4, height: 4)
        let common = [oneByOne, oneByTwo, twoByOne, twoByTwo, twoByFour, fourByOne, fourByTwo]
        return self == .recentRide ? common + [fourByFour] : common
    }

    var defaultSize: GridSize {
        switch self {
        case .recovery, .bodyBattery, .fatigue, .hrv, .restingHR, .sleep, .steps, .trainingLoad, .form:
            return GridSize(width: 2, height: 2)
        case .checkIn:
            return GridSize(width: 4, height: 1)
        case .recentRide, .appleWorkout:
            return GridSize(width: 4, height: 2)
        }
    }
}

struct SummaryModuleConfig: Codable, Equatable, Identifiable {
    let kind: SummaryModuleKind
    var size: GridSize
    var visible: Bool

    var id: String { kind.rawValue }
}

enum SummaryLayoutStore {
    static let storageKey = "inra.summary.layout.v1"

    static var defaultLayout: [SummaryModuleConfig] {
        [
            SummaryModuleConfig(kind: .recovery, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .bodyBattery, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .fatigue, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .hrv, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .sleep, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .restingHR, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .steps, size: .init(width: 2, height: 2), visible: false),
            SummaryModuleConfig(kind: .trainingLoad, size: .init(width: 2, height: 2), visible: false),
            SummaryModuleConfig(kind: .form, size: .init(width: 2, height: 2), visible: true),
            SummaryModuleConfig(kind: .checkIn, size: .init(width: 4, height: 1), visible: true),
            SummaryModuleConfig(kind: .recentRide, size: .init(width: 4, height: 2), visible: true),
            SummaryModuleConfig(kind: .appleWorkout, size: .init(width: 4, height: 2), visible: false),
        ]
    }

    static func load() -> [SummaryModuleConfig] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([SummaryModuleConfig].self, from: data) else {
            return defaultLayout
        }
        return normalized(decoded)
    }

    static func save(_ layout: [SummaryModuleConfig]) {
        if let data = try? JSONEncoder().encode(layout) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private static func normalized(_ layout: [SummaryModuleConfig]) -> [SummaryModuleConfig] {
        var result: [SummaryModuleConfig] = []
        var seen: Set<SummaryModuleKind> = []
        for item in layout where !seen.contains(item.kind) {
            seen.insert(item.kind)
            var fixed = item
            if !item.kind.allowedSizes.contains(item.size) {
                fixed.size = item.kind.defaultSize
            }
            result.append(fixed)
        }
        for item in defaultLayout where !seen.contains(item.kind) {
            result.append(item)
        }
        return result
    }
}

/// A four-column widget grid that packs configurable tiles in reading order.
/// Width is measured in columns and height in matching square base units.
struct DashboardGridLayout: Layout {
    let sizes: [GridSize]
    let columns: Int
    let gap: CGFloat

    struct Cache {
        var frames: [CGRect] = []
        var height: CGFloat = 0
        var width: CGFloat = 0
    }

    func makeCache(subviews: Subviews) -> Cache { Cache() }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = Cache()
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let width = proposal.width ?? 0
        let result = compute(width: width)
        cache.frames = result.frames
        cache.height = result.height
        cache.width = width
        return CGSize(width: width, height: result.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let result: (frames: [CGRect], height: CGFloat)
        if cache.width == bounds.width, cache.frames.count == subviews.count {
            result = (cache.frames, cache.height)
        } else {
            result = compute(width: bounds.width)
            cache.frames = result.frames
            cache.height = result.height
            cache.width = bounds.width
        }
        for (index, subview) in subviews.enumerated() where index < result.frames.count {
            let frame = result.frames[index]
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    private func compute(width: CGFloat) -> (frames: [CGRect], height: CGFloat) {
        DashboardGridFrameCalculator.compute(
            width: width,
            sizes: sizes,
            columns: columns,
            gap: gap
        )
    }
}

/// Shared pure geometry used both by the layout and by the drag interaction.
enum DashboardGridFrameCalculator {
    static func compute(
        width: CGFloat,
        sizes: [GridSize],
        columns: Int,
        gap: CGFloat
    ) -> (frames: [CGRect], height: CGFloat) {
        guard width > 0, columns > 0 else { return ([], 0) }
        let unit = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
        guard unit > 0 else { return ([], 0) }

        var occupied: [[Bool]] = []
        var frames: [CGRect] = []

        func ensureRows(_ count: Int) {
            while occupied.count < count {
                occupied.append(Array(repeating: false, count: columns))
            }
        }

        func isFree(row: Int, column: Int, width: Int, height: Int) -> Bool {
            for r in row..<(row + height) {
                for c in column..<(column + width) {
                    if r < occupied.count, c < occupied[r].count, occupied[r][c] { return false }
                }
            }
            return true
        }

        for size in sizes {
            let w = min(max(size.width, 1), columns)
            let h = max(size.height, 1)
            var placed = false
            var row = 0
            while !placed {
                for column in 0...(columns - w) where isFree(row: row, column: column, width: w, height: h) {
                    ensureRows(row + h)
                    for r in row..<(row + h) {
                        for c in column..<(column + w) {
                            occupied[r][c] = true
                        }
                    }
                    let frame = CGRect(
                        x: CGFloat(column) * (unit + gap),
                        y: CGFloat(row) * (unit + gap),
                        width: unit * CGFloat(w) + gap * CGFloat(w - 1),
                        height: unit * CGFloat(h) + gap * CGFloat(h - 1)
                    )
                    frames.append(frame)
                    placed = true
                    break
                }
                if !placed { row += 1 }
            }
        }
        let rows = occupied.count
        let height = rows > 0 ? CGFloat(rows) * unit + CGFloat(rows - 1) * gap : 0
        return (frames, height)
    }
}
