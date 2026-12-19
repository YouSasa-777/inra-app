import SwiftUI

private struct EditorDragState {
    let kind: SummaryModuleKind
    let grabOffset: CGSize
    var pointerLocation: CGPoint
}

private struct EditorResizeState {
    let kind: SummaryModuleKind
    let startSize: GridSize
}

/// A dedicated, non-scrolling layout canvas opened by long-pressing a tile on
/// the summary. Keeping it outside the ScrollView removes the gesture-arbiter
/// problem completely. The canvas auto-scales so every module is on screen;
/// drag-to-reorder and corner-resize are therefore plain DragGestures that
/// update their own state continuously.
struct SummaryLayoutEditorView: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.dismiss) private var dismiss
    @State private var dragState: EditorDragState?
    @State private var resizeState: EditorResizeState?
    @State private var showModulesSheet = false

    private let columns = 4
    private let gap: CGFloat = 12

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let visible = model.summaryLayout.filter(\.visible)
                let sizes = visible.map(\.size)
                let maxWidth = max(200, proxy.size.width - 36)
                let maxHeight = max(220, proxy.size.height - 110)
                let width = fittedWidth(sizes: sizes, maxWidth: maxWidth, maxHeight: maxHeight)
                let unit = max(0, (width - gap * CGFloat(columns - 1)) / CGFloat(columns))
                let frames = DashboardGridFrameCalculator.compute(
                    width: width,
                    sizes: sizes,
                    columns: columns,
                    gap: gap
                ).frames
                let height = DashboardGridFrameCalculator.compute(
                    width: width,
                    sizes: sizes,
                    columns: columns,
                    gap: gap
                ).height

                VStack(spacing: 8) {
                    Text("直接拖动模块换位 · 拖动右下角实心三角调整大小 · 松手自动吸附")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.inraSecondaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 0)

                    if visible.isEmpty {
                        emptyEditor
                            .frame(maxWidth: 320)
                    } else {
                        DashboardGridLayout(
                            sizes: sizes,
                            columns: columns,
                            gap: gap
                        ) {
                            ForEach(Array(visible.enumerated()), id: \.element.id) { index, config in
                                let frame = index < frames.count ? frames[index] : .zero
                                editorTile(
                                    config: config,
                                    frame: frame,
                                    unit: unit,
                                    layoutWidth: width
                                )
                            }
                        }
                        .frame(width: width, height: height)
                        .coordinateSpace(name: "layoutEditorGrid")
                        .animation(
                            .spring(response: 0.28, dampingFraction: 0.86),
                            value: visible.map(\.size)
                        )
                        .animation(
                            .spring(response: 0.28, dampingFraction: 0.86),
                            value: visible.map(\.kind)
                        )
                    }

                    Spacer(minLength: 0)

                    HStack(spacing: 8) {
                        Text("画布自动缩放，所有模块都在屏幕内")
                        Spacer(minLength: 8)
                        Text("\(visible.count) 个模块")
                    }
                    .font(.system(size: 10))
                    .foregroundStyle(Color.inraTertiaryText)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(InraAmbientBackground())
            .navigationTitle("布局编辑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("模块") { showModulesSheet = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dragState = nil
                        resizeState = nil
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showModulesSheet) {
                SummaryModulesSheet()
                    .environmentObject(model)
            }
        }
    }

    private var emptyEditor: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("还没有可见模块")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("点左上角「模块」打开想看的模块。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                Button("管理模块") { showModulesSheet = true }
                    .buttonStyle(InraGradientButtonStyle())
            }
        }
    }

    /// Shrinks the four-column grid (by reducing the proposed width) until its
    /// height fits the editor canvas. No internal scrolling is needed.
    private func fittedWidth(sizes: [GridSize], maxWidth: CGFloat, maxHeight: CGFloat) -> CGFloat {
        func height(_ width: CGFloat) -> CGFloat {
            DashboardGridFrameCalculator.compute(
                width: width,
                sizes: sizes,
                columns: columns,
                gap: gap
            ).height
        }
        let low: CGFloat = 150
        let high = max(low, maxWidth)
        if height(high) <= maxHeight { return high }
        if height(low) >= maxHeight { return low }
        var lower = low
        var upper = high
        for _ in 0..<14 {
            let mid = (lower + upper) / 2
            if height(mid) <= maxHeight {
                lower = mid
            } else {
                upper = mid
            }
        }
        return lower
    }

    @ViewBuilder
    private func editorTile(
        config: SummaryModuleConfig,
        frame: CGRect,
        unit: CGFloat,
        layoutWidth: CGFloat
    ) -> some View {
        let isBeingDragged = dragState?.kind == config.kind
        let localFrame = CGRect(origin: .zero, size: frame.size)
        let cornerRadius = SummaryResizeGeometry.cornerRadius(for: frame.size)
        let handleCenter = SummaryResizeGeometry.handleCenter(for: localFrame)
        let offset: CGSize = {
            guard let state = dragState, state.kind == config.kind else { return .zero }
            return CGSize(
                width: state.pointerLocation.x - state.grabOffset.width - frame.minX,
                height: state.pointerLocation.y - state.grabOffset.height - frame.minY
            )
        }()

        ZStack(alignment: .topLeading) {
            LayoutEditorPreview(
                config: config,
                cornerRadius: cornerRadius
            )
            .allowsHitTesting(false)

            resizeTriangles(for: config)
                .frame(width: 44, height: 44)
                .position(x: handleCenter.x, y: handleCenter.y)
                .allowsHitTesting(false)

            // Whole-module move layer. There is no ScrollView in this editor,
            // so the drag is not competing with a scroll pan.
            Rectangle()
                .fill(Color.white.opacity(0.001))
                .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("layoutEditorGrid"))
                        .onChanged { value in
                            handleMoveChanged(
                                value,
                                kind: config.kind,
                                layoutWidth: layoutWidth,
                                unit: unit
                            )
                        }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                dragState = nil
                            }
                        }
                )
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.30).onEnded { _ in
                        InraHaptics.impact(.heavy)
                    }
                )

            // Resize corner layer, above the move layer. The visual triangles
            // are the ones in SummaryModuleTile; this is only the hit target.
            Rectangle()
                .fill(Color.white.opacity(0.001))
                .frame(width: 46, height: 46)
                .contentShape(Rectangle())
                .position(x: handleCenter.x, y: handleCenter.y)
                .highPriorityGesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("layoutEditorGrid"))
                        .onChanged { value in
                            handleResizeChanged(
                                value,
                                kind: config.kind,
                                layoutWidth: layoutWidth,
                                unit: unit
                            )
                        }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                resizeState = nil
                            }
                        }
                )
        }
        .frame(width: frame.width, height: frame.height)
        .offset(offset)
        .scaleEffect(isBeingDragged ? 1.03 : 1)
        .shadow(
            color: Color.black.opacity(isBeingDragged ? 0.20 : 0),
            radius: isBeingDragged ? 18 : 0,
            x: 0,
            y: isBeingDragged ? 9 : 0
        )
        .zIndex(isBeingDragged ? 10 : 0)
        .animation(.spring(response: 0.24, dampingFraction: 0.86), value: isBeingDragged)
    }

    private func resizeTriangles(for config: SummaryModuleConfig) -> some View {
        let style: SummaryTileStyle = config.kind == .recovery ? .hero : .standard
        return ZStack {
            InraSolidTriangle()
                .fill(style.primary.opacity(0.78))
                .frame(width: 8, height: 8)
                .rotationEffect(.degrees(-45))
                .offset(x: -4.5, y: -4.5)
            InraSolidTriangle()
                .fill(Color.inraAccent)
                .frame(width: 8, height: 8)
                .rotationEffect(.degrees(135))
                .offset(x: 4.5, y: 4.5)
        }
        .frame(width: 44, height: 44)
    }

    private func handleMoveChanged(
        _ value: DragGesture.Value,
        kind: SummaryModuleKind,
        layoutWidth: CGFloat,
        unit: CGFloat
    ) {
        let currentVisible = model.summaryLayout.filter(\.visible)
        let frames = DashboardGridFrameCalculator.compute(
            width: layoutWidth,
            sizes: currentVisible.map(\.size),
            columns: columns,
            gap: gap
        ).frames
        guard let index = currentVisible.firstIndex(where: { $0.kind == kind }),
              index < frames.count else { return }

        if dragState == nil {
            let frame = frames[index]
            dragState = EditorDragState(
                kind: kind,
                grabOffset: CGSize(
                    width: value.startLocation.x - frame.minX,
                    height: value.startLocation.y - frame.minY
                ),
                pointerLocation: value.location
            )
            InraHaptics.impact(.medium, intensity: 0.8)
        } else if dragState?.kind == kind {
            dragState?.pointerLocation = value.location
        } else {
            return
        }

        // Physical insertion: count where the pointer sits in reading order
        // among the other modules; insert and let every tile reflow at once.
        let pointer = value.location
        var insertIndex = 0
        for (otherIndex, config) in currentVisible.enumerated()
        where config.kind != kind && otherIndex < frames.count {
            let frame = frames[otherIndex]
            let centerY = frame.midY
            let isBeforePointer = centerY < pointer.y - 1
                || (abs(centerY - pointer.y) <= 1 && frame.midX < pointer.x)
            if isBeforePointer { insertIndex += 1 }
        }

        var desiredOrder = currentVisible.map(\.kind).filter { $0 != kind }
        let bounded = min(max(insertIndex, 0), desiredOrder.count)
        desiredOrder.insert(kind, at: bounded)
        if desiredOrder != currentVisible.map(\.kind) {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                model.reorderVisibleSummaryModules(desiredOrder)
            }
        }
    }

    private func handleResizeChanged(
        _ value: DragGesture.Value,
        kind: SummaryModuleKind,
        layoutWidth: CGFloat,
        unit: CGFloat
    ) {
        if resizeState == nil {
            guard let config = model.summaryLayout.first(where: { $0.kind == kind }) else { return }
            resizeState = EditorResizeState(kind: kind, startSize: config.size)
            InraHaptics.impact(.light, intensity: 0.8)
        }
        guard let state = resizeState, state.kind == kind, unit > 0 else { return }

        let rawWidth = Double(state.startSize.width) + Double(value.translation.width / (unit + gap))
        let rawHeight = Double(state.startSize.height) + Double(value.translation.height / (unit + gap))
        guard let snapped = kind.allowedSizes.min(by: { lhs, rhs in
            let ldx = Double(lhs.width) - rawWidth
            let ldy = Double(lhs.height) - rawHeight
            let rdx = Double(rhs.width) - rawWidth
            let rdy = Double(rhs.height) - rawHeight
            return ldx * ldx + ldy * ldy < rdx * rdx + rdy * rdy
        }) else { return }

        let current = model.summaryLayout.first(where: { $0.kind == kind })?.size
        if current != snapped {
            InraHaptics.impact(.light, intensity: 0.75)
            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                model.setSummaryModuleSize(kind, size: snapped)
            }
        }
    }
}

/// A calm, readable preview for the layout canvas. It deliberately shows only
/// the icon, module name and current grid size instead of squeezing the normal
/// dashboard typography into the auto-fitted canvas.
private struct LayoutEditorPreview: View {
    let config: SummaryModuleConfig
    let cornerRadius: CGFloat

    private var style: SummaryTileStyle {
        config.kind == .recovery ? .hero : .standard
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let shortest = min(width, height)
            let padding = max(9, min(16, shortest * 0.12))

            ZStack(alignment: .topLeading) {
                SummaryTileBackground(style: style, cornerRadius: cornerRadius)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .center, spacing: 5) {
                        Image(systemName: config.kind.icon)
                            .font(.system(size: min(18, max(12, shortest * 0.21)), weight: .semibold))
                            .foregroundStyle(style.accent)
                        Spacer(minLength: 0)
                    }
                    Spacer(minLength: 0)
                    Text(config.kind.title)
                        .font(.system(size: min(17, max(11, shortest * 0.22)), weight: .semibold, design: .rounded))
                        .foregroundStyle(style.primary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.72)
                    Text(config.size.label)
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .foregroundStyle(style.tertiary)
                }
                .padding(padding)

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        Color.inraAccent.opacity(0.72),
                        style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                    )
            }
            .frame(width: width, height: height)
        }
    }
}
