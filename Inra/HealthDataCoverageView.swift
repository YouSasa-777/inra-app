import SwiftUI
import UIKit

/// M3-5: what Inra actually reads, writes and keeps on this device. HealthKit
/// does not reveal read-denial status, so "coverage" is based on samples that
/// were really returned, never on an assumed permission state.
struct HealthDataCoverageView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var isRequesting = false

    private struct CoverageRow: Identifiable {
        let title: String
        let value: String
        let detail: String
        var id: String { title }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                actualCoverageCard
                readListCard
                writeListCard
                localDataCard
                missingPermissionCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle("健康数据访问")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var actualCoverageCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 10) {
                InraSectionTitle(
                    title: "当前实际覆盖",
                    caption: model.healthIsShowingCachedSnapshot ? "含上次快照值" : "来自最近一次读取"
                )
                if let updatedAt = model.healthUpdatedAt {
                    Text("上次读取 \(InraFormat.shortDate(updatedAt))")
                        .font(.caption)
                        .foregroundStyle(Color.inraTertiaryText)
                } else {
                    Text("尚未完成 Apple 健康读取")
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
                ForEach(coverageRows) { row in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(row.title)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Color.inraText)
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(row.value)
                                .font(.footnote.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(row.value == "暂无读数" ? Color.inraTertiaryText : Color.inraText)
                            Text(row.detail)
                                .font(.caption2)
                                .foregroundStyle(Color.inraTertiaryText)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
                Text("“暂无读数”只表示这次没有读到样本：可能是没有数据，也可能是在 Apple 健康里没有授予读取权限。Apple 不会把读取拒绝状态直接告诉 Inra。")
                    .font(.caption2)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    isRequesting = true
                    Task {
                        await model.refreshHealth(requestAuth: true)
                        isRequesting = false
                    }
                } label: {
                    HStack(spacing: 6) {
                        if isRequesting { ProgressView().controlSize(.small) }
                        Text(isRequesting ? "正在读取…" : "请求授权并刷新 Apple 健康")
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .disabled(isRequesting)
            }
        }
    }

    private var coverageRows: [CoverageRow] {
        var rows: [CoverageRow] = []
        if let hrv = model.health.hrv {
            rows.append(CoverageRow(
                title: "HRV SDNN",
                value: "\(String(format: "%.1f", hrv.value)) \(hrv.unit)",
                detail: "样本 \(InraFormat.shortDate(hrv.date))"
            ))
        } else {
            rows.append(CoverageRow(title: "HRV SDNN", value: "暂无读数", detail: "读取权限或数据不存在"))
        }
        if let rhr = model.health.restingHeartRate {
            rows.append(CoverageRow(
                title: "静息心率",
                value: "\(String(format: "%.0f", rhr.value)) \(rhr.unit)",
                detail: "样本 \(InraFormat.shortDate(rhr.date))"
            ))
        } else {
            rows.append(CoverageRow(title: "静息心率", value: "暂无读数", detail: "读取权限或数据不存在"))
        }
        if let seconds = model.health.sleepSeconds, seconds > 0 {
            rows.append(CoverageRow(
                title: "昨夜睡眠",
                value: "\(String(format: "%.1f", seconds / 3600)) 小时",
                detail: "昨夜 · Apple 健康"
            ))
        } else {
            rows.append(CoverageRow(title: "昨夜睡眠", value: "暂无读数", detail: "读取权限或数据不存在"))
        }
        if let steps = model.health.stepsToday {
            rows.append(CoverageRow(
                title: "今日步数",
                value: "\(Int(steps.rounded()).formatted()) 步",
                detail: "今天累计"
            ))
        } else {
            rows.append(CoverageRow(title: "今日步数", value: "暂无读数", detail: "读取权限或数据不存在"))
        }
        if let workout = model.health.latestWorkout {
            rows.append(CoverageRow(
                title: "最近训练",
                value: workout.title,
                detail: InraFormat.shortDate(workout.start)
            ))
        } else {
            rows.append(CoverageRow(title: "最近训练", value: "暂无读数", detail: "读取权限或数据不存在"))
        }
        return rows
    }

    private var readListCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                InraSectionTitle(title: "HealthKit 读取清单", caption: "当前代码会请求这些类型")
                Text("恢复与活动：HRV SDNN、静息心率、心率、睡眠分析、步数、活动能量、体重。")
                Text("训练：体能训练、训练路线、骑行距离、功率、踏频、速度。")
                Text("Inra 不会读取临床健康记录、用药、生殖健康或遗传数据。")
                    .foregroundStyle(Color.inraTertiaryText)
            }
            .font(.caption)
            .foregroundStyle(Color.inraSecondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var writeListCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                InraSectionTitle(title: "写回 Apple 健康", caption: "只在你确认写回骑行时")
                Text("骑行体能训练、训练路线（有 GPS 时）、心率、活动能量、骑行距离、功率、踏频和速度。")
                Text("写回前系统会单独请求写入权限；关闭写回权限不会删除已经存在的 Inra 本地骑行记录，也不会影响其他指标的读取。")
                    .foregroundStyle(Color.inraTertiaryText)
            }
            .font(.caption)
            .foregroundStyle(Color.inraSecondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var localDataCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                InraSectionTitle(title: "本机数据与去向", caption: "Inra 当前没有自建服务器")
                bullet("健康样本、恢复/疲劳计算与导出索引：保存在应用沙盒 SQLite。")
                bullet("iGPSPORT 原始 FIT、逐段记录与校验值：保存在这台 iPhone 上。")
                bullet("iGPSPORT 登录信息：保存在系统 Keychain。")
                bullet("外观、显示偏好与本地洞察记录：保存在本机 UserDefaults。")
                bullet("CSV/JSON/FIT 导出：只有你主动点分享或保存时才离开应用。")
                bullet("没有第三方统计 SDK；当前版本没有 AI 网络请求。")
            }
            .font(.caption)
            .foregroundStyle(Color.inraSecondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var missingPermissionCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 9) {
                InraSectionTitle(title: "没有读到数据时", caption: "按顺序检查")
                numbered(1, "先点上方「请求授权并刷新 Apple 健康」，并在系统弹窗里打开需要的读取类型。")
                numbered(2, "打开 iPhone 设置 → 健康 → 数据访问与设备 → Inra，检查读取权限；写回权限在同一个位置单独检查。")
                numbered(3, "确认 Apple 健康里本身有对应样本，并确认手表/记录设备已经同步到这台 iPhone。")
                numbered(4, "回到 Inra 下拉刷新。读取权限被关闭时，Inra 只能看到“暂无读数”，无法区分未授权与真的没有数据。")
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label("打开 Inra 系统设置", systemImage: "gear")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
    }

    private func bullet(_ text: String) -> some View {
        Text("· \(text)")
            .fixedSize(horizontal: false, vertical: true)
    }

    private func numbered(_ index: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Text("\(index).")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.inraText)
            Text(text)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
