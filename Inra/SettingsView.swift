import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            List {
                Section("iGPSPORT") {
                    if model.hasIGPSPORTCredentials {
                        LabeledContent("账号", value: model.accountLabel)
                        Button {
                            Task { await model.syncNow() }
                        } label: {
                            HStack {
                                Text("立即同步")
                                Spacer()
                                if model.isSyncing { ProgressView() }
                            }
                        }
                        .disabled(model.isSyncing)
                        Text(model.syncMessage)
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                        Button("退出 iGPSPORT", role: .destructive) {
                            model.signOutIGPSPORT()
                        }
                    } else {
                        Text("尚未连接。请在“今日”页登录 iGPSPORT；登录一次后，新骑行会自动同步。")
                            .font(.footnote)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    if let error = model.signInError, !model.hasIGPSPORTCredentials {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(Color.red)
                    }
                }

                Section("Apple 健康") {
                    Button("授权并刷新 Apple 健康") {
                        Task { await model.refreshHealth(requestAuth: true) }
                    }
                    Text(model.healthStatus)
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                    Text("Inra 会读取恢复相关数据，并把骑行中 HealthKit 允许写入的字段写回 Apple 健康。")
                        .font(.caption)
                        .foregroundStyle(Color.inraTertiaryText)
                }

                Section("数据与隐私") {
                    Text("骑行原始 FIT、逐段记录和 iGPSPORT 账号都只保存在这台设备上。Inra 没有自建服务器，也不接第三方统计 SDK。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                    if let error = model.storeError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(Color.red)
                    }
                }

                Section("关于") {
                    LabeledContent("当前阶段", value: "M1 · 数据底座")
                    LabeledContent("Inra", value: "向内探索")
                    Text("身体记忆的容器。数据不是分数，是感受留下的痕迹。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                }
            }
            .navigationTitle("我的")
        }
    }
}
