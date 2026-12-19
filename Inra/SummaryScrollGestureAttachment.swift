import SwiftUI
import UIKit

/// Attaches the editing recognizers directly to the enclosing UIScrollView.
///
/// Earlier attempts placed a UIKit overlay on top of the grid. It could not
/// receive touches reliably inside SwiftUI's ScrollView. Here the recognizers
/// live on the scroll view itself, so they see every touch; this background
/// view is only used as the grid's coordinate reference.
struct SummaryScrollGestureAttachment: UIViewRepresentable {
    let isEditing: Bool
    let frames: [CGRect]
    let kinds: [SummaryModuleKind]
    let onMoveBegan: (SummaryModuleKind, CGPoint) -> Void
    let onMoveChanged: (SummaryModuleKind, CGPoint) -> Void
    let onMoveEnded: () -> Void
    let onResizeBegan: (SummaryModuleKind) -> Void
    let onResizeChanged: (SummaryModuleKind, CGSize) -> Void
    let onResizeEnded: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let view = AttachmentView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.isUserInteractionEnabled = false
        view.coordinator = context.coordinator
        context.coordinator.coordinateView = view
        updateCoordinator(context.coordinator)
        context.coordinator.attachIfNeeded()
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.coordinateView = uiView
        if let attachmentView = uiView as? AttachmentView {
            attachmentView.coordinator = context.coordinator
        }
        updateCoordinator(context.coordinator)
        context.coordinator.attachIfNeeded()
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.detach()
    }

    private func updateCoordinator(_ coordinator: Coordinator) {
        coordinator.update(
            isEditing: isEditing,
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

    final class AttachmentView: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            DispatchQueue.main.async { [weak self] in
                self?.coordinator?.attachIfNeeded()
            }
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        weak var coordinateView: UIView?
        weak var scrollView: UIScrollView?
        private var longPress: UILongPressGestureRecognizer?
        private var cornerPan: UIPanGestureRecognizer?
        private var attachRetries = 0

        private var isEditing = false
        private var frames: [CGRect] = []
        private var kinds: [SummaryModuleKind] = []
        private var onMoveBegan: (SummaryModuleKind, CGPoint) -> Void = { _, _ in }
        private var onMoveChanged: (SummaryModuleKind, CGPoint) -> Void = { _, _ in }
        private var onMoveEnded: () -> Void = {}
        private var onResizeBegan: (SummaryModuleKind) -> Void = { _ in }
        private var onResizeChanged: (SummaryModuleKind, CGSize) -> Void = { _, _ in }
        private var onResizeEnded: () -> Void = {}

        private var movingKind: SummaryModuleKind?
        private var resizingKind: SummaryModuleKind?

        func update(
            isEditing: Bool,
            frames: [CGRect],
            kinds: [SummaryModuleKind],
            onMoveBegan: @escaping (SummaryModuleKind, CGPoint) -> Void,
            onMoveChanged: @escaping (SummaryModuleKind, CGPoint) -> Void,
            onMoveEnded: @escaping () -> Void,
            onResizeBegan: @escaping (SummaryModuleKind) -> Void,
            onResizeChanged: @escaping (SummaryModuleKind, CGSize) -> Void,
            onResizeEnded: @escaping () -> Void
        ) {
            self.isEditing = isEditing
            self.frames = frames
            self.kinds = kinds
            self.onMoveBegan = onMoveBegan
            self.onMoveChanged = onMoveChanged
            self.onMoveEnded = onMoveEnded
            self.onResizeBegan = onResizeBegan
            self.onResizeChanged = onResizeChanged
            self.onResizeEnded = onResizeEnded
        }

        // MARK: Attach / detach

        func attachIfNeeded() {
            guard coordinateView?.window != nil else { return }
            if let scrollView, longPress?.view === scrollView, cornerPan?.view === scrollView {
                return
            }
            guard let found = enclosingScrollView(from: coordinateView) else {
                guard attachRetries < 12 else { return }
                attachRetries += 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
                    guard let self, self.isEditing else { return }
                    self.attachIfNeeded()
                }
                return
            }

            detachRecognizers()
            attachRetries = 0

            let long = UILongPressGestureRecognizer(
                target: self,
                action: #selector(handleLongPress(_:))
            )
            long.minimumPressDuration = 0.32
            long.allowableMovement = 24
            long.cancelsTouchesInView = false
            long.delegate = self
            found.addGestureRecognizer(long)

            let pan = UIPanGestureRecognizer(
                target: self,
                action: #selector(handleCornerPan(_:))
            )
            pan.maximumNumberOfTouches = 1
            pan.cancelsTouchesInView = false
            pan.delegate = self
            found.addGestureRecognizer(pan)

            // The corner grip takes priority over the scroll recognizer when
            // a touch starts in its hit ring. Away from the grip it fails
            // quickly, allowing the scroll view to pan as usual.
            found.panGestureRecognizer.require(toFail: pan)

            scrollView = found
            longPress = long
            cornerPan = pan
        }

        private func enclosingScrollView(from view: UIView?) -> UIScrollView? {
            var candidate = view?.superview
            while let current = candidate {
                if let found = current as? UIScrollView { return found }
                candidate = current.superview
            }
            return nil
        }

        private func detachRecognizers() {
            if let longPress { longPress.view?.removeGestureRecognizer(longPress) }
            if let cornerPan { cornerPan.view?.removeGestureRecognizer(cornerPan) }
            longPress = nil
            cornerPan = nil
            scrollView = nil
        }

        func detach() {
            restoreScroll()
            movingKind = nil
            resizingKind = nil
            detachRecognizers()
        }

        // MARK: Gesture handling

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard let coordinateView else { return }
            let point = gesture.location(in: coordinateView)
            switch gesture.state {
            case .began:
                guard let index = frameIndex(containing: point), index < kinds.count else { return }
                movingKind = kinds[index]
                lockScroll()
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
            guard let coordinateView else { return }
            switch gesture.state {
            case .began:
                let point = gesture.location(in: coordinateView)
                let delta = gesture.translation(in: coordinateView)
                let start = CGPoint(x: point.x - delta.x, y: point.y - delta.y)
                guard let kind = resizeKind(near: start) else { return }
                resizingKind = kind
                lockScroll()
                onResizeBegan(kind)
            case .changed:
                guard let resizingKind else { return }
                let delta = gesture.translation(in: coordinateView)
                onResizeChanged(resizingKind, CGSize(width: delta.x, height: delta.y))
            case .ended, .cancelled, .failed:
                guard resizingKind != nil else { return }
                resizingKind = nil
                restoreScroll()
                onResizeEnded()
            default:
                break
            }
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard isEditing, let coordinateView else { return false }
            if gestureRecognizer === longPress {
                let point = gestureRecognizer.location(in: coordinateView)
                return frameIndex(containing: point) != nil && resizeKind(near: point) == nil
            }
            if gestureRecognizer === cornerPan, let pan = gestureRecognizer as? UIPanGestureRecognizer {
                let point = pan.location(in: coordinateView)
                let delta = pan.translation(in: coordinateView)
                let start = CGPoint(x: point.x - delta.x, y: point.y - delta.y)
                return resizeKind(near: start) != nil
            }
            return false
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            otherGestureRecognizer === scrollView?.panGestureRecognizer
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

        private func lockScroll() {
            scrollView?.panGestureRecognizer.isEnabled = false
        }

        private func restoreScroll() {
            scrollView?.panGestureRecognizer.isEnabled = true
        }
    }
}
