import Foundation
import SwiftUI

// Minimal stand-ins for the app types used by BodyBatteryPresentation.swift.
struct RecoveryAssessment {
    var bodyBatteryMorning: Int?
    var bodyBatteryCurrent: Int?
    var batteryAwakeHours: Double?
    var batterySteps: Double?
    var batteryTodayTSS: Double = 0
    var wakeTime: Date?
    var computedAt = Date()
    var lastNightSleepSeconds: Double?
}

struct HealthStepBucket {
    let hourStart: Date
    let count: Double
}

struct HealthWorkoutSummary: Identifiable {
    let id: UUID
    let title: String
    let start: Date
    let durationSec: Double
}

struct HealthSnapshot {
    var latestWorkout: HealthWorkoutSummary?
    var hourlySteps: [HealthStepBucket]?
}

struct RideSummary: Identifiable {
    let id: Int64
    var title = "骑行"
    var startAt: Date?
    var durationSec: Double?
    var tss: Double?
    var displayTitle: String { title.isEmpty ? "骑行" : title }
}

@main
struct M4BodyBatteryTests {
    static func main() {
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if !condition() {
                print("FAILED: \(message)")
                exit(1)
            }
        }
        func approx(_ value: Double, _ expected: Double, _ tolerance: Double = 0.01) -> Bool {
            abs(value - expected) <= tolerance
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let day = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_795_000_000))
        func hour(_ value: Int, minute: Int = 0) -> Date {
            calendar.date(byAdding: .minute, value: value * 60 + minute, to: day) ?? day
        }

        // Event ledger must conserve morning − current, even with rounding.
        var assessment = RecoveryAssessment()
        assessment.computedAt = hour(16)
        assessment.wakeTime = hour(8)
        assessment.bodyBatteryMorning = 90
        assessment.bodyBatteryCurrent = 65
        assessment.batteryAwakeHours = 8
        assessment.batterySteps = 5_000
        assessment.batteryTodayTSS = 30
        assessment.lastNightSleepSeconds = 7 * 3600
        let plain = BodyBatteryPresentation.make(
            assessment: assessment,
            health: HealthSnapshot(),
            rides: [],
            calendar: calendar
        )
        guard let plain else {
            print("FAILED: presentation should exist")
            exit(1)
        }
        let drainSum = -plain.entries.filter { $0.delta < 0 }.reduce(0) { $0 + $1.delta }
        check(drainSum == 25, "ledger drain rows must sum to morning 90 - current 65")
        let charge = plain.entries.first { $0.id == "sleep" }?.delta
        check(charge == 90 - Int((90.0 * 0.57).rounded()), "sleep charge should use the model's overnight low")

        // Hourly steps place walking drain in the hour where it happened.
        var hourly = RecoveryAssessment()
        hourly.computedAt = hour(12)
        hourly.wakeTime = hour(8)
        hourly.bodyBatteryMorning = 100
        hourly.bodyBatteryCurrent = 90
        hourly.batteryAwakeHours = 4
        hourly.batterySteps = 1_000
        hourly.lastNightSleepSeconds = 7 * 3600
        let withBuckets = BodyBatteryPresentation.make(
            assessment: hourly,
            health: HealthSnapshot(
                latestWorkout: nil,
                hourlySteps: [
                    HealthStepBucket(hourStart: hour(8), count: 100),
                    HealthStepBucket(hourStart: hour(9), count: 900),
                    HealthStepBucket(hourStart: hour(7), count: 5_000),
                ]
            ),
            rides: [],
            calendar: calendar
        )
        guard let withBuckets else {
            print("FAILED: hourly presentation should exist")
            exit(1)
        }
        let bar8 = withBuckets.bars.first { $0.id == 8 }!
        let bar9 = withBuckets.bars.first { $0.id == 9 }!
        check(approx(bar8.drain, 2.2), "hour 8 gets 10% of step drain: got \(bar8.drain)")
        check(approx(bar9.drain, 3.8), "hour 9 gets 90% of step drain: got \(bar9.drain)")
        check(bar9.drain > bar8.drain, "actual hourly steps should shape bar heights")
        check(bar8.band == .low && bar9.band == .medium, "bar bands should follow thresholds")
        check(!withBuckets.bars.contains { $0.id == 7 && $0.drain > 0 }, "yesterday's bucket must not contribute")

        // A HealthKit workout that mirrors an iGPSPORT ride must not be counted twice.
        let rideStart = hour(10)
        let ride = RideSummary(
            id: 42,
            title: "骑行",
            startAt: rideStart,
            durationSec: 1_800,
            tss: 30
        )
        let mirroredWorkout = HealthWorkoutSummary(
            id: UUID(),
            title: "骑行",
            start: rideStart.addingTimeInterval(30),
            durationSec: 1_800
        )
        let deduped = BodyBatteryPresentation.make(
            assessment: hourly,
            health: HealthSnapshot(latestWorkout: mirroredWorkout, hourlySteps: nil),
            rides: [ride],
            calendar: calendar
        )
        guard let deduped else {
            print("FAILED: dedupe presentation should exist")
            exit(1)
        }
        let activityEntries = deduped.entries.filter { $0.id != "sleep" && $0.id != "steps" && $0.id != "awake" }
        check(activityEntries.count == 1, "mirrored workout and ride must produce one activity row")
        check(activityEntries.first?.title == "骑行", "the iGPSPORT ride title should be used")
        check(deduped.mode(at: rideStart.addingTimeInterval(600)) == "骑行", "ride interval should drive the readout mode")

        // A separate workout names the activity and a non-activity time gets the dominant mode.
        let strength = HealthWorkoutSummary(
            id: UUID(),
            title: "力量训练",
            start: hour(10, minute: 30),
            durationSec: 1_800
        )
        let withWorkout = BodyBatteryPresentation.make(
            assessment: hourly,
            health: HealthSnapshot(latestWorkout: strength, hourlySteps: nil),
            rides: [],
            calendar: calendar
        )
        guard let withWorkout else {
            print("FAILED: workout presentation should exist")
            exit(1)
        }
        check(withWorkout.mode(at: hour(10, minute: 40)) == "力量训练", "workout interval should drive the readout mode")
        check(withWorkout.mode(at: hour(12).addingTimeInterval(600)) == "预测", "after computedAt should be forecast")
        check(withWorkout.mode(at: hour(7)) == "睡眠回充", "before wake should be overnight charging")

        // After midnight, before a new wake reading exists, the observed day
        // must continue from the last pre-midnight value instead of using
        // yesterday's morning value (the "81 81" cliff bug).
        let afterMidnight = hour(1, minute: 17)
        let continuation = BodyBatteryTimelineContinuation.samples(
            dayStart: day,
            now: afterMidnight,
            startValue: 52,
            endValue: 50,
            calendar: calendar
        )
        check(continuation.first?.date == day, "midnight continuation must start at 00:00")
        check(continuation.first?.value == 52, "midnight must anchor at the last pre-midnight value")
        check(continuation.last?.date == afterMidnight, "observed continuation must end at now")
        check(continuation.last?.value == 50, "observed continuation must end at the current value")
        check(continuation.allSatisfy { $0.value <= 52 && $0.value >= 50 }, "continuation must not reuse yesterday's 81 morning value")
        let maximumStep = zip(continuation, continuation.dropFirst())
            .map { abs($1.value - $0.value) }
            .max() ?? 0
        check(maximumStep < 2, "continuation must not jump between adjacent samples")
        check(
            BodyBatteryDayChartLabels.duplicates(
                date: day,
                value: 81,
                otherDate: day,
                otherValue: 81
            ),
            "start and peak at the same point must collapse to one label"
        )
        check(
            !BodyBatteryDayChartLabels.duplicates(
                date: hour(24),
                value: 7,
                otherDate: day,
                otherValue: 81
            ),
            "different labels at different times must both remain"
        )

        print("M4 body battery presentation tests passed")
    }
}
