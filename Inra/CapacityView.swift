import SwiftUI
import UIKit

// MARK: - Training load model

struct TrainingLoadPoint: Identifiable, Equatable {
    let date: Date
    let ctl: Double
    let atl: Double
    let tsb: Double
    let formPercent: Double
    let rampRate: Double

    var id: Date { date }
}

enum TrainingLoadPalette {
    static let fitness = Color(uiColor: .systemBlue)
    static let fatigue = Color(uiColor: .systemPurple)
    static let ramp = Color(uiColor: .systemGreen)
    static let highRisk = Color(uiColor: .systemRed)
    static let optimal = Color(uiColor: .systemGreen)
    static let grey = Color(uiColor: .systemGray)
    static let fresh = Color(uiColor: .systemBlue)
    static let transition = Color(uiColor: .systemYellow)
}

struct TrainingLoadZoneBand: Identifiable {
    let id: String
    let range: ClosedRange<Double>
    let color: Color
    let opacity: Double
}

enum TrainingLoadStatus {
    case insufficient
    case highRisk
    case optimal
    case grey
    case fresh
    case transition

    var title: String {
        switch self {
        case .insufficient: return "数据积累中"
        case .highRisk: return "负荷偏高"
        case .optimal: return "适宜"
        case .grey: return "平衡"
        case .fresh: return "有余力"
        case .transition: return "减量期"
        }
    }

    var detail: String {
        switch self {
        case .insufficient: return "至少需要 14 天、3 次带 TSS 的骑行，体能和疲劳估算才更有参考意义。"
        case .highRisk: return "估算显示近期疲劳明显高于体能基础；接下来先考虑减量或休息，不必硬顶。"
        case .optimal: return "估算显示训练压力还在较能吸收的范围；仍要结合主观感受，按计划练。"
        case .grey: return "负荷和恢复大致打平，可以按自己的节奏来。"
        case .fresh: return "估算显示近期疲劳较低；有余力时可以考虑质量课，但不是必须。"
        case .transition: return "近期负荷较低；适合减量、备赛或休息。"
        }
    }

    var tint: Color {
        switch self {
        case .insufficient: return Color.inraSecondaryText
        case .highRisk: return TrainingLoadPalette.highRisk
        case .optimal: return TrainingLoadPalette.optimal
        case .grey: return TrainingLoadPalette.grey
        case .fresh: return TrainingLoadPalette.fresh
        case .transition: return TrainingLoadPalette.transition
        }
    }
}

/// The Inra training-load model. It deliberately uses only rides with a TSS:
///
/// - CTL (体能): exponentially weighted daily TSS with a 42-day time constant.
/// - ATL (疲劳): the same with a 7-day time constant.
/// - Form (状态): CTL − ATL in load points. Zone boundaries follow Friel's
///   widely used TSB coaching framework (2015): high risk < −30, optimal
///   −30…−10, grey −10…+5, fresh +5…+25, transition > +25.
///   The relative form% is kept on each point, but the main UI uses the
///   absolute form because fitness is still low and the percentage amplifies
///   it at low fitness.
/// - Ramp rate (坡度): the average daily change in CTL over the last seven days.
struct TrainingLoadAnalytics {
    let points: [TrainingLoadPoint]
    let tssRideCount: Int
    let totalRideCount: Int
    var formDisplay: TrainingLoadFormDisplay = .absolute

    var latest: TrainingLoadPoint? { points.last }

    var isPercent: Bool { formDisplay == .percent }

    var currentFormValue: Double? {
        guard let latest else { return nil }
        return formValue(for: latest)
    }

    func formValue(for point: TrainingLoadPoint) -> Double {
        isPercent ? point.formPercent : point.tsb
    }

    var hasEnoughHistory: Bool {
        guard let latest else { return false }
        return tssRideCount >= 3 && points.count >= 14 && latest.ctl > 0
    }

    var status: TrainingLoadStatus {
        guard hasEnoughHistory, let latest else { return .insufficient }
        let form = formValue(for: latest)
        if form >= 25 { return .transition }
        if form >= 5 { return .fresh }
        if form >= -10 { return .grey }
        if form >= -30 { return .optimal }
        return .highRisk
    }

    static let formZoneBands: [TrainingLoadZoneBand] = [
        TrainingLoadZoneBand(id: "highRisk", range: -1_000...(-30), color: TrainingLoadPalette.highRisk, opacity: 0.30),
        TrainingLoadZoneBand(id: "optimal", range: (-30)...(-10), color: TrainingLoadPalette.optimal, opacity: 0.24),
        TrainingLoadZoneBand(id: "grey", range: (-10)...5, color: TrainingLoadPalette.grey, opacity: 0.18),
        TrainingLoadZoneBand(id: "fresh", range: 5...25, color: TrainingLoadPalette.fresh, opacity: 0.24),
        TrainingLoadZoneBand(id: "transition", range: 25...1_000, color: TrainingLoadPalette.transition, opacity: 0.22)
    ]

    static func compute(
        rides: [RideSummary],
        now: Date = Date(),
        formDisplay: TrainingLoadFormDisplay = .absolute
    ) -> TrainingLoadAnalytics {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        var daily: [Date: Double] = [:]
        var tssRideCount = 0

        for ride in rides {
            guard let start = ride.startAt,
                  let tss = ride.tss,
                  tss.isFinite,
                  start <= now else { continue }
            let day = calendar.startOfDay(for: start)
            daily[day, default: 0] += max(0, tss)
            tssRideCount += 1
        }

        guard let firstDay = daily.keys.min(),
              let dayCount = calendar.dateComponents([.day], from: firstDay, to: today).day,
              dayCount >= 0 else {
            return TrainingLoadAnalytics(
                points: [],
                tssRideCount: tssRideCount,
                totalRideCount: rides.count,
                formDisplay: formDisplay
            )
        }

        let ctlFactor = 1 - exp(-1.0 / 42.0)
        let atlFactor = 1 - exp(-1.0 / 7.0)
        var ctl = 0.0
        var atl = 0.0
        var raw: [(date: Date, ctl: Double, atl: Double)] = []

        for offset in 0...dayCount {
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            let tss = daily[day] ?? 0
            ctl += (tss - ctl) * ctlFactor
            atl += (tss - atl) * atlFactor
            raw.append((day, ctl, atl))
        }

        var points: [TrainingLoadPoint] = []
        for index in raw.indices {
            let item = raw[index]
            let ramp = index >= 7 ? (item.ctl - raw[index - 7].ctl) / 7.0 : 0
            let tsb = item.ctl - item.atl
            let percent = item.ctl > 0 ? tsb / item.ctl * 100.0 : 0
            points.append(
                TrainingLoadPoint(
                    date: item.date,
                    ctl: item.ctl,
                    atl: item.atl,
                    tsb: tsb,
                    formPercent: percent,
                    rampRate: ramp
                )
            )
        }

        return TrainingLoadAnalytics(
            points: points,
            tssRideCount: tssRideCount,
            totalRideCount: rides.count,
            formDisplay: formDisplay
        )
    }
}

private func trainingLoadDomain(
    _ values: [Double],
    grid: Double,
    includeZero: Bool
) -> ClosedRange<Double> {
    guard let minimum = values.min(), let maximum = values.max(), grid > 0 else { return 0...1 }
    var low = floor(minimum / grid) * grid
    var high = ceil(maximum / grid) * grid
    if includeZero {
        low = min(low, 0)
        high = max(high, 0)
    }
    if high <= low { high = low + grid }
    return low...high
}

func trainingLoadFormDomain(
    _ values: [Double],
    display: TrainingLoadFormDisplay = .absolute
) -> ClosedRange<Double> {
    let minimum = values.min() ?? 0
    let maximum = values.max() ?? 0
    if display == .percent {
        // At low fitness, form% can reach several hundred percent. Keep the
        // zone bands readable and pin the rare early outliers to the edge.
        let low = max(-120, min(-60, floor(minimum / 20) * 20))
        let high = max(25, ceil(maximum / 20) * 20)
        if high <= low { return low...(low + 40) }
        return low...high
    }
    let low = max(-45, min(-30, floor(minimum / 10) * 10))
    let high = max(25, ceil(maximum / 10) * 10)
    if high <= low { return low...(low + 35) }
    return low...high
}

private func trainingLoadDateLabel(_ date: Date?) -> String {
    guard let date else { return "" }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "zh_CN")
    formatter.dateFormat = "M/d"
    return formatter.string(from: date)
}

// MARK: - Capacity page

struct CapacityView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var windowDays = 42
    @State private var rpeTarget: GeneralWorkoutLoad?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage("inra.chart_style.v1.ramp") private var rampStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.loadOverview") private var loadOverviewStyleRaw = InraChartStyle.capsule.rawValue
    @AppStorage("inra.chart_style.v1.form") private var formStyleRaw = InraChartStyle.capsule.rawValue

    private let windows = [14, 42, 90]

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "体能",
                onRefresh: { await model.refreshAll() }
            ) {
                let analytics = TrainingLoadAnalytics.compute(
                    rides: model.rides,
                    now: Date(),
                    formDisplay: model.trainingLoadFormDisplay
                )
                let points = windowPoints(from: analytics.points)
                let ready = analytics.hasEnoughHistory

                VStack(alignment: .leading, spacing: 18) {
                    if analytics.points.isEmpty {
                        emptyCard
                    } else {
                        dateLine
                        statusHeader(analytics)
                        metricStrip(analytics)
                        if ready, analytics.currentFormValue != nil {
                            formZoneBar(analytics: analytics)
                        }
                        windowPicker

                        if ready && points.count >= 2 {
                            charts(analytics: analytics, points: points)
                        } else {
                            insufficientCard(analytics)
                        }
                    }
                    generalTrainingSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 2)
                .padding(.bottom, 42)
            }
            .overlay(alignment: .topTrailing) {
                NavigationLink {
                    TrainingLoadSettingsView()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.inraSystem(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .contentShape(Rectangle())
                .background {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(
                            reduceTransparency
                                ? AnyShapeStyle(Color.inraCard.opacity(0.96))
                                : AnyShapeStyle(.ultraThinMaterial)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.inraText.opacity(0.26), lineWidth: 0.7)
                        }
                        .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("体能设置")
                .padding(.trailing, 18)
                .padding(.top, 9)
            }
            .sheet(item: $rpeTarget) { workout in
                WorkoutRPEInputSheet(
                    title: workout.title,
                    start: workout.start,
                    durationSec: workout.durationSec,
                    initialRPE: workout.rpe
                ) { rpe in
                    model.setWorkoutRPE(rpe, forKey: workout.id)
                }
            }
        }
        .inraModuleDetailTheme(kind: .trainingLoad)
    }

    private func windowPoints(from all: [TrainingLoadPoint]) -> [TrainingLoadPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let cutoff = calendar.date(byAdding: .day, value: -(windowDays - 1), to: today) else {
            return Array(all.suffix(windowDays))
        }
        return all.filter { $0.date >= cutoff }
    }

    private var dateLine: some View {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 · EEE"
        return Text(formatter.string(from: Date()))
            .font(.inraSystem(size: 13, weight: .medium))
            .foregroundStyle(Color.inraSecondaryText)
            .frame(maxWidth: .infinity)
    }

    private func statusHeader(_ analytics: TrainingLoadAnalytics) -> some View {
        Text(analytics.status.title)
            .font(.inraSystem(size: 42, weight: .bold))
            .foregroundStyle(analytics.status.tint)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
        .padding(.bottom, 2)
    }

    private func metricStrip(_ analytics: TrainingLoadAnalytics) -> some View {
        let ready = analytics.hasEnoughHistory
        let latest = analytics.latest
        return InraCard {
            HStack(alignment: .top, spacing: 0) {
                TrainingLoadMetricCell(
                    title: "体能",
                    value: ready ? trainingLoadValue(latest?.ctl, digits: 0) : "—",
                    accent: TrainingLoadPalette.fitness
                )
                TrainingLoadMetricCell(
                    title: "疲劳",
                    value: ready ? trainingLoadValue(latest?.atl, digits: 0) : "—",
                    accent: TrainingLoadPalette.fatigue
                )
                TrainingLoadMetricCell(
                    title: "状态",
                    value: ready ? trainingLoadFormText(analytics.currentFormValue, display: analytics.formDisplay) : "—",
                    accent: analytics.status.tint
                )
                TrainingLoadMetricCell(
                    title: "坡度",
                    value: ready ? trainingLoadValue(latest?.rampRate, digits: 1) : "—",
                    accent: TrainingLoadPalette.ramp
                )
            }
        }
    }

    /// The form scale is deliberately simpler than a chart: where the marker
    /// sits is the whole message. The white tick marks the middle of the
    /// optimal training band (−30 to −10) in Friel's TSB zones.
    private func formZoneBar(analytics: TrainingLoadAnalytics) -> some View {
        let value = analytics.currentFormValue ?? 0
        let isPercent = analytics.isPercent
        let low = isPercent ? -120.0 : -45.0
        let high = 25.0
        let span = high - low
        let optimalStart = (-30.0 - low) / span
        let optimalEnd = (-10.0 - low) / span
        let greyEnd = (5.0 - low) / span
        let transitionStart = (25.0 - low) / span
        let stops: [Gradient.Stop] = [
            .init(color: TrainingLoadPalette.highRisk, location: 0),
            .init(color: Color(uiColor: .systemOrange), location: CGFloat(optimalStart * 0.55)),
            .init(color: Color(uiColor: .systemYellow), location: CGFloat(optimalStart)),
            .init(color: TrainingLoadPalette.optimal, location: CGFloat(optimalStart + (optimalEnd - optimalStart) * 0.3)),
            .init(color: TrainingLoadPalette.optimal, location: CGFloat(optimalEnd)),
            .init(color: TrainingLoadPalette.transition, location: CGFloat(greyEnd)),
            .init(color: TrainingLoadPalette.fresh, location: CGFloat(min(1, transitionStart)))
        ]

        return GeometryReader { proxy in
            let inset: CGFloat = 12
            let trackWidth = max(1, proxy.size.width - inset * 2)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(
                        LinearGradient(
                            stops: stops,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: trackWidth, height: 8)
                    .position(x: proxy.size.width / 2, y: 14)

                Capsule()
                    .fill(Color.inraText.opacity(0.86))
                    .frame(width: 2, height: 16)
                    .position(x: formZoneX(-20, width: proxy.size.width, isPercent: isPercent), y: 14)

                Circle()
                    .fill(Color(uiColor: .systemBackground))
                    .frame(width: 19, height: 19)
                    .overlay {
                        Circle()
                            .strokeBorder(Color.inraText.opacity(0.95), lineWidth: 2.6)
                    }
                    .shadow(color: Color.black.opacity(0.28), radius: 3, y: 1)
                    .position(x: formZoneX(value, width: proxy.size.width, isPercent: isPercent), y: 14)
            }
        }
        .frame(height: 28)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("训练状态 \(trainingLoadFormText(value, display: analytics.formDisplay))")
    }

    private func formZoneX(_ value: Double, width: CGFloat, isPercent: Bool) -> CGFloat {
        let inset: CGFloat = 12
        let trackWidth = max(1, width - inset * 2)
        let low = isPercent ? -120.0 : -45.0
        let high = 25.0
        let clamped = min(max(value, low), high)
        return inset + trackWidth * CGFloat((clamped - low) / (high - low))
    }

    private var windowPicker: some View {
        HStack(spacing: 8) {
            ForEach(windows, id: \.self) { days in
                Button {
                    if reduceMotion {
                        windowDays = days
                    } else {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            windowDays = days
                        }
                    }
                } label: {
                    Text("\(days) 天")
                        .font(.inraSystem(size: 13, weight: .medium))
                        .foregroundStyle(windowDays == days ? Color.inraText : Color.inraSecondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            Capsule()
                                .fill(windowDays == days ? Color.inraText.opacity(0.15) : Color.inraText.opacity(0.05))
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 2)
    }

    private func legendDot(_ title: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(title)
                .font(.inraSystem(size: 12))
                .foregroundStyle(Color.inraSecondaryText)
        }
    }

    private func chartHeading(_ title: String, accent: Color) -> some View {
        HStack(spacing: 7) {
            Circle()
                .fill(accent)
                .frame(width: 7, height: 7)
            Text(title)
                .font(.inraSystem(size: 15, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func charts(analytics: TrainingLoadAnalytics, points: [TrainingLoadPoint]) -> some View {
        let rampDomain = trainingLoadDomain(points.map(\.rampRate), grid: 0.5, includeZero: true)
        let rampTicks = Array(stride(from: rampDomain.lowerBound, through: rampDomain.upperBound + 0.0001, by: 0.5))
        let formValues = points.map { analytics.formValue(for: $0) }
        let formDomain = trainingLoadFormDomain(formValues, display: analytics.formDisplay)
        let formTicks = [
            formDomain.lowerBound,
            analytics.isPercent ? -30.0 : -10.0,
            formDomain.upperBound
        ].filter { formDomain.contains($0) }

        VStack(alignment: .leading, spacing: 14) {
            InraCard {
                VStack(alignment: .leading, spacing: 8) {
                    chartHeading("坡度", accent: TrainingLoadPalette.ramp)
                    TrainingLoadChart(
                        points: points,
                        series: [
                            TrainingLoadSeries(
                                id: "ramp",
                                title: "坡度",
                                values: points.map(\.rampRate),
                                color: TrainingLoadPalette.ramp,
                                fillOpacity: 0.14
                            )
                        ],
                        yDomain: rampDomain,
                        labelDigits: 1,
                        showsZeroLine: true,
                        height: 102,
                        tickValues: rampTicks,
                        style: InraChartStyle(rawValue: rampStyleRaw) ?? .capsule
                    )
                }
            }

            InraCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 16) {
                        legendDot("体能", color: TrainingLoadPalette.fitness)
                        legendDot("疲劳", color: TrainingLoadPalette.fatigue)
                        Spacer(minLength: 0)
                    }
                    TrainingLoadChart(
                        points: points,
                        series: [
                            TrainingLoadSeries(
                                id: "fatigue",
                                title: "疲劳",
                                values: points.map(\.atl),
                                color: TrainingLoadPalette.fatigue,
                                fillOpacity: 0.18
                            ),
                            TrainingLoadSeries(
                                id: "fitness",
                                title: "体能",
                                values: points.map(\.ctl),
                                color: TrainingLoadPalette.fitness,
                                fillOpacity: 0.15
                            )
                        ],
                        yDomain: trainingLoadDomain(
                            points.flatMap { [$0.ctl, $0.atl] },
                            grid: 5,
                            includeZero: false
                        ),
                        labelDigits: 0,
                        showsZeroLine: false,
                        height: 132,
                        style: InraChartStyle(rawValue: loadOverviewStyleRaw) ?? .capsule
                    )
                }
            }

            InraCard {
                VStack(alignment: .leading, spacing: 8) {
                    chartHeading("状态", accent: analytics.status.tint)
                    TrainingLoadChart(
                        points: points,
                        series: [
                            TrainingLoadSeries(
                                id: "form",
                                title: "状态",
                                values: formValues,
                                color: Color.inraText.opacity(0.88),
                                fillOpacity: 0
                            )
                        ],
                        yDomain: formDomain,
                        labelDigits: 0,
                        showsZeroLine: true,
                        height: 118,
                        tickSuffix: analytics.isPercent ? "%" : "",
                        zones: TrainingLoadAnalytics.formZoneBands,
                        tickValues: Array(Set(formTicks)).sorted(),
                        style: InraChartStyle(rawValue: formStyleRaw) ?? .capsule
                    )
                }
            }
        }
    }

    private var generalTraining: GeneralTrainingLoadSummary {
        GeneralTrainingLoadCalculator.make(
            workouts: model.health.recentWorkouts ?? [],
            rides: model.rides,
            rpes: model.workoutRPEs
        )
    }

    private var generalTrainingSection: some View {
        let summary = generalTraining
        return VStack(alignment: .leading, spacing: 12) {
            Text("日常训练负荷")
                .font(.inraSystem(size: 20, weight: .semibold))
                .foregroundStyle(Color.inraText)
            if let vo2 = model.health.vo2Max {
                cardioFitnessCard(vo2)
            }
            InraCard {
                VStack(alignment: .leading, spacing: 14) {
                    if summary.hasAnyWorkout {
                        if summary.hasRatedLoad {
                            HStack(alignment: .top, spacing: 18) {
                                generalLoadStat(title: "近 7 天", value: "\(summary.load7d)", unit: "sRPE")
                                generalLoadStat(title: "有氧训练", value: "\(summary.aerobicLoad7d)", unit: "sRPE")
                                generalLoadStat(title: "力量训练", value: "\(summary.strengthLoad7d)", unit: "sRPE")
                            }
                            if summary.dailyLoads.count >= 2 {
                                InraChartStyleReader(key: .dailyLoad) { style in
                                    CapsuleTrendChart(
                                        points: summary.dailyLoads.map {
                                            CapsuleTrendPoint(date: $0.date, value: Double($0.load))
                                        },
                                        rangeDays: 28,
                                        valueFormat: "%.0f",
                                        baseValue: 0,
                                        style: style
                                    )
                                }
                                .frame(height: 132)
                                .accessibilityLabel("近 28 天日常训练负荷趋势")
                            }
                        } else {
                            Text("给最近的运动设置一个 RPE（1–10），就能看到日常训练负荷。")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        VStack(spacing: 0) {
                            ForEach(Array(summary.entries.prefix(5))) { entry in
                                Button {
                                    rpeTarget = entry
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: entry.isRide ? "bicycle" : (entry.isStrength ? "dumbbell.fill" : "figure.mixed.cardio"))
                                            .font(.inraSystem(size: 15, weight: .semibold))
                                            .foregroundStyle(Color.inraSecondaryText)
                                            .frame(width: 26)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(entry.title)
                                                .font(.inraSystem(size: 16, weight: .medium))
                                                .foregroundStyle(Color.inraText)
                                            Text("\(InraFormat.shortDate(entry.start)) · \(InraFormat.compactDuration(entry.durationSec))")
                                                .font(.footnote)
                                                .monospacedDigit()
                                                .foregroundStyle(Color.inraSecondaryText)
                                        }
                                        Spacer(minLength: 8)
                                        if let rpe = entry.rpe, let load = entry.load {
                                            Text("RPE \(rpe) · \(load)")
                                                .font(.footnote.weight(.semibold))
                                                .monospacedDigit()
                                                .foregroundStyle(Color.inraText)
                                        } else {
                                            Text("设置 RPE")
                                                .font(.footnote.weight(.semibold))
                                                .foregroundStyle(Color.accentColor)
                                        }
                                    }
                                    .padding(.vertical, 9)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                if entry.id != summary.entries.prefix(5).last?.id {
                                    Divider().overlay(Color.inraSeparator.opacity(0.55))
                                }
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("最近 28 天还没有 Apple 健康的其他运动")
                                .font(.inraSystem(size: 16, weight: .semibold))
                                .foregroundStyle(Color.inraText)
                            Text("Apple Watch 或健身 App 写入的操课、力量训练、跑步等会出现在这里。")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    private func generalLoadStat(title: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.inraSystem(size: 25, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraText)
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(Color.inraTertiaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cardioFitnessCard(_ metric: HealthMetric) -> some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("心肺体能 · VO₂max")
                        .font(.inraSystem(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("Apple 健康")
                        .font(.caption)
                        .foregroundStyle(Color.inraTertiaryText)
                }
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(String(format: "%.1f", metric.value))
                        .font(.inraSystem(size: 44, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraText)
                    Text(metric.unit)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    Spacer(minLength: 8)
                    Text(InraFormat.shortDate(metric.date))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
        }
    }
    private var emptyCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("还没有足够的骑行")
                    .font(.inraSystem(size: 18, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("同步 iGPSPORT 骑行后，这里会用 TSS 计算体能、疲劳、状态和坡度。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func insufficientCard(_ analytics: TrainingLoadAnalytics) -> some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("数据还在积累")
                    .font(.inraSystem(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("目前有 \(analytics.tssRideCount) 次带 TSS 的骑行，覆盖 \(analytics.points.count) 天。至少需要 14 天、3 次带 TSS 的骑行，曲线才更有参考意义。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private func trainingLoadValue(_ value: Double?, digits: Int) -> String {
    guard let value, value.isFinite else { return "—" }
    return String(format: "%.\(digits)f", value)
}

func trainingLoadFormText(_ value: Double?, display: TrainingLoadFormDisplay) -> String {
    guard let value, value.isFinite else { return "—" }
    return display == .percent
        ? String(format: "%.0f%%", value)
        : String(format: "%.0f", value)
}

private struct TrainingLoadMetricCell: View {
    let title: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.inraSystem(size: 13, weight: .medium))
                .foregroundStyle(Color.inraSecondaryText)
            Rectangle()
                .fill(accent)
                .frame(width: 22, height: 2)
            Text(value)
                .font(.inraSystem(size: 26, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Training load charts

struct TrainingLoadSeries: Identifiable {
    let id: String
    var title: String = ""
    let values: [Double]
    let color: Color
    var fillOpacity: Double = 0
}

struct TrainingLoadChart: View {
    let points: [TrainingLoadPoint]
    let series: [TrainingLoadSeries]
    let yDomain: ClosedRange<Double>
    let labelDigits: Int
    let showsZeroLine: Bool
    let height: CGFloat
    var tickSuffix: String = ""
    var zones: [TrainingLoadZoneBand] = []
    var tickValues: [Double]? = nil
    var style: InraChartStyle = .capsule
    @State private var selectedIndex: Int?

    private var ticks: [Double] {
        if let tickValues, !tickValues.isEmpty { return tickValues }
        let low = yDomain.lowerBound
        let high = yDomain.upperBound
        return [low, (low + high) / 2, high]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let chartHeight = proxy.size.height
                let labelWidth: CGFloat = tickSuffix.isEmpty ? 28 : 40
                let plotWidth = max(1, width - labelWidth - 2)
                let count = points.count
                let activeIndex = selectedIndex

                ZStack(alignment: .topLeading) {
                    ForEach(zones) { zone in
                        let lower = max(zone.range.lowerBound, yDomain.lowerBound)
                        let upper = min(zone.range.upperBound, yDomain.upperBound)
                        if upper > lower {
                            let top = plotY(upper, height: chartHeight)
                            let bottom = plotY(lower, height: chartHeight)
                            Rectangle()
                                .fill(zone.color.opacity(zone.opacity))
                                .frame(width: plotWidth, height: max(1, bottom - top))
                                .position(x: plotWidth / 2, y: (top + bottom) / 2)
                        }
                    }

                    ForEach(ticks.indices, id: \.self) { index in
                        let tick = ticks[index]
                        let y = plotY(tick, height: chartHeight)
                        Rectangle()
                            .fill(Color.inraSeparator.opacity(0.55))
                            .frame(width: plotWidth, height: 0.6)
                            .position(x: plotWidth / 2, y: y)
                        Text(String(format: "%.\(labelDigits)f", tick) + tickSuffix)
                            .font(.inraSystem(size: 10))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraTertiaryText)
                            .frame(width: labelWidth, alignment: .trailing)
                            .position(x: width - labelWidth / 2, y: y)
                    }

                    if showsZeroLine,
                       yDomain.lowerBound < 0,
                       yDomain.upperBound > 0 {
                        let zeroY = plotY(0, height: chartHeight)
                        Path { path in
                            path.move(to: CGPoint(x: 0, y: zeroY))
                            path.addLine(to: CGPoint(x: plotWidth, y: zeroY))
                        }
                        .stroke(
                            Color.inraSecondaryText.opacity(0.42),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                        )
                    }

                    ForEach(Array(series.enumerated()), id: \.offset) { seriesIndex, row in
                        let pointCount = min(row.values.count, count)
                        let seriesCount = max(series.count, 1)
                        let slotWidth = count > 1 ? plotWidth / CGFloat(count - 1) : plotWidth
                        let groupWidth = min(6.0, max(2, slotWidth * 0.38))
                        let barWidth = seriesCount > 1
                            ? max(1.5, (groupWidth - CGFloat(seriesCount - 1)) / CGFloat(seriesCount))
                            : groupWidth
                        let capsuleLength = min(15, max(5, chartHeight * 0.18))
                        ForEach(0..<max(0, pointCount), id: \.self) { index in
                            let value = row.values[index]
                            let valueY = plotY(value, height: chartHeight)
                            let top = min(max(1, valueY), max(1, chartHeight - capsuleLength))
                            let bottom = top + capsuleLength
                            let offset = CGFloat(seriesIndex) - CGFloat(seriesCount - 1) / 2
                            let barColor = zones.isEmpty ? row.color : (zoneColor(for: value) ?? row.color)
                            if style == .capsule {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [barColor.opacity(0.96), barColor.opacity(0.48)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: barWidth, height: capsuleLength)
                                    .position(
                                        x: xPosition(index, count: count, plotWidth: plotWidth) + offset * (barWidth + 1),
                                        y: (top + bottom) / 2
                                    )
                            }
                        }
                    }
                    if style == .line {
                        Canvas { context, size in
                            for row in series {
                                let pointCount = min(row.values.count, count)
                                guard pointCount >= 2 else { continue }
                                var line = Path()
                                for index in 0..<pointCount {
                                    let px = xPosition(index, count: count, plotWidth: plotWidth)
                                    let py = plotY(row.values[index], height: chartHeight)
                                    let location = CGPoint(x: px, y: py)
                                    if index == 0 { line.move(to: location) } else { line.addLine(to: location) }
                                }
                                let lower = yDomain.lowerBound
                                let upper = yDomain.upperBound
                                let shading: GraphicsContext.Shading
                                if zones.isEmpty {
                                    shading = .linearGradient(
                                        Gradient(colors: [row.color.opacity(0.48), row.color.opacity(0.96)]),
                                        startPoint: CGPoint(x: 0, y: chartHeight - 5),
                                        endPoint: CGPoint(x: 0, y: 5)
                                    )
                                } else {
                                    let sampleCount = 24
                                    let stops = (0...sampleCount).map { step -> Gradient.Stop in
                                        let progress = Double(step) / Double(sampleCount)
                                        let value = lower + (upper - lower) * progress
                                        return Gradient.Stop(
                                            color: zoneColor(for: value) ?? row.color,
                                            location: CGFloat(progress)
                                        )
                                    }
                                    shading = .linearGradient(
                                        Gradient(stops: stops),
                                        startPoint: CGPoint(x: 0, y: chartHeight - 5),
                                        endPoint: CGPoint(x: 0, y: 5)
                                    )
                                }
                                context.stroke(
                                    line,
                                    with: shading,
                                    style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                                )
                            }
                        }
                        .allowsHitTesting(false)
                    }
                    if let activeIndex, points.indices.contains(activeIndex), count > 0 {
                        let px = xPosition(activeIndex, count: count, plotWidth: plotWidth)
                        Rectangle()
                            .fill(Color.inraSecondaryText.opacity(0.40))
                            .frame(width: 0.8, height: max(1, chartHeight - 10))
                            .position(x: px, y: chartHeight / 2)
                        ForEach(Array(series.enumerated()), id: \.offset) { _, line in
                            if activeIndex < line.values.count {
                                Circle()
                                    .strokeBorder(line.color, lineWidth: 1.7)
                                    .background(Circle().fill(Color.inraBackground))
                                    .frame(width: 10, height: 10)
                                    .position(
                                        x: px,
                                        y: plotY(line.values[activeIndex], height: chartHeight)
                                    )
                            }
                        }
                    }
                }
                .overlay(alignment: .topLeading) {
                    if let activeIndex, points.indices.contains(activeIndex), count > 0 {
                        let px = xPosition(activeIndex, count: count, plotWidth: plotWidth)
                        let values = scrubValues(at: activeIndex)
                        ChartScrubReadout(
                            date: points[activeIndex].date,
                            value: values.first ?? "",
                            comparison: values.dropFirst().joined(separator: " · ")
                        )
                        .position(
                            x: min(max(px, 105), max(105, width - 105)),
                            y: 16
                        )
                        .allowsHitTesting(false)
                    }
                }
                .contentShape(Rectangle())
                .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                    guard count > 0 else { return }
                    let fraction = min(max(location.x / max(plotWidth, 1), 0), 1)
                    let index = min(max(Int((fraction * CGFloat(count - 1)).rounded()), 0), count - 1)
                    if selectedIndex != index {
                        selectedIndex = index
                        InraHaptics.selection()
                    }
                }
            }
            .frame(height: height)

            HStack(spacing: 4) {
                Text(trainingLoadDateLabel(points.first?.date))
                Spacer(minLength: 4)
                Text(trainingLoadDateLabel(points[points.count / 2].date))
                Spacer(minLength: 4)
                Text(trainingLoadDateLabel(points.last?.date))
            }
            .font(.inraSystem(size: 10.5))
            .foregroundStyle(Color.inraTertiaryText)
            .padding(.trailing, 2)
        }
        .onChange(of: points.count) { _, _ in selectedIndex = nil }
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住横向拖动可查看某天的参数值")
    }

    private func formattedValue(_ value: Double) -> String {
        String(format: "%.\(labelDigits)f", value) + tickSuffix
    }

    private func scrubValues(at index: Int) -> [String] {
        series.compactMap { line in
            guard index < line.values.count else { return nil }
            let title = line.title.isEmpty ? line.id : line.title
            return "\(title) \(formattedValue(line.values[index]))"
        }
    }

    private var accessibilitySelection: String {
        guard let selectedIndex, points.indices.contains(selectedIndex) else {
            return "未选择日期，可按住横向拖动查看"
        }
        return "已选 \(InraFormat.shortDate(points[selectedIndex].date))，\(scrubValues(at: selectedIndex).joined(separator: "，"))"
    }

    private func xPosition(_ index: Int, count: Int, plotWidth: CGFloat) -> CGFloat {
        count > 0 ? plotWidth * (CGFloat(index) + 0.5) / CGFloat(count) : plotWidth / 2
    }

    private func zoneColor(for value: Double) -> Color? {
        zones.first { $0.range.contains(value) }?.color
    }

    private func plotY(_ value: Double, height: CGFloat) -> CGFloat {
        let topPad: CGFloat = 5
        let bottomPad: CGFloat = 5
        let lower = yDomain.lowerBound
        let span = max(yDomain.upperBound - lower, 0.0001)
        let fraction = min(max((value - lower) / span, 0), 1)
        return topPad + (height - topPad - bottomPad) * CGFloat(1 - fraction)
    }

    private func linePath(_ values: [Double], plotWidth: CGFloat, height: CGFloat) -> Path {
        Path { path in
            let count = min(values.count, points.count)
            guard count > 0 else { return }
            for index in 0..<count {
                let location = CGPoint(
                    x: xPosition(index, count: count, plotWidth: plotWidth),
                    y: plotY(values[index], height: height)
                )
                if index == 0 {
                    path.move(to: location)
                } else {
                    path.addLine(to: location)
                }
            }
        }
    }

    private func areaPath(_ values: [Double], plotWidth: CGFloat, height: CGFloat) -> Path {
        var path = linePath(values, plotWidth: plotWidth, height: height)
        let count = min(values.count, points.count)
        guard count > 1 else { return path }
        let lastX = xPosition(count - 1, count: count, plotWidth: plotWidth)
        let firstX = xPosition(0, count: count, plotWidth: plotWidth)
        path.addLine(to: CGPoint(x: lastX, y: height))
        path.addLine(to: CGPoint(x: firstX, y: height))
        path.closeSubpath()
        return path
    }
}

private struct TrainingLoadChartCard<Content: View>: View {
    let title: String
    let caption: String?
    let content: Content

    init(title: String, caption: String?, @ViewBuilder content: () -> Content) {
        self.title = title
        self.caption = caption
        self.content = content()
    }

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.inraSystem(size: 15, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 4)
                    if let caption {
                        Text(caption)
                            .font(.inraSystem(size: 11))
                            .foregroundStyle(Color.inraSecondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                content
            }
        }
    }
}


struct WorkoutRPEInputSheet: View {
    let title: String
    let start: Date
    let durationSec: Double
    let initialRPE: Int?
    let onSave: (Int?) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: Int?
    @State private var showInfo = false

    var body: some View {
        NavigationStack {
            ZStack {
                RideEffortRatingBackground(rating: selection)
                    .ignoresSafeArea()
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: selection)
                VStack(spacing: 0) {
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.inraSystem(size: 20, weight: .semibold))
                                .foregroundStyle(Color.white)
                                .frame(width: 56, height: 56)
                                .background(Color.white.opacity(0.12), in: Circle())
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("取消")
                        Spacer()
                        Button {
                            onSave(selection)
                            dismiss()
                        } label: {
                            Image(systemName: "checkmark")
                                .font(.inraSystem(size: 22, weight: .bold))
                                .foregroundStyle(Color.black)
                                .frame(width: 56, height: 56)
                                .background(Color.white.opacity(selection == nil ? 0.4 : 1), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(selection == nil)
                        .accessibilityLabel("保存耗能评级")
                    }
                    .padding(.top, 10)
                    .padding(.horizontal, -4)

                    Spacer().frame(height: 72)
                    Text("为耗能评级")
                        .font(.inraSystem(size: 28, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                    Spacer().frame(height: 50)

                    RideEffortRatingScale(selection: $selection)
                        .frame(height: 185)

                    labelPill
                        .padding(.top, 18)

                    Spacer(minLength: 0)

                    NavigationLink {
                        TrainingLoadDetailView()
                            .toolbar(.visible, for: .navigationBar)
                    } label: {
                        HStack(spacing: 8) {
                            Text("查看当前训练负荷")
                                .font(.inraSystem(size: 18, weight: .medium))
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.inraSystem(size: 17, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.82))
                        }
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 22)
                        .frame(height: 58)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 22)
                }
                .padding(.horizontal, 18)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                if selection == nil { selection = initialRPE }
            }
            .alert("耗能评级说明", isPresented: $showInfo) {
                Button("好", role: .cancel) {}
            } message: {
                Text("1–3 轻松，4–6 适中，7–8 困难，9–10 竭尽全力。评级只保存在本机，用于计算 sRPE 与训练负荷。")
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(38)
        .presentationBackground(Color.black)
    }

    private var labelPill: some View {
        HStack(spacing: 12) {
            if let selection {
                Text("\(selection)")
                    .font(.inraSystem(size: 21, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.white)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.16), in: Circle())
                Text(workoutRPELabel(selection))
                    .font(.inraSystem(size: 24, weight: .semibold))
                    .foregroundStyle(Color.white)
            } else {
                Text("选择等级")
                    .font(.inraSystem(size: 24, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.58))
            }
            Spacer(minLength: 8)
            Button {
                showInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.inraSystem(size: 24, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.6))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("耗能评级说明")
        }
        .padding(.horizontal, 18)
        .frame(height: 62)
        .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 31, style: .continuous))
        .contextMenu {
            if initialRPE != nil {
                Button("清除这次评分", role: .destructive) {
                    onSave(nil)
                    dismiss()
                }
            }
        }
    }
}

func workoutRPELabel(_ rpe: Int) -> String {
    RideEffortVisuals.label(for: rpe)
}

private struct RideEffortRatingBackground: View {
    let rating: Int?

    var body: some View {
        let top = RideEffortVisuals.backgroundTop(for: rating)
        let bottom = RideEffortVisuals.backgroundBottom(for: rating)
        ZStack {
            LinearGradient(
                colors: [top, bottom],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [Color.white.opacity(0.08), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 390
            )
        }
    }
}

struct RideEffortRatingScale: View {
    @Binding var selection: Int?

    // Coordinates measured in the 457×231 Apple reference frame (the mask asset uses the same frame).
    private let referenceWidth: CGFloat = 457
    private let referenceHeight: CGFloat = 231
    private let referenceBaseline: CGFloat = 223
    private let dotXs: [CGFloat] = [28.5, 70.5, 112.5, 161.2, 203.2, 244.63, 294.0, 335.72, 384.63, 426.63]

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let scaleY = height / referenceHeight
            ZStack {
                Image("RideEffortShapeMask")
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(Color.white.opacity(0.13))
                    .frame(width: width, height: height)
                    .allowsHitTesting(false)

                Canvas { context, size in
                    let unit = size.width / referenceWidth
                    let dots = dotCenters(width: size.width)
                    let dotY = 210.4 * size.height / referenceHeight
                    let diameter = 6 * unit
                    for dot in dots where dot.rating != selection {
                        let rect = CGRect(
                            x: dot.x - diameter / 2,
                            y: dotY - diameter / 2,
                            width: diameter,
                            height: diameter
                        )
                        context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.36)))
                    }
                    if let selection,
                       let dot = dots.first(where: { $0.rating == selection }) {
                        let barWidth = 41 * unit
                        let referenceX = dot.x / max(unit, 0.001)
                        let top = (191.288 - 0.3647 * referenceX) * scaleY
                        let bottom = referenceBaseline * scaleY
                        let rect = CGRect(
                            x: dot.x - barWidth / 2,
                            y: top,
                            width: barWidth,
                            height: bottom - top
                        )
                        context.fill(
                            Path(roundedRect: rect, cornerRadius: barWidth / 2),
                            with: .color(Color.white)
                        )
                    }
                }
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let dots = dotCenters(width: width)
                                guard let nearest = dots.min(by: { abs($0.x - value.location.x) < abs($1.x - value.location.x) }) else { return }
                                if selection != nearest.rating {
                                    selection = nearest.rating
                                    InraHaptics.selection()
                                }
                            }
                    )
            }
            .frame(width: width, height: height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("耗能评级，1 到 10")
        .accessibilityValue(selection.map { "\($0)，\(workoutRPELabel($0))" } ?? "未选择")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                selection = min(10, (selection ?? 0) + 1)
            case .decrement:
                selection = max(1, (selection ?? 11) - 1)
            @unknown default:
                break
            }
        }
    }

    private func dotCenters(width: CGFloat) -> [(rating: Int, x: CGFloat)] {
        dotXs.enumerated().map { index, x in
            (rating: index + 1, x: x * width / referenceWidth)
        }
    }

}
