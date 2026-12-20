import SwiftUI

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
    static let fitness = Color.inraDynamic(light: 0x1768D8, dark: 0x5AA7FF)
    static let fatigue = Color.inraDynamic(light: 0x8739C8, dark: 0xC074FF)
    static let ramp = Color.inraDynamic(light: 0x16884B, dark: 0x46D782)
    static let highLoad = Color.inraDynamic(light: 0xC62F31, dark: 0xFF5B5F)
    static let strained = Color.inraDynamic(light: 0xB36A0C, dark: 0xFFB340)
    static let balanced = Color.inraDynamic(light: 0x197B4C, dark: 0x46D782)
    static let fresh = Color.inraDynamic(light: 0x1768D8, dark: 0x5AA7FF)
}

enum TrainingLoadStatus {
    case insufficient
    case highLoad
    case strained
    case balanced
    case fresh

    var title: String {
        switch self {
        case .insufficient: return "数据还在积累"
        case .highLoad: return "负荷过高"
        case .strained: return "疲劳累积"
        case .balanced: return "负荷平衡"
        case .fresh: return "恢复良好"
        }
    }

    var detail: String {
        switch self {
        case .insufficient: return "需要至少 14 天、3 次带 TSS 的骑行，体能和疲劳才更有参考意义。"
        case .highLoad: return "近期训练压力明显高于长期基础，先安排恢复。"
        case .strained: return "近期疲劳已经高于体能基础，可以降低强度或安排轻松活动。"
        case .balanced: return "近期训练压力和长期基础大致匹配。"
        case .fresh: return "近期训练压力低于长期基础，身体还有余量。"
        }
    }

    var tint: Color {
        switch self {
        case .insufficient: return Color.inraSecondaryText
        case .highLoad: return TrainingLoadPalette.highLoad
        case .strained: return TrainingLoadPalette.strained
        case .balanced: return TrainingLoadPalette.balanced
        case .fresh: return TrainingLoadPalette.fresh
        }
    }
}

/// The Inra training-load model. It deliberately uses only rides with a TSS:
///
/// - CTL (体能): exponentially weighted daily TSS with a 42-day time constant.
/// - ATL (疲劳): the same with a 7-day time constant.
/// - TSB (状态): CTL − ATL, displayed as the standard absolute TrainingPeaks-style form.
/// - Ramp rate (坡度): the average daily change in CTL over the last seven days.
///
/// `formPercent` is also computed for diagnostics, but the UI uses absolute TSB
/// because the percentage becomes extreme when only a few weeks of history exist.
struct TrainingLoadAnalytics {
    let points: [TrainingLoadPoint]
    let tssRideCount: Int
    let totalRideCount: Int

    var latest: TrainingLoadPoint? { points.last }

    var hasEnoughHistory: Bool {
        guard let latest else { return false }
        return tssRideCount >= 3 && points.count >= 14 && latest.ctl > 0
    }

    var status: TrainingLoadStatus {
        guard hasEnoughHistory, let latest else { return .insufficient }
        if latest.tsb <= -30 { return .highLoad }
        if latest.tsb <= -10 { return .strained }
        if latest.tsb >= 5 { return .fresh }
        return .balanced
    }

    static func compute(rides: [RideSummary], now: Date = Date()) -> TrainingLoadAnalytics {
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
            return TrainingLoadAnalytics(points: [], tssRideCount: tssRideCount, totalRideCount: rides.count)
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

        return TrainingLoadAnalytics(points: points, tssRideCount: tssRideCount, totalRideCount: rides.count)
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

    private let windows = [14, 42, 90]

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "体能",
                onRefresh: { await model.syncNow() },
                neutralBackground: true
            ) {
                let analytics = TrainingLoadAnalytics.compute(rides: model.rides, now: Date())
                let points = windowPoints(from: analytics.points)
                let latest = analytics.latest
                let ready = analytics.hasEnoughHistory

                VStack(alignment: .leading, spacing: 16) {
                    if analytics.points.isEmpty {
                        emptyCard
                    } else {
                        statusHeader(analytics)
                        metricStrip(analytics)
                        windowPicker

                        if ready && points.count >= 2 {
                            TrainingLoadChartCard(
                                title: "坡度",
                                caption: "近 7 天体能的日均变化"
                            ) {
                                TrainingLoadChart(
                                    points: points,
                                    series: [
                                        TrainingLoadSeries(
                                            id: "ramp",
                                            values: points.map(\.rampRate),
                                            color: TrainingLoadPalette.ramp,
                                            fillOpacity: 0.10
                                        )
                                    ],
                                    yDomain: trainingLoadDomain(points.map(\.rampRate), grid: 0.5, includeZero: true),
                                    labelDigits: 1,
                                    showsZeroLine: true,
                                    height: 86
                                )
                            }

                            TrainingLoadChartCard(title: "体能 / 疲劳", caption: nil) {
                                TrainingLoadChart(
                                    points: points,
                                    series: [
                                        TrainingLoadSeries(
                                            id: "fatigue",
                                            values: points.map(\.atl),
                                            color: TrainingLoadPalette.fatigue,
                                            fillOpacity: 0.16
                                        ),
                                        TrainingLoadSeries(
                                            id: "fitness",
                                            values: points.map(\.ctl),
                                            color: TrainingLoadPalette.fitness,
                                            fillOpacity: 0.12
                                        )
                                    ],
                                    yDomain: trainingLoadDomain(
                                        points.flatMap { [$0.ctl, $0.atl] },
                                        grid: 10,
                                        includeZero: true
                                    ),
                                    labelDigits: 0,
                                    showsZeroLine: true,
                                    height: 112
                                )
                                HStack(spacing: 14) {
                                    legendDot("体能", color: TrainingLoadPalette.fitness)
                                    legendDot("疲劳", color: TrainingLoadPalette.fatigue)
                                }
                                .padding(.top, 1)
                            }

                            TrainingLoadChartCard(title: "状态", caption: "体能 − 疲劳（TSB）") {
                                TrainingLoadChart(
                                    points: points,
                                    series: [
                                        TrainingLoadSeries(
                                            id: "form",
                                            values: points.map(\.tsb),
                                            color: Color.inraSecondaryText.opacity(0.95),
                                            fillOpacity: 0
                                        )
                                    ],
                                    yDomain: trainingLoadDomain(points.map(\.tsb), grid: 10, includeZero: true),
                                    labelDigits: 0,
                                    showsZeroLine: true,
                                    height: 104
                                )
                            }
                        } else {
                            insufficientCard(analytics)
                        }

                        if let latest, ready {
                            Text("体能 = 42 天 CTL · 疲劳 = 7 天 ATL · 状态 = 体能 − 疲劳 · 坡度 = 近 7 天体能日均变化。只使用已同步骑行中的 TSS。")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.inraSecondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 2)
                        }

                        NavigationLink {
                            CyclingCapacityDetailView()
                        } label: {
                            HStack {
                                Text("查看累计骑行数据")
                                    .font(.system(size: 14, weight: .medium))
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(Color.inraSecondaryText)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 40)
            }
        }
    }

    private func windowPoints(from all: [TrainingLoadPoint]) -> [TrainingLoadPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let cutoff = calendar.date(byAdding: .day, value: -(windowDays - 1), to: today) else {
            return Array(all.suffix(windowDays))
        }
        return all.filter { $0.date >= cutoff }
    }

    private func statusHeader(_ analytics: TrainingLoadAnalytics) -> some View {
        VStack(spacing: 6) {
            Text(analytics.status.title)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(analytics.status.tint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(analytics.status.detail)
                .font(.system(size: 13))
                .foregroundStyle(Color.inraSecondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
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
                    value: ready ? trainingLoadValue(latest?.tsb, digits: 0) : "—",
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

    private var windowPicker: some View {
        HStack(spacing: 4) {
            ForEach(windows, id: \.self) { days in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        windowDays = days
                    }
                } label: {
                    Text("\(days) 天")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(windowDays == days ? Color.inraText : Color.inraSecondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(windowDays == days ? Color.white.opacity(0.11) : Color.clear)
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.inraModuleCard)
        }
    }

    private func legendDot(_ title: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.inraSecondaryText)
        }
    }

    private var emptyCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("还没有足够的骑行")
                    .font(.system(size: 18, weight: .semibold))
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
                    .font(.system(size: 17, weight: .semibold))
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

private struct TrainingLoadMetricCell: View {
    let title: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.inraSecondaryText)
            Rectangle()
                .fill(accent)
                .frame(width: 22, height: 2)
            Text(value)
                .font(.system(size: 26, weight: .medium))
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

    private var ticks: [Double] {
        let low = yDomain.lowerBound
        let high = yDomain.upperBound
        return [low, (low + high) / 2, high]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let chartHeight = proxy.size.height
                let plotWidth = max(1, width - 30)
                let count = points.count

                ZStack(alignment: .topLeading) {
                    ForEach(ticks.indices, id: \.self) { index in
                        let tick = ticks[index]
                        let y = plotY(tick, height: chartHeight)
                        Rectangle()
                            .fill(Color.inraSeparator.opacity(0.55))
                            .frame(width: plotWidth, height: 0.6)
                            .position(x: plotWidth / 2, y: y)
                        Text(String(format: "%.\(labelDigits)f", tick))
                            .font(.system(size: 10))
                            .monospacedDigit()
                            .foregroundStyle(Color.inraTertiaryText)
                            .frame(width: 28, alignment: .trailing)
                            .position(x: width - 14, y: y)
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

                    ForEach(Array(series.enumerated()), id: \.offset) { _, line in
                        if line.fillOpacity > 0 {
                            areaPath(line.values, plotWidth: plotWidth, height: chartHeight)
                                .fill(line.color.opacity(line.fillOpacity))
                        }
                        linePath(line.values, plotWidth: plotWidth, height: chartHeight)
                            .stroke(
                                line.color,
                                style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                            )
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
            .font(.system(size: 10.5))
            .foregroundStyle(Color.inraTertiaryText)
            .padding(.trailing, 2)
        }
    }

    private func xPosition(_ index: Int, count: Int, plotWidth: CGFloat) -> CGFloat {
        count > 1 ? plotWidth * CGFloat(index) / CGFloat(count - 1) : plotWidth / 2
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
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 4)
                    if let caption {
                        Text(caption)
                            .font(.system(size: 11))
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
