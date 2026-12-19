import Combine
import Foundation
import HealthKit
import SwiftUI

/// M0 探针：只验证“签名安装后能否弹出 HealthKit 授权并读到真实样本”。
/// 通过 C 路线验证后，正式首页会替换掉这个探针。
@MainActor
struct HealthProbeView: View {
    @StateObject private var model = HealthProbeModel()

    var body: some View {
        NavigationStack {
            List {
                Section("M0 · HealthKit 真机探针") {
                    LabeledContent("HealthKit 可用", value: model.healthDataAvailable ? "是" : "否")
                    LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "未知")
                    Text(model.statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("请求 HealthKit 读取授权") {
                        Task { await model.requestAuthorization() }
                    }
                    .disabled(model.isBusy)

                    Button("读取最近 90 天样本") {
                        Task { await model.readRecentSamples() }
                    }
                    .disabled(model.isBusy || !model.healthDataAvailable)

                    if model.isBusy {
                        ProgressView()
                    }
                }

                if !model.rows.isEmpty {
                    Section("最近 90 天") {
                        ForEach(model.rows) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(row.title)
                                    Spacer(minLength: 12)
                                    Text(row.value)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.trailing)
                                }
                                Text(row.detail)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Inra M0 Probe")
        }
    }
}

struct HealthProbeRow: Identifiable {
    let id: String
    let title: String
    let value: String
    let detail: String
}

@MainActor
final class HealthProbeModel: ObservableObject {
    @Published private(set) var rows: [HealthProbeRow] = []
    @Published private(set) var isBusy = false
    @Published var statusMessage = "先点“请求 HealthKit 读取授权”。如果系统没有弹出 HealthKit 权限页，说明本次签名的 HealthKit 能力没有生效。"

    private let store = HKHealthStore()
    private let kinds: [ProbeKind]
    private let dateFormatter: DateFormatter

    init() {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "MM-dd HH:mm"
        dateFormatter = formatter
        kinds = Self.makeKinds()
    }

    var healthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var readTypes: Set<HKObjectType> {
        Set(kinds.map { $0.sampleType as HKObjectType })
    }

    func requestAuthorization() async {
        guard healthDataAvailable else {
            statusMessage = "此设备不支持 HealthKit。"
            return
        }

        isBusy = true
        defer { isBusy = false }

        do {
            _ = try await store.requestAuthorization(toShare: [], read: readTypes)
            statusMessage = "系统授权流程已结束。HealthKit 不会告诉 App 读取权限是否被拒；请继续点“读取最近 90 天样本”检查实际结果。"
        } catch {
            statusMessage = "授权请求失败：\(error.localizedDescription)"
        }
    }

    func readRecentSamples() async {
        guard healthDataAvailable else {
            statusMessage = "此设备不支持 HealthKit。"
            return
        }

        isBusy = true
        defer { isBusy = false }

        let startDate = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        var collected: [HealthProbeRow] = []

        for kind in kinds {
            do {
                if let sample = try await latestSample(for: kind, since: startDate) {
                    let display = displayValue(for: sample, kind: kind)
                    collected.append(
                        HealthProbeRow(
                            id: kind.id,
                            title: kind.title,
                            value: display.value,
                            detail: display.detail
                        )
                    )
                } else {
                    collected.append(
                        HealthProbeRow(
                            id: kind.id,
                            title: kind.title,
                            value: "近 90 天无样本",
                            detail: "可能没有数据，或未授予读取权限"
                        )
                    )
                }
            } catch {
                collected.append(
                    HealthProbeRow(
                        id: kind.id,
                        title: kind.title,
                        value: "读取失败",
                        detail: error.localizedDescription
                    )
                )
            }
        }

        rows = collected
        statusMessage = "读取完成（近 90 天）。有数值的条目表示 HealthKit 读取成功；无样本可能是没有数据，也可能是该类型的读取权限被拒绝。"
    }

    private func latestSample(for kind: ProbeKind, since startDate: Date) async throws -> HKSample? {
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)
        let sortDescriptors = [NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)]

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: kind.sampleType,
                predicate: predicate,
                limit: 1,
                sortDescriptors: sortDescriptors
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: samples?.first)
                }
            }
            store.execute(query)
        }
    }

    private func displayValue(for sample: HKSample, kind: ProbeKind) -> (value: String, detail: String) {
        let ended = dateFormatter.string(from: sample.endDate)

        switch kind.valueKind {
        case let .quantity(unit, unitLabel):
            guard let quantitySample = sample as? HKQuantitySample else {
                return ("类型不符", "结束于 \(ended)")
            }
            let value = quantitySample.quantity.doubleValue(for: unit)
            let formatted = value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
            return ("\(formatted) \(unitLabel)", "结束于 \(ended)")

        case .sleep:
            guard let categorySample = sample as? HKCategorySample else {
                return ("类型不符", "结束于 \(ended)")
            }
            return (
                Self.sleepStageName(for: categorySample.value),
                "\(dateFormatter.string(from: sample.startDate)) – \(ended)"
            )

        case .workout:
            guard let workout = sample as? HKWorkout else {
                return ("类型不符", "结束于 \(ended)")
            }
            let minutes = Int(workout.duration / 60)
            let energy = workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()) ?? 0
            return ("\(minutes) 分钟", "活动消耗约 \(Int(energy)) kcal · 结束于 \(ended)")
        }
    }

    private static func sleepStageName(for rawValue: Int) -> String {
        guard let stage = HKCategoryValueSleepAnalysis(rawValue: rawValue) else {
            return "睡眠阶段 \(rawValue)"
        }
        switch stage {
        case .inBed:
            return "在床"
        case .asleepUnspecified:
            return "睡眠（未分期）"
        case .awake:
            return "清醒"
        case .asleepCore:
            return "核心睡眠"
        case .asleepDeep:
            return "深度睡眠"
        case .asleepREM:
            return "REM 睡眠"
        @unknown default:
            return "睡眠阶段（新）"
        }
    }

    private static func makeKinds() -> [ProbeKind] {
        var kinds: [ProbeKind] = []
        func add(_ kind: ProbeKind?) {
            if let kind {
                kinds.append(kind)
            }
        }

        let perMinute = HKUnit.count().unitDivided(by: .minute())
        add(ProbeKind.quantity(.stepCount, title: "步数", unit: .count(), unitLabel: "步"))
        add(ProbeKind.quantity(.heartRate, title: "心率", unit: perMinute, unitLabel: "次/分"))
        add(ProbeKind.quantity(.restingHeartRate, title: "静息心率", unit: perMinute, unitLabel: "次/分"))
        add(ProbeKind.quantity(.heartRateVariabilitySDNN, title: "HRV（SDNN）", unit: .secondUnit(with: .milli), unitLabel: "ms"))
        add(ProbeKind.quantity(.activeEnergyBurned, title: "活动能量", unit: .kilocalorie(), unitLabel: "kcal"))
        add(ProbeKind.quantity(.distanceCycling, title: "骑行距离", unit: .meter(), unitLabel: "m"))
        add(ProbeKind.quantity(.cyclingPower, title: "骑行功率", unit: .watt(), unitLabel: "W"))
        add(ProbeKind.quantity(.cyclingCadence, title: "骑行踏频", unit: perMinute, unitLabel: "rpm"))
        add(
            ProbeKind.quantity(
                .cyclingSpeed,
                title: "骑行速度",
                unit: HKUnit.meter().unitDivided(by: .second()),
                unitLabel: "m/s"
            )
        )
        add(ProbeKind.quantity(.bodyMass, title: "体重", unit: .gramUnit(with: .kilo), unitLabel: "kg"))
        add(ProbeKind.quantity(.dietaryProtein, title: "蛋白质", unit: .gram(), unitLabel: "g"))
        add(ProbeKind.quantity(.dietaryCarbohydrates, title: "碳水", unit: .gram(), unitLabel: "g"))
        add(ProbeKind.quantity(.dietaryFatTotal, title: "脂肪", unit: .gram(), unitLabel: "g"))

        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            kinds.append(
                ProbeKind(id: sleep.identifier, title: "睡眠（最近阶段）", sampleType: sleep, valueKind: .sleep)
            )
        }
        let workoutType = HKObjectType.workoutType()
        kinds.append(
            ProbeKind(id: workoutType.identifier, title: "体能训练（最近一次）", sampleType: workoutType, valueKind: .workout)
        )

        return kinds
    }
}

private struct ProbeKind {
    enum ValueKind {
        case quantity(unit: HKUnit, unitLabel: String)
        case sleep
        case workout
    }

    let id: String
    let title: String
    let sampleType: HKSampleType
    let valueKind: ValueKind

    static func quantity(
        _ identifier: HKQuantityTypeIdentifier,
        title: String,
        unit: HKUnit,
        unitLabel: String
    ) -> ProbeKind? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else {
            return nil
        }
        return ProbeKind(
            id: identifier.rawValue,
            title: title,
            sampleType: type,
            valueKind: .quantity(unit: unit, unitLabel: unitLabel)
        )
    }
}

#Preview {
    HealthProbeView()
}
