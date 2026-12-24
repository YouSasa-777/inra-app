import SwiftUI
import UIKit

struct InraTrustFact: Identifiable {
    let id = UUID()
    let label: String
    let value: String
}

/// A compact, reusable evidence strip for M3 pages: source, freshness,
/// coverage / sample size and confidence / experimental labels.
struct InraTrustStrip: View {
    let source: String
    var updatedAt: String? = nil
    var facts: [InraTrustFact] = []
    var badge: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.inraSystem(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                Text(source)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.inraSecondaryText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.inraField, in: Capsule())
                }
                Spacer(minLength: 6)
                if let updatedAt {
                    Text("更新于 \(updatedAt)")
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }

            if !facts.isEmpty {
                Text(facts.map { "\($0.label) \($0.value)" }.joined(separator: " · "))
                    .font(.caption2)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            ([source, badge, updatedAt.map { "更新于 \($0)" }].compactMap { $0 }
                + facts.map { "\($0.label) \($0.value)" }).joined(separator: "，")
        )
    }
}

func chartNearestPoint(
    points: [TrendPoint],
    atX x: CGFloat,
    in size: CGSize,
    range: TrendRange,
    plotLeading: CGFloat = 34,
    plotInset: CGFloat = 42
) -> TrendPoint? {
    guard !points.isEmpty else { return nil }
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: Date())
    let domainStart = calendar.date(byAdding: .day, value: -(range.rawValue - 1), to: today) ?? today
    let domainEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
    let plot = CGRect(x: plotLeading, y: 8, width: max(20, size.width - plotInset), height: max(20, size.height - 32))
    let fraction = min(max((x - plot.minX) / max(plot.width, 1), 0), 1)
    let target = domainStart.addingTimeInterval(
        TimeInterval(fraction) * domainEnd.timeIntervalSince(domainStart)
    )
    return points.min {
        abs($0.date.timeIntervalSince(target)) < abs($1.date.timeIntervalSince(target))
    }
}

struct ChartScrubReadout: View {
    let date: Date
    let value: String
    var comparison: String? = nil
    var includeTime: Bool = false
    var timeOnly: Bool = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(timeOnly
                ? Self.timeFormatter.string(from: date)
                : (includeTime
                    ? Self.dateTimeFormatter.string(from: date)
                    : Self.dateFormatter.string(from: date)))
                .foregroundStyle(Color.inraSecondaryText)
            Text(value)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
            if let comparison {
                Text(comparison)
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(1)
            }
        }
        .font(.caption2)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            reduceTransparency
                ? AnyShapeStyle(Color.inraCard.opacity(0.96))
                : AnyShapeStyle(.ultraThinMaterial),
            in: Capsule()
        )
        .overlay {
            Capsule().strokeBorder(Color.inraModuleStroke.opacity(0.8), lineWidth: 0.6)
        }
        .fixedSize()
        .accessibilityHidden(true)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

extension InraHaptics {
    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }
}

/// A transparent UIKit pan recognizer that only begins for horizontal motion.
/// Unlike a SwiftUI DragGesture it lets the enclosing UIScrollView keep its
/// vertical pan gesture when a scroll starts over a chart.
private struct ChartHorizontalPanView: UIViewRepresentable {
    let onChanged: (CGPoint) -> Void
    let onEnded: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onChanged: onChanged, onEnded: onEnded)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isOpaque = false
        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handlePan(_:))
        )
        pan.delegate = context.coordinator
        pan.maximumNumberOfTouches = 1
        // Once a horizontal pan is recognized, cancel the touch in the
        // enclosing SwiftUI NavigationLink so scrubbing doesn't navigate.
        pan.cancelsTouchesInView = true
        pan.delaysTouchesBegan = false
        pan.delaysTouchesEnded = false
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onChanged = onChanged
        context.coordinator.onEnded = onEnded
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onChanged: (CGPoint) -> Void
        var onEnded: () -> Void

        init(onChanged: @escaping (CGPoint) -> Void, onEnded: @escaping () -> Void) {
            self.onChanged = onChanged
            self.onEnded = onEnded
        }

        @objc func handlePan(_ recognizer: UIPanGestureRecognizer) {
            guard let view = recognizer.view else { return }
            switch recognizer.state {
            case .began, .changed:
                onChanged(recognizer.location(in: view))
            case .ended, .cancelled, .failed:
                onEnded()
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer,
                  let view = pan.view else { return false }
            let velocity = pan.velocity(in: view)
            return abs(velocity.x) > abs(velocity.y) * 1.2
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

/// Shared chart scrub overlay. Only horizontal drags select values; vertical
/// drags fall through to the enclosing ScrollView.
private struct ChartScrubGestureModifier: ViewModifier {
    let action: (CGPoint) -> Void
    let onEnded: () -> Void

    func body(content: Content) -> some View {
        content.overlay {
            ChartHorizontalPanView(onChanged: action, onEnded: onEnded)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityHidden(true)
        }
    }
}

/// NavigationLink labels still need a SwiftUI gesture: a UIKit overlay above a
/// link would let the link's tap action fire after a scrubbing drag. These
/// charts are small summary tiles, so the simpler drag gesture is appropriate.
private struct LinkedChartScrubGestureModifier: ViewModifier {
    let action: (CGPoint) -> Void
    let onEnded: () -> Void

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    guard abs(value.translation.width) >= abs(value.translation.height) else { return }
                    action(value.location)
                }
                .onEnded { _ in onEnded() }
        )
    }
}

extension View {
    @ViewBuilder
    func chartScrubGesture(
        enabled: Bool = true,
        inNavigationLink: Bool = false,
        onEnded: @escaping () -> Void = {},
        _ action: @escaping (CGPoint) -> Void
    ) -> some View {
        if !enabled {
            self
        } else if inNavigationLink {
            modifier(LinkedChartScrubGestureModifier(action: action, onEnded: onEnded))
        } else {
            modifier(ChartScrubGestureModifier(action: action, onEnded: onEnded))
        }
    }
}
