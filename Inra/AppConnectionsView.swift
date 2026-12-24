import SwiftUI

enum BridgePlatform: String, CaseIterable, Identifiable, Codable {
    case appleHealth
    case igpsport
    case garmin
    case coros
    case magene
    case strava
    case intervalsICU
    case trainingPeaks
    case outbase

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appleHealth: return "Apple 健康"
        case .igpsport: return "iGPSPORT"
        case .garmin: return "Garmin"
        case .coros: return "COROS"
        case .magene: return "迈金"
        case .strava: return "Strava"
        case .intervalsICU: return "Intervals.icu"
        case .trainingPeaks: return "TrainingPeaks"
        case .outbase: return "Outbase"
        }
    }

    var symbol: String {
        switch self {
        case .appleHealth: return "heart.fill"
        case .igpsport: return "dot.radiowaves.left.and.right"
        case .garmin: return "location.north.circle.fill"
        case .coros: return "timer.circle.fill"
        case .magene: return "bicycle.circle.fill"
        case .strava: return "flame.fill"
        case .intervalsICU: return "chart.xyaxis.line"
        case .trainingPeaks: return "chart.line.uptrend.xyaxis"
        case .outbase: return "person.3.fill"
        }
    }

    var role: String {
        switch self {
        case .appleHealth: return "导入 / 写回"
        case .igpsport: return "导入"
        case .garmin, .coros, .magene: return "导入"
        case .strava, .outbase: return "导出到社区"
        case .intervalsICU: return "导入 / 导出 / 课表"
        case .trainingPeaks: return "导入 / 导出（待接入）"
        }
    }

    var feasibility: String {
        switch self {
        case .appleHealth: return "HealthKit · 当前已可用"
        case .igpsport: return "当前账号同步 · 可继续导入"
        case .garmin: return "先走 Garmin 导出 / FIT 文件导入"
        case .coros: return "先验证 COROS OAuth / MCP 数据范围"
        case .magene: return "先走 FIT 文件导入"
        case .strava: return "OAuth · 上传活动"
        case .intervalsICU: return "API Key · 活动与课表双向"
        case .trainingPeaks: return "API 需审批 · 先文件导入导出"
        case .outbase: return "公开 API 未确认 · 先文件导出分享"
        }
    }
}

/// First-pass connection inventory. The connector/flow engine will attach
/// concrete sync operations to these platform capabilities.
struct AppConnectionsView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("连接与数据流分开", systemImage: "arrow.triangle.branch")
                        .font(.inraSystem(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("连接是账号授权；数据流决定哪个平台的数据流向哪里。例如 iGPSPORT → Inra → Strava，或 Inra 课表 → Intervals.icu 日历。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.inraCard)
            }

            Section("Apple 健康与 iGPSPORT") {
                NavigationLink {
                    HealthDataCoverageView()
                } label: {
                    connectionRow(
                        platform: .appleHealth,
                        status: model.healthStatus,
                        isConnected: true
                    )
                }
                .listRowBackground(Color.inraCard)

                connectionRow(
                    platform: .igpsport,
                    status: model.hasIGPSPORTCredentials
                        ? "已登录：\(model.accountLabel) · \(model.syncMessage)"
                        : "尚未登录 iGPSPORT",
                    isConnected: model.hasIGPSPORTCredentials
                )
                .listRowBackground(Color.inraCard)
            }

            Section {
                ForEach([BridgePlatform.garmin, .coros, .magene], id: \.self) { platform in
                    connectionRow(platform: platform, status: platform.feasibility, isConnected: false)
                        .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("运动记录来源")
            } footer: {
                Text("这些平台以导入 Inra 为主。自动同步要在 OAuth / 合作伙伴授权或文件导入之间逐个落地，不能把未接通写成已连接。")
                    .font(.caption)
            }

            Section {
                ForEach([BridgePlatform.strava, .outbase], id: \.self) { platform in
                    connectionRow(platform: platform, status: platform.feasibility, isConnected: false)
                        .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("社区去向")
            } footer: {
                Text("Strava 与 Outbase 主要接收活动。Strava 官方 API 支持 OAuth 活动上传；Outbase 暂未确认公开 API，先保留 FIT 导出 / 系统分享路径。")
                    .font(.caption)
            }

            Section {
                ForEach([BridgePlatform.intervalsICU, .trainingPeaks], id: \.self) { platform in
                    connectionRow(platform: platform, status: platform.feasibility, isConnected: false)
                        .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("训练平台 / 中转")
            } footer: {
                Text("Intervals.icu 是第一阶段重点：活动与计划课表都可双向。TrainingPeaks 官方 API 需要获批，先走导入导出。")
                    .font(.caption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("关联应用")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func connectionRow(
        platform: BridgePlatform,
        status: String,
        isConnected: Bool
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.inraAccent.opacity(0.13))
                    .frame(width: 36, height: 36)
                Image(systemName: platform.symbol)
                    .font(.inraSystem(size: 15, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(platform.title)
                        .font(.inraSystem(size: 16, weight: .medium))
                        .foregroundStyle(Color.inraText)
                    Text(platform.role)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(isConnected ? Color.inraAccent : Color.inraSecondaryText)
                }
                Text(status)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
                    .lineLimit(2)
            }
            Spacer(minLength: 6)
            if isConnected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.green)
                    .accessibilityLabel("已连接")
            } else {
                Text("待接入")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.inraTertiaryText)
            }
        }
        .padding(.vertical, 2)
    }
}
