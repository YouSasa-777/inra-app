import SwiftUI

struct TrainingView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.rides.isEmpty {
                    emptyState
                } else {
                    rideList
                }
            }
            .background(Color.inraBackground)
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
                        }
                    }
                    .disabled(model.isSyncing || !model.hasIGPSPORTCredentials)
                    .accessibilityLabel("同步 iGPSPORT")
                }
            }
        }
    }

    private var rideList: some View {
        List {
            Section {
                ForEach(model.rides) { ride in
                    NavigationLink {
                        RideDetailView(ride: ride)
                    } label: {
                        RideRowView(ride: ride)
                    }
                }
            } header: {
                Text("iGPSPORT 骑行 · \(model.rides.count) 条")
            } footer: {
                Text(model.syncMessage)
                    .font(.caption)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .refreshable {
            await model.syncNow()
        }
    }

    private var emptyState: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "figure.outdoor.cycle")
                    .font(.system(size: 46, weight: .medium))
                    .foregroundStyle(Color.inraAccent)
                    .padding(.top, 28)
                    .accessibilityHidden(true)
                Text("还没有骑行记录")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.inraText)
                Text("连接 iGPSPORT 后，Inra 会自动下载新的骑行，把每一秒的功率、心率、踏频和速度留在本机。")
                    .font(.subheadline)
                    .foregroundStyle(Color.inraSecondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if !model.hasIGPSPORTCredentials {
                    IGPSPORTLoginCard()
                } else {
                    InraCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(model.syncMessage)
                                .font(.footnote)
                                .foregroundStyle(Color.inraSecondaryText)
                            if let error = model.storeError {
                                Text(error)
                                    .font(.caption)
                                    .foregroundStyle(Color.red)
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 24)
        }
    }
}

struct RideRowView: View {
    let ride: RideSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(ride.displayTitle)
                    .font(.headline)
                    .foregroundStyle(Color.inraText)
                Spacer(minLength: 8)
                Text(ride.isIndoor ? "室内" : "户外")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Color.inraSecondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
            }

            Text(InraFormat.shortDate(ride.startAt))
                .font(.caption)
                .foregroundStyle(Color.inraSecondaryText)

            HStack(spacing: 14) {
                RideStatView(icon: "clock", text: InraFormat.compactDuration(ride.durationSec))
                RideStatView(icon: "location", text: InraFormat.distance(ride.distanceM))
                if let power = ride.avgPower {
                    RideStatView(icon: "bolt.fill", text: InraFormat.watts(power))
                }
                if let hr = ride.avgHR {
                    RideStatView(icon: "heart.fill", text: InraFormat.bpm(hr))
                }
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(Color.inraSecondaryText)
        }
        .padding(.vertical, 4)
    }
}

struct RideStatView: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption2)
                .accessibilityHidden(true)
            Text(text)
                .lineLimit(1)
        }
    }
}

struct RideDetailView: View {
    let ride: RideSummary
    @EnvironmentObject private var model: InraAppModel
    @State private var detail: RideDetail?
    @State private var loadError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                metricsCard
                parsedCard
                sourceCard
                writebackCard
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(Color.inraBackground)
        .navigationTitle(ride.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: ride.id) {
            detail = model.rideDetail(id: ride.id)
            if detail == nil {
                loadError = model.storeError ?? "无法读取这条骑行的本地详情。"
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ride.displayTitle)
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.inraText)
            Text(InraFormat.dayAndTime(ride.startAt))
                .font(.subheadline)
                .foregroundStyle(Color.inraSecondaryText)
            HStack(spacing: 8) {
                badge("iGPSPORT")
                badge(ride.isIndoor ? "室内骑行" : "户外骑行")
                if let temp = ride.avgTemperatureC {
                    badge("\(Int(temp.rounded()))°C")
                }
            }
        }
        .padding(.top, 8)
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
                    .font(.headline)
                    .foregroundStyle(Color.inraText)
                if let detail {
                    Text("\(detail.records.count) 个 record · \(detail.laps.count) 个 lap")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.inraText)
                    if let first = detail.records.first, let last = detail.records.last {
                        Text("\(InraFormat.shortDate(first.timestamp)) – \(InraFormat.shortDate(last.timestamp))")
                            .font(.caption)
                            .foregroundStyle(Color.inraSecondaryText)
                    }
                    Text("原始浏览器、导出和 Apple 健康写回正在 M1 中接入。")
                        .font(.caption)
                        .foregroundStyle(Color.inraTertiaryText)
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
                    .font(.headline)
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
                    .font(.headline)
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

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .foregroundStyle(Color.inraSecondaryText)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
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
                .foregroundStyle(Color.inraText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
