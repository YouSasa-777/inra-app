import SwiftUI
import UIKit

enum SummaryResizeGeometry {
    static func cornerRadius(for size: CGSize) -> CGFloat {
        min(28, max(18, min(size.width, size.height) * 0.22))
    }

    /// Midpoint of the rounded corner's arc, not the square bounding-box corner.
    static func handleCenter(for frame: CGRect) -> CGPoint {
        let radius = cornerRadius(for: frame.size)
        let inset = radius * (1 - 1 / sqrt(2))
        return CGPoint(x: frame.maxX - inset, y: frame.maxY - inset)
    }

    static let hitRadius: CGFloat = 27
}

/// A persistent UIKit gesture surface above the summary grid while editing.
///
/// SwiftUI gesture sequences were too fragile here: changing SwiftUI state at
/// the long-press boundary could cancel the sequence before its drag phase,
/// and the scroll view competed with a plain drag gesture. UILongPressGesture
/// itself becomes a continuous drag after `.began`, and UIPanGesture handles
/// the corner resize target. Both recognizers stay alive across SwiftUI
/// re-renders while the grid reorders.
struct SummaryGridInteractionView: UIViewRepresentable {
    let frames: [CGRect]
    let kinds: [SummaryModuleKind]
    let onMoveBegan: (SummaryModuleKind, CGPoint) -> Void
    let onMoveChanged: (SummaryModuleKind, CGPoint) -> Void
    let onMoveEnded: () -> Void
    let onResizeBegan: (SummaryModuleKind) -> Void
    let onResizeChanged: (SummaryModuleKind, CGSize) -> Void
    let onResizeEnded: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.isMultipleTouchEnabled = false
        view.isUserInteractionEnabled = true
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        let longPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )
        longPress.minimumPressDuration = 0.32
        longPress.allowableMovement = 24
        longPress.cancelsTouchesInView = true
        longPress.delegate = context.coordinator
        view.addGestureRecognizer(longPress)

        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleCornerPan(_:))
        )
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = true
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)

        context.coordinator.view = view
        context.coordinator.longPress = longPress
        context.coordinator.pan = pan
        context.coordinator.update(
            frames: frames,
            kinds: kinds,
            onMoveBegan: onMoveBegan,
            onMoveChanged: onMoveChanged,
            onMoveEnded: onMoveEnded,
            onResizeBegan: onResizeBegan,
            onResizeChanged: onResizeChanged,
            onResizeEnded: onResizeEnded
        )
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.update(
            frames: frames,
            kinds: kinds,
            onMoveBegan: onMoveBegan,
            onMoveChanged: onMoveChanged,
            onMoveEnded: onMoveEnded,
            onResizeBegan: onResizeBegan,
            onResizeChanged: onResizeChanged,
            onResizeEnded: onResizeEnded
        )
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.restoreScroll()
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        weak var view: UIView?
        weak var scrollView: UIScrollView?
        var longPress: UILongPressGestureRecognizer?
        var pan: UIPanGestureRecognizer?

        private var frames: [CGRect] = []
        private var kinds: [SummaryModuleKind] = []
        private var onMoveBegan: (SummaryModuleKind, CGPoint) -> Void = { _, _ in }
        private var onMoveChanged: (SummaryModuleKind, CGPoint) -> Void = { _, _ in }
        private var onMoveEnded: () -> Void = {}
        private var onResizeBegan: (SummaryModuleKind) -> Void = { _ in }
        private var onResizeChanged: (SummaryModuleKind, CGSize) -> Void = { _, _ in }
        private var onResizeEnded: () -> Void = {}

        private var movingKind: SummaryModuleKind?
        private var resizeKind: SummaryModuleKind?

        func update(
            frames: [CGRect],
            kinds: [SummaryModuleKind],
            onMoveBegan: @escaping (SummaryModuleKind, CGPoint) -> Void,
            onMoveChanged: @escaping (SummaryModuleKind, CGPoint) -> Void,
            onMoveEnded: @escaping () -> Void,
            onResizeBegan: @escaping (SummaryModuleKind) -> Void,
            onResizeChanged: @escaping (SummaryModuleKind, CGSize) -> Void,
            onResizeEnded: @escaping () -> Void
        ) {
            self.frames = frames
            self.kinds = kinds
            self.onMoveBegan = onMoveBegan
            self.onMoveChanged = onMoveChanged
            self.onMoveEnded = onMoveEnded
            self.onResizeBegan = onResizeBegan
            self.onResizeChanged = onResizeChanged
            self.onResizeEnded = onResizeEnded
        }

        // MARK: Gesture handling

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard let view = gesture.view else { return }
            let point = gesture.location(in: view)
            switch gesture.state {
            case .began:
                guard let index = frameIndex(containing: point), index < kinds.count else { return }
                movingKind = kinds[index]
                disableScroll(from: view)
                onMoveBegan(kinds[index], point)
            case .changed:
                guard let movingKind else { return }
                onMoveChanged(movingKind, point)
            case .ended, .cancelled, .failed:
                guard movingKind != nil else { return }
                movingKind = nil
                restoreScroll()
                onMoveEnded()
            default:
                break
            }
        }

        @objc func handleCornerPan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view else { return }
            switch gesture.state {
            case .began:
                let point = gesture.location(in: view)
                let translation = gesture.translation(in: view)
                let start = CGPoint(x: point.x - translation.x, y: point.y - translation.y)
                guard let kind = resizeKind(near: start) else { return }
                resizeKind = kind
                disableScroll(from: view)
                onResizeBegan(kind)
            case .changed:
                guard let resizeKind else { return }
                let translation = gesture.translation(in: view)
                onResizeChanged(resizeKind, CGSize(width: translation.x, height: translation.y))
            case .ended, .cancelled, .failed:
                guard resizeKind != nil else { return }
                resizeKind = nil
                restoreScroll()
                onResizeEnded()
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let view else { return false }
            if gestureRecognizer === longPress {
                let point = gestureRecognizer.location(in: view)
                // The corner belongs to the resize pan, not to tile move.
                return frameIndex(containing: point) != nil && resizeKind(near: point) == nil
            }
            if gestureRecognizer === pan, let panGesture = gestureRecognizer as? UIPanGestureRecognizer {
                let point = panGesture.location(in: view)
                let translation = panGesture.translation(in: view)
                let start = CGPoint(x: point.x - translation.x, y: point.y - translation.y)
                return resizeKind(near: start) != nil
            }
            return true
        }

        // MARK: Geometry

        private func frameIndex(containing point: CGPoint) -> Int? {
            frames.firstIndex { $0.contains(point) }
        }

        private func resizeKind(near point: CGPoint) -> SummaryModuleKind? {
            var best: (kind: SummaryModuleKind, distance: CGFloat)?
            for (index, frame) in frames.enumerated() where index < kinds.count {
                let center = SummaryResizeGeometry.handleCenter(for: frame)
                let dx = point.x - center.x
                let dy = point.y - center.y
                let distance = sqrt(dx * dx + dy * dy)
                guard distance <= SummaryResizeGeometry.hitRadius else { continue }
                if let current = best, current.distance <= distance { continue }
                best = (kinds[index], distance)
            }
            return best?.kind
        }

        // MARK: Scroll locking

        private func disableScroll(from view: UIView) {
            var candidate: UIView? = view.superview
            while let current = candidate {
                if let enclosing = current as? UIScrollView {
                    scrollView = enclosing
                    enclosing.panGestureRecognizer.isEnabled = false
                    return
                }
                candidate = current.superview
            }
        }

        func restoreScroll() {
            scrollView?.panGestureRecognizer.isEnabled = true
            scrollView = nil
        }
    }
}
