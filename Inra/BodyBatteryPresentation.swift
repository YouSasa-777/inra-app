import SwiftUI

struct BodyBatteryLedgerEntry: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let detail: String
    let delta: Int
}

/// Pure sample generator for the stretch after midnight but before today's
/// wake/morning reading exists. The first sample is always today's 00:00
/// anchor and the last sample is the current value; intermediate samples are
/// evenly spaced and linearly interpolated, so there can be no midnight cliff
/// from yesterday's morning value. Kept pure so the CI test can pin the
/// cross-day behaviour.
enum BodyBatteryDayChartLabels {
    /// The chart only has space for three value labels. Ignore a start/end
    /// label when it repeats the peak label on the same point (for example
    /// yesterday's 81 at 00:00 used to draw "8181").
    static func duplicates(
        date: Date,
        value: Double,
        otherDate: Date,
        otherValue: Double
    ) -> Bool {
        Int(value.rounded()) == Int(otherValue.rounded())
            && abs(date.timeIntervalSince(otherDate)) < 25 * 60
    }
}

enum BodyBatteryTimelineContinuation {
    struct Sample: Equatable {
        let date: Date
        let value: Double
    }

    static func samples(
        dayStart: Date,
        now: Date,
        startValue: Int,
        endValue: Int,
        calendar: Calendar = .current
    ) -> [Sample] {
        guard now > dayStart else { return [] }
        let span = now.timeIntervalSince(dayStart)
        let start = Double(startValue)
        let end = Double(endValue)
        var result: [Sample] = []
        var date = dayStart
        while date < now {
            let progress = min(max(date.timeIntervalSince(dayStart) / span, 0), 1)
            result.append(Sample(date: date, value: start + (end - start) * progress))
            date = calendar.date(byAdding: .minute, value: 30, to: date) ?? date.addingTimeInterval(1_800)
        }
        if result.last?.date != now {
            result.append(Sample(date: now, value: end))
        }
        return result
    }
}

enum BodyBatteryDrainBand {
    case low
    case medium
    case high
}

struct BodyBatteryDrainBar: Identifiable {
    let id: Int
    let drain: Double
    let band: BodyBatteryDrainBand
}

/// Presentation-only breakdown of the existing Body Battery v0 estimate. It
/// does not change the underlying morning/current numbers; it distributes the
/// already-computed drain across the time and activities that the app knows.
struct BodyBatteryPresentation {
    let entries: [BodyBatteryLedgerEntry]
    let bars: [BodyBatteryDrainBar]
    let dominantConsumption: String
    private let wakeTime: Date
    private let computedAt: Date
    private let activities: [(start: Date, end: Date, title: String)]

    func mode(at date: Date) -> String {
        if date.timeIntervalSince(computedAt) > 60 { return "预测" }
        if date < wakeTime { return "睡眠回充" }
        if let activity = activities.first(where: { date >= $0.start && date <= $0.end }) {
            return activity.title
        }
        return dominantConsumption
    }

    static func make(
        assessment: RecoveryAssessment,
        health: HealthSnapshot,
        rides: [RideSummary],
        calendar: Calendar = .current
    ) -> BodyBatteryPresentation? {
        guard let morning = assessment.bodyBatteryMorning,
              let current = assessment.bodyBatteryCurrent,
              let wakeTime = assessment.wakeTime else { return nil }

        let computedAt = assessment.computedAt
        let dayStart = calendar.startOfDay(for: computedAt)
        let awakeHours = max(0, assessment.batteryAwakeHours ?? 0)
        let steps = max(0, assessment.batterySteps ?? 0)
        let tss = max(0, assessment.batteryTodayTSS)
        let totalDrain = max(0, morning - current)
        let rawBase = awakeHours * 2.0
        let rawSteps = steps * 0.002
        let rawTraining = tss * 0.2
        let rawTotal = rawBase + rawSteps + rawTraining
        let scale = rawTotal > 0 ? Double(totalDrain) / rawTotal : 0
        let stepBuckets = health.hourlySteps ?? []
        let wakeHourStart = calendar.dateInterval(of: .hour, for: wakeTime)?.start ?? wakeTime
        let awakeStepBuckets = stepBuckets.filter {
            $0.hourStart >= wakeHourStart && $0.hourStart < computedAt
        }
        let totalBucketSteps = awakeStepBuckets.reduce(0) { $0 + max(0, $1.count) }

        let todayRides = rides.compactMap { ride -> (ride: RideSummary, start: Date, duration: Double)? in
            guard let start = ride.startAt,
                  start >= dayStart,
                  start <= computedAt,
                  let duration = ride.durationSec,
                  duration > 0 else { return nil }
            return (ride, start, duration)
        }.sorted { $0.start < $1.start }

        let workout = health.latestWorkout.flatMap { workout -> HealthWorkoutSummary? in
            guard workout.start >= dayStart,
                  workout.start <= computedAt,
                  workout.durationSec > 0 else { return nil }
            let mirrorsRide = todayRides.contains {
                abs($0.start.timeIntervalSince(workout.start)) < 300
            }
            return mirrorsRide ? nil : workout
        }

        struct ActivityDraft {
            let id: String
            let title: String
            let symbol: String
            let detail: String
            let start: Date
            let durationHours: Double
            let tss: Double
        }

        var activityDrafts: [ActivityDraft] = []
        if let workout {
            let title = workout.title.isEmpty ? "训练" : workout.title
            let detail = "\(timeText(workout.start, calendar: calendar)) · \(durationText(workout.durationSec))"
            activityDrafts.append(ActivityDraft(
                id: "workout-\(workout.id.uuidString)",
                title: title,
                symbol: workoutSymbol(for: workout.title),
                detail: detail,
                start: workout.start,
                durationHours: workout.durationSec / 3600,
                tss: 0
            ))
        }
        for item in todayRides {
            activityDrafts.append(ActivityDraft(
                id: "ride-\(item.ride.id)",
                title: item.ride.displayTitle,
                symbol: "bicycle",
                detail: "\(timeText(item.start, calendar: calendar)) · \(durationText(item.duration))",
                start: item.start,
                durationHours: item.duration / 3600,
                tss: max(0, item.ride.tss ?? 0)
            ))
        }
        activityDrafts.sort { $0.start < $1.start }

        // Distribute the already-computed awake-base drain pro rata to activity
        // duration, then add any cycling TSS share. This keeps the ledger
        // consistent with morning − current instead of inventing extra drain.
        var activityCosts: [Double] = []
        var remainingBase = rawBase * scale
        for activity in activityDrafts {
            let share = awakeHours > 0
                ? min(remainingBase, rawBase * scale * min(activity.durationHours / awakeHours, 1))
                : 0
            remainingBase -= share
            let tssShare: Double = {
                guard tss > 0, activity.tss > 0 else { return 0 }
                return rawTraining * scale * activity.tss / tss
            }()
            activityCosts.append(share + tssShare)
        }

        struct LedgerDraft {
            let id: String
            let title: String
            let symbol: String
            let detail: String
            var cost: Double
        }

        var drainDrafts: [LedgerDraft] = zip(activityDrafts, activityCosts).map { activity, cost in
            LedgerDraft(id: activity.id, title: activity.title, symbol: activity.symbol, detail: activity.detail, cost: cost)
        }
        let allocatedTraining = zip(activityDrafts, activityCosts).reduce(0.0) { partial, pair in
            let tssShare: Double = {
                guard tss > 0, pair.0.tss > 0 else { return 0 }
                return rawTraining * scale * pair.0.tss / tss
            }()
            return partial + tssShare
        }
        let remainingTraining = max(0, rawTraining * scale - allocatedTraining)
        if remainingTraining > 0.01 {
            drainDrafts.append(LedgerDraft(
                id: "training-residual",
                title: "训练负荷",
                symbol: "bolt.fill",
                detail: "未归入单次训练的 TSS",
                cost: remainingTraining
            ))
        }
        if steps > 0, rawSteps * scale > 0 {
            drainDrafts.append(LedgerDraft(
                id: "steps",
                title: "步行",
                symbol: "figure.walk",
                detail: "\(Int(steps.rounded()).formatted()) 步",
                cost: rawSteps * scale
            ))
        }
        if remainingBase > 0.01 {
            let activityHours = activityDrafts.reduce(0) { $0 + min($1.durationHours, awakeHours) }
            let remainingHours = max(0, awakeHours - min(activityHours, awakeHours))
            let detail = remainingHours >= 1 / 60
                ? "\(String(format: "%.1f", remainingHours)) 小时"
                : "—"
            drainDrafts.append(LedgerDraft(
                id: "awake",
                title: "日常清醒",
                symbol: "sun.max.fill",
                detail: detail,
                cost: remainingBase
            ))
        }

        let roundedDrain = roundedCosts(drainDrafts.map(\.cost), total: totalDrain)
        var entries: [BodyBatteryLedgerEntry] = []
        let nightLow = max(5, min(morning, Int((Double(morning) * 0.57).rounded())))
        if let sleepSeconds = assessment.lastNightSleepSeconds, sleepSeconds > 0 {
            entries.append(BodyBatteryLedgerEntry(
                id: "sleep",
                title: "睡眠",
                symbol: "bed.double.fill",
                detail: "\(String(format: "%.1f", sleepSeconds / 3600)) 小时",
                delta: max(0, morning - nightLow)
            ))
        }
        for (index, draft) in drainDrafts.enumerated() where roundedDrain[index] > 0 {
            entries.append(BodyBatteryLedgerEntry(
                id: draft.id,
                title: draft.title,
                symbol: draft.symbol,
                detail: draft.detail,
                delta: -roundedDrain[index]
            ))
        }

        let dominant: String
        if rawTraining > 0, rawTraining >= rawBase, rawTraining >= rawSteps {
            dominant = "训练"
        } else if rawSteps > 0, rawSteps >= rawBase {
            dominant = "步行"
        } else {
            dominant = "日常清醒"
        }

        var bars: [BodyBatteryDrainBar] = []
        for hour in 0..<24 {
            let slotStart = calendar.date(byAdding: .hour, value: hour, to: dayStart) ?? dayStart
            let slotEnd = calendar.date(byAdding: .hour, value: 1, to: slotStart) ?? slotStart.addingTimeInterval(3600)
            guard slotStart < computedAt, scale > 0, scoreAvailable(awakeHours: awakeHours) else {
                bars.append(BodyBatteryDrainBar(id: hour, drain: 0, band: .low))
                continue
            }
            let observedEnd = min(slotEnd, computedAt)
            let awakeOverlap = overlapHours(from: max(slotStart, wakeTime), to: observedEnd)
            var drain = rawBase * scale * (awakeOverlap / max(awakeHours, 0.01))
            if totalBucketSteps > 0 {
                let bucketSteps = awakeStepBuckets.reduce(0) { partial, bucket in
                    guard bucket.hourStart >= slotStart, bucket.hourStart < slotEnd else { return partial }
                    return partial + max(0, bucket.count)
                }
                drain += rawSteps * scale * (bucketSteps / totalBucketSteps)
            } else if awakeHours > 0 {
                // Older cached snapshots have no hourly buckets yet.
                drain += rawSteps * scale * (awakeOverlap / awakeHours)
            }
            for item in todayRides {
                let rideEnd = item.start.addingTimeInterval(item.duration)
                let slice = overlapHours(from: max(slotStart, item.start), to: min(slotEnd, rideEnd))
                if slice > 0, item.ride.tss != nil {
                    let rideRaw = rawTraining * scale * (item.ride.tss ?? 0) / max(tss, 0.0001)
                    drain += rideRaw * (slice / (item.duration / 3600))
                }
            }
            let band: BodyBatteryDrainBand = drain < 2.5 ? .low : (drain < 5 ? .medium : .high)
            bars.append(BodyBatteryDrainBar(id: hour, drain: drain, band: band))
        }

        let intervals = activityDrafts.map {
            (start: $0.start, end: $0.start.addingTimeInterval($0.durationHours * 3600), title: $0.title)
        }
        return BodyBatteryPresentation(
            entries: entries,
            bars: bars,
            dominantConsumption: dominant,
            wakeTime: wakeTime,
            computedAt: computedAt,
            activities: intervals
        )
    }

    private static func scoreAvailable(awakeHours: Double) -> Bool {
        awakeHours > 0
    }

    private static func overlapHours(from start: Date, to end: Date) -> Double {
        max(0, end.timeIntervalSince(start)) / 3600
    }

    private static func roundedCosts(_ costs: [Double], total: Int) -> [Int] {
        let safeCosts = costs.map { max(0, $0) }
        var result = safeCosts.map { Int(floor($0)) }
        let remainder = max(0, total - result.reduce(0, +))
        if remainder > 0 {
            let order = safeCosts.indices.sorted {
                (safeCosts[$0] - floor(safeCosts[$0])) > (safeCosts[$1] - floor(safeCosts[$1]))
            }
            var pending = remainder
            var passes = 0
            while pending > 0, passes < 10 {
                for index in order where pending > 0 {
                    result[index] += 1
                    pending -= 1
                }
                passes += 1
            }
        }
        return result
    }

    private static func timeText(_ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = calendar
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private static func durationText(_ seconds: Double) -> String {
        let minutes = Int((max(0, seconds) / 60).rounded())
        if minutes >= 60 {
            let hours = minutes / 60
            let remainder = minutes % 60
            return remainder == 0 ? "\(hours) 小时" : "\(hours) 小时 \(remainder) 分"
        }
        return "\(max(1, minutes)) 分钟"
    }

    private static func workoutSymbol(for title: String) -> String {
        let lower = title.lowercased()
        if lower.contains("力量") || lower.contains("strength") { return "figure.strengthtraining.traditional" }
        if lower.contains("跑") || lower.contains("run") { return "figure.run" }
        if lower.contains("骑") || lower.contains("cycle") { return "bicycle" }
        return "figure.mixed.cardio"
    }
}

struct BodyBatteryDrainBarChart: View {
    let bars: [BodyBatteryDrainBar]

    var body: some View {
        GeometryReader { proxy in
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(bars) { bar in
                    let height: CGFloat = bar.drain > 0
                        ? max(3, min(proxy.size.height, proxy.size.height * CGFloat(bar.drain / 8.0)))
                        : 0
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(color(for: bar.band))
                        .frame(height: height)
                        .frame(maxWidth: .infinity, alignment: .bottom)
                        .opacity(bar.drain > 0.01 ? 1 : 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("每小时电量消耗柱状图。绿色为低消耗，黄色为中等消耗，红色为高消耗。")
    }

    private func color(for band: BodyBatteryDrainBand) -> Color {
        switch band {
        case .low: return Color.green
        case .medium: return Color.yellow
        case .high: return Color.red
        }
    }
}
