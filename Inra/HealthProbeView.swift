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
                    LabeledContent("本地启动次数", value: "\(model.launchCount)")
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

                Section("M0 · HealthKit 写入探针") {
                    Text("会写入一条「Inra M0 写入测试」的 60 秒室内骑行和测试样本，用来确认真机上哪些字段允许写入。测试后可以在 Apple 健康里手动删除这条测试骑行。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Button("请求写入授权并保存测试骑行") {
                        Task { await model.runWriteProbe() }
                    }
                    .disabled(model.isBusy || !model.healthDataAvailable)
                }

                if !model.writeRows.isEmpty {
                    Section("写入测试结果") {
                        ForEach(model.writeRows) { row in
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
    @Published private(set) var writeRows: [HealthProbeRow] = []
    @Published private(set) var isBusy = false
    @Published private(set) var launchCount: Int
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

        let defaults = UserDefaults.standard
        let nextLaunchCount = defaults.integer(forKey: "m0_launch_count") + 1
        defaults.set(nextLaunchCount, forKey: "m0_launch_count")
        launchCount = nextLaunchCount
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

    func runWriteProbe() async {
        guard healthDataAvailable else {
            statusMessage = "此设备不支持 HealthKit。"
            return
        }

        isBusy = true
        defer { isBusy = false }
        writeRows = []

        let plans = Self.makeWritePlans()
        var shareTypes: Set<HKSampleType> = [HKObjectType.workoutType()]
        for plan in plans {
            shareTypes.insert(plan.type)
        }

        do {
            _ = try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
        } catch {
            statusMessage = "写入授权请求失败：\(Self.describe(error))"
            return
        }

        let start = Calendar.current.date(byAdding: .minute, value: -15, to: Date()) ?? Date().addingTimeInterval(-900)
        let end = start.addingTimeInterval(60)

        for plan in plans {
            let samples = plan.makeSamples(start: start)
            do {
                try await saveObjects(samples.map { $0 as HKObject })
                writeRows.append(
                    HealthProbeRow(
                        id: "write.\(plan.id)",
                        title: plan.title,
                        value: "写入成功",
                        detail: "\(samples.count) 条样本"
                    )
                )
            } catch {
                writeRows.append(
                    HealthProbeRow(
                        id: "write.\(plan.id)",
                        title: plan.title,
                        value: "写入失败",
                        detail: Self.describe(error)
                    )
                )
            }
        }

        let energy = HKQuantity(unit: .kilocalorie(), doubleValue: 6)
        let distance = HKQuantity(unit: .meter(), doubleValue: 300)
        let metadata: [String: Any] = [
            "HKMetadataKeyIndoorWorkout": true,
            "HKMetadataKeyWorkoutBrandName": "Inra M0 Write Probe",
        ]
        let workout = HKWorkout(
            activityType: .cycling,
            start: start,
            end: end,
            workoutEvents: nil,
            totalEnergyBurned: energy,
            totalDistance: distance,
            metadata: metadata
        )
        do {
            try await saveObjects([workout as HKObject])
            writeRows.append(
                HealthProbeRow(
                    id: "write.workout",
                    title: "骑行 workout",
                    value: "写入成功",
                    detail: "60 秒 · 300 m · 6 kcal · 约 15 分钟前"
                )
            )
            statusMessage = "写入探针结束。HealthKit 允许的字段应显示“写入成功”；失败的项会显示系统错误。"
        } catch {
            writeRows.append(
                HealthProbeRow(
                    id: "write.workout",
                    title: "骑行 workout",
                    value: "写入失败",
                    detail: Self.describe(error)
                )
            )
            statusMessage = "写入探针结束，有字段写入失败；请把结果告诉助手。"
        }
    }

    private func saveObjects(_ objects: [HKObject]) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.save(objects) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    private static func describe(_ error: Error) -> String {
        let nsError = error as NSError
        return "\(nsError.domain) \(nsError.code): \(nsError.localizedDescription)"
    }

    private static func makeWritePlans() -> [WritePlan] {
        let perMinute = HKUnit.count().unitDivided(by: .minute())
        var plans: [WritePlan] = []

        func add(
            _ identifier: HKQuantityTypeIdentifier,
            _ title: String,
            _ unit: HKUnit,
            _ values: [Double]
        ) {
            guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return }
            plans.append(
                WritePlan(
                    id: identifier.rawValue,
                    title: title,
                    type: type,
                    unit: unit,
                    sampleInterval: 5,
                    values: values
                )
            )
        }

        add(.heartRate, "心率", perMinute, [100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111])
        add(.activeEnergyBurned, "活动能量", .kilocalorie(), Array(repeating: 0.5, count: 12))
        add(.distanceCycling, "骑行距离", .meter(), Array(repeating: 25, count: 12))
        add(.cyclingPower, "骑行功率", .watt(), [120, 125, 130, 135, 140, 142, 138, 134, 130, 126, 122, 118])
        add(.cyclingCadence, "骑行踏频", perMinute, [82, 84, 86, 88, 90, 91, 90, 88, 86, 84, 83, 82])
        add(
            .cyclingSpeed,
            "骑行速度",
            HKUnit.meter().unitDivided(by: .second()),
            [4.6, 4.8, 5.0, 5.2, 5.4, 5.5, 5.4, 5.2, 5.0, 4.8, 4.7, 4.6]
        )

        return plans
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

private struct WritePlan {
    let id: String
    let title: String
    let type: HKQuantityType
    let unit: HKUnit
    let sampleInterval: TimeInterval
    let values: [Double]

    func makeSamples(start: Date) -> [HKQuantitySample] {
        values.enumerated().map { index, value in
            let sampleStart = start.addingTimeInterval(Double(index) * sampleInterval)
            let sampleEnd = sampleStart.addingTimeInterval(sampleInterval)
            return HKQuantitySample(
                type: type,
                quantity: HKQuantity(unit: unit, doubleValue: value),
                start: sampleStart,
                end: sampleEnd
            )
        }
    }
}

#Preview {
    HealthProbeView()
}
