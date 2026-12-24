import Foundation

/// Executes the supported data-flow legs. No flow is silently downgraded to
/// "success": unsupported source/target pairs return a clear message, and a
/// failed item is never marked delivered.
@MainActor
enum BridgeRunner {
    private static let activityBatchLimit = 20
    private static let workoutBatchLimit = 30

    static func run(_ flow: BridgeFlow, model: InraAppModel) async -> String {
        guard flow.source != flow.destination else {
            return "来源和去向不能相同。"
        }
        guard let apiKey = IntervalsICUKeychainStore.load(), !apiKey.isEmpty else {
            return "请先在关联应用里连接 Intervals.icu。"
        }
        let connection = IntervalsICUConnectionStore.load()
        guard !connection.athleteID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "Intervals.icu 缺少 Athlete ID，请重新连接并测试。"
        }
        let client = IntervalsICUClient(connection: connection, apiKey: apiKey)

        // Intervals.icu → Inra: pull planned workouts from the ICU calendar.
        if flow.source == .intervalsICU, flow.destination == .inra {
            guard flow.dataKind == .plannedWorkout else {
                return "Intervals.icu → Inra 当前只接入教练课表；活动仍由现有的 iGPSPORT / Apple 健康导入。"
            }
            return await importWorkouts(client: client)
        }

        guard flow.source == .inra else {
            return "\(flow.source.title) → \(flow.destination.title) 还没有接入。当前可用：Inra ⇄ Intervals.icu 的课表，以及 Inra → Intervals.icu 的活动。"
        }
        guard flow.destination == .intervalsICU else {
            return "暂未接入 \(flow.destination.title) 的自动上传。第一个已接入的去向是 Intervals.icu；Strava / Outbase 后续接。"
        }

        switch flow.dataKind {
        case .activity:
            return await uploadActivities(client: client, model: model)
        case .plannedWorkout:
            return await uploadWorkouts(client: client)
        case .healthSummary:
            return "Intervals.icu 的健康摘要导入/导出暂未接入。"
        }
    }

    private static func importWorkouts(client: IntervalsICUClient) async -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let end = calendar.date(byAdding: .day, value: 56, to: today) ?? today
        do {
            let imported = try await client.fetchPlannedWorkouts(from: start, to: end, calendar: calendar)
            var state = CoachStore.load()
            var added = 0
            var updated = 0
            for workout in imported {
                if let index = state.workouts.firstIndex(where: { $0.source == workout.source }) {
                    var replacement = workout
                    replacement.id = state.workouts[index].id
                    state.workouts[index] = replacement
                    updated += 1
                } else {
                    state.workouts.append(workout)
                    added += 1
                }
            }
            state.workouts.sort { $0.date < $1.date }
            CoachStore.save(state)
            return "课表导入：读取 \(imported.count) 节，新增 \(added)，更新 \(updated)。"
        } catch {
            return "课表导入失败：\(error.localizedDescription)"
        }
    }

    private static func uploadActivities(client: IntervalsICUClient, model: InraAppModel) async -> String {
        let rides = model.rides.sorted {
            ($0.startAt ?? .distantPast) > ($1.startAt ?? .distantPast)
        }
        let pending = rides.filter { ride in
            !BridgeDeliveryStore.hasDelivered(deliveryKey(ride: ride))
        }
        let batch = pending.prefix(activityBatchLimit)
        guard !batch.isEmpty else {
            return rides.isEmpty ? "本机没有骑行可上传。" : "所有本机骑行都已经上传过 Intervals.icu。"
        }
        var success = 0
        var failed = 0
        var firstError: String?
        for ride in batch {
            guard let url = model.rawFileURL(for: ride), let data = try? Data(contentsOf: url) else {
                failed += 1
                if firstError == nil { firstError = "骑行 #\(ride.id) 没有原始 FIT" }
                continue
            }
            do {
                try await client.uploadActivity(
                    fitData: data,
                    filename: "inra-\(ride.id).fit",
                    name: ride.title,
                    externalID: "inra-ride-\(ride.id)"
                )
                BridgeDeliveryStore.markDelivered(deliveryKey(ride: ride))
                success += 1
            } catch {
                failed += 1
                if firstError == nil { firstError = error.localizedDescription }
            }
        }
        let skipped = rides.count - pending.count
        let remaining = pending.count - batch.count
        var text = "活动：成功 \(success)，已上传跳过 \(skipped)，失败 \(failed)"
        if remaining > 0 { text += "，还剩 \(remaining) 条待下次运行" }
        if let firstError { text += "。\(firstError)" }
        return text
    }

    private static func uploadWorkouts(client: IntervalsICUClient) async -> String {
        let today = Calendar.current.startOfDay(for: Date())
        let upcoming = CoachStore.load().workouts
            .filter { $0.date >= today }
            .sorted { $0.date < $1.date }
        let pending = upcoming.filter { !BridgeDeliveryStore.hasDelivered(deliveryKey(workout: $0)) }
        let batch = pending.prefix(workoutBatchLimit)
        guard !batch.isEmpty else {
            return upcoming.isEmpty ? "没有未来的课表可上传。" : "未来课表都已经上传过 Intervals.icu。"
        }
        var success = 0
        var failed = 0
        var firstError: String?
        for workout in batch {
            do {
                try await client.createPlannedWorkout(workout)
                BridgeDeliveryStore.markDelivered(deliveryKey(workout: workout))
                success += 1
            } catch {
                failed += 1
                if firstError == nil { firstError = error.localizedDescription }
            }
        }
        let skipped = upcoming.count - pending.count
        let remaining = pending.count - batch.count
        var text = "课表：成功 \(success)，已上传跳过 \(skipped)，失败 \(failed)"
        if remaining > 0 { text += "，还剩 \(remaining) 节" }
        if let firstError { text += "。\(firstError)" }
        return text
    }

    private static func deliveryKey(ride: RideSummary) -> String {
        "intervals.activity.\(ride.id)"
    }

    private static func deliveryKey(workout: CoachWorkout) -> String {
        "intervals.workout.\(workout.id.uuidString)"
    }
}
