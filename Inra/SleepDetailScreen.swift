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
                    SleepStageDistributionBar(totals: night.stageTotals)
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
                    SleepStageHistoryChart(days: recentDays, nights: recentNights, calendar: calendar)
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
