import Foundation

// Pure meaning and geometry inputs for summary rings. The SwiftUI renderer
// lives in SummaryRingGauge.swift; keeping the arithmetic here lets CI test
// thresholds, clamping and seven-day reference calculations without UIKit.

enum SummaryRingColorRole: String, Equatable {
    case red
    case orange
    case yellow
    case green
    case gray
    case blue
}

struct SummaryStatusBand: Equatable {
    let lowerFraction: Double
    let upperFraction: Double
    let color: SummaryRingColorRole
    let label: String
}

/// A fixed status scale, not a progress bar. `valueFraction` positions the
/// white marker inside the existing bands; nil means the scale is unavailable.
struct SummaryStatusRingModel: Equatable {
    let bands: [SummaryStatusBand]
    let value: Double?
    let valueFraction: Double?
    let statusLabel: String

    /// Half-open bands match the existing thresholds: exactly 40 is "偏低"
    /// (orange), exactly 80 is "较充足" (green), and the final endpoint is
    /// included so 100 still belongs to the last band.
    func band(containing fraction: Double) -> SummaryStatusBand? {
        guard fraction.isFinite else { return nil }
        if fraction >= 1 { return bands.last }
        return bands.first { fraction >= $0.lowerFraction && fraction < $0.upperFraction }
    }

    static let recoveryBands: [SummaryStatusBand] = [
        SummaryStatusBand(lowerFraction: 0, upperFraction: 0.4, color: .red, label: "较低"),
        SummaryStatusBand(lowerFraction: 0.4, upperFraction: 0.6, color: .orange, label: "偏低"),
        SummaryStatusBand(lowerFraction: 0.6, upperFraction: 0.8, color: .yellow, label: "平衡"),
        SummaryStatusBand(lowerFraction: 0.8, upperFraction: 1, color: .green, label: "较充足"),
    ]

    /// Mirrors RecoveryEngine's existing score labels:
    /// >=80 较充足, >=60 平衡, >=40 偏低, otherwise 较低.
    static func recovery(score: Int?) -> SummaryStatusRingModel {
        guard let score, (0...100).contains(score) else {
            return SummaryStatusRingModel(
                bands: recoveryBands,
                value: nil,
                valueFraction: nil,
                statusLabel: "待积累"
            )
        }
        let label: String
        if score >= 80 { label = "较充足" }
        else if score >= 60 { label = "平衡" }
        else if score >= 40 { label = "偏低" }
        else { label = "较低" }
        let fraction = Double(score) / 100.0
        return SummaryStatusRingModel(
            bands: recoveryBands,
            value: Double(score),
            valueFraction: fraction,
            statusLabel: label
        )
    }

    /// Form/TSB uses the same zone boundaries as TrainingLoadStatus. The old
    /// gauge already mapped absolute TSB over a 100-point domain and form% over
    /// a 200-point domain; keep that domain so the picture only becomes more
    /// informative, not a different scale.
    static let formHalfRangeAbsolute = 50.0
    static let formHalfRangePercent = 100.0

    static func form(value: Double?, ready: Bool, isPercent: Bool) -> SummaryStatusRingModel {
        let halfRange = isPercent ? formHalfRangePercent : formHalfRangeAbsolute
        let valid = ready && value.map { $0.isFinite } == true
        let span = halfRange * 2
        func fraction(_ threshold: Double) -> Double {
            min(max((threshold + halfRange) / span, 0), 1)
        }
        let bands: [SummaryStatusBand] = [
            SummaryStatusBand(lowerFraction: 0, upperFraction: fraction(-30), color: .red, label: "负荷偏高"),
            SummaryStatusBand(lowerFraction: fraction(-30), upperFraction: fraction(-10), color: .green, label: "适宜"),
            SummaryStatusBand(lowerFraction: fraction(-10), upperFraction: fraction(5), color: .gray, label: "平衡"),
            SummaryStatusBand(lowerFraction: fraction(5), upperFraction: fraction(25), color: .blue, label: "有余力"),
            SummaryStatusBand(lowerFraction: fraction(25), upperFraction: 1, color: .yellow, label: "减量期"),
        ]
        guard valid, let value else {
            return SummaryStatusRingModel(
                bands: bands,
                value: nil,
                valueFraction: nil,
                statusLabel: "数据积累中"
            )
        }
        // Match TrainingLoadStatus: a value sitting on a threshold belongs to
        // the higher (more recovered) zone.
        let label: String
        if value >= 25 { label = "减量期" }
        else if value >= 5 { label = "有余力" }
        else if value >= -10 { label = "平衡" }
        else if value >= -30 { label = "适宜" }
        else { label = "负荷偏高" }
        let clamped = min(max(value, -halfRange), halfRange)
        return SummaryStatusRingModel(
            bands: bands,
            value: value,
            valueFraction: (clamped + halfRange) / span,
            statusLabel: label
        )
    }
}

enum SummaryReferenceDirection: Equatable {
    case below
    case equal
    case above
}

/// A measurement compared with one personal recent reference. The ring shows
/// direction only; numbers, statistic names and algorithm live in detail,
/// first-use explanation and VoiceOver. `spanFraction` is a drawing range,
/// not a health threshold.
struct SummaryReferenceRingModel: Equatable {
    static let minimumValidDays = 3

    let current: Double
    let reference: Double
    let validDays: Int
    let spanFraction: Double

    var delta: Double { current - reference }

    var direction: SummaryReferenceDirection {
        if abs(delta) <= max(abs(reference) * 0.000_1, 0.000_001) { return .equal }
        return delta > 0 ? .above : .below
    }

    /// -0.985...0.985 keeps the white marker inside the drawn arc. Values
    /// outside the visual span pin near the end rather than changing the
    /// meaning of the gap.
    var normalizedDeviation: Double {
        let halfSpan = abs(reference) * spanFraction
        guard halfSpan.isFinite, halfSpan > 0 else { return 0 }
        return min(max(delta / halfSpan, -0.985), 0.985)
    }

    /// `reference` should already be the chosen statistic (mean or median) of
    /// the recent window. `validDays` is the number of valid readings in that
    /// window and prevents drawing a confident comparison from sparse data.
    static func make(
        current: Double?,
        reference: Double?,
        validDays: Int,
        spanFraction: Double
    ) -> SummaryReferenceRingModel? {
        guard let current, let reference,
              current.isFinite, reference.isFinite,
              current > 0, reference > 0,
              validDays >= minimumValidDays,
              spanFraction.isFinite, spanFraction > 0
        else { return nil }
        return SummaryReferenceRingModel(
            current: current,
            reference: reference,
            validDays: validDays,
            spanFraction: spanFraction
        )
    }
}

enum SummaryReferenceStatistic {
    /// Finite, positive daily readings only. Missing days are not zeros.
    static func validValues(_ values: [Double]) -> [Double] {
        values.filter { $0.isFinite && $0 > 0 }
    }

    static func mean(_ values: [Double]) -> Double? {
        let valid = validValues(values)
        guard !valid.isEmpty else { return nil }
        return valid.reduce(0, +) / Double(valid.count)
    }

    static func median(_ values: [Double]) -> Double? {
        let valid = validValues(values).sorted()
        guard !valid.isEmpty else { return nil }
        let middle = valid.count / 2
        if valid.count % 2 == 1 { return valid[middle] }
        return (valid[middle - 1] + valid[middle]) / 2
    }
}

struct SummaryLevelRingModel: Equatable {
    /// 0...1 energy remaining for Body Battery, or nil when unavailable.
    let progress: Double?

    init(progress: Double?) {
        guard let progress, progress.isFinite else {
            self.progress = nil
            return
        }
        self.progress = min(max(progress, 0), 1)
    }
}
