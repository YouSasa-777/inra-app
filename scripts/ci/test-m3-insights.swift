import Foundation
import SwiftUI

extension Font {
    // CI compiles only LocalInsights.swift + this harness (not DesignSystem),
    // so provide the same call shape without UIKit's metrics.
    static func inraSystem(
        size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default
    ) -> Font {
        .system(size: size, weight: weight, design: design)
    }
}

// Minimal stand-ins for the app types used by LocalInsights.swift. The iOS
// build compiles the real types; these let the pure rule/budget logic run in
// CI without booting a simulator.
enum RecoveryConfidence {
    case insufficient, low, medium, high
    var label: String {
        switch self {
        case .insufficient: return "数据不足"
        case .low: return "较低"
        case .medium: return "较可信"
        case .high: return "高"
        }
    }
}

struct RecoveryFactor {
    var score: Double?
}

struct RecoveryAssessment {
    var hrvBelowBaselineStreak = 0
    var hrvRecentDays = 0
    var hrvBaselineDays = 0
    var hrvRecentMedian: Double?
    var hrvBaselineMedian: Double?
    var lastNightSleepSeconds: Double?
    var sleepReferenceHours: Double = 8
    var restingHRBaselineDays = 0
    var restingHRDelta: Double?
    var restingHR: Double?
    var restingHRBaseline: Double?
    var recoveryScore: Int?
    var guidance = ""
    var confidence: RecoveryConfidence = .insufficient
    var factors: [RecoveryFactor] = []
    var computedAt = Date()
}

enum TrainingLoadStatus {
    case insufficient, highRisk
    var detail: String { "近期疲劳高于体能基础；先考虑减量或休息。" }
}

struct TrainingLoadPoint {
    let ctl: Double
    let atl: Double
    let tsb: Double
}

struct TrainingLoadAnalytics {
    var hasEnoughHistory = false
    var status: TrainingLoadStatus = .insufficient
    var latest: TrainingLoadPoint?
    var tssRideCount = 0
}

enum InraFormat {
    static func shortDate(_ date: Date?) -> String {
        guard let date else { return "时间未知" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter.string(from: date)
    }
}

extension Color {
    static let inraText = Color.primary
    static let inraSecondaryText = Color.secondary
    static let inraTertiaryText = Color.secondary.opacity(0.7)
    static let inraSeparator = Color.secondary.opacity(0.3)
}

struct InraCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View { content }
}

@main
@MainActor
struct M3InsightTests {
    static func main() {
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if !condition() {
                print("FAILED: \(message)")
                exit(1)
            }
        }

        func ids(_ assessment: RecoveryAssessment, _ load: TrainingLoadAnalytics = TrainingLoadAnalytics()) -> Set<String> {
            Set(InraLocalInsightEngine.candidates(assessment: assessment, load: load).map(\.id))
        }

        var hrv = RecoveryAssessment()
        hrv.hrvRecentDays = 7
        hrv.hrvBaselineDays = 60
        hrv.hrvRecentMedian = 62.6
        hrv.hrvBaselineMedian = 51.3
        hrv.confidence = .medium
        hrv.recoveryScore = 90
        let hrvIds = ids(hrv)
        check(hrvIds.contains("hrv-above-baseline.v1"), "HRV above baseline should qualify")
        check(!hrvIds.contains("hrv-below-baseline.v1"), "HRV above must not emit below-baseline insight")
        check(hrvIds.contains("recovery-high.v1"), "recovery 90 with non-insufficient confidence should qualify")

        var below = RecoveryAssessment()
        below.hrvRecentDays = 7
        below.hrvBaselineDays = 60
        below.hrvRecentMedian = 42
        below.hrvBaselineMedian = 50
        below.hrvBelowBaselineStreak = 2
        check(ids(below).contains("hrv-below-baseline.v1"), "two below-baseline days should qualify")
        below.hrvBelowBaselineStreak = 1
        check(!ids(below).contains("hrv-below-baseline.v1"), "one below-baseline day must not qualify")

        var sleep = RecoveryAssessment()
        sleep.sleepReferenceHours = 8
        sleep.lastNightSleepSeconds = 6 * 3600
        check(ids(sleep).contains("sleep-short.v1"), "6h vs 8h reference should qualify")
        sleep.lastNightSleepSeconds = 7 * 3600
        check(!ids(sleep).contains("sleep-short.v1"), "exactly 1h short must not qualify")

        var rhr = RecoveryAssessment()
        rhr.restingHRBaselineDays = 14
        rhr.restingHR = 59
        rhr.restingHRBaseline = 55
        rhr.restingHRDelta = 4
        check(ids(rhr).contains("resting-hr-high.v1"), "RHR +4 should qualify")
        rhr.restingHRDelta = 3.9
        check(!ids(rhr).contains("resting-hr-high.v1"), "RHR +3.9 must not qualify")

        var load = TrainingLoadAnalytics()
        load.hasEnoughHistory = true
        load.status = .highRisk
        load.latest = TrainingLoadPoint(ctl: 13, atl: 21, tsb: -8)
        load.tssRideCount = 20
        check(ids(RecoveryAssessment(), load).contains("training-high-risk.v1"), "high-risk status with history should qualify")
        load.hasEnoughHistory = false
        check(!ids(RecoveryAssessment(), load).contains("training-high-risk.v1"), "insufficient load history must not qualify")

        var low = RecoveryAssessment()
        low.recoveryScore = 30
        low.confidence = .medium
        check(ids(low).contains("recovery-low.v1"), "recovery 30 should qualify")
        low.confidence = .insufficient
        check(!ids(low).contains("recovery-low.v1"), "insufficient confidence must not qualify")

        // Delivery budget: one per day, three in a rolling seven-day window.
        let suite = "inra.m3.insight.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else {
            print("FAILED: could not create isolated defaults")
            exit(1)
        }
        defer { defaults.removePersistentDomain(forName: suite) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let store = InraLocalInsightStore(defaults: defaults, calendar: calendar)
        let day0 = Date(timeIntervalSince1970: 1_795_000_000)
        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: day0) ?? day0
        }

        let now = day(0)
        store.refreshIfNeeded(assessment: hrv, load: load, now: now)
        check(store.insight?.id == "hrv-above-baseline.v1", "day 1 should choose highest-priority eligible rule")
        store.refreshIfNeeded(assessment: hrv, load: load, now: now.addingTimeInterval(3600))
        check(store.insight?.id == "hrv-above-baseline.v1", "same day must return the stored insight")

        load.hasEnoughHistory = true
        store.refreshIfNeeded(assessment: hrv, load: load, now: day(1))
        check(store.insight?.id == "training-high-risk.v1", "day 2 should choose next unused eligible rule")
        store.refreshIfNeeded(assessment: hrv, load: load, now: day(2))
        check(store.insight?.id == "recovery-high.v1", "day 3 should choose third eligible rule")
        store.refreshIfNeeded(assessment: hrv, load: load, now: day(3))
        check(store.insight == nil, "day 4 must show nothing once three rules are used in the rolling week")
        store.refreshIfNeeded(assessment: hrv, load: load, now: day(8))
        check(store.insight?.id == "hrv-above-baseline.v1", "day 8 should allow an insight after day 1 leaves the window")

        print("M3 insight tests passed")
    }
}
