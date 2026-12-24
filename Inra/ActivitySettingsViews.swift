import SwiftUI

/// Editor reached from the Activity page's top-right “编辑” button.
struct ActivityPageEditorView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                NavigationLink {
                    RecentActivitiesSettingsView()
                } label: {
                    editorRow(
                        icon: "clock.fill",
                        title: "近期运动",
                        status: recentStatus,
                        isOn: model.activityShowRecent
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    ActivityPreviewMetricsSettingsView()
                } label: {
                    editorRow(
                        icon: "chart.bar.xaxis",
                        title: "预览数据项",
                        status: "按运动类型分别设置",
                        isOn: true
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    ActivityTypesSettingsView()
                } label: {
                    editorRow(
                        icon: "square.grid.2x2.fill",
                        title: "运动类型",
                        status: typesStatus,
                        isOn: model.activityShowTypes
                    )
                }
                .listRowBackground(Color.inraCard)
            } header: {
                Text("页面卡片")
            } footer: {
                Text("点开每一项，可以打开或关闭对应卡片，并调整该卡片的显示方式。设置会立刻应用到运动页。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("编辑运动页")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var recentStatus: String {
        model.activityShowRecent
            ? "已开启 · 显示最近 \(model.activityRecentCount) 条"
            : "已关闭"
    }

    private var typesStatus: String {
        model.activityShowTypes
            ? "已开启 · \(model.enabledActivitySports.count) 种运动"
            : "已关闭"
    }

    private func editorRow(icon: String, title: String, status: String, isOn: Bool) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.inraField)
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.inraSystem(size: 15, weight: .semibold))
                    .foregroundStyle(isOn ? Color.inraAccent : Color.inraSecondaryText)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.inraSystem(size: 16, weight: .medium))
                    .foregroundStyle(Color.inraText)
                Text(status)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
            Spacer(minLength: 8)
        }
        .contentShape(Rectangle())
    }
}

/// Secondary page for choosing the metrics shown on ride / Apple workout preview cards.
struct ActivityPreviewMetricsSettingsView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var selectedSportID = "cycling"

    var body: some View {
        List {
            Section {
                Picker("运动类型", selection: $selectedSportID) {
                    ForEach(ActivitySportCatalog.all) { sport in
                        Text(sport.title).tag(sport.id)
                    }
                }
                .pickerStyle(.menu)
                .listRowBackground(Color.inraCard)
            } header: {
                Text("选择要设置的运动类型")
            } footer: {
                Text("每个运动类型单独保存。骑行可使用距离、平均功率；其他类型只提供时长、平均心率和活动热量。")
            }

            Section {
                ForEach(model.supportedActivityPreviewMetrics(for: selectedSportID)) { metric in
                    Toggle(isOn: Binding(
                        get: { model.previewMetrics(for: selectedSportID).contains(metric) },
                        set: { model.setActivityPreviewMetric(metric, enabled: $0, for: selectedSportID) }
                    )) {
                        Label(metric.title, systemImage: icon(for: metric))
                            .font(.inraSystem(size: 16, weight: .medium))
                    }
                    .tint(Color.inraAccent)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("\(ActivitySportCatalog.sport(id: selectedSportID)?.title ?? "") · 预览数据")
            } footer: {
                Text("默认显示时长、平均心率、活动热量。至少保留一项；只列出该运动类型实际可用的指标，不会出现无意义的「—」。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("预览数据项")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func icon(for metric: ActivityPreviewMetric) -> String {
        switch metric {
        case .duration: return "timer"
        case .heartRate: return "heart.fill"
        case .calories: return "flame.fill"
        case .distance: return "point.topleft.down.to.point.bottomright.curvepath"
        case .power: return "bolt.fill"
        }
    }
}

/// Secondary page for “近期运动”: visibility switch + 1...7 amount selector.
struct RecentActivitiesSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    private var showBinding: Binding<Bool> {
        Binding(
            get: { model.activityShowRecent },
            set: { model.setActivityShowRecent($0) }
        )
    }

    var body: some View {
        List {
            Section {
                Toggle(isOn: showBinding) {
                    Label("在运动页显示", systemImage: "rectangle.stack.fill")
                        .font(.inraSystem(size: 16, weight: .medium))
                }
                .tint(Color.inraAccent)
                .listRowBackground(Color.inraCard)
            } footer: {
                Text("关闭后，运动页会隐藏「近期运动」整张卡片，下方数量设置会保留。")
            }

            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 7) {
                        ForEach(1...7, id: \.self) { amount in
                            Button {
                                model.setActivityRecentCount(amount)
                                InraHaptics.impact(.light, intensity: 0.55)
                            } label: {
                                Text("\(amount)")
                                    .font(.inraSystem(size: 15, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(
                                        amount == model.activityRecentCount
                                            ? Color.white
                                            : Color.inraText
                                    )
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        amount == model.activityRecentCount
                                            ? Color.inraAccent
                                            : Color.inraField,
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(
                                                amount == model.activityRecentCount
                                                    ? Color.clear
                                                    : Color.inraModuleStroke.opacity(0.7),
                                                lineWidth: 0.7
                                            )
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("显示最近 \(amount) 条")
                            .accessibilityAddTraits(
                                amount == model.activityRecentCount ? .isSelected : []
                            )
                        }
                    }
                    Text("运动页显示最近 \(model.activityRecentCount) 条运动。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.inraCard)
            } header: {
                Text("展示数量")
            } footer: {
                Text("数量可选 1–7。近期运动包含已同步的骑行和近期 Apple 健康运动，按时间从新到旧排列。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("近期运动")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Secondary page for “运动类型”: master switch + the 35-sport selector.
struct ActivityTypesSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    private var showBinding: Binding<Bool> {
        Binding(
            get: { model.activityShowTypes },
            set: { model.setActivityShowTypes($0) }
        )
    }

    var body: some View {
        List {
            Section {
                Toggle(isOn: showBinding) {
                    Label("在运动页显示", systemImage: "square.grid.2x2.fill")
                        .font(.inraSystem(size: 16, weight: .medium))
                }
                .tint(Color.inraAccent)
                .listRowBackground(Color.inraCard)
            } footer: {
                Text("关闭后，运动页会隐藏「运动类型」整张卡片；已开启的项目和排序都会保留。")
            }

            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 7) {
                        ForEach(1...7, id: \.self) { amount in
                            Button {
                                model.setActivitySportPreviewCount(amount)
                                InraHaptics.impact(.light, intensity: 0.55)
                            } label: {
                                Text("\(amount)")
                                    .font(.inraSystem(size: 15, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(
                                        amount == model.activitySportPreviewCount ? Color.white : Color.inraText
                                    )
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        amount == model.activitySportPreviewCount ? Color.inraAccent : Color.inraField,
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("每种运动显示 \(amount) 条预览")
                            .accessibilityAddTraits(amount == model.activitySportPreviewCount ? .isSelected : [])
                        }
                    }
                    Text("每类运动显示最近 \(model.activitySportPreviewCount) 条预览，按「已开启」里的自定义顺序分区。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.inraCard)
            } header: {
                Text("每种运动预览数量")
            }

            Section {
                if model.enabledActivitySports.isEmpty {
                    Text("还没有开启的运动类型")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .listRowBackground(Color.inraCard)
                } else {
                    ForEach(model.enabledActivitySports) { sport in
                        ActivitySportToggleRow(sport: sport, isEnabled: true)
                            .listRowBackground(Color.inraCard)
                    }
                }
            } header: {
                HStack {
                    Text("已开启 · \(model.enabledActivitySports.count)")
                    Spacer()
                    if !model.enabledActivitySports.isEmpty {
                        Text("长按拖动排序")
                            .font(.caption2.weight(.regular))
                            .foregroundStyle(Color.inraTertiaryText)
                    }
                }
            } footer: {
                Text("已开启的运动显示在前面。长按任意一行即可拖动，松开后新顺序会立刻保存到运动页。")
            }

            Section {
                ForEach(model.disabledActivitySports) { sport in
                    ActivitySportToggleRow(sport: sport, isEnabled: false)
                        .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("未开启 · 按拼音排序")
            } footer: {
                Text("共 \(ActivitySportCatalog.all.count) 款热门运动。开启一项后它会加入已开启列表；关闭后回到这里，并按拼音顺序重新排列。")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("运动类型")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ActivitySportToggleRow: View {
    @EnvironmentObject private var model: InraAppModel
    let sport: ActivitySportType
    let isEnabled: Bool
    @State private var isDropTargeted = false

    private var binding: Binding<Bool> {
        Binding(
            get: { model.activityEnabledSportIDs.contains(sport.id) },
            set: { model.setActivitySportEnabled(sport.id, enabled: $0) }
        )
    }

    var body: some View {
        if isEnabled {
            rowContent
                .draggable(sport.id)
                .dropDestination(for: String.self) { items, _ in
                    guard let movingID = items.first, movingID != sport.id else { return false }
                    model.moveActivitySport(id: movingID, before: sport.id)
                    InraHaptics.impact(.light, intensity: 0.6)
                    return true
                } isTargeted: { targeted in
                    isDropTargeted = targeted
                }
                .accessibilityAction(named: Text("上移")) {
                    move(by: -1)
                }
                .accessibilityAction(named: Text("下移")) {
                    move(by: 1)
                }
        } else {
            rowContent
        }
    }

    private var rowContent: some View {
        Toggle(isOn: binding) {
            rowLabel(showsHandle: isEnabled)
        }
        .tint(Color.inraAccent)
        .background(isDropTargeted ? Color.inraAccent.opacity(0.08) : Color.clear)
    }

    private func move(by offset: Int) {
        guard model.moveActivitySport(sport.id, by: offset) else { return }
        InraHaptics.impact(.light, intensity: 0.55)
    }

    private func rowLabel(showsHandle: Bool) -> some View {
        HStack(spacing: 11) {
            Image(systemName: sport.symbol)
                .font(.inraSystem(size: 15, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
                .frame(width: 32, height: 32)
                .background(
                    Color.inraAccent.opacity(0.11),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .accessibilityHidden(true)
            Text(sport.title)
                .font(.inraSystem(size: 16, weight: .medium))
                .foregroundStyle(Color.inraText)
            Spacer(minLength: 6)
            if showsHandle {
                Image(systemName: "line.3.horizontal")
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(Color.inraTertiaryText)
                    .accessibilityHidden(true)
            }
        }
    }
}
