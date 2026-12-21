import SwiftUI

/// The "我的" tab: account and the way into settings.
struct SettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            InraPageScaffold(title: "我的") {
                VStack(alignment: .leading, spacing: 18) {
                    InraEyebrow(text: "个人")
                        .padding(.horizontal, 2)

                    accountCard
                    settingsEntry
                    aboutFooter

                    if let error = model.storeError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(Color.red)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 40)
            }
        }
    }

    private var accountCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.inraAccent, Color.inraAccentSecondary],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("iGPSPORT 国内站")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        if model.hasIGPSPORTCredentials {
                            Text(model.accountLabel)
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                        } else {
                            Text("尚未连接")
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                        }
                    }
                    Spacer(minLength: 8)
                    if model.hasIGPSPORTCredentials {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.inraAccent)
                            .accessibilityLabel("已连接")
                    }
                }

                if model.hasIGPSPORTCredentials {
                    Rectangle()
                        .fill(Color.inraSeparator)
                        .frame(height: 0.6)

                    Text(model.syncMessage)
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 10) {
                        Button {
                            Task { await model.syncNow() }
                        } label: {
                            HStack(spacing: 7) {
                                if model.isSyncing { ProgressView().tint(.white) }
                                Text(model.isSyncing ? "正在同步…" : "立即同步")
                            }
                        }
                        .buttonStyle(InraGradientButtonStyle())
                        .disabled(model.isSyncing)
                        .opacity(model.isSyncing ? 0.7 : 1)

                        Button("退出") {
                            model.signOutIGPSPORT()
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.inraSecondaryText)
                        .frame(height: 46)
                        .padding(.horizontal, 18)
                        .background(Color.inraField, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                } else {
                    Text("连接 iGPSPORT 后，新的骑行会自动同步到 Inra。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        if !model.visibleTabs.contains(.today) {
                            model.setTabVisible(.today, visible: true)
                        }
                        model.selectedTab = .today
                    } label: {
                        Label("去摘要连接", systemImage: "arrow.up.right")
                    }
                    .buttonStyle(InraGradientButtonStyle())
                }

                if let error = model.signInError, !model.hasIGPSPORTCredentials {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                }
            }
        }
    }

    private var settingsEntry: some View {
        NavigationLink {
            AppSettingsView()
        } label: {
            InraCard {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.inraField)
                            .frame(width: 42, height: 42)
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("设置")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text("外观、Apple 健康与隐私")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraTertiaryText)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var aboutFooter: some View {
        VStack(spacing: 5) {
            Text("Inra")
                .font(.system(size: 26, weight: .semibold, design: .serif))
                .foregroundStyle(Color.inraText)
            Text("向内探索")
                .font(.caption.weight(.medium))
                .tracking(1.5)
                .foregroundStyle(Color.inraSecondaryText)
            Text("M1 · 数据底座")
                .font(.caption2)
                .foregroundStyle(Color.inraTertiaryText)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }
}

/// The actual settings screen, reached from "我的 → 设置".
struct AppSettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section("外观") {
                NavigationLink {
                    AppearanceModeSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "circle.lefthalf.filled",
                        tint: Color.inraAccent,
                        title: "显示模式",
                        subtitle: model.appearanceMode.name
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    GlowSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "sun.haze.fill",
                        tint: Color.inraAccent,
                        title: "背景光晕",
                        subtitle: model.glowTheme.name
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    ThemeColorSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "paintpalette.fill",
                        tint: Color.inraAccent,
                        title: "主题颜色",
                        subtitle: "主题色 / 功能色"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    NavigationBarSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "rectangle.bottomthird.inset.filled",
                        tint: Color.inraAccent,
                        title: "导航栏",
                        subtitle: "选择底部显示的标签"
                    )
                }
                .listRowBackground(Color.inraCard)

                NavigationLink {
                    AppIconSettingsView()
                } label: {
                    AppSettingsRow(
                        icon: "app.badge.fill",
                        tint: Color.inraAccent,
                        title: "图标",
                        subtitle: "选择主屏幕上的 Inra 图标"
                    )
                }
                .listRowBackground(Color.inraCard)
            }

            Section("Apple 健康") {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.inraAccent.opacity(0.13))
                            .frame(width: 34, height: 34)
                        Image(systemName: "heart.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.inraAccent)
                    }
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("健康数据访问")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Color.inraText)
                        Text(model.healthStatus)
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                }
                .listRowBackground(Color.inraCard)

                Button {
                    Task { await model.refreshHealth(requestAuth: true) }
                } label: {
                    Label("授权并刷新 Apple 健康", systemImage: "arrow.clockwise")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .listRowBackground(Color.inraCard)

                Text("读取 HRV、静息心率、睡眠和训练；骑行写回包含 HealthKit 允许的全部字段。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .listRowBackground(Color.inraCard)
            }

            Section("数据与隐私") {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 16, weight: .medium))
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
                LabeledContent("当前阶段", value: "M1 · 数据底座")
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
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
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
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.inraAccent)
                        }
                        .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(tab.title)
                                .font(.system(size: 16, weight: .medium))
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
