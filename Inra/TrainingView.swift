import SwiftUI

struct TrainingView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !model.hasIGPSPORTCredentials {
                        IGPSPORTLoginCard()
                    }

                    if model.rides.isEmpty {
                        emptyState
                    } else {
                        HStack(alignment: .firstTextBaseline) {
                            InraEyebrow(text: "iGPSPORT · \(model.rides.count) 条骑行")
                            Spacer(minLength: 8)
                            Text("下拉同步更多")
                                .font(.caption)
                                .foregroundStyle(Color.inraTertiaryText)
                        }
                        .padding(.horizontal, 2)

                        ForEach(Array(model.rides.enumerated()), id: \.element.id) { index, ride in
                            NavigationLink {
                                RideDetailView(ride: ride)
                            } label: {
                                RideSummaryCard(ride: ride)
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }

                    if model.hasIGPSPORTCredentials || !model.rides.isEmpty {
                        syncLine
                    }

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
            .navigationTitle("训练")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.syncNow() }
                    } label: {
                        if model.isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 15, weight: .semibold))
                        }
                    }
                    .tint(Color.inraAccent)
                    .disabled(model.isSyncing || !model.hasIGPSPORTCredentials)
                    .accessibilityLabel("同步 iGPSPORT")
                }
            }
            .refreshable {
                await model.syncNow()
            }
        }
    }

    private var emptyState: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.inraAccent.opacity(0.16), Color.inraAccentSecondary.opacity(0.16)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                    Image(systemName: "figure.outdoor.cycle")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .accessibilityHidden(true)

                Text("还没有骑行记录")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("连接 iGPSPORT 后，Inra 会自动下载新的骑行，把每一秒的功率、心率、踏频和速度留在本机。")
                    .font(.subheadline)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var syncLine: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: model.isSyncing ? "arrow.triangle.2.circlepath" : "checkmark.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
                .padding(.top, 1)
                .accessibilityHidden(true)
            Text(model.syncMessage)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }
}

/// One ride card, shared by Today and Training.
struct RideSummaryCard: View {
    let ride: RideSummary

    var body: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    Text(InraFormat.shortDate(ride.startAt))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.inraSecondaryText)
                    Spacer(minLength: 8)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.inraAccent)
                            .frame(width: 5, height: 5)
                        Text(ride.isIndoor ? "室内" : "户外")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.inraField, in: Capsule())
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(ride.displayTitle)
                        .font(.system(size: 21, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(Color.inraText)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.inraTertiaryText)
                        .accessibilityHidden(true)
                }

                HStack(alignment: .top, spacing: 8) {
                    RideStatBlock(value: InraFormat.compactDuration(ride.durationSec), label: "时间")
                    RideStatBlock(value: InraFormat.distance(ride.distanceM), label: "距离")
                    RideStatBlock(value: InraFormat.watts(ride.avgPower), label: "平均功率")
                    RideStatBlock(value: InraFormat.bpm(ride.avgHR), label: "平均心率")
                }
                .padding(.top, 2)
            }
        }
    }
}

struct RideStatBlock: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.68)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.inraSecondaryText)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct RideDetailView: View {
    let ride: RideSummary
    @EnvironmentObject private var model: InraAppModel
    @State private var detail: RideDetail?
    @State private var loadError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroCard
                metricsCard
                parsedCard
                sourceCard
                writebackCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(InraAmbientBackground())
        .navigationTitle(ride.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: ride.id) {
            detail = model.rideDetail(id: ride.id)
            if detail == nil {
                loadError = model.storeError ?? "无法读取这条骑行的本地详情。"
            }
        }
    }

    private var heroCard: some View {
        InraHeroCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(InraFormat.dayAndTime(ride.startAt))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                    Spacer(minLength: 8)
                    Text("iGPSPORT")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .tracking(0.6)
                        .foregroundStyle(Color.white.opacity(0.58))
                }

                Text(ride.displayTitle)
                    .font(.system(size: 29, weight: .bold))
                    .tracking(-0.6)
                    .foregroundStyle(.white)
                    .padding(.top, 10)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(distanceNumber)
                        .font(.system(size: 50, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .tracking(-1.5)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("km")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("计时")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.45))
                        Text(InraFormat.compactDuration(ride.durationSec))
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(.top, 8)
            }
        }
    }

    private var distanceNumber: String {
        guard let meters = ride.distanceM, meters.isFinite else { return "—" }
        return String(format: "%.1f", meters / 1000.0)
    }

    private var metricsCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 18) {
                InraSectionTitle(title: "这次骑行", caption: "来自 FIT 的 session 汇总")
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                        GridItem(.flexible(), spacing: 14, alignment: .topLeading),
                    ],
                    alignment: .leading,
                    spacing: 18
                ) {
                    RideMetricView(title: "距离", value: InraFormat.distance(ride.distanceM))
                    RideMetricView(title: "计时", value: InraFormat.compactDuration(ride.durationSec))
                    RideMetricView(title: "活动热量", value: ride.calories.map { "\(Int($0.rounded())) kcal" } ?? "—")
                    RideMetricView(title: "平均功率", value: InraFormat.watts(ride.avgPower))
                    RideMetricView(title: "最大功率", value: InraFormat.watts(ride.maxPower))
                    RideMetricView(title: "标准化功率", value: InraFormat.watts(ride.normalizedPower))
                    RideMetricView(title: "平均心率", value: ride.avgHR.map { "\(InraFormat.bpm($0)) 次/分" } ?? "—")
                    RideMetricView(title: "最大心率", value: ride.maxHR.map { "\(InraFormat.bpm($0)) 次/分" } ?? "—")
                    RideMetricView(title: "平均踏频", value: ride.avgCadence.map { "\(Int($0.rounded())) rpm" } ?? "—")
                    RideMetricView(title: "TSS", value: InraFormat.decimal(ride.tss))
                    RideMetricView(title: "强度系数 IF", value: InraFormat.decimal(ride.intensityFactor, digits: 2))
                    RideMetricView(title: "爬升", value: ride.ascentM.map { "\(Int($0.rounded())) m" } ?? "—")
                }
            }
        }
    }

    private var parsedCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("逐段数据")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                if let detail {
                    Text("\(detail.records.count) 个 record · \(detail.laps.count) 个 lap")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraText)
                    if let first = detail.records.first, let last = detail.records.last {
                        Text("\(InraFormat.shortDate(first.timestamp)) – \(InraFormat.shortDate(last.timestamp))")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                } else if let loadError {
                    Text(loadError)
                        .font(.caption)
                        .foregroundStyle(Color.red)
                } else {
                    ProgressView()
                }
            }
        }
    }

    private var sourceCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("来源")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Label("iGPSPORT 国内站 · 原始 FIT 已保存在本机", systemImage: "antenna.radiowaves.left.and.right")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                Text("iGPSPORT 活动 ID \(ride.sourceRideId) · 规范源 \(ride.source)")
                    .font(.caption)
                    .foregroundStyle(Color.inraTertiaryText)
                if let hash = ride.rawSHA256 {
                    Text("FIT SHA-256 \(hash.prefix(16))…")
                        .font(.caption2.monospaced())
                        .foregroundStyle(Color.inraTertiaryText)
                }
            }
        }
    }

    private var writebackCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 6) {
                Text("Apple 健康")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text(writebackText)
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var writebackText: String {
        switch ride.writebackStatus {
        case "written":
            return "这次骑行已经写入 Apple 健康。"
        case "failed":
            return "上次写入失败：\(ride.writebackError ?? "未知错误")"
        default:
            return "尚未写回 Apple 健康。写回会包含这次骑行在 HealthKit 中可写的全部字段。"
        }
    }
}

struct RideMetricView: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)
            Text(value)
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
