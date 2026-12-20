import SwiftUI

struct CapacityView: View {
    @EnvironmentObject private var model: InraAppModel

    var body: some View {
        NavigationStack {
            InraPageScaffold(
                title: "体能",
                onRefresh: { await model.syncNow() }
            ) {
                VStack(alignment: .leading, spacing: 18) {
                    InraEyebrow(text: "训练积累")
                        .padding(.horizontal, 2)

                    NavigationLink {
                        CyclingCapacityDetailView()
                    } label: {
                        heroCard
                    }
                    .buttonStyle(.plain)

                    if model.rides.isEmpty {
                        emptyCard
                    } else {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 12, alignment: .top),
                                GridItem(.flexible(), spacing: 12, alignment: .top),
                            ],
                            alignment: .leading,
                            spacing: 12
                        ) {
                            NavigationLink {
                                RecentRidesCountDetailView()
                            } label: {
                                BodyMetricCard(
                                    icon: "clock.arrow.circlepath",
                                    title: "最近 7 天",
                                    value: "\(recentRides.count)",
                                    unit: "次",
                                    caption: "最近 7 天骑行"
                                )
                            }
                            .buttonStyle(.plain)
                            NavigationLink {
                                RecentDistanceDetailView()
                            } label: {
                                BodyMetricCard(
                                    icon: "calendar",
                                    title: "最近 7 天里程",
                                    value: InraFormat.decimal(recentDistanceM / 1000.0),
                                    unit: "km",
                                    caption: "最近 7 天累计"
                                )
                            }
                            .buttonStyle(.plain)
                            NavigationLink {
                                BestAveragePowerDetailView()
                            } label: {
                                BodyMetricCard(
                                    icon: "bolt.fill",
                                    title: "最高平均功率",
                                    value: InraFormat.watts(bestAveragePower),
                                    unit: "",
                                    caption: "已同步骑行中的单次最高值"
                                )
                            }
                            .buttonStyle(.plain)
                            NavigationLink {
                                BestNormalizedPowerDetailView()
                            } label: {
                                BodyMetricCard(
                                    icon: "chart.bar.fill",
                                    title: "最高标准化功率",
                                    value: InraFormat.watts(bestNormalizedPower),
                                    unit: "",
                                    caption: "已同步骑行中的单次最高值"
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        InraCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("体能的轮廓")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(Color.inraText)
                                Text("这里先汇总已同步骑行里的里程、时长、TSS 和功率。FTP、峰值功率曲线以及 CTL / ATL / TSB，会在后续版本里用更完整的骑行历史来计算。")
                                    .font(.footnote)
                                    .foregroundStyle(Color.inraSecondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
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
        }
    }

    private var heroCard: some View {
        InraHeroCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("骑行体能")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.72))
                    Spacer(minLength: 8)
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.42))
                        .accessibilityHidden(true)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(String(format: "%.1f", totalDistanceM / 1000.0))
                        .font(.system(size: 52, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .tracking(-1.8)
                        .foregroundStyle(Color.white)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("km")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.52))
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("已同步")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.45))
                        Text("\(model.rides.count) 次骑行")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.9))
                    }
                }
                .padding(.top, 8)

                Text("累计里程")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.48))
                    .padding(.top, 2)

                Rectangle()
                    .fill(Color.white.opacity(0.13))
                    .frame(height: 0.7)
                    .padding(.top, 16)
                    .padding(.bottom, 14)

                HStack(alignment: .top, spacing: 12) {
                    heroMetric(title: "累计时间", value: InraFormat.compactDuration(totalDurationSec))
                    heroDivider
                    heroMetric(title: "最近 7 天负荷", value: InraFormat.decimal(recentTSS, digits: 0), unit: "TSS")
                    heroDivider
                    heroMetric(title: "单次最长", value: InraFormat.distance(longestRideDistanceM), unit: "")
                }
            }
        }
    }

    private var emptyCard: some View {
        InraCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("还没有足够的骑行")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.inraText)
                Text("在 iGPSPORT 同步骑行后，这里会出现你的体能轮廓。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
            }
        }
    }

    private var heroDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 0.6, height: 34)
            .padding(.top, 4)
    }

    private func heroMetric(title: String, value: String, unit: String = "") -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.50))
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.46))
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Derived facts

    private var totalDistanceM: Double {
        model.rides.compactMap(\.distanceM).reduce(0, +)
    }

    private var totalDurationSec: Double {
        model.rides.compactMap(\.durationSec).reduce(0, +)
    }

    private var recentRides: [RideSummary] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date().addingTimeInterval(-604_800)
        return model.rides.filter { ($0.startAt ?? .distantPast) >= cutoff }
    }

    private var recentDistanceM: Double {
        recentRides.compactMap(\.distanceM).reduce(0, +)
    }

    private var recentTSS: Double {
        recentRides.compactMap(\.tss).reduce(0, +)
    }

    private var bestAveragePower: Double? {
        model.rides.compactMap(\.avgPower).max()
    }

    private var bestNormalizedPower: Double? {
        model.rides.compactMap(\.normalizedPower).max()
    }

    private var longestRideDistanceM: Double? {
        model.rides.compactMap(\.distanceM).max()
    }
}
