import SwiftUI

// Native drawing of the summary rings agreed in the web visual review.
// The ring is an instrument, never a decorative progress arc:
//   * status: fixed semantic bands + current-value marker;
//   * reference: same-hue track, missing notch at the personal reference;
//   * level: only Body Battery's bounded 0...100 remaining charge.
// The brush follows the same metric's InraChartStyle preference.

enum SummaryRingGaugeKind {
    case status(SummaryStatusRingModel)
    case reference(SummaryReferenceRingModel?)
    case level(SummaryLevelRingModel)
}

struct SummaryRingDescriptor {
    let kind: SummaryRingGaugeKind
    let valueText: String
    let unit: String
    let accessibilityText: String

    var statusLabel: String? {
        if case .status(let model) = kind { return model.statusLabel }
        return nil
    }
}

extension SummaryRingColorRole {
    fileprivate var color: Color {
        switch self {
        case .red: return InraModulePalette.red
        case .orange: return InraModulePalette.orange
        case .yellow: return InraModulePalette.yellow
        case .green: return InraModulePalette.green
        case .gray: return TrainingLoadPalette.grey
        case .blue: return InraModulePalette.blue
        }
    }
}

struct SummaryRingGauge: View {
    let ring: SummaryRingDescriptor
    let tint: Color
    let style: InraChartStyle
    let size: CGFloat
    let showsCenterValue: Bool

    fileprivate static let startDegrees = 135.0
    fileprivate static let sweepDegrees = 270.0
    private static let tickCount = 37

    var body: some View {
        ZStack {
            Canvas { context, canvasSize in
                let side = min(canvasSize.width, canvasSize.height)
                guard side > 0 else { return }
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                draw(
                    context: &context,
                    center: center,
                    side: side
                )
            }
            if showsCenterValue {
                centerValue
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(ring.accessibilityText))
    }

    private var centerValue: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(ring.valueText)
                .font(.inraSystem(size: centerValueSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .layoutPriority(1)
            if !ring.unit.isEmpty {
                Text(ring.unit)
                    .font(.inraSystem(size: 9.5, weight: .regular))
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
        }
        .frame(width: size * 0.68)
        .accessibilityHidden(true)
    }

    private var centerValueSize: CGFloat {
        switch ring.kind {
        case .status:
            return size * 0.36
        case .reference, .level:
            return ring.valueText.count >= 4 ? size * 0.30 : size * 0.35
        }
    }

    // MARK: Drawing

    private func draw(context: inout GraphicsContext, center: CGPoint, side: CGFloat) {
        let marker = Color.inraText
        let neutral = Color.inraTertiaryText.opacity(0.55)
        switch ring.kind {
        case .status(let model):
            if style == .line {
                drawStatusLine(
                    context: &context, center: center, side: side,
                    model: model, marker: marker, neutral: neutral
                )
            } else {
                drawStatusCapsules(
                    context: &context, center: center, side: side,
                    model: model, marker: marker, neutral: neutral
                )
            }
        case .reference(let model):
            if style == .line {
                drawReferenceLine(
                    context: &context, center: center, side: side,
                    model: model, tint: tint, marker: marker, neutral: neutral
                )
            } else {
                drawReferenceCapsules(
                    context: &context, center: center, side: side,
                    model: model, tint: tint, marker: marker, neutral: neutral
                )
            }
        case .level(let model):
            if style == .line {
                drawLevelLine(
                    context: &context, center: center, side: side,
                    progress: model.progress, tint: tint, neutral: neutral
                )
            } else {
                drawLevelCapsules(
                    context: &context, center: center, side: side,
                    progress: model.progress, tint: tint, neutral: neutral
                )
            }
        }
    }

    private func drawStatusCapsules(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        model: SummaryStatusRingModel,
        marker: Color,
        neutral: Color
    ) {
        let active = model.valueFraction != nil
        for index in 0..<Self.tickCount {
            let t = Double(index) / Double(Self.tickCount - 1)
            let angle = Self.startDegrees + Self.sweepDegrees * t
            let color: Color
            if model.valueFraction == nil {
                color = neutral
            } else {
                color = model.bands.first(where: { t >= $0.lowerFraction && t <= $0.upperFraction })?.color.color
                    ?? neutral
            }
            strokeTick(
                context: &context, center: center, side: side, angle: angle,
                opacity: active ? 1 : 0.72, tint: color
            )
        }
        if let fraction = model.valueFraction {
            drawMarker(
                context: &context, center: center, side: side,
                angle: Self.startDegrees + Self.sweepDegrees * fraction,
                inner: 0.334, outer: 0.493, width: 0.043, color: marker
            )
        }
    }

    private func drawStatusLine(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        model: SummaryStatusRingModel,
        marker: Color,
        neutral: Color
    ) {
        guard model.valueFraction != nil else {
            strokeArc(
                context: &context, center: center, side: side,
                start: Self.startDegrees, end: Self.startDegrees + Self.sweepDegrees,
                radius: 0.41, width: 0.052, color: neutral, opacity: 0.72, cap: .round
            )
            return
        }
        // Ordinary curve: continuous colour blocks, separated only at a real
        // status boundary. Colour never changes without a meaning change.
        for band in model.bands {
            let inset = 1.2
            let from = Self.startDegrees + Self.sweepDegrees * band.lowerFraction
                + (band.lowerFraction > 0 ? inset : 0)
            let to = Self.startDegrees + Self.sweepDegrees * band.upperFraction
                - (band.upperFraction < 1 ? inset : 0)
            guard to > from else { continue }
            strokeArc(
                context: &context, center: center, side: side,
                start: from, end: to,
                radius: 0.41, width: 0.052, color: band.color.color, opacity: 1, cap: .butt
            )
        }
        if let fraction = model.valueFraction {
            drawMarker(
                context: &context, center: center, side: side,
                angle: Self.startDegrees + Self.sweepDegrees * fraction,
                inner: 0.334, outer: 0.493, width: 0.043, color: marker
            )
        }
    }

    private func drawReferenceCapsules(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        model: SummaryReferenceRingModel?,
        tint: Color,
        marker: Color,
        neutral: Color
    ) {
        let mean = Self.startDegrees + Self.sweepDegrees / 2
        let normalized = model?.normalizedDeviation ?? 0
        let currentAngle = mean + normalized * (Self.sweepDegrees / 2)
        for index in 0..<Self.tickCount {
            let t = Double(index) / Double(Self.tickCount - 1)
            let angle = Self.startDegrees + Self.sweepDegrees * t
            // One capsule is omitted at the seven-day reference. The wider
            // empty slot is the same notch as in the ordinary-curve ring.
            if model != nil, abs(angle - mean) < 3.8 { continue }
            let active: Bool
            if let model {
                active = normalized > 0
                    ? (angle > mean && angle <= currentAngle + 0.01)
                    : (angle < mean && angle >= currentAngle - 0.01)
                _ = model
            } else {
                active = false
            }
            strokeTick(
                context: &context, center: center, side: side, angle: angle,
                opacity: model == nil ? 0.72 : (active ? 1 : 0.24),
                tint: model == nil ? neutral : tint
            )
        }
        if model != nil {
            drawMarker(
                context: &context, center: center, side: side, angle: currentAngle,
                inner: 0.334, outer: 0.493, width: 0.043, color: marker
            )
        }
    }

    private func drawReferenceLine(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        model: SummaryReferenceRingModel?,
        tint: Color,
        marker: Color,
        neutral: Color
    ) {
        guard let model else {
            strokeArc(
                context: &context, center: center, side: side,
                start: Self.startDegrees, end: Self.startDegrees + Self.sweepDegrees,
                radius: 0.41, width: 0.052, color: neutral, opacity: 0.72, cap: .round
            )
            return
        }
        let mean = Self.startDegrees + Self.sweepDegrees / 2
        let halfGap = 6.5
        let lowEnd = mean - halfGap
        let highStart = mean + halfGap
        for (from, to) in [(Self.startDegrees, lowEnd), (highStart, Self.startDegrees + Self.sweepDegrees)] {
            strokeArc(
                context: &context, center: center, side: side,
                start: from, end: to,
                radius: 0.41, width: 0.052, color: tint, opacity: 0.24, cap: .round
            )
        }
        let normalized = model.normalizedDeviation
        let currentAngle = mean + normalized * (Self.sweepDegrees / 2)
        if normalized > 0 {
            strokeArc(
                context: &context, center: center, side: side,
                start: highStart, end: currentAngle,
                radius: 0.41, width: 0.052, color: tint, opacity: 1, cap: .round
            )
        } else if normalized < 0 {
            strokeArc(
                context: &context, center: center, side: side,
                start: currentAngle, end: lowEnd,
                radius: 0.41, width: 0.052, color: tint, opacity: 1, cap: .round
            )
        }
        drawMarker(
            context: &context, center: center, side: side, angle: currentAngle,
            inner: 0.346, outer: 0.480, width: 0.0325, color: marker
        )
    }

    private func drawLevelCapsules(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        progress: Double?,
        tint: Color,
        neutral: Color
    ) {
        for index in 0..<Self.tickCount {
            let t = Double(index) / Double(Self.tickCount - 1)
            let angle = Self.startDegrees + Self.sweepDegrees * t
            let isActive = progress.map { t <= $0 } ?? false
            strokeTick(
                context: &context, center: center, side: side, angle: angle,
                opacity: progress == nil ? 0.72 : (isActive ? 1 : 0.24),
                tint: progress == nil ? neutral : tint
            )
        }
    }

    private func drawLevelLine(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        progress: Double?,
        tint: Color,
        neutral: Color
    ) {
        let start = Self.startDegrees
        let end = start + Self.sweepDegrees
        guard let progress else {
            strokeArc(
                context: &context, center: center, side: side,
                start: start, end: end,
                radius: 0.41, width: 0.052, color: neutral, opacity: 0.72, cap: .round
            )
            return
        }
        strokeArc(
            context: &context, center: center, side: side,
            start: start, end: end,
            radius: 0.41, width: 0.052, color: tint, opacity: 0.24, cap: .round
        )
        if progress > 0 {
            strokeArc(
                context: &context, center: center, side: side,
                start: start, end: start + Self.sweepDegrees * progress,
                radius: 0.41, width: 0.052, color: tint, opacity: 1, cap: .round
            )
        }
    }

    // MARK: Primitives

    private func strokeTick(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        angle: Double,
        opacity: Double,
        tint: Color
    ) {
        let a = point(center: center, side: side, radius: 0.373, angle: angle)
        let b = point(center: center, side: side, radius: 0.472, angle: angle)
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        context.stroke(
            path,
            with: .color(tint.opacity(opacity)),
            style: StrokeStyle(lineWidth: side * 0.0305, lineCap: .round)
        )
    }

    private func drawMarker(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        angle: Double,
        inner: CGFloat,
        outer: CGFloat,
        width: CGFloat,
        color: Color
    ) {
        let a = point(center: center, side: side, radius: inner, angle: angle)
        let b = point(center: center, side: side, radius: outer, angle: angle)
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: side * width, lineCap: .round)
        )
    }

    private func strokeArc(
        context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        start: Double,
        end: Double,
        radius: CGFloat,
        width: CGFloat,
        color: Color,
        opacity: Double,
        cap: CGLineCap
    ) {
        guard end > start else { return }
        let steps = max(2, Int(ceil((end - start) / 1.5)))
        var path = Path()
        for index in 0...steps {
            let angle = start + (end - start) * Double(index) / Double(steps)
            let p = point(center: center, side: side, radius: radius, angle: angle)
            if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        context.stroke(
            path,
            with: .color(color.opacity(opacity)),
            style: StrokeStyle(lineWidth: side * width, lineCap: cap, lineJoin: .round)
        )
    }

    private func point(center: CGPoint, side: CGFloat, radius: CGFloat, angle: Double) -> CGPoint {
        let radians = angle * .pi / 180
        return CGPoint(
            x: center.x + side * radius * CGFloat(cos(radians)),
            y: center.y + side * radius * CGFloat(sin(radians))
        )
    }
}
