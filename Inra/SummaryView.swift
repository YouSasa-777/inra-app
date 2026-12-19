import SwiftUI

enum SummaryTileStyle {
    case standard
    case hero

    var primary: Color { self == .hero ? .white : Color.inraText }
    var secondary: Color { self == .hero ? Color.white.opacity(0.64) : Color.inraSecondaryText }
    var tertiary: Color { self == .hero ? Color.white.opacity(0.42) : Color.inraTertiaryText }
    var accent: Color { self == .hero ? .white : Color.inraAccent }
}

struct SummaryView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var isEditing = false
    @State private var editingModule: SummaryModuleKind?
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
                                SummaryModuleTile(
                                    config: config,
                                    isEditing: isEditing,
                                    unit: unit,
                                    gap: gap,
                                    onCheckIn: { showCheckInSheet = true },
                                    onEdit: { editingModule = config.kind }
                                )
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
                        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: visibleModules.map(\.size))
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
                    }
                    Button(isEditing ? "完成" : "编辑") {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.88)) {
                            isEditing.toggle()
                        }
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .tint(Color.inraAccent)
                }
            }
            .refreshable {
                await model.refreshAll()
            }
            .sheet(isPresented: $showCheckInSheet) {
                MorningCheckInSheet(prefill: model.todayCheckIn)
                    .environmentObject(model)
            }
            .sheet(item: $editingModule) { kind in
                SummaryModuleEditSheet(kind: kind)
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
            Text("编辑模式：按住模块本身拖动可以换位；拖动右下角的把手调整大小并自动吸附；点右上角 ··· 也可以精调尺寸、换序或隐藏。")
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
                Text("点右上角「编辑」，再添加想看的模块。")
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
    let unit: CGFloat
    let gap: CGFloat
    let onCheckIn: () -> Void
    let onEdit: () -> Void

    @State private var dragStartSize: GridSize?
    @State private var isDropTarget = false

    private var style: SummaryTileStyle {
        config.kind == .recovery ? .hero : .standard
    }

    var body: some View {
        Group {
            if isEditing {
                tileSurface
                    .draggable(config.kind.rawValue)
                    .dropDestination(for: String.self) { items, _ in
                        guard let raw = items.first,
                              let source = SummaryModuleKind(rawValue: raw),
                              source != config.kind else { return false }
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                            model.moveSummaryModule(source, onto: config.kind)
                        }
                        return true
                    } isTargeted: { targeted in
                        isDropTarget = targeted
                    }
            } else {
                tileSurface
            }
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
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            Color.inraAccent.opacity(0.78),
                            style: StrokeStyle(lineWidth: 1.3, dash: [5, 4])
                        )

                    VStack {
                        HStack {
                            Spacer(minLength: 0)
                            menuButton
                        }
                        Spacer(minLength: 0)
                        HStack {
                            Spacer(minLength: 0)
                            resizeHandle
                        }
                    }
                    .padding(6)

                    if isDropTarget {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Color.inraAccent, lineWidth: 2.4)
                            .shadow(color: Color.inraAccent.opacity(0.45), radius: 9)
                    }
                }
            }
            .frame(width: width, height: height)
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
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

    private var menuButton: some View {
        Button(action: onEdit) {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(style.primary)
                .frame(width: 30, height: 30)
                .background(.ultraThinMaterial, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(config.kind.title)模块设置")
    }

    private var resizeHandle: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(style.primary)
            .frame(width: 30, height: 30)
            .background(.ultraThinMaterial, in: Circle())
            .contentShape(Circle())
            .accessibilityLabel("拖动调整\(config.kind.title)大小")
            .accessibilityHint("在当前尺寸和可用尺寸之间吸附，例如 1×2、2×1、2×2、2×4")
            .highPriorityGesture(
                DragGesture(minimumDistance: 3, coordinateSpace: .named("summaryDashboard"))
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

// MARK: - Edit sheets

struct SummaryModuleEditSheet: View {
    @EnvironmentObject private var model: InraAppModel
    @Environment(\.dismiss) private var dismiss
    let kind: SummaryModuleKind

    private var index: Int? {
        model.summaryLayout.firstIndex(where: { $0.kind == kind })
    }

    private var currentSize: GridSize {
        model.summaryLayout.first(where: { $0.kind == kind })?.size ?? kind.defaultSize
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("尺寸")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("选中后立即吸附；也可以回到摘要直接拖动右下角把手。")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 82), spacing: 10)],
                        spacing: 10
                    ) {
                        ForEach(kind.allowedSizes, id: \.self) { size in
                            Button {
                                model.setSummaryModuleSize(kind, size: size)
                            } label: {
                                ModuleSizeGlyph(size: size, selected: currentSize == size)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(kind.title)尺寸 \(size.width) 乘 \(size.height)")
                        }
                    }

                    InraCard {
                        VStack(spacing: 12) {
                            HStack {
                                Text("排列顺序")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Spacer(minLength: 8)
                                Button {
                                    model.moveSummaryModule(kind, by: -1)
                                } label: {
                                    Label("上移", systemImage: "arrow.up")
                                }
                                .disabled((index ?? 0) <= 0)
                                Button {
                                    model.moveSummaryModule(kind, by: 1)
                                } label: {
                                    Label("下移", systemImage: "arrow.down")
                                }
                                .disabled((index ?? 0) >= model.summaryLayout.count - 1)
                            }
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.inraAccent)
                        }
                    }

                    Button(role: .destructive) {
                        model.setSummaryModuleVisible(kind, visible: false)
                        dismiss()
                    } label: {
                        Label("隐藏这个模块", systemImage: "eye.slash")
                            .frame(maxWidth: .infinity)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.red)
                    .padding(.top, 2)
                }
                .padding(20)
            }
            .background(InraAmbientBackground())
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

struct ModuleSizeGlyph: View {
    let size: GridSize
    let selected: Bool

    var body: some View {
        VStack(spacing: 7) {
            VStack(spacing: 2) {
                ForEach(0..<4, id: \.self) { row in
                    HStack(spacing: 2) {
                        ForEach(0..<4, id: \.self) { column in
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(
                                    row < size.height && column < size.width
                                        ? Color.inraAccent
                                        : Color.inraSeparator.opacity(0.65)
                                )
                                .frame(width: 7, height: 7)
                        }
                    }
                }
            }
            Text(size.label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(selected ? Color.inraAccent : Color.inraSecondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(
            selected ? Color.inraAccent.opacity(0.10) : Color.inraField,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(selected ? Color.inraAccent : Color.clear, lineWidth: 1.4)
        }
    }
}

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
                    Text("模块的尺寸和顺序会保存到本机；隐藏的模块可以随时重新打开。")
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
