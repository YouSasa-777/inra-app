import SwiftUI

// The "我的" tab now lives in ProfileHomeView.swift.

/// The actual settings screen, reached from "我的 → 设置".
struct AppSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.inraAccent.opacity(0.13))
                            .frame(width: 34, height: 34)
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.inraSystem(size: 14, weight: .semibold))
                            .foregroundStyle(Color.inraAccent)
                    }
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("iGPSPORT 国内站")
                            .font(.inraSystem(size: 16, weight: .medium))
                            .foregroundStyle(Color.inraText)
                        Text(model.hasIGPSPORTCredentials ? "\(model.accountLabel) · \(model.syncMessage)" : "尚未连接")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                            .lineLimit(3)
                    }
                }
                .listRowBackground(Color.inraCard)

                if model.hasIGPSPORTCredentials {
                    Button {
                        Task { await model.syncNow() }
                    } label: {
                        Label(model.isSyncing ? "正在同步…" : "立即同步", systemImage: "arrow.clockwise")
                            .font(.inraSystem(size: 15, weight: .medium))
                            .foregroundStyle(Color.inraAccent)
                    }
                    .disabled(model.isSyncing)
                    .listRowBackground(Color.inraCard)

                    Button("退出 iGPSPORT", role: .destructive) {
                        model.signOutIGPSPORT()
                    }
                    .font(.inraSystem(size: 15, weight: .medium))
                    .listRowBackground(Color.inraCard)
                } else {
                    Button("去摘要连接 iGPSPORT") {
                        if !model.visibleTabs.contains(.today) {
                            model.setTabVisible(.today, visible: true)
                        }
                        model.selectedTab = .today
                    }
                    .font(.inraSystem(size: 15, weight: .medium))
                    .foregroundStyle(Color.inraAccent)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("账号与同步")
            } footer: {
                Text("同步、退出账号等账户操作留在完整设置里，不占用「我的」首页的视觉重心。")
                    .font(.caption)
            }

            Section("外观") {
                NavigationLink {
                    AppearanceSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "paintbrush.fill",
                        tint: Color.inraAccent,
                        title: "外观",
                        subtitle: "显示模式 · 背景 · 主题与模块颜色"
                    )
                }
                .listRowBackground(Color.inraCard)
            }
            Section("数据与 AI") {
                NavigationLink {
                    AppConnectionsView()
                } label: {
                    AppSettingsRow(
                        icon: "link.circle.fill",
                        tint: Color.inraAccent,
                        title: "关联应用",
                        subtitle: "数据导入、数据导出与日程桥接"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    AISettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "sparkles",
                        tint: Color.inraAccent,
                        title: "接入 AI",
                        subtitle: "配置服务地址、模型与 API Key"
                    )
                }
                .listRowBackground(Color.inraCard)
            }
            Section("Apple 健康") {
                NavigationLink {
                    HealthDataCoverageView()
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.inraAccent.opacity(0.13))
                                .frame(width: 34, height: 34)
                            Image(systemName: "heart.fill")
                                .font(.inraSystem(size: 14, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                        }
                        .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("健康数据访问")
                                .font(.inraSystem(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Text("读取/写回清单 · 当前实际覆盖 · 权限排查")
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                            Text(model.healthStatus)
                                .font(.caption2)
                                .foregroundStyle(Color.inraTertiaryText)
                        }
                    }
                }
                .listRowBackground(Color.inraCard)

                Button {
                    Task { await model.refreshHealth(requestAuth: true) }
                } label: {
                    Label("授权并刷新 Apple 健康", systemImage: "arrow.clockwise")
                        .font(.inraSystem(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .listRowBackground(Color.inraCard)

                Text("详细读取/写回清单、实际覆盖和权限排查见「健康数据访问」。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .listRowBackground(Color.inraCard)
            }

            Section("数据与隐私") {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "lock.shield.fill")
                        .font(.inraSystem(size: 16, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                    Text("骑行原始 FIT、逐段记录和 iGPSPORT 账号都只保存在这台 iPhone 上。Inra 没有自建服务器，也不接第三方统计 SDK。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .listRowBackground(Color.inraCard)
            }

            Section {
                LabeledContent("当前阶段", value: "M5 · 教练、AI 与数据桥")
                    .font(.footnote)
                    .listRowBackground(Color.inraCard)
                LabeledContent("Inra", value: "向内探索")
                    .font(.footnote)
                    .listRowBackground(Color.inraCard)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AppSettingsRow: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.13))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.inraSystem(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.inraSystem(size: 16, weight: .medium))
                    .foregroundStyle(Color.inraText)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
        .padding(.vertical, 2)
    }
}

/// Choose which items appear in the bottom tab bar.
struct NavigationBarSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                ForEach(InraTab.allCases) { tab in
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.inraField)
                                .frame(width: 34, height: 34)
                            Image(systemName: tab.systemImage)
                                .font(.inraSystem(size: 14, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                        }
                        .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(tab.title)
                                .font(.inraSystem(size: 16, weight: .medium))
                                .foregroundStyle(Color.inraText)
                            Text(tab.isFixed ? "固定显示" : tab.tabDescription)
                                .font(.caption)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                        Spacer(minLength: 8)
                        Toggle("", isOn: binding(for: tab))
                            .labelsHidden()
                            .tint(Color.inraAccent)
                            .disabled(isToggleDisabled(tab))
                    }
                    .opacity(isToggleDisabled(tab) ? 0.58 : 1)
                    .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("底部导航栏显示")
            } footer: {
                Text("「我的」固定显示，确保你随时可以回来修改导航栏。除「我的」外，至少保留一个标签。切换后会立刻更新。")
                    .font(.caption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("导航栏修改")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func binding(for tab: InraTab) -> Binding<Bool> {
        Binding(
            get: { model.visibleTabs.contains(tab) },
            set: { newValue in model.setTabVisible(tab, visible: newValue) }
        )
    }

    private func isToggleDisabled(_ tab: InraTab) -> Bool {
        if tab.isFixed { return true }
        let contentTabs = model.visibleTabs.filter { !$0.isFixed }
        return model.visibleTabs.contains(tab) && contentTabs.count <= 1
    }
}
