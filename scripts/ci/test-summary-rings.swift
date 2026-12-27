import Foundation

// Pure CI checks for the approved summary-ring semantics.
// Build: swiftc Inra/SummaryRingModel.swift scripts/ci/test-summary-rings.swift

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

func approx(_ lhs: Double?, _ rhs: Double, _ message: String, tolerance: Double = 0.000_001) {
    guard let lhs else {
        fputs("FAIL nil: \(message)\n", stderr)
        exit(1)
    }
    require(abs(lhs - rhs) <= tolerance, "\(message): got \(lhs), expected \(rhs)")
}

@main
struct SummaryRingTests {
    static func main() {
        recoveryBands()
        formBands()
        referenceStatistic()
        referenceDirectionAndClamping()
        referenceMissingRules()
        levelProgress()
        print("Summary ring model tests passed")
    }

    static func recoveryBands() {
        let nilScore = SummaryStatusRingModel.recovery(score: nil)
        require(nilScore.valueFraction == nil, "missing recovery has no marker")
        require(nilScore.statusLabel == "待积累", "missing recovery label")
        require(nilScore.bands.map(\.color) == [.red, .orange, .yellow, .green], "recovery palette")
        require(nilScore.bands.map(\.label) == ["较低", "偏低", "平衡", "较充足"], "recovery labels")
        for (left, right) in zip(nilScore.bands, nilScore.bands.dropFirst()) {
            approx(left.upperFraction, right.lowerFraction, "recovery bands contiguous")
        }
        approx(nilScore.bands.first?.lowerFraction, 0, "recovery starts at zero")
        approx(nilScore.bands.last?.upperFraction, 1, "recovery ends at 100")

        let cases: [(Int, String, SummaryRingColorRole)] = [
            (0, "较低", .red),
            (39, "较低", .red),
            (40, "偏低", .orange),
            (59, "偏低", .orange),
            (60, "平衡", .yellow),
            (79, "平衡", .yellow),
            (80, "较充足", .green),
            (100, "较充足", .green),
        ]
        for (score, label, role) in cases {
            let ring = SummaryStatusRingModel.recovery(score: score)
            require(ring.statusLabel == label, "recovery \(score) label: got \(ring.statusLabel)")
            approx(ring.valueFraction, Double(score) / 100.0, "recovery fraction \(score)")
            let f = ring.valueFraction!
            let band = ring.bands.first { f >= $0.lowerFraction && f <= $0.upperFraction }
            require(band?.color == role, "recovery \(score) falls in the expected band")
            require(band?.label == label, "recovery \(score) marker band agrees with status label")
        }
        require(SummaryStatusRingModel.recovery(score: 101).valueFraction == nil, "score >100 invalid")
        require(SummaryStatusRingModel.recovery(score: -1).valueFraction == nil, "score <0 invalid")
    }

    static func formBands() {
        let missing = SummaryStatusRingModel.form(value: 12, ready: false, isPercent: false)
        require(missing.valueFraction == nil, "not ready hides marker")
        require(missing.statusLabel == "数据积累中", "not ready label")
        require(missing.bands.map(\.color) == [.red, .green, .gray, .blue, .yellow], "form five colours")
        require(missing.bands.map(\.label) == ["负荷偏高", "适宜", "平衡", "有余力", "减量期"], "form labels")
        approx(missing.bands.first?.lowerFraction, 0, "form starts at domain low")
        approx(missing.bands.last?.upperFraction, 1, "form ends at domain high")
        for (left, right) in zip(missing.bands, missing.bands.dropFirst()) {
            approx(left.upperFraction, right.lowerFraction, "form bands contiguous")
        }

        let absolute = SummaryStatusRingModel.form(value: -9, ready: true, isPercent: false)
        require(absolute.statusLabel == "平衡", "-9 absolute is balance")
        approx(absolute.valueFraction, (-9 + 50) / 100, "-9 absolute maps on existing -50...50 domain")

        let cases: [(Double, String)] = [
            (-50, "负荷偏高"),
            (-30.01, "负荷偏高"),
            (-30, "适宜"),
            (-10.01, "适宜"),
            (-10, "平衡"),
            (4.99, "平衡"),
            (5, "有余力"),
            (24.99, "有余力"),
            (25, "减量期"),
            (50, "减量期"),
        ]
        for (value, label) in cases {
            let ring = SummaryStatusRingModel.form(value: value, ready: true, isPercent: false)
            require(ring.statusLabel == label, "form \(value) label: got \(ring.statusLabel)")
        }
        require(SummaryStatusRingModel.form(value: -80, ready: true, isPercent: false).valueFraction == 0, "below domain pinned low")
        require(SummaryStatusRingModel.form(value: 99, ready: true, isPercent: false).valueFraction == 1, "above domain pinned high")
        approx(
            SummaryStatusRingModel.form(value: -9, ready: true, isPercent: true).valueFraction,
            (-9 + 100) / 200,
            "percentage form keeps existing -100...100 domain"
        )
        require(SummaryStatusRingModel.form(value: .nan, ready: true, isPercent: false).valueFraction == nil, "NaN invalid")
    }

    static func referenceStatistic() {
        approx(SummaryReferenceStatistic.median([48, 49, 51, 50, 52, 53, 49]), 50, "seven-day median")
        approx(SummaryReferenceStatistic.median([1, 3]), 2, "even median averages middle two")
        approx(SummaryReferenceStatistic.mean([54, 55, 56, 55, 54, 55, 55]), 54.857_142_857, "RHR mean", tolerance: 0.000_001)
        let valid = SummaryReferenceStatistic.validValues([54, .nan, 0, -1, .infinity, 56])
        require(valid == [54, 56], "mean/median ignore missing, non-positive and non-finite days")
        require(SummaryReferenceStatistic.mean([.nan, 0]) == nil, "no valid mean")
        require(SummaryReferenceStatistic.median([]) == nil, "no valid median")
    }

    static func referenceDirectionAndClamping() {
        let rhr = SummaryReferenceRingModel.make(current: 60, reference: 55, validDays: 7, spanFraction: 0.12)
        require(rhr != nil, "valid RHR reference")
        require(rhr?.direction == .above, "higher RHR is above reference")
        approx(rhr?.delta, 5, "RHR delta")
        approx(rhr?.normalizedDeviation, 5 / (55 * 0.12), "RHR deviation", tolerance: 0.000_001)

        let hrv = SummaryReferenceRingModel.make(current: 49, reference: 50, validDays: 7, spanFraction: 0.15)
        require(hrv?.direction == .below, "lower HRV is below reference")
        approx(hrv?.normalizedDeviation, -1 / (50 * 0.15), "HRV deviation", tolerance: 0.000_001)

        let equal = SummaryReferenceRingModel.make(current: 7.2, reference: 7.2, validDays: 4, spanFraction: 0.15)
        require(equal?.direction == .equal, "equal readings")
        approx(equal?.normalizedDeviation, 0, "equal has no deviation")

        let extremeHigh = SummaryReferenceRingModel.make(current: 100, reference: 50, validDays: 7, spanFraction: 0.15)
        approx(extremeHigh?.normalizedDeviation, 0.985, "outlier pins high inside arc")
        let extremeLow = SummaryReferenceRingModel.make(current: 1, reference: 50, validDays: 7, spanFraction: 0.15)
        approx(extremeLow?.normalizedDeviation, -0.985, "outlier pins low inside arc")
    }

    static func referenceMissingRules() {
        require(SummaryReferenceRingModel.minimumValidDays == 3, "three valid days minimum")
        require(
            SummaryReferenceRingModel.make(current: 60, reference: 55, validDays: 2, spanFraction: 0.12) == nil,
            "two valid days are not enough for a reference ring"
        )
        require(
            SummaryReferenceRingModel.make(current: 60, reference: 55, validDays: 3, spanFraction: 0.12) != nil,
            "three valid days can compare"
        )
        require(SummaryReferenceRingModel.make(current: nil, reference: 55, validDays: 7, spanFraction: 0.12) == nil, "no current")
        require(SummaryReferenceRingModel.make(current: 60, reference: nil, validDays: 7, spanFraction: 0.12) == nil, "no reference")
        require(SummaryReferenceRingModel.make(current: 60, reference: 0, validDays: 7, spanFraction: 0.12) == nil, "zero reference invalid")
        require(SummaryReferenceRingModel.make(current: 60, reference: 55, validDays: 7, spanFraction: 0) == nil, "zero span invalid")
        require(SummaryReferenceRingModel.make(current: .nan, reference: 55, validDays: 7, spanFraction: 0.12) == nil, "NaN current invalid")
    }

    static func levelProgress() {
        approx(SummaryLevelRingModel(progress: 0.68).progress, 0.68, "normal level progress")
        approx(SummaryLevelRingModel(progress: -0.5).progress, 0, "level floors at zero")
        approx(SummaryLevelRingModel(progress: 1.5).progress, 1, "level caps at one")
        require(SummaryLevelRingModel(progress: nil).progress == nil, "missing level")
        require(SummaryLevelRingModel(progress: .nan).progress == nil, "NaN level")
    }
}
