import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    accountCard
                    healthCard
                    privacyCard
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
            .background(InraAmbientBackground())
            .navigationTitle("我的")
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
                    Text("请到“今日”页登录 iGPSPORT。登录一次后，新骑行会自动同步。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let error = model.signInError, !model.hasIGPSPORTCredentials {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                }
            }
        }
    }

    private var healthCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.inraAccent.opacity(0.13))
                            .frame(width: 44, height: 44)
                        Image(systemName: "heart.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color.inraAccent)
                    }
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Apple 健康")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.inraText)
                        Text(model.healthStatus)
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Spacer(minLength: 8)
                }

                Text("读取 HRV、静息心率、睡眠和训练；把 iGPSPORT 骑行中 HealthKit 允许的字段全部写回 Apple 健康。")
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    Task { await model.refreshHealth(requestAuth: true) }
                } label: {
                    Label("授权并刷新", systemImage: "arrow.clockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.inraAccent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Color.inraField, in: Capsule())
                }
            }
        }
    }

    private var privacyCard: some View {
        InraCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.inraAccentSecondary)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("只留在你的设备上")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("骑行原始 FIT、逐段记录和 iGPSPORT 账号都只保存在这台 iPhone 上。Inra 没有自建服务器，也不接第三方统计 SDK。")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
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
