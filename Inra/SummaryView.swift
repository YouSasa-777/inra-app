import SwiftUI
import UIKit

enum InraHaptics {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, intensity: CGFloat = 0.9) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: intensity)
    }
}

enum SummaryTileStyle {
    case standard
    case hero

    var primary: Color { self == .hero ? .white : Color.inraText }
    var secondary: Color { self == .hero ? Color.white.opacity(0.64) : Color.inraSecondaryText }
    var tertiary: Color { self == .hero ? Color.white.opacity(0.42) : Color.inraTertiaryText }
    var accent: Color { self == .hero ? .white : Color.inraAccent }
}

private struct SummaryDragState {
    let kind: SummaryModuleKind
    let grabOffset: CGSize
    var pointerLocation: CGPoint
}

struct SummaryView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var isEditing = false
    @State private var dragState: SummaryDragState?
    @State private var pickedUpKind: SummaryModuleKind?
    @State private var showModulesSheet = false
    @State private var showCheckInSheet = false
    @State private var showResetConfirm = false
    @State private var gridWidth: CGFloat = 0

    private let columns = 4
    private let gap: CGFloat = 12

    private var visibleModules: [SummaryModuleConfig] {
        model.summaryLayout.filter(\.visible)
    }

    private var unit: CGFloat {
        max(0, (gridWidth - gap * CGFloat(columns - 1)) / CGFloat(columns))
    }

    private var gridFrames: [CGRect] {
        DashboardGridFrameCalculator.compute(
            width: gridWidth,
            sizes: visibleModules.map(\.size),
            columns: columns,
            gap: gap
        ).frames
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    InraEyebrow(text: dateLine)
                        .padding(.horizontal, 2)

                    if isEditing {
                        editingHint
                    }

                    if visibleModules.isEmpty {
                        emptyDashboard
                    } else {
                        DashboardGridLayout(
                            sizes: visibleModules.map(\.size),
                            columns: columns,
                            gap: gap
                        ) {
                            ForEach(visibleModules) { config in
                                let isBeingDragged = dragState?.kind == config.kind
                                SummaryModuleTile(
                                    config: config,
                                    isEditing: isEditing,
                                    isBeingDragged: isBeingDragged,
                                    unit: unit,
                                    gap: gap,
                                    onCheckIn: { showCheckInSheet = true },
                                    onBeginEditing: { beginEditing() },
                                    onPickUp: { beginPickup(kind: config.kind) },
                                    onMoveChanged: { value in
                                        handleMoveChanged(value, kind: config.kind)
                                    },
                                    onMoveEnded: { finishDragging() }
                                )
                                .offset(isBeingDragged ? dragOffset(for: config.kind) : .zero)
                                .zIndex(isBeingDragged ? 10 : 0)
                            }
                        }
                        .coordinateSpace(name: "summaryDashboard")
                        .background {
                            GeometryReader { proxy in
                                Color.clear.preference(key: SummaryGridWidthKey.self, value: proxy.size.width)
                            }
                        }
                        .onPreferenceChange(SummaryGridWidthKey.self) { width in
                            gridWidth = width
                        }
                        .animation(
                            .spring(response: 0.30, dampingFraction: 0.86),
                            value: visibleModules.map(\.size)
                        )
                        .animation(
                            .spring(response: 0.28, dampingFraction: 0.86),
                            value: visibleModules.map(\.kind)
                        )
                    }

                    if isEditing {
                        editingActions
                    } else {
                        if !model.hasIGPSPORTCredentials {
                            IGPSPORTLoginCard()
                        }
                        statusFooter
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 40)
            }
            .background(InraAmbientBackground())
            .scrollDisabled(isEditing && pickedUpKind != nil)
            .navigationTitle("摘要")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !isEditing {
                        Button {
                            Task { await model.refreshAll() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .tint(Color.inraAccent)
                        .disabled(model.isSyncing)
                        .accessibilityLabel("刷新健康数据并同步骑行")
                    } else {
                        Button("完成") {
                            finishEditing()
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .tint(Color.inraAccent)
                    }
                }
            }
            .refreshable {
                await model.refreshAll()
            }
            .sheet(isPresented: $showCheckInSheet) {
                MorningCheckInSheet(prefill: model.todayCheckIn)
                    .environmentObject(model)
            }
            .sheet(isPresented: $showModulesSheet) {
                SummaryModulesSheet()
                    .environmentObject(model)
            }
            .confirmationDialog("恢复默认摘要布局？", isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("恢复默认", role: .destructive) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        model.resetSummaryLayout()
                    }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("会恢复默认显示的模块、顺序和大小。")
            }
        }
    }

    private var dateLine: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 · EEEE"
        return formatter.string(from: Date())
    }

    private var editingHint: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: "hand.draw.fill")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.inraAccent)
                .padding(.top, 2)
            Text("编辑模式：轻扫仍然可以滚动；长按选中模块后再拖动换位，其他模块会实时补位；拖动右下角的实心小三角调整大小。完成后点右上角「完成」。")
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    private var emptyDashboard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("摘要还没有模块")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("先添加想看的模块。长按任意模块可以进入布局编辑。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                Button("添加模块") { showModulesSheet = true }
                    .buttonStyle(InraGradientButtonStyle())
            }
        }
    }

    private var editingActions: some View {
        VStack(spacing: 10) {
            Button {
                showModulesSheet = true
            } label: {
                Label("添加或管理模块", systemImage: "square.grid.2x2")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(InraGradientButtonStyle())

            Button("恢复默认布局") {
                showResetConfirm = true
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.inraSecondaryText)
            .padding(.top, 2)
        }
        .padding(.top, 4)
    }

    private var statusFooter: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("长按任意模块进入编辑 · 拖动换位 · 拖动右下角调整大小")
                .font(.caption2)
                .foregroundStyle(Color.inraTertiaryText)
            Text(model.healthStatus)
                .font(.caption2)
                .foregroundStyle(Color.inraTertiaryText)
            Text(model.healthHistoryStatus)
                .font(.caption2)
                .foregroundStyle(Color.inraTertiaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let error = model.storeError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Color.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Editing and live drag/reflow

    private func beginEditing() {
        guard !isEditing else { return }
        InraHaptics.impact(.medium)
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            isEditing = true
        }
    }

    private func beginPickup(kind: SummaryModuleKind) {
        guard pickedUpKind == nil else { return }
        pickedUpKind = kind
        InraHaptics.impact(.heavy)
    }

    private func finishEditing() {
        withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
            dragState = nil
            pickedUpKind = nil
            isEditing = false
        }
    }

    private func finishDragging() {
        withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
            dragState = nil
            pickedUpKind = nil
        }
    }

    private func dragOffset(for kind: SummaryModuleKind) -> CGSize {
        guard let state = dragState, state.kind == kind,
              let index = visibleModules.firstIndex(where: { $0.kind == kind }),
              index < gridFrames.count else { return .zero }
        let frame = gridFrames[index]
        return CGSize(
            width: state.pointerLocation.x - state.grabOffset.width - frame.minX,
            height: state.pointerLocation.y - state.grabOffset.height - frame.minY
        )
    }

    private func handleMoveChanged(_ value: DragGesture.Value, kind: SummaryModuleKind) {
        let currentVisible = model.summaryLayout.filter(\.visible)
        let frames = DashboardGridFrameCalculator.compute(
            width: gridWidth,
            sizes: currentVisible.map(\.size),
            columns: columns,
            gap: gap
        ).frames
        guard let index = currentVisible.firstIndex(where: { $0.kind == kind }),
              index < frames.count else { return }

        if dragState == nil {
            let frame = frames[index]
            dragState = SummaryDragState(
                kind: kind,
                grabOffset: CGSize(
                    width: value.startLocation.x - frame.minX,
                    height: value.startLocation.y - frame.minY
                ),
                pointerLocation: value.location
            )
        } else if dragState?.kind == kind {
            dragState?.pointerLocation = value.location
        } else {
            return
        }

        // Physical insertion: count where the pointer sits in reading order
        // among the other modules. The dragged module is inserted there and
        // all other modules immediately close the gap.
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
        let boundedIndex = min(max(insertIndex, 0), desiredOrder.count)
        desiredOrder.insert(kind, at: boundedIndex)
        if desiredOrder != currentVisible.map(\.kind) {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                model.reorderVisibleSummaryModules(desiredOrder)
            }
        }
    }
}

private struct SummaryGridWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct SummaryModuleTile: View {
    @EnvironmentObject private var model: InraAppModel
    let config: SummaryModuleConfig
    let isEditing: Bool
    let isBeingDragged: Bool
    let unit: CGFloat
    let gap: CGFloat
    let onCheckIn: () -> Void
    let onBeginEditing: () -> Void
    let onPickUp: () -> Void
    let onMoveChanged: (DragGesture.Value) -> Void
    let onMoveEnded: () -> Void

    @State private var dragStartSize: GridSize?

    private var style: SummaryTileStyle {
        config.kind == .recovery ? .hero : .standard
    }

    var body: some View {
        if isEditing {
            tileSurface
        } else {
            tileSurface
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                        onBeginEditing()
                    }
                )
        }
    }

    private var tileSurface: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let cornerRadius = min(28, max(18, min(width, height) * 0.22))
            let padding: CGFloat = config.size.width == 1
                ? 9
                : min(18, max(11, min(width, height) * 0.085))

            ZStack(alignment: .topLeading) {
                SummaryTileBackground(style: style, cornerRadius: cornerRadius)

                linkedContent
                    .padding(padding)
                    .opacity(isEditing ? 0.68 : 1)
                    .allowsHitTesting(!isEditing)

                if isEditing {
                    // Transparent move layer. A quick swipe does not pass the
                    // long-press requirement, so the enclosing ScrollView can
                    // still scroll. Once picked up, scroll is disabled while
                    // the module follows the pointer and the grid reflows.
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.clear)
                        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                        .simultaneousGesture(
                            LongPressGesture(minimumDuration: 0.32, maximumDistance: 24)
                                .sequenced(
                                    before: DragGesture(
                                        minimumDistance: 0,
                                        coordinateSpace: .named("summaryDashboard")
                                    )
                                )
                                .onChanged { value in
                                    switch value {
                                    case .first(true):
                                        onPickUp()
                                    case .second(true, let drag?):
                                        onMoveChanged(drag)
                                    default:
                                        break
                                    }
                                }
                                .onEnded { _ in
                                    onMoveEnded()
                                }
                        )

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            Color.inraAccent.opacity(0.78),
                            style: StrokeStyle(lineWidth: 1.3, dash: [5, 4])
                        )
                        .allowsHitTesting(false)

                    resizeHandle
                        .frame(width: 44, height: 44)
                        .position(x: width - 2, y: height - 2)
                }
            }
            .frame(width: width, height: height)
            .scaleEffect(isBeingDragged ? 1.03 : 1)
            .shadow(
                color: Color.black.opacity(isBeingDragged ? 0.24 : 0),
                radius: isBeingDragged ? 22 : 0,
                x: 0,
                y: isBeingDragged ? 12 : 0
            )
            .animation(.spring(response: 0.24, dampingFraction: 0.86), value: isBeingDragged)
        }
    }

    @ViewBuilder
    private var linkedContent: some View {
        let body = SummaryModuleBody(kind: config.kind, style: style)
        switch config.kind {
        case .checkIn:
            Button(action: onCheckIn) { body }
                .buttonStyle(.plain)
        case .recentRide:
            if let ride = model.rides.first {
                NavigationLink {
                    RideDetailView(ride: ride)
                } label: {
                    body
                }
                .buttonStyle(.plain)
            } else {
                body
            }
        case .recovery, .bodyBattery, .fatigue, .trainingLoad:
            NavigationLink {
                RecoveryDetailView()
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .hrv, .restingHR, .sleep:
            NavigationLink {
                RecoveryTrendsView()
            } label: {
                body
            }
            .buttonStyle(.plain)
        case .steps, .appleWorkout:
            body
        }
    }

    /// OriginOS-style resize corner: two solid triangles, one inside the card
    /// and one outside, straddling the bottom-right corner.
    private var resizeHandle: some View {
        ZStack {
            InraSolidTriangle()
                .fill(style.primary.opacity(0.78))
                .frame(width: 9, height: 9)
                .rotationEffect(.degrees(-45))
                .offset(x: -8, y: -8)
            InraSolidTriangle()
                .fill(Color.inraAccent)
                .frame(width: 9, height: 9)
                .rotationEffect(.degrees(135))
                .offset(x: 8, y: 8)
        }
        .contentShape(Rectangle())
        .accessibilityLabel("拖动右下角调整\(config.kind.title)大小")
        .accessibilityHint("向左上缩小，向右下放大，自动吸附到常用尺寸")
        .accessibilityAddTraits(.isButton)
        .highPriorityGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("summaryDashboard"))
                .onChanged { value in
                    guard unit > 0 else { return }
                    if dragStartSize == nil { dragStartSize = config.size }
                    guard let start = dragStartSize else { return }
                    let rawWidth = Double(start.width) + Double(value.translation.width / (unit + gap))
                    let rawHeight = Double(start.height) + Double(value.translation.height / (unit + gap))
                    guard let snapped = config.kind.allowedSizes.min(by: { lhs, rhs in
                        distance(lhs, rawWidth, rawHeight) < distance(rhs, rawWidth, rawHeight)
                    }) else { return }
                    let current = model.summaryLayout.first(where: { $0.kind == config.kind })?.size
                    if current != snapped {
                        InraHaptics.impact(.light, intensity: 0.65)
                        model.setSummaryModuleSize(config.kind, size: snapped)
                    }
                }
                .onEnded { _ in
                    dragStartSize = nil
                }
        )
    }

    private func distance(_ size: GridSize, _ width: Double, _ height: Double) -> Double {
        let dx = Double(size.width) - width
        let dy = Double(size.height) - height
        return dx * dx + dy * dy
    }
}

struct InraSolidTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct SummaryTileBackground: View {
    let style: SummaryTileStyle
    let cornerRadius: CGFloat

    var body: some View {
        switch style {
        case .standard:
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color.inraCard)
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.inraSeparator.opacity(0.8), lineWidth: 0.6)
                }
                .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
        case .hero:
            GeometryReader { proxy in
                ZStack {
                    Color.inraHeroBase
                    Circle()
                        .fill(Color.inraRoseLight)
                        .frame(width: proxy.size.width * 1.8, height: proxy.size.width * 1.8)
                        .blur(radius: 60)
                        .opacity(0.55)
                        .position(x: proxy.size.width * 0.02, y: -12)
                    Circle()
                        .fill(Color.inraVioletLight)
                        .frame(width: proxy.size.width * 1.9, height: proxy.size.width * 1.9)
                        .blur(radius: 64)
                        .opacity(0.58)
                        .position(x: proxy.size.width * 0.96, y: proxy.size.height * 0.96)
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
        }
    }
}

// MARK: - Module visibility sheet

struct SummaryModulesSheet: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(model.summaryLayout) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.kind.icon)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color.inraAccent)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.kind.title)
                                    .foregroundStyle(Color.inraText)
                                Text(item.size.label)
                                    .font(.caption2)
                                    .foregroundStyle(Color.inraTertiaryText)
                            }
                            Spacer(minLength: 8)
                            Toggle("", isOn: Binding(
                                get: { item.visible },
                                set: { model.setSummaryModuleVisible(item.kind, visible: $0) }
                            ))
                            .labelsHidden()
                        }
                    }
                } header: {
                    Text("选择摘要页显示的模块")
                } footer: {
                    Text("长按任意模块进入编辑：直接拖动换位、拖动右下角调整大小。模块的尺寸、顺序和显示状态会保存到本机。")
                }

                Section {
                    Button("恢复默认布局", role: .destructive) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            model.resetSummaryLayout()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(InraAmbientBackground())
            .navigationTitle("模块")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}
