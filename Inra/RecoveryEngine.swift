import Foundation

enum RecoveryConfidence: String, Equatable {
    case insufficient
    case low
    case medium
    case high

    var label: String {
        switch self {
        case .insufficient: return "数据不足"
        case .low: return "初步估算"
        case .medium: return "中等可信"
        case .high: return "较可信"
        }
    }
}

enum MetricPosition: String, Equatable {
    case insufficient
    case near
    case below
    case above

    var label: String {
        switch self {
        case .insufficient: return "基线未成"
        case .near: return "在基线附近"
        case .below: return "低于基线"
        case .above: return "高于基线"
        }
    }
}

struct RecoveryFactor: Identifiable, Equatable {
    let id: String
    let name: String
    let weight: Double
    let score: Double?
    let valueText: String
    let detail: String
}

struct TrendPoint: Identifiable, Equatable {
    let date: Date
    let value: Double
    let segment: Int

    var id: String {
        "\(date.timeIntervalSince1970)-\(segment)"
    }
}

struct RecoveryTrendData: Equatable {
    var hrv: [TrendPoint] = []
    var restingHR: [TrendPoint] = []
    var sleepHours: [TrendPoint] = []

    static let empty = RecoveryTrendData()
}

extension RecoveryTrendData {

    /// Garmin-like HRV trend: a rolling seven-calendar-day median of the
    /// daily medians. It uses the same statistic as `hrvRecentMedian`, so the
    /// last chart point and the large HRV value always agree.
    var hrvRollingMedian: [TrendPoint] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: hrv, by: \.segment)
        var result: [TrendPoint] = []

        for segment in grouped.keys.sorted() {
            guard let points = grouped[segment]?.sorted(by: { $0.date < $1.date }) else { continue }
            for point in points {
                guard let windowStart = calendar.date(byAdding: .day, value: -6, to: point.date) else { continue }
                let window = points
                    .filter { $0.date >= windowStart && $0.date <= point.date }
                    .map(\.value)
                    .sorted()
                guard window.count >= 2 else { continue }
                let middle = window.count / 2
                let value = window.count % 2 == 1
                    ? window[middle]
                    : (window[middle - 1] + window[middle]) / 2
                result.append(TrendPoint(date: point.date, value: value, segment: segment))
            }
        }
        return result.sorted { $0.date < $1.date }
    }
}

/// M2's daily estimate. Every number is deliberately explainable and is
/// labelled as an estimate, never as a diagnosis or a readiness verdict.
struct BodyBatteryRideWindow: Equatable {
    let start: Date
    let end: Date
    let tss: Double
}

struct RecoveryAssessment: Equatable {
    var hrvRecentMedian: Double?
    var hrvBaselineMedian: Double?
    var hrvRatio: Double?
    var hrvRecentDays: Int = 0
    var hrvBaselineDays: Int = 0
    var hrvPosition: MetricPosition = .insufficient
    var hrvBaselineLow: Double?
    var hrvBaselineHigh: Double?
    var hrvBelowBaselineStreak: Int = 0

    var restingHR: Double?
    var restingHRDate: Date?
    var restingHRBaseline: Double?
    var restingHRDelta: Double?
    var restingHRBaselineDays: Int = 0
    var restingHRPosition: MetricPosition = .insufficient

    var lastNightSleepSeconds: Double?
    var wakeTime: Date?
    var sleepReferenceHours: Double = 8

    var stepsToday: Double?
    var checkIn: DailyCheckIn?
    var subjectiveScore: Double?
    var loadLast24hTSS: Double = 0
    var load7dTSS: Double = 0
    var todayLoadTSS: Double = 0
    var loadPenalty: Double = 0

    var recoveryScore: Int?
    var recoveryLabel: String = "待积累"
    var guidance: String = "连续记录几天的 HRV、睡眠和晨间感受后，Inra 会给出更贴近你的恢复估算。"
    var confidence: RecoveryConfidence = .insufficient
    var factors: [RecoveryFactor] = []
    var missingInputs: [String] = []

    var fatigueScore: Int?
    var fatigueLabel: String = "待观察"
    var fatigueSubjectiveComponent: Double?
    var fatigueLoadComponent: Double?
    var fatigueHRVDropComponent: Double?

    var bodyBatteryMorning: Int?
    var bodyBatteryCurrent: Int?
    /// Last trusted value before 00:00, used to keep the estimate continuous
    /// after midnight until a new morning/wake reading exists.
    var bodyBatteryMidnightAnchor: Int?
    var bodyBatteryMidnightAnchorDay: Date?
    var batteryAwakeHours: Double?
    var batterySteps: Double?
    var batteryTodayTSS: Double = 0
    var batteryHourlySteps: [HealthStepBucket] = []
    var batteryRideWindows: [BodyBatteryRideWindow] = []

    var hrvWindowStart: Date?
    var hrvBaselineWindowEnd: Date?
    var computedAt: Date = Date()

    static let empty = RecoveryAssessment()
}

extension RecoveryAssessment {

    /// The personal usual range for the smoothed HRV trend. It is the central
    /// 80% (P10–P90) of the preceding 60 days' seven-day rolling medians.
    var hrvBaselineRange: ClosedRange<Double>? {
        guard let hrvBaselineLow, let hrvBaselineHigh, hrvBaselineHigh > hrvBaselineLow else {
            return nil
        }
        return hrvBaselineLow...hrvBaselineHigh
    }

    /// A modelled day curve for the experimental Body Battery v0 estimate.
    ///
    /// v0 stores only the morning start and the current value. For the summary
    /// trend card we fill the shape between them: an overnight recharge toward
    /// the morning value, then the awake decline that ends at the current value.
    /// These points are derived estimates, not measured battery samples.
    var bodyBatteryTimeline: [TrendPoint] {
        guard let current = bodyBatteryCurrent else { return [] }

        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: computedAt)
        let end = computedAt
        guard end > dayStart else { return [] }

        // Just after midnight the last sleep record still belongs to
        // yesterday. Never clamp yesterday's wake time to today's 00:00 and
        // reuse yesterday's morning value: that creates a fake high plateau
        // followed by a cliff to the real current value. Keep the line
        // continuous from the last value before midnight instead.
        if let wakeTime, wakeTime < dayStart {
            let anchor = bodyBatteryMidnightAnchor ?? current
            return BodyBatteryTimelineContinuation.samples(
                dayStart: dayStart,
                now: end,
                startValue: anchor,
                endValue: current,
                calendar: calendar
            ).map { TrendPoint(date: $0.date, value: $0.value, segment: 0) }
        }

        guard let morning = bodyBatteryMorning,
              let wakeTime else { return [] }
        let wake = min(max(wakeTime, dayStart), end)
        let nightLow = max(5, min(morning, Int((Double(morning) * 0.57).rounded())))
        var points: [TrendPoint] = []

        func append(_ date: Date, _ value: Double) {
            guard points.last?.date != date else { return }
            points.append(TrendPoint(date: date, value: value, segment: 0))
        }

        // Overnight recharge: midnight low → morning start.
        if wake > dayStart {
            let nightSpan = wake.timeIntervalSince(dayStart)
            var date = dayStart
            while date < wake {
                let progress = min(max(date.timeIntervalSince(dayStart) / nightSpan, 0), 1)
                let eased = progress * progress * (3 - 2 * progress)
                let value = Double(nightLow) + Double(morning - nightLow) * eased
                append(date, value)
                date = calendar.date(byAdding: .minute, value: 30, to: date) ?? date.addingTimeInterval(1800)
            }
        }
        append(wake, Double(morning))

        // Awake decline is settled by time buckets: awake base grows with
        // elapsed time, steps are consumed in their own hour, and a ride's TSS
        // drains only during that ride. A later ride therefore cannot change
        // the earlier points of the day.
        let awakeSpan = end.timeIntervalSince(wake)
        guard awakeSpan > 0 else { return points }
        let rawBase = awakeSpan / 3600 * 2.0
        let steps = max(0, batterySteps ?? 0)
        let rawSteps = steps * 0.002
        let rawTraining = max(0, batteryTodayTSS) * 0.2
        let wakeHourStart = calendar.dateInterval(of: .hour, for: wake)?.start ?? wake
        let stepBuckets = batteryHourlySteps.filter {
            $0.hourStart >= wakeHourStart && $0.hourStart < end && $0.count > 0
        }
        let bucketSteps = stepBuckets.reduce(0.0) { $0 + max(0, $1.count) }
        let bucketScale = bucketSteps > 0 ? steps / bucketSteps : 0
        let rideWeight = batteryRideWindows.reduce(0.0) { $0 + max(0, $1.tss) }

        func drain(at time: Date) -> Double {
            let elapsed = max(0, min(time, end).timeIntervalSince(wake))
            var total = rawBase * elapsed / awakeSpan
            if bucketSteps > 0 {
                for bucket in stepBuckets {
                    let fraction = min(max(time.timeIntervalSince(bucket.hourStart) / 3600, 0), 1)
                    total += bucket.count * bucketScale * fraction * 0.002
                }
            } else if awakeSpan > 0 {
                total += rawSteps * elapsed / awakeSpan
            }
            if rawTraining > 0, rideWeight > 0 {
                for window in batteryRideWindows {
                    let span = max(window.end.timeIntervalSince(window.start), 1)
                    let overlap = max(0, min(time, window.end).timeIntervalSince(window.start))
                    total += rawTraining * (max(0, window.tss) / rideWeight) * min(overlap / span, 1)
                }
            }
            return total
        }

        func value(at time: Date) -> Double {
            max(5, Double(morning) - min(55, drain(at: time)))
        }

        var date = wake
        while true {
            guard let next = calendar.date(byAdding: .minute, value: 30, to: date),
                  next < end else { break }
            append(next, value(at: next))
            date = next
        }
        // Keep the last point exact even when hourly steps are missing or an
        // older cached snapshot has no buckets at all.
        append(end, Double(current))
        return points
    }

    /// Forecast tail for the experimental Body Battery v0 estimate.
    ///
    /// The observed/model-backed portion ends at `computedAt`. Beyond that we
    /// extrapolate at the same average drain rate that took the battery from
    /// its morning start to its current value, down to a floor of 5 points.
    /// This is a projection, not measured data.
    var bodyBatteryForecast: [TrendPoint] {
        guard let current = bodyBatteryCurrent else { return [] }
        let calendar = Calendar.current
        let now = computedAt
        let dayStart = calendar.startOfDay(for: now)
        guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart),
              now < dayEnd else { return [] }

        // Forecast at the normal awake burn rate instead of the whole-day
        // average. Otherwise a hard afternoon ride would make the rest of the
        // evening look like it is draining as fast as the ride.
        let rate = 2.0

        var points: [TrendPoint] = [TrendPoint(date: now, value: Double(current), segment: 0)]
        var date = now
        while true {
            guard let next = calendar.date(byAdding: .minute, value: 30, to: date),
                  next < dayEnd else { break }
            let elapsed = next.timeIntervalSince(now) / 3600.0
            let value = max(5.0, Double(current) - rate * elapsed)
            points.append(TrendPoint(date: next, value: value, segment: 0))
            date = next
        }
        let valueAtEnd = max(5.0, Double(current) - rate * dayEnd.timeIntervalSince(now) / 3600.0)
        if points.last?.date != dayEnd {
            points.append(TrendPoint(date: dayEnd, value: valueAtEnd, segment: 0))
        }
        return points
    }
}

enum RecoveryEngine {
    static let hrvWeight = 0.40
    static let rhrWeight = 0.20
    static let sleepWeight = 0.25
    static let subjectiveWeight = 0.15
    static let minimumBaselineDays = 14

    static func assess(
        hrvSamples: [StoredHealthSample],
        rhrSamples: [StoredHealthSample],
        sleepSamples: [StoredHealthSample],
        rides: [RideSummary],
        checkIn: DailyCheckIn?,
        stepsToday: Double?,
        hourlySteps: [HealthStepBucket] = [],
        now: Date = Date()
    ) -> RecoveryAssessment {
        var assessment = RecoveryAssessment()
        assessment.computedAt = now
        assessment.stepsToday = stepsToday
        assessment.batteryHourlySteps = hourlySteps
        assessment.checkIn = checkIn
        assessment.subjectiveScore = checkIn?.subjectiveScore

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let recentStart = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        let baselineStart = calendar.date(byAdding: .day, value: -60, to: recentStart) ?? recentStart
        assessment.hrvWindowStart = recentStart
        assessment.hrvBaselineWindowEnd = recentStart

        // MARK: HRV: median of daily medians

        let hrvRecent = dailyMedians(hrvSamples, from: recentStart, to: now.addingTimeInterval(1), calendar: calendar)
        let hrvBaseline = dailyMedians(hrvSamples, from: baselineStart, to: recentStart, calendar: calendar)
        assessment.hrvRecentDays = hrvRecent.count
        assessment.hrvBaselineDays = hrvBaseline.count
        assessment.hrvRecentMedian = median(Array(hrvRecent.values))
        assessment.hrvBaselineMedian = median(Array(hrvBaseline.values))

        // The personal usual range uses the same seven-day rolling median that
        // the HRV chart draws. P10–P90 of the preceding 60 days keeps the band
        // from being defined by a couple of unusually high or low nights.
        if assessment.hrvBaselineDays >= minimumBaselineDays {
            let rollingStart = calendar.date(byAdding: .day, value: -6, to: baselineStart) ?? baselineStart
            let dailyForRolling = dailyMedians(
                hrvSamples,
                from: rollingStart,
                to: now.addingTimeInterval(1),
                calendar: calendar
            )
            let rollout = RecoveryTrendData(hrv: segmented(dailyForRolling.map { ($0.key, $0.value) }))
            let rolling = rollout.hrvRollingMedian
            let baselineRolling = rolling
                .filter { $0.date >= baselineStart && $0.date < recentStart }
                .map(\.value)

            if baselineRolling.count >= minimumBaselineDays,
               let low = percentile(baselineRolling, 0.10),
               let high = percentile(baselineRolling, 0.90),
               high > low {
                assessment.hrvBaselineLow = low
                assessment.hrvBaselineHigh = high

                let recentRolling = rolling
                    .filter { $0.date >= recentStart }
                    .sorted { $0.date < $1.date }
                var streak = 0
                var nextDate: Date?
                for point in recentRolling.reversed() {
                    guard point.value < low else { break }
                    if let nextDate {
                        let gap = calendar.dateComponents(
                            [.day],
                            from: calendar.startOfDay(for: point.date),
                            to: calendar.startOfDay(for: nextDate)
                        ).day ?? 0
                        if gap != 1 { break }
                    }
                    streak += 1
                    nextDate = point.date
                }
                assessment.hrvBelowBaselineStreak = streak
            }
        }

        if let recent = assessment.hrvRecentMedian,
           let baseline = assessment.hrvBaselineMedian,
           baseline > 0 {
            let ratio = recent / baseline
            assessment.hrvRatio = ratio
            if assessment.hrvBaselineDays >= minimumBaselineDays, assessment.hrvRecentDays >= 2 {
                if ratio < 0.85 {
                    assessment.hrvPosition = .below
                } else if ratio > 1.10 {
                    assessment.hrvPosition = .above
                } else {
                    assessment.hrvPosition = .near
                }
            }
        }

        // MARK: Resting heart rate

        let recentRHR = rhrSamples
            .filter { $0.startAt >= recentStart && $0.startAt <= now }
            .sorted { $0.startAt < $1.startAt }
        if let latest = recentRHR.last {
            assessment.restingHR = latest.value
            assessment.restingHRDate = latest.startAt
        }
        let rhrDaily = dailyMedians(rhrSamples, from: baselineStart, to: recentStart, calendar: calendar)
        assessment.restingHRBaselineDays = rhrDaily.count
        assessment.restingHRBaseline = median(Array(rhrDaily.values))
        if let latest = assessment.restingHR, let baseline = assessment.restingHRBaseline {
            let delta = latest - baseline
            assessment.restingHRDelta = delta
            if assessment.restingHRBaselineDays >= minimumBaselineDays {
                if delta > 2.0 {
                    assessment.restingHRPosition = .above
                } else if delta < -2.0 {
                    assessment.restingHRPosition = .below
                } else {
                    assessment.restingHRPosition = .near
                }
            }
        }

        // MARK: Last night's sleep

        if let sleep = mostRecentSleep(
            samples: sleepSamples,
            now: now,
            calendar: calendar
        ) {
            assessment.lastNightSleepSeconds = sleep.seconds
            assessment.wakeTime = sleep.wakeTime
        }

        // MARK: Recent training load (only from already-synced iGPSPORT rides)

        let cutoff24 = now.addingTimeInterval(-24 * 3600)
        assessment.loadLast24hTSS = rides.reduce(0) { partial, ride in
            guard let tss = ride.tss, let start = ride.startAt, start >= cutoff24, start <= now else {
                return partial
            }
            return partial + tss
        }
        assessment.todayLoadTSS = rides.reduce(0) { partial, ride in
            guard let tss = ride.tss, let start = ride.startAt, start >= today, start <= now else {
                return partial
            }
            return partial + tss
        }
        let cutoff7d = now.addingTimeInterval(-7 * 86_400)
        assessment.load7dTSS = rides.reduce(0) { partial, ride in
            guard let tss = ride.tss, let start = ride.startAt, start >= cutoff7d, start <= now else {
                return partial
            }
            return partial + tss
        }
        assessment.loadPenalty = min(assessment.loadLast24hTSS / 120.0, 1.0) * 8.0

        // MARK: Fatigue estimate (higher = more tired)

        assessment.fatigueSubjectiveComponent = checkIn.map { clamp(Double($0.fatigue - 1) / 4.0, lower: 0, upper: 1) }
        assessment.fatigueLoadComponent = clamp(assessment.loadLast24hTSS / 150.0, lower: 0, upper: 1)
        if let ratio = assessment.hrvRatio, assessment.hrvPosition != .insufficient {
            assessment.fatigueHRVDropComponent = clamp((1.0 - ratio) / 0.25, lower: 0, upper: 1)
        }
        var fatigueWeighted = 0.0
        var fatigueCoverage = 0.0
        if let value = assessment.fatigueSubjectiveComponent {
            fatigueWeighted += value * 0.50
            fatigueCoverage += 0.50
        }
        if let value = assessment.fatigueLoadComponent {
            fatigueWeighted += value * 0.30
            fatigueCoverage += 0.30
        }
        if let value = assessment.fatigueHRVDropComponent {
            fatigueWeighted += value * 0.20
            fatigueCoverage += 0.20
        }
        if fatigueCoverage >= 0.50 {
            let score = Int(clamp(fatigueWeighted / fatigueCoverage * 100.0, lower: 0, upper: 100).rounded())
            assessment.fatigueScore = score
            if score >= 70 {
                assessment.fatigueLabel = "较高"
            } else if score >= 50 {
                assessment.fatigueLabel = "偏高"
            } else if score >= 25 {
                assessment.fatigueLabel = "一般"
            } else {
                assessment.fatigueLabel = "较轻"
            }
        }

        // MARK: Factors

        var factors: [RecoveryFactor] = []

        if let recent = assessment.hrvRecentMedian,
           let baseline = assessment.hrvBaselineMedian,
           let ratio = assessment.hrvRatio,
           assessment.hrvBaselineDays >= minimumBaselineDays,
           assessment.hrvRecentDays >= 2 {
            let score = clamp((ratio - 0.75) / 0.5, lower: 0, upper: 1)
            let percent = (ratio - 1) * 100
            factors.append(
                RecoveryFactor(
                    id: "hrv",
                    name: "HRV 水平",
                    weight: hrvWeight,
                    score: score,
                    valueText: "近 7 天 \(oneDecimal(recent)) ms · 60 天基线 \(oneDecimal(baseline)) ms（\(signedPercent(percent))）",
                    detail: "最近 7 天中有 \(assessment.hrvRecentDays) 天有效；基线取自此前 60 天里 \(assessment.hrvBaselineDays) 个有效日。两者都先用每日中位数，再取中位数。"
                )
            )
        } else {
            factors.append(
                RecoveryFactor(
                    id: "hrv",
                    name: "HRV 水平",
                    weight: hrvWeight,
                    score: nil,
                    valueText: hrvUnavailableText(assessment),
                    detail: "基线需要至少 14 个有效日，近 7 天至少需要 2 个有效日；不足时不会用默认值硬算。"
                )
            )
        }

        if let latest = assessment.restingHR,
           let baseline = assessment.restingHRBaseline,
           let delta = assessment.restingHRDelta,
           assessment.restingHRBaselineDays >= minimumBaselineDays {
            let score = clamp(0.75 - delta * 0.06, lower: 0.10, upper: 1.0)
            factors.append(
                RecoveryFactor(
                    id: "rhr",
                    name: "静息心率",
                    weight: rhrWeight,
                    score: score,
                    valueText: "最近 \(whole(latest)) 次/分 · 基线 \(whole(baseline)) 次/分（\(signedDecimal(delta))）",
                    detail: "基线是此前 60 天里 \(assessment.restingHRBaselineDays) 个有效日的中位数。比基线越高，恢复评分越低。"
                )
            )
        } else {
            factors.append(
                RecoveryFactor(
                    id: "rhr",
                    name: "静息心率",
                    weight: rhrWeight,
                    score: nil,
                    valueText: rhrUnavailableText(assessment),
                    detail: "需要近 7 天的静息心率，以及此前 60 天里至少 14 个有效日。"
                )
            )
        }

        let sleepNormalized: Double?
        if let seconds = assessment.lastNightSleepSeconds, seconds > 0 {
            let normalized = clamp(seconds / (assessment.sleepReferenceHours * 3600), lower: 0.25, upper: 1.0)
            sleepNormalized = normalized
            factors.append(
                RecoveryFactor(
                    id: "sleep",
                    name: "昨夜睡眠",
                    weight: sleepWeight,
                    score: normalized,
                    valueText: "\(InraFormat.duration(seconds)) · 按 8 小时参考",
                    detail: "只累计核心、深睡、REM 和未分类睡眠；中途清醒和仅卧床不计。这里的 8 小时是参考时长，不是你的个人目标。"
                )
            )
        } else {
            sleepNormalized = nil
            factors.append(
                RecoveryFactor(
                    id: "sleep",
                    name: "昨夜睡眠",
                    weight: sleepWeight,
                    score: nil,
                    valueText: "还没有昨夜睡眠数据",
                    detail: "需要 Apple Watch 写入的睡眠阶段样本。没有就不参与评分，也不会用默认睡眠时长代替。"
                )
            )
        }

        if let checkIn {
            factors.append(
                RecoveryFactor(
                    id: "subjective",
                    name: "晨间感受",
                    weight: subjectiveWeight,
                    score: clamp(checkIn.subjectiveScore, lower: 0, upper: 1),
                    valueText: "精力 \(checkIn.energy) · 疲劳 \(checkIn.fatigue) · 酸痛 \(checkIn.soreness) · 压力 \(checkIn.stress)（1–5）",
                    detail: "精力越高越好；疲劳、酸痛、压力越低越好。它们只来自你的手动打卡，Inra 不猜测你的感受。"
                )
            )
        } else {
            factors.append(
                RecoveryFactor(
                    id: "subjective",
                    name: "晨间感受",
                    weight: subjectiveWeight,
                    score: nil,
                    valueText: "今天还没有打卡",
                    detail: "打卡可以跳过，但这一项会缺失，从而降低本次估算的覆盖度。"
                )
            )
        }

        assessment.factors = factors
        assessment.missingInputs = factors.filter { $0.score == nil }.map(\.name)

        let available = factors.filter { $0.score != nil }
        let coverage = available.reduce(0) { $0 + $1.weight }

        if coverage < 0.40 {
            assessment.recoveryScore = nil
            assessment.recoveryLabel = "待积累"
            assessment.confidence = .insufficient
            assessment.guidance = "现在输入还不够：需要至少两组有效信号，才能给出恢复估算。HRV 基线尤其需要时间，先继续记录就好。"
        } else {
            let weighted = available.reduce(0.0) { $0 + ($1.score ?? 0) * $1.weight } / coverage
            let rawScore = weighted * 100.0 - assessment.loadPenalty
            let score = Int(clamp(rawScore, lower: 0, upper: 100).rounded())
            assessment.recoveryScore = score

            if score >= 80 {
                assessment.recoveryLabel = "较充足"
            } else if score >= 60 {
                assessment.recoveryLabel = "平衡"
            } else if score >= 40 {
                assessment.recoveryLabel = "偏低"
            } else {
                assessment.recoveryLabel = "较低"
            }

            if coverage >= 0.90, assessment.hrvBaselineDays >= 42 {
                assessment.confidence = .high
            } else if coverage >= 0.70, assessment.hrvBaselineDays >= minimumBaselineDays {
                assessment.confidence = .medium
            } else {
                assessment.confidence = .low
            }

            let prefix = assessment.confidence == .low ? "目前数据还不完整，这是初步估算：" : ""
            if assessment.hrvPosition == .below, assessment.restingHRPosition == .above {
                assessment.guidance = "HRV 低于个人基线，静息心率也偏高：恢复可能偏低，今天可考虑降低强度或安排轻松活动。这是对身体信号的描述，不是疾病判断。"
            } else if score >= 80 {
                assessment.guidance = prefix + "恢复看起来较充足，可以按原计划推进；仍然以你今天的实际感受为准。"
            } else if score >= 60 {
                assessment.guidance = prefix + "恢复大致平衡，可以正常安排活动，强度上留意自己的感受。"
            } else if score >= 40 {
                assessment.guidance = prefix + "恢复可能偏低，可以考虑降低强度或缩短时长。"
            } else {
                assessment.guidance = prefix + "恢复信号偏低，今天优先轻松活动或休息。"
            }
        }

        // MARK: Body Battery v0

        if let score = assessment.recoveryScore,
           let sleep = assessment.lastNightSleepSeconds,
           let sleepNormalized,
           let wakeTime = assessment.wakeTime {
            let morning = Int(
                clamp(
                    0.65 * Double(score) + 0.35 * sleepNormalized * 100.0,
                    lower: 5,
                    upper: 95
                ).rounded()
            )
            let awakeHours = clamp(now.timeIntervalSince(wakeTime) / 3600.0, lower: 0, upper: 18)
            let steps = max(0, stepsToday ?? 0)
            let drain = min(55, awakeHours * 2.0 + steps * 0.002 + assessment.todayLoadTSS * 0.2)
            let current = max(5, Int((Double(morning) - drain).rounded()))

            assessment.bodyBatteryMorning = morning
            assessment.bodyBatteryCurrent = current
            assessment.batteryAwakeHours = awakeHours
            assessment.batterySteps = steps
            assessment.batteryTodayTSS = assessment.todayLoadTSS
            let rideStart = calendar.startOfDay(for: now)
            assessment.batteryRideWindows = rides.compactMap { ride in
                guard let start = ride.startAt,
                      start >= rideStart,
                      start <= now,
                      let duration = ride.durationSec,
                      duration > 0,
                      let tss = ride.tss,
                      tss > 0 else { return nil }
                return BodyBatteryRideWindow(
                    start: start,
                    end: start.addingTimeInterval(duration),
                    tss: tss
                )
            }
        }

        return assessment
    }

    static func trends(
        hrvSamples: [StoredHealthSample],
        rhrSamples: [StoredHealthSample],
        sleepSamples: [StoredHealthSample],
        now: Date = Date()
    ) -> RecoveryTrendData {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -89, to: today) ?? today
        var data = RecoveryTrendData()

        let hrvDaily = dailyMedians(hrvSamples, from: start, to: now.addingTimeInterval(1), calendar: calendar)
        data.hrv = segmented(hrvDaily.map { ($0.key, $0.value) })

        let rhrDaily = dailyMedians(rhrSamples, from: start, to: now.addingTimeInterval(1), calendar: calendar)
        data.restingHR = segmented(rhrDaily.map { ($0.key, $0.value) })

        var sleepPoints: [(Date, Double)] = []
        for offset in -89...0 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let noon = calendar.date(byAdding: .hour, value: 12, to: day) ?? day.addingTimeInterval(43_200)
            if let sleep = sleepForNight(samples: sleepSamples, day: day, cutoff: min(noon, now), calendar: calendar) {
                sleepPoints.append((day, sleep.seconds / 3600.0))
            }
        }
        data.sleepHours = segmented(sleepPoints)
        return data
    }

    // MARK: Helpers

    private static func dailyMedians(
        _ samples: [StoredHealthSample],
        from start: Date,
        to end: Date,
        calendar: Calendar
    ) -> [Date: Double] {
        var buckets: [Date: [Double]] = [:]
        for sample in samples where sample.startAt >= start && sample.startAt < end {
            let day = calendar.startOfDay(for: sample.startAt)
            buckets[day, default: []].append(sample.value)
        }
        var result: [Date: Double] = [:]
        for (day, values) in buckets {
            if let value = median(values) { result[day] = value }
        }
        return result
    }

    private static func sleepForNight(
        samples: [StoredHealthSample],
        day: Date,
        cutoff: Date,
        calendar: Calendar
    ) -> (seconds: Double, wakeTime: Date?)? {
        let dayStart = calendar.startOfDay(for: day)
        guard let windowStart = calendar.date(byAdding: .hour, value: -6, to: dayStart),
              let noon = calendar.date(byAdding: .hour, value: 12, to: dayStart) else { return nil }
        let windowEnd = min(cutoff, noon)
        guard windowEnd > windowStart else { return nil }

        let asleepValues: Set<Int> = [1, 3, 4, 5, 6]
        var intervals: [(start: Date, end: Date)] = []
        for sample in samples {
            guard asleepValues.contains(Int(sample.value.rounded())),
                  sample.endAt > windowStart, sample.startAt < windowEnd else { continue }
            let start = max(sample.startAt, windowStart)
            let end = min(sample.endAt, windowEnd)
            if end > start { intervals.append((start, end)) }
        }
        guard !intervals.isEmpty else { return nil }
        intervals.sort { $0.start < $1.start }
        var merged: [(start: Date, end: Date)] = []
        for interval in intervals {
            if let last = merged.last, interval.start <= last.end {
                merged[merged.count - 1].end = max(last.end, interval.end)
            } else {
                merged.append(interval)
            }
        }
        let total = merged.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        guard total > 0 else { return nil }
        return (total, merged.last?.end)
    }

    /// The summary always describes the most recent sleep, not "a sleep that
    /// happened after today's midnight". Just after 00:00 the previous day's
    /// sleep is still the correct headline and keeps the body battery alive.
    private static func mostRecentSleep(
        samples: [StoredHealthSample],
        now: Date,
        calendar: Calendar
    ) -> (seconds: Double, wakeTime: Date?)? {
        let today = calendar.startOfDay(for: now)
        for offset in 0...2 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            if let sleep = sleepForNight(samples: samples, day: day, cutoff: now, calendar: calendar) {
                return sleep
            }
        }
        return nil
    }

    private static func segmented(_ values: [(Date, Double)]) -> [TrendPoint] {
        let sorted = values.sorted { $0.0 < $1.0 }
        var result: [TrendPoint] = []
        var segment = 0
        var previous: Date?
        for (date, value) in sorted {
            if let previous, date.timeIntervalSince(previous) > 36 * 3600 {
                segment += 1
            }
            result.append(TrendPoint(date: date, value: value, segment: segment))
            previous = date
        }
        return result
    }

    private static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let count = sorted.count
        if count % 2 == 1 { return sorted[count / 2] }
        return (sorted[count / 2 - 1] + sorted[count / 2]) / 2.0
    }

    private static func percentile(_ values: [Double], _ fraction: Double) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let position = Double(sorted.count - 1) * min(max(fraction, 0), 1)
        let lower = Int(position.rounded(.down))
        let upper = min(lower + 1, sorted.count - 1)
        let weight = position - Double(lower)
        return sorted[lower] + (sorted[upper] - sorted[lower]) * weight
    }

    private static func clamp(_ value: Double, lower: Double, upper: Double) -> Double {
        min(max(value, lower), upper)
    }

    private static func hrvUnavailableText(_ assessment: RecoveryAssessment) -> String {
        if assessment.hrvRecentMedian == nil { return "近 7 天还没有 HRV 样本" }
        if assessment.hrvBaselineDays < minimumBaselineDays {
            return "HRV 基线还在积累：目前 \(assessment.hrvBaselineDays) 个有效日，至少需要 14 天"
        }
        return "近 7 天有效天数不足（\(assessment.hrvRecentDays) 天）"
    }

    private static func rhrUnavailableText(_ assessment: RecoveryAssessment) -> String {
        if assessment.restingHR == nil { return "近 7 天还没有静息心率样本" }
        if assessment.restingHRBaselineDays < minimumBaselineDays {
            return "静息心率基线还在积累：目前 \(assessment.restingHRBaselineDays) 个有效日"
        }
        return "静息心率基线数据不足"
    }

    private static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    private static func whole(_ value: Double) -> String {
        String(format: "%.0f", value)
    }

    private static func signedPercent(_ value: Double) -> String {
        String(format: "%+.0f%%", value)
    }

    private static func signedDecimal(_ value: Double) -> String {
        String(format: "%+.1f bpm", value)
    }
}
