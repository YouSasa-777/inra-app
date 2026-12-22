import SwiftUI

enum SleepStage: Int, CaseIterable, Identifiable {
    case awake = 2
    case core = 3
    case deep = 4
    case rem = 5
    case unspecified = 6

    var id: Int { rawValue }

    static let displayOrder: [SleepStage] = [.deep, .core, .rem, .unspecified, .awake]

    init?(sampleValue: Double) {
        switch Int(sampleValue.rounded()) {
        case 1, 6: self = .unspecified
        case 2: self = .awake
        case 3: self = .core
        case 4: self = .deep
        case 5: self = .rem
        default: return nil
        }
    }

    var title: String {
        switch self {
        case .awake: return "清醒"
        case .core: return "核心睡眠"
        case .deep: return "深度睡眠"
        case .rem: return "REM"
        case .unspecified: return "未分类"
        }
    }

    var chartTitle: String {
        switch self {
        case .awake: return "清醒"
        case .core: return "核心"
        case .deep: return "深睡"
        case .rem: return "REM"
        case .unspecified: return "未分类"
        }
    }

    var isAsleep: Bool { self != .awake }

    var color: Color {
        switch self {
        case .awake: return Color.orange
        case .core: return Color(red: 0.34, green: 0.61, blue: 0.97)
        case .deep: return Color(red: 0.39, green: 0.32, blue: 0.89)
        case .rem: return Color(red: 0.26, green: 0.78, blue: 0.93)
        case .unspecified: return Color.gray.opacity(0.8)
        }
    }
}

struct SleepStageSegment: Identifiable {
    let id: String
    let stage: SleepStage
    let start: Date
    let end: Date
}

struct SleepStageTotal: Identifiable {
    let stage: SleepStage
    let seconds: Double
    var id: Int { stage.rawValue }
}

struct SleepNightSummary: Identifiable {
    let day: Date
    let segments: [SleepStageSegment]
    let asleepSeconds: Double
    let stageTotals: [SleepStageTotal]

    var id: Date { day }

    var bedtime: Date? {
        segments.map(\.start).min()
    }

    var wakeTime: Date? {
        segments.map(\.end).max()
    }

    var recordedStageSeconds: Double {
        stageTotals.reduce(0) { $0 + $1.seconds }
    }

    func seconds(for stage: SleepStage) -> Double {
        stageTotals.first { $0.stage == stage }?.seconds ?? 0
    }
}

enum SleepAnalysis {
    private static let asleepValues: Set<Int> = [1, 3, 4, 5, 6]

    static func nights(
        samples: [StoredHealthSample],
        now: Date = Date(),
        calendar: Calendar = .current,
        days: Int = 90
    ) -> [SleepNightSummary] {
        let today = calendar.startOfDay(for: now)
        return (0..<days).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return night(day: day, samples: samples, now: now, calendar: calendar)
        }.sorted { $0.day < $1.day }
    }

    static func night(
        day: Date,
        samples: [StoredHealthSample],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> SleepNightSummary? {
        let dayStart = calendar.startOfDay(for: day)
        guard let windowStart = calendar.date(byAdding: .hour, value: -6, to: dayStart),
              let noon = calendar.date(byAdding: .hour, value: 12, to: dayStart) else { return nil }
        let windowEnd = min(now, noon)
        guard windowEnd > windowStart else { return nil }

        var segments: [SleepStageSegment] = []
        var asleepIntervals: [(start: Date, end: Date)] = []
        for sample in samples {
            guard let stage = SleepStage(sampleValue: sample.value),
                  sample.endAt > windowStart, sample.startAt < windowEnd else { continue }
            let start = max(sample.startAt, windowStart)
            let end = min(sample.endAt, windowEnd)
            guard end > start else { continue }
            segments.append(SleepStageSegment(
                id: sample.uuid,
                stage: stage,
                start: start,
                end: end
            ))
            if asleepValues.contains(Int(sample.value.rounded())) {
                asleepIntervals.append((start, end))
            }
        }
        guard !segments.isEmpty else { return nil }

        // Same nightly asleep total definition as RecoveryEngine.sleepForNight:
        // merge overlapping asleep intervals and exclude awake-only time.
        asleepIntervals.sort { $0.start < $1.start }
        var merged: [(start: Date, end: Date)] = []
        for interval in asleepIntervals {
            if let last = merged.last, interval.start <= last.end {
                merged[merged.count - 1].end = max(last.end, interval.end)
            } else {
                merged.append(interval)
            }
        }
        let asleepSeconds = merged.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        guard asleepSeconds > 0 else { return nil }

        var byStage: [SleepStage: Double] = [:]
        for segment in segments {
            byStage[segment.stage, default: 0] += segment.end.timeIntervalSince(segment.start)
        }
        let totals = SleepStage.displayOrder.compactMap { stage -> SleepStageTotal? in
            guard let seconds = byStage[stage], seconds > 0 else { return nil }
            return SleepStageTotal(stage: stage, seconds: seconds)
        }

        segments.sort {
            if $0.start != $1.start { return $0.start < $1.start }
            return $0.end < $1.end
        }
        return SleepNightSummary(
            day: dayStart,
            segments: segments,
            asleepSeconds: asleepSeconds,
            stageTotals: totals
        )
    }
}

struct SleepStageDistributionBar: View {
    let totals: [SleepStageTotal]

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                let sum = totals.reduce(0) { $0 + $1.seconds }
                guard sum > 0 else { return }
                let gap: CGFloat = totals.count > 1 ? 2 : 0
                let available = max(1, size.width - gap * CGFloat(max(0, totals.count - 1)))
                var x: CGFloat = 0
                for total in totals {
                    let fraction = CGFloat(total.seconds / sum)
                    let width = max(2, available * fraction)
                    let rect = CGRect(x: x, y: 0, width: width, height: size.height)
                    context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(total.stage.color))
                    x += width + gap
                }
            }
        }
        .frame(height: 16)
        .accessibilityHidden(true)
    }
}

struct SleepStageHistoryChart: View {
    let days: [Date]
    let nights: [SleepNightSummary?]
    let calendar: Calendar
    @State private var selectedIndex: Int?

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let activeIndex = selectedIndex

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    guard !days.isEmpty, days.count == nights.count else { return }
                    let plot = CGRect(x: 40, y: 8, width: max(20, size.width - 46), height: max(20, size.height - 34))
                    let tickHours = [-6, 0, 6, 12]
                    for hour in tickHours {
                        let fraction = CGFloat(hour + 6) / 18
                        let y = plot.minY + plot.height * fraction
                        var line = Path()
                        line.move(to: CGPoint(x: plot.minX, y: y))
                        line.addLine(to: CGPoint(x: plot.maxX, y: y))
                        context.stroke(line, with: .color(Color.inraSeparator.opacity(0.55)), style: StrokeStyle(lineWidth: 0.6))
                        context.draw(
                            Text(String(format: "%02d:00", (24 + hour) % 24))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: plot.minX - 5, y: y),
                            anchor: .trailing
                        )
                    }

                    let slotWidth = plot.width / CGFloat(days.count)
                    let barWidth = min(16, max(1.5, slotWidth * 0.55))
                    for (index, night) in nights.enumerated() {
                        guard let night else { continue }
                        let centerX = plot.minX + slotWidth * (CGFloat(index) + 0.5)
                        let nightStart = calendar.startOfDay(for: days[index])
                        guard let domainStart = calendar.date(byAdding: .hour, value: -6, to: nightStart),
                              let domainEnd = calendar.date(byAdding: .hour, value: 12, to: nightStart) else { continue }
                        let domain = max(domainEnd.timeIntervalSince(domainStart), 1)

                        for segment in night.segments {
                            let start = max(segment.start, domainStart)
                            let end = min(segment.end, domainEnd)
                            guard end > start else { continue }
                            let y1 = plot.minY + plot.height * CGFloat(start.timeIntervalSince(domainStart) / domain)
                            let y2 = plot.minY + plot.height * CGFloat(end.timeIntervalSince(domainStart) / domain)
                            let rect = CGRect(x: centerX - barWidth / 2, y: y1, width: barWidth, height: max(1.2, y2 - y1))
                            let path = Path(roundedRect: rect, cornerRadius: min(3, barWidth / 3))
                            context.fill(path, with: .color(segment.stage.color))
                        }

                        if activeIndex == index {
                            var guide = Path()
                            guide.move(to: CGPoint(x: centerX, y: plot.minY))
                            guide.addLine(to: CGPoint(x: centerX, y: plot.maxY))
                            context.stroke(guide, with: .color(Color.white.opacity(0.35)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                        }
                    }

                    guard let first = days.first, let last = days.last else { return }
                    let labelIndexes = Array(Set([0, days.count / 2, days.count - 1])).sorted()
                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "M/d"
                    for index in labelIndexes {
                        let centerX = plot.minX + slotWidth * (CGFloat(index) + 0.5)
                        context.draw(
                            Text(formatter.string(from: days[index]))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: index == 0 ? plot.minX : (index == days.count - 1 ? plot.maxX : centerX), y: size.height - 10),
                            anchor: index == 0 ? .leading : (index == days.count - 1 ? .trailing : .center)
                        )
                    }
                    _ = first
                    _ = last
                }

                if let selectedIndex, selectedIndex < days.count, let night = nights[selectedIndex] {
                    ChartScrubReadout(
                        date: days[selectedIndex],
                        value: InraFormat.duration(night.asleepSeconds),
                        comparison: "睡眠阶段"
                    )
                    .position(
                        x: min(max(proxy.size.width * CGFloat(selectedIndex) / CGFloat(max(days.count, 1)), 100), max(100, width - 100)),
                        y: 16
                    )
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                guard !days.isEmpty, days.count == nights.count else { return }
                let plotMinX: CGFloat = 40
                let plotWidth = max(20, width - 46)
                let fraction = min(max((location.x - plotMinX) / plotWidth, 0), 0.9999)
                let index = min(max(Int(fraction * CGFloat(days.count)), 0), days.count - 1)
                if nights[index] != nil {
                    if selectedIndex != index {
                        selectedIndex = index
                        InraHaptics.selection()
                    }
                } else {
                    selectedIndex = nil
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("近期睡眠阶段柱状图。每晚一根圆角柱，按时间上下堆叠深睡、核心、REM、清醒和未分类阶段。")
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住横向拖动可查看某一晚的总睡眠时长")
    }

    private var accessibilitySelection: String {
        guard let selectedIndex, selectedIndex < days.count, let night = nights[selectedIndex] else {
            return "未选择日期，可按住横向拖动查看"
        }
        return "已选 \(InraFormat.shortDate(days[selectedIndex]))，\(InraFormat.duration(night.asleepSeconds))"
    }
}

/// Apple Health-style last-night hypnogram: the vertical level is the stage
/// and the horizontal position is the exact time, so the stage at any moment
/// is directly readable.
struct SleepStageHypnogram: View {
    let segments: [SleepStageSegment]
    let fallbackDay: Date
    @State private var selectedTime: Date?
    private let labelWidth: CGFloat = 58

    private var domain: (start: Date, end: Date) {
        let start = segments.map(\.start).min() ?? fallbackDay
        let end = segments.map(\.end).max() ?? start.addingTimeInterval(1)
        return (start, end > start ? end : start.addingTimeInterval(1))
    }

    private var levels: [SleepStage] {
        var levels: [SleepStage] = [.awake, .rem, .core, .deep]
        if segments.contains(where: { $0.stage == .unspecified }) {
            levels.append(.unspecified)
        }
        return levels
    }

    private var pickedSegment: SleepStageSegment? {
        guard let selectedTime else { return nil }
        return segments.first { $0.start <= selectedTime && selectedTime <= $0.end }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let domain = self.domain
            let levels = self.levels
            let activeSegment = pickedSegment
            let span = max(domain.end.timeIntervalSince(domain.start), 1)

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let plot = CGRect(
                        x: labelWidth,
                        y: 6,
                        width: max(20, size.width - labelWidth - 2),
                        height: max(24, size.height - 28)
                    )
                    let rowHeight = plot.height / CGFloat(levels.count)

                    for (index, stage) in levels.enumerated() {
                        let centerY = plot.minY + rowHeight * (CGFloat(index) + 0.5)
                        var line = Path()
                        line.move(to: CGPoint(x: plot.minX, y: centerY))
                        line.addLine(to: CGPoint(x: plot.maxX, y: centerY))
                        context.stroke(
                            line,
                            with: .color(Color.inraSeparator.opacity(0.5)),
                            style: StrokeStyle(lineWidth: 0.6)
                        )
                        context.draw(
                            Text(stage.chartTitle)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color.inraSecondaryText),
                            at: CGPoint(x: labelWidth - 6, y: centerY),
                            anchor: .trailing
                        )
                    }

                    // Thin vertical links at stage changes make the time of
                    // each transition clear without collapsing the timeline.
                    if segments.count > 1 {
                        for index in 1..<segments.count {
                            let previous = segments[index - 1]
                            let current = segments[index]
                            guard let previousLevel = levels.firstIndex(of: previous.stage),
                                  let currentLevel = levels.firstIndex(of: current.stage),
                                  previousLevel != currentLevel else { continue }
                            let x = plot.minX + plot.width * CGFloat(
                                min(max(current.start.timeIntervalSince(domain.start) / span, 0), 1)
                            )
                            var link = Path()
                            link.move(to: CGPoint(x: x, y: plot.minY + rowHeight * (CGFloat(previousLevel) + 0.5)))
                            link.addLine(to: CGPoint(x: x, y: plot.minY + rowHeight * (CGFloat(currentLevel) + 0.5)))
                            context.stroke(
                                link,
                                with: .color(Color.inraSecondaryText.opacity(0.28)),
                                style: StrokeStyle(lineWidth: 1, lineCap: .round)
                            )
                        }
                    }

                    let blockHeight = min(22, rowHeight * 0.62)
                    for segment in segments {
                        guard let level = levels.firstIndex(of: segment.stage) else { continue }
                        let start = max(segment.start, domain.start)
                        let end = min(segment.end, domain.end)
                        guard end > start else { continue }
                        let x1 = plot.minX + plot.width * CGFloat(start.timeIntervalSince(domain.start) / span)
                        let x2 = plot.minX + plot.width * CGFloat(end.timeIntervalSince(domain.start) / span)
                        let centerY = plot.minY + rowHeight * (CGFloat(level) + 0.5)
                        let rect = CGRect(
                            x: x1,
                            y: centerY - blockHeight / 2,
                            width: max(4, x2 - x1),
                            height: blockHeight
                        )
                        context.fill(
                            Path(roundedRect: rect, cornerRadius: min(6, blockHeight / 2)),
                            with: .color(segment.stage.color)
                        )
                    }

                    if let activeSegment, let selectedTime {
                        let x = plot.minX + plot.width * CGFloat(
                            min(max(selectedTime.timeIntervalSince(domain.start) / span, 0), 1)
                        )
                        var guide = Path()
                        guide.move(to: CGPoint(x: x, y: plot.minY))
                        guide.addLine(to: CGPoint(x: x, y: plot.maxY))
                        context.stroke(
                            guide,
                            with: .color(Color.white.opacity(0.42)),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])
                        )
                        _ = activeSegment
                    }

                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "HH:mm"
                    let tickCount = 4
                    for index in 0..<tickCount {
                        let fraction = CGFloat(index) / CGFloat(tickCount - 1)
                        let x = plot.minX + plot.width * fraction
                        let date = domain.start.addingTimeInterval(span * Double(fraction))
                        context.draw(
                            Text(formatter.string(from: date))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: x, y: size.height - 10),
                            anchor: index == 0 ? .leading : (index == tickCount - 1 ? .trailing : .center)
                        )
                    }
                }

                if let activeSegment, let selectedTime {
                    let plotWidth = max(20, width - labelWidth - 2)
                    let fraction = selectedTime.timeIntervalSince(domain.start) / span
                    let anchorX = labelWidth + plotWidth * CGFloat(min(max(fraction, 0), 1))
                    ChartScrubReadout(
                        date: selectedTime,
                        value: activeSegment.stage.chartTitle,
                        timeOnly: true
                    )
                    .position(x: min(max(anchorX, 72), max(72, width - 72)), y: 18)
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedTime = nil }) { location in
                let plot = CGRect(x: labelWidth, y: 6, width: max(20, width - labelWidth - 2), height: max(24, proxy.size.height - 28))
                let fraction = min(max((location.x - plot.minX) / max(plot.width, 1), 0), 0.9999)
                let target = domain.start.addingTimeInterval(span * Double(fraction))
                if let segment = segments.first(where: { target >= $0.start && target <= $0.end }) {
                    let pointInSegment = min(max(target, segment.start), segment.end)
                    if selectedTime != pointInSegment {
                        selectedTime = pointInSegment
                        InraHaptics.selection()
                    }
                } else {
                    selectedTime = nil
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("昨夜睡眠阶段时间轴。从上到下为清醒、REM、核心睡眠、深度睡眠。")
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住横向拖动可查看某一刻的睡眠阶段")
    }

    private var accessibilitySelection: String {
        let stages = SleepStage.displayOrder.map { stage -> String in
            let seconds = segments.filter { $0.stage == stage }.reduce(0) {
                $0 + $1.end.timeIntervalSince($1.start)
            }
            return "\(stage.chartTitle) \(InraFormat.duration(seconds))"
        }
        return stages.joined(separator: "，")
    }
}

/// The small capsule-bar chart the user asked to trial on Sleep first:
/// one gradient pill per night, colored by sleep duration, rounded at both ends.
struct SleepDurationPillChart: View {
    let days: [Date]
    let nights: [SleepNightSummary?]
    let calendar: Calendar
    @State private var selectedIndex: Int?

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let activeIndex = selectedIndex

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    guard !days.isEmpty, days.count == nights.count else { return }
                    let plot = CGRect(x: 0, y: 20, width: size.width, height: max(20, size.height - 20 - 24))
                    let maxHours = max(10, nights.compactMap { $0?.asleepSeconds }.max().map { $0 / 3600 } ?? 10)
                    let slotWidth = plot.width / CGFloat(days.count)
                    let barWidth = min(15, max(2, slotWidth * 0.52))
                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "M/d"

                    // Two quiet guides, like the reference capsule chart.
                    for fraction in [CGFloat(1) / 3, CGFloat(2) / 3] {
                        let x = plot.minX + plot.width * fraction
                        var guide = Path()
                        guide.move(to: CGPoint(x: x, y: plot.minY))
                        guide.addLine(to: CGPoint(x: x, y: plot.maxY))
                        context.stroke(
                            guide,
                            with: .color(Color.inraSeparator.opacity(0.45)),
                            style: StrokeStyle(lineWidth: 0.6)
                        )
                    }

                    for (index, night) in nights.enumerated() {
                        guard let night else { continue }
                        let hours = night.asleepSeconds / 3600
                        let fraction = CGFloat(min(max(hours / maxHours, 0), 1))
                        let barHeight = max(4, plot.height * fraction)
                        let centerX = plot.minX + slotWidth * (CGFloat(index) + 0.5)
                        let rect = CGRect(
                            x: centerX - barWidth / 2,
                            y: plot.maxY - barHeight,
                            width: barWidth,
                            height: barHeight
                        )
                        let colors = gradientColors(for: hours)
                        context.fill(
                            Path(roundedRect: rect, cornerRadius: barWidth / 2),
                            with: .linearGradient(
                                Gradient(colors: colors),
                                startPoint: CGPoint(x: rect.midX, y: rect.minY),
                                endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                            )
                        )
                        if activeIndex == index {
                            context.stroke(
                                Path(roundedRect: rect.insetBy(dx: -1.5, dy: -1.5), cornerRadius: barWidth / 2 + 1.5),
                                with: .color(Color.white.opacity(0.75)),
                                style: StrokeStyle(lineWidth: 1.1)
                            )
                        }
                    }

                    let labelIndexes = Array(Set([0, days.count / 2, days.count - 1])).sorted()
                    for index in labelIndexes {
                        let centerX = plot.minX + slotWidth * (CGFloat(index) + 0.5)
                        context.draw(
                            Text(formatter.string(from: days[index]))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(
                                x: index == 0 ? plot.minX : (index == days.count - 1 ? plot.maxX : centerX),
                                y: size.height - 8
                            ),
                            anchor: index == 0 ? .leading : (index == days.count - 1 ? .trailing : .center)
                        )
                    }
                }

                if let activeIndex, activeIndex < days.count, let night = nights[activeIndex] {
                    ChartScrubReadout(
                        date: days[activeIndex],
                        value: InraFormat.duration(night.asleepSeconds)
                    )
                    .position(
                        x: min(max(width * CGFloat(activeIndex) / CGFloat(max(days.count, 1)), 86), max(86, width - 86)),
                        y: 14
                    )
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                guard !days.isEmpty, days.count == nights.count else { return }
                let fraction = min(max(location.x / max(width, 1), 0), 0.9999)
                let index = min(max(Int(fraction * CGFloat(days.count)), 0), days.count - 1)
                if nights[index] != nil {
                    if selectedIndex != index {
                        selectedIndex = index
                        InraHaptics.selection()
                    }
                } else {
                    selectedIndex = nil
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("近期睡眠时长柱状图。每晚一根圆角胶囊柱，颜色从青绿到蓝紫再到粉色表示睡眠时长由短到长。")
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住横向拖动可查看某一晚的睡眠时长")
    }

    private var accessibilitySelection: String {
        guard let selectedIndex, selectedIndex < days.count, let night = nights[selectedIndex] else {
            return "未选择日期，可按住横向拖动查看"
        }
        return "已选 \(InraFormat.shortDate(days[selectedIndex]))，\(InraFormat.duration(night.asleepSeconds))"
    }

    private func gradientColors(for hours: Double) -> [Color] {
        if hours >= 8 {
            return [
                Color(red: 0.96, green: 0.38, blue: 0.74),
                Color(red: 0.54, green: 0.40, blue: 0.98),
            ]
        }
        if hours >= 6.5 {
            return [
                Color(red: 0.55, green: 0.48, blue: 0.98),
                Color(red: 0.32, green: 0.53, blue: 0.95),
            ]
        }
        return [
            Color(red: 0.47, green: 0.88, blue: 0.78),
            Color(red: 0.35, green: 0.61, blue: 0.96),
        ]
    }
}

/// The recent-sleep chart keeps the original Apple-style content (time of
/// night + stage colors) but changes only the shape: each night is one rounded
/// capsule, clipped from bedtime to wake time and filled by its stage segments.
struct SleepStageCapsuleHistoryChart: View {
    let days: [Date]
    let nights: [SleepNightSummary?]
    let calendar: Calendar
    @State private var selectedIndex: Int?

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let activeIndex = selectedIndex

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    guard !days.isEmpty, days.count == nights.count else { return }
                    let plot = CGRect(x: 40, y: 8, width: max(20, size.width - 46), height: max(20, size.height - 34))
                    let tickHours = [-6, 0, 6, 12]
                    for hour in tickHours {
                        let fraction = CGFloat(hour + 6) / 18
                        let y = plot.minY + plot.height * fraction
                        var line = Path()
                        line.move(to: CGPoint(x: plot.minX, y: y))
                        line.addLine(to: CGPoint(x: plot.maxX, y: y))
                        context.stroke(
                            line,
                            with: .color(Color.inraSeparator.opacity(0.55)),
                            style: StrokeStyle(lineWidth: 0.6)
                        )
                        context.draw(
                            Text(String(format: "%02d:00", (24 + hour) % 24))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(x: plot.minX - 5, y: y),
                            anchor: .trailing
                        )
                    }

                    let slotWidth = plot.width / CGFloat(days.count)
                    let barWidth = min(18, max(2, slotWidth * 0.56))
                    for (index, night) in nights.enumerated() {
                        guard let night,
                              let bedtime = night.bedtime,
                              let wakeTime = night.wakeTime else { continue }
                        let nightStart = calendar.startOfDay(for: days[index])
                        guard let domainStart = calendar.date(byAdding: .hour, value: -6, to: nightStart),
                              let domainEnd = calendar.date(byAdding: .hour, value: 12, to: nightStart) else { continue }
                        let domain = max(domainEnd.timeIntervalSince(domainStart), 1)
                        let centerX = plot.minX + slotWidth * (CGFloat(index) + 0.5)

                        func yFor(_ date: Date) -> CGFloat {
                            plot.minY + plot.height * CGFloat(date.timeIntervalSince(domainStart) / domain)
                        }

                        let top = max(plot.minY, yFor(bedtime))
                        let bottom = min(plot.maxY, yFor(wakeTime))
                        let capsuleHeight = max(barWidth, bottom - top)
                        let capsuleRect = CGRect(
                            x: centerX - barWidth / 2,
                            y: top,
                            width: barWidth,
                            height: min(capsuleHeight, plot.height)
                        )

                        // Clip the stage strips to one capsule so the outer
                        // silhouette is two rounded ends, not many loose blocks.
                        context.drawLayer { layer in
                            layer.clip(to: Path(roundedRect: capsuleRect, cornerRadius: barWidth / 2))
                            for segment in night.segments {
                                let start = max(segment.start, domainStart)
                                let end = min(segment.end, domainEnd)
                                guard end > start else { continue }
                                let y1 = yFor(start)
                                let y2 = yFor(end)
                                let rect = CGRect(
                                    x: capsuleRect.minX - 0.5,
                                    y: y1,
                                    width: barWidth + 1,
                                    height: max(1, y2 - y1 + 0.5)
                                )
                                layer.fill(Path(rect), with: .color(segment.stage.color))
                            }
                        }

                        if activeIndex == index {
                            context.stroke(
                                Path(
                                    roundedRect: capsuleRect.insetBy(dx: -1.5, dy: -1.5),
                                    cornerRadius: barWidth / 2 + 1.5
                                ),
                                with: .color(Color.white.opacity(0.75)),
                                style: StrokeStyle(lineWidth: 1)
                            )
                        }
                    }

                    let labelIndexes = Array(Set([0, days.count / 2, days.count - 1])).sorted()
                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "zh_CN")
                    formatter.dateFormat = "M/d"
                    for index in labelIndexes {
                        let centerX = plot.minX + slotWidth * (CGFloat(index) + 0.5)
                        context.draw(
                            Text(formatter.string(from: days[index]))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color.inraTertiaryText),
                            at: CGPoint(
                                x: index == 0 ? plot.minX : (index == days.count - 1 ? plot.maxX : centerX),
                                y: size.height - 10
                            ),
                            anchor: index == 0 ? .leading : (index == days.count - 1 ? .trailing : .center)
                        )
                    }
                }

                if let activeIndex, activeIndex < days.count, let night = nights[activeIndex],
                   let bedtime = night.bedtime, let wakeTime = night.wakeTime {
                    ChartScrubReadout(
                        date: days[activeIndex],
                        value: InraFormat.duration(night.asleepSeconds),
                        comparison: "\(chartTime(bedtime))–\(chartTime(wakeTime))"
                    )
                    .position(
                        x: min(max(width * CGFloat(activeIndex) / CGFloat(max(days.count, 1)), 110), max(110, width - 110)),
                        y: 16
                    )
                    .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .chartScrubGesture(onEnded: { selectedIndex = nil }) { location in
                guard !days.isEmpty, days.count == nights.count else { return }
                let plotMinX: CGFloat = 40
                let plotWidth = max(20, width - 46)
                let fraction = min(max((location.x - plotMinX) / plotWidth, 0), 0.9999)
                let index = min(max(Int(fraction * CGFloat(days.count)), 0), days.count - 1)
                if nights[index] != nil {
                    if selectedIndex != index {
                        selectedIndex = index
                        InraHaptics.selection()
                    }
                } else {
                    selectedIndex = nil
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("近期睡眠阶段胶囊柱图。每晚一根纵向胶囊柱，从入睡到清醒；柱内颜色表示深睡、核心、REM、清醒和未分类阶段。")
        .accessibilityValue(accessibilitySelection)
        .accessibilityHint("在图表上按住横向拖动可查看某一晚的睡眠时段、总时长与阶段")
    }

    private var accessibilitySelection: String {
        guard let selectedIndex, selectedIndex < days.count, let night = nights[selectedIndex] else {
            return "未选择日期，可按住横向拖动查看"
        }
        let bedWake: String
        if let bed = night.bedtime, let wake = night.wakeTime {
            bedWake = "，\(chartTime(bed))–\(chartTime(wake))"
        } else {
            bedWake = ""
        }
        return "已选 \(InraFormat.shortDate(days[selectedIndex]))\(bedWake)，\(InraFormat.duration(night.asleepSeconds))"
    }

    private func chartTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

struct SleepDetailScreen: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var range: TrendRange = .week
    @State private var showMethod = false

    private var assessment: RecoveryAssessment { model.recovery }
    private var calendar: Calendar { .current }

    private var todayNight: SleepNightSummary? {
        let today = calendar.startOfDay(for: Date())
        return model.sleepNights.first { calendar.isDate($0.day, inSameDayAs: today) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                sleepDetailCard
                sleepAnalysisCard
                recentSleepCard
                methodCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("睡眠")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Label("昨夜睡眠", systemImage: "moon.stars.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Text("更新于 \(updatedTimeText)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
                Text(InraFormat.duration(assessment.lastNightSleepSeconds))
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.inraText)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                if let todayNight, let bed = todayNight.bedtime, let wake = todayNight.wakeTime {
                    Text("\(timeText(bed)) – \(timeText(wake))")
                        .font(.footnote.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
        }
    }

    @ViewBuilder
    private var sleepDetailCard: some View {
        InraCard {
            if let night = todayNight {
                let total = night.recordedStageSeconds
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("睡眠详情")
                            .font(.system(size: 20, weight: .semibold))
                            .tracking(-0.2)
                            .foregroundStyle(Color.inraText)
                        Spacer(minLength: 8)
                        if let bed = night.bedtime, let wake = night.wakeTime {
                            Text("\(timeText(bed)) – \(timeText(wake))")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                    SleepStageHypnogram(segments: night.segments, fallbackDay: night.day)
                        .frame(height: 210)
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(night.stageTotals) { stage in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(stage.stage.color)
                                    .frame(width: 8, height: 8)
                                Text(stage.stage.title)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                Spacer(minLength: 8)
                                Text(InraFormat.duration(stage.seconds))
                                    .font(.footnote.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inraText)
                                Text(percentageText(stage.seconds, total: total))
                                    .font(.footnote)
                                    .monospacedDigit()
                                    .foregroundStyle(Color.inraSecondaryText)
                                    .frame(width: 42, alignment: .trailing)
                            }
                        }
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("睡眠详情")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("昨夜还没有读到完整的睡眠阶段。下拉刷新后再看看。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
        }
    }

    @ViewBuilder
    private var sleepAnalysisCard: some View {
        if let todayNight {
            InraCard {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 7) {
                        Image(systemName: "lightbulb.max.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                        Text("睡眠分析")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                    }
                    Text(analysisText(todayNight))
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var recentSleepCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                InraSectionTitle(title: "近期睡眠")
                Picker("范围", selection: $range) {
                    ForEach(TrendRange.allCases) { range in
                        Text(range.title).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                if recentNights.allSatisfy({ $0 == nil }) {
                    Text("这段时间还没有睡眠阶段样本。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .frame(maxWidth: .infinity, minHeight: 150)
                } else {
                    SleepStageCapsuleHistoryChart(days: recentDays, nights: recentNights, calendar: calendar)
                        .frame(height: 220)
                }
            }
        }
    }

    private var methodCard: some View {
        InraCard {
            DisclosureGroup(isExpanded: $showMethod) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("睡眠时长来自 Apple Watch 的睡眠阶段记录。只累计核心、深睡、REM 和未分类睡眠；中途清醒不计入睡眠时长。睡眠时段按苹果健康的阶段样本合并，缺失日期不补点、不插值。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("阶段映射：清醒 = 2，核心 = 3，深睡 = 4，REM = 5，未分类 = 1 或 6。睡眠详情里的阶段占比以昨夜记录到的全部阶段时长为分母；参考时长是通用参考，不是个人目标。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("近期睡眠胶囊柱：每晚一根纵向胶囊，从入睡到清醒，实际时间位置不变；柱内颜色代表睡眠阶段：深睡紫、核心蓝、REM 青、清醒橙、未分类灰。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    InraTrustStrip(
                        source: "Apple 健康 · 睡眠阶段",
                        updatedAt: model.healthUpdatedAt.map(InraFormat.shortDate),
                        facts: [
                            InraTrustFact(label: "近 7 晚", value: "\(recentSevenNightCount)/7 晚有阶段"),
                            InraTrustFact(label: "参考时长", value: "\(String(format: "%.0f", assessment.sleepReferenceHours)) 小时"),
                        ],
                        badge: model.healthIsShowingCachedSnapshot ? "含快照值" : nil
                    )
                }
                .padding(.top, 8)
            } label: {
                Label("计算方式", systemImage: "doc.text.magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.inraText)
            }
            .tint(Color.inraSecondaryText)
        }
    }

    private var recentDays: [Date] {
        let today = calendar.startOfDay(for: Date())
        return (0..<range.rawValue).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }
    }

    private var recentNights: [SleepNightSummary?] {
        let byDay = Dictionary(uniqueKeysWithValues: model.sleepNights.map {
            (calendar.startOfDay(for: $0.day), $0)
        })
        return recentDays.map { byDay[$0] }
    }

    private var recentSevenNightCount: Int {
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        return model.sleepNights.filter { $0.day >= start && $0.day <= today }.count
    }

    private var updatedTimeText: String {
        guard let date = model.healthUpdatedAt else { return "—" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func percentageText(_ seconds: Double, total: Double) -> String {
        guard total > 0 else { return "—" }
        let rounded = Int((seconds / total * 100).rounded())
        if seconds > 0, rounded == 0 { return "<1%" }
        return "\(rounded)%"
    }

    private func analysisText(_ night: SleepNightSummary) -> String {
        let hours = (assessment.lastNightSleepSeconds ?? night.asleepSeconds) / 3600
        let reference = assessment.sleepReferenceHours
        let duration = InraFormat.duration(assessment.lastNightSleepSeconds ?? night.asleepSeconds)
        let deep = night.seconds(for: .deep)
        let rem = night.seconds(for: .rem)
        let awake = night.seconds(for: .awake)
        var parts: [String] = ["昨夜睡眠 \(duration)，参考时长约 \(String(format: "%.0f", reference)) 小时。"]
        if hours < reference - 1 {
            parts.append("睡眠时长比参考少 \(String(format: "%.1f", reference - hours)) 小时；今天如果安排训练，先看自己的精力和恢复感。")
        } else {
            parts.append("睡眠时长达到或高于参考值；仍要结合白天的精力和恢复感。")
        }
        if deep > 0 || rem > 0 {
            parts.append("昨夜深睡 \(InraFormat.duration(deep))、REM \(InraFormat.duration(rem))。这些阶段没有统一的“好 / 坏”线，更适合看自己的长期变化。")
        }
        if awake > 0 {
            parts.append("夜间记录到清醒 \(InraFormat.duration(awake))。")
        }
        return parts.joined(separator: "")
    }
}
