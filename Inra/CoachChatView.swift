import SwiftUI

struct CoachChatView: View {
    @EnvironmentObject private var model: InraAppModel
    @Binding var state: CoachState
    @State private var input = ""
    @State private var isSending = false
    @State private var errorMessage: String?

    private let suggestions = [
        "今天适合练什么？",
        "解释一下我这周的课表",
        "我最近训练负荷怎么样？",
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if state.messages.isEmpty {
                            emptyState
                        }
                        ForEach(state.messages) { message in
                            ChatBubble(message: message)
                                .id(message.id)
                        }
                        if isSending {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("教练正在看你的训练数据…")
                                    .font(.inraSystem(size: 13))
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            .padding(.vertical, 8)
                            .id("coach-thinking")
                        }
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.inraSystem(size: 13))
                                .foregroundStyle(Color.red)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: state.messages.count) { _, _ in
                    if let last = state.messages.last {
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: isSending) { _, sending in
                    if sending {
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo("coach-thinking", anchor: .bottom)
                        }
                    }
                }
            }

            Divider().overlay(Color.inraSeparator.opacity(0.7))
            composer
        }
        .background(InraAmbientBackground())
        .navigationTitle("教练对话")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !state.messages.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("清空") {
                        state.messages.removeAll()
                        errorMessage = nil
                        CoachStore.save(state)
                    }
                    .font(.inraSystem(size: 13, weight: .medium))
                    .foregroundStyle(Color.inraSecondaryText)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "bubble.left.and.text.bubble.right.fill")
                .font(.inraSystem(size: 28, weight: .semibold))
                .foregroundStyle(Color.inraAccent)
            Text("可以问教练训练上的任何问题")
                .font(.inraSystem(size: 20, weight: .semibold))
                .foregroundStyle(Color.inraText)
            Text("教练会先读取你的目标、课表、训练负荷和最近的骑行摘要；是否包含 HRV、睡眠等健康摘要由「接入 AI」中的开关决定。")
                .font(.inraSystem(size: 14))
                .foregroundStyle(Color.inraSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        send(suggestion)
                    } label: {
                        HStack {
                            Text(suggestion)
                                .font(.inraSystem(size: 14, weight: .medium))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(Color.inraText)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 10)
                        .background(Color.inraField.opacity(0.85), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 12)
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("问问教练…", text: $input, axis: .vertical)
                .font(.inraSystem(size: 15))
                .lineLimit(1...5)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.inraField, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .disabled(isSending)
            Button {
                send(input)
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.inraSystem(size: 30))
                    .foregroundStyle(canSend ? Color.inraAccent : Color.inraTertiaryText)
            }
            .disabled(!canSend)
            .accessibilityLabel("发送")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(.regularMaterial)
    }

    private var canSend: Bool {
        !isSending && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func send(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        let config = AIConnectionStore.load()
        let key = AIKeychainStore.load() ?? ""
        let service = OpenAICompatibleAIService(config: config, apiKey: key)
        guard !key.isEmpty, service.endpointURL != nil, !config.model.isEmpty else {
            errorMessage = "还没配置有效的 AI 服务。请先到「设置 → 接入 AI」完成配置。"
            return
        }

        state.messages.append(AIChatMessage(role: .user, content: text))
        CoachStore.save(state)
        if rawText == input { input = "" }
        errorMessage = nil
        isSending = true

        Task { @MainActor in
            do {
                let reply = try await service.complete(
                    messages: Array(state.messages.suffix(12)),
                    systemPrompt: systemPrompt(config: config)
                )
                state.messages.append(AIChatMessage(role: .assistant, content: reply))
                CoachStore.save(state)
            } catch {
                errorMessage = error.localizedDescription
            }
            isSending = false
        }
    }

    private func systemPrompt(config: AIConnectionConfig) -> String {
        let profile = state.profile
        let analytics = TrainingLoadAnalytics.compute(
            rides: model.rides,
            now: Date(),
            formDisplay: model.trainingLoadFormDisplay
        )
        var lines: [String] = [
            "你是 Inra 的私人骑行教练。用简体中文回答，专业但通俗；先直接回答，再说明依据。",
            "不要诊断疾病，不保证训练效果；遇到胸痛、眩晕、明显不适时建议停止运动并咨询医生。",
            "用户目标：\(profile.goal.title)（\(profile.goal.subtitle)）。",
            "主要运动：骑行。训练经验：\(profile.experience.title)。每周训练日：\(state.profile.trainingWeekdays.map { "周\(CoachCalendar.weekdayLabel($0))" }.joined(separator: "、"))；每周可用总时长：\(profile.weeklyMinutes) 分钟。",
        ]
        if let target = profile.targetDate, profile.goal == .event {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "yyyy-MM-dd"
            lines.append("目标日期：\(formatter.string(from: target))；目标名称：\(profile.eventName.isEmpty ? "未命名" : profile.eventName)。")
        }
        if let ftp = resolvedFTP {
            lines.append("当前 FTP：\(Int(ftp.rounded())) W；强度可以用 %FTP 或瓦特表达。")
        } else {
            lines.append("当前没有 FTP，不要编造瓦特区间；可以用 %FTP 或 RPE 描述强度。")
        }
        if let latest = analytics.latest, analytics.hasEnoughHistory {
            lines.append(String(format: "训练负荷：CTL %.1f，ATL %.1f，TSB %.1f。", latest.ctl, latest.atl, latest.tsb))
        } else {
            lines.append("有效训练负荷历史不足，不要假装 CTL/ATL/TSB 可信。")
        }
        if config.allowHealthContext {
            let recovery = model.recovery
            var health: [String] = []
            if let score = recovery.recoveryScore { health.append("恢复评分 \(score)（\(recovery.recoveryLabel)）") }
            if let ratio = recovery.hrvRatio { health.append(String(format: "HRV 相对个人基线 %.2f", ratio)) }
            if let rhr = recovery.restingHR { health.append(String(format: "静息心率 %.0f", rhr)) }
            if let sleep = recovery.lastNightSleepSeconds { health.append(String(format: "昨夜睡眠 %.1f 小时", sleep / 3600)) }
            if let battery = recovery.bodyBatteryCurrent { health.append("身体电量 \(battery)") }
            if !health.isEmpty { lines.append("健康摘要（用户已允许）：" + health.joined(separator: "，") + "。") }
        } else {
            lines.append("用户未允许发送健康明细；不要询问或声称知道 HRV、静息心率、睡眠或疾病状态。")
        }
        let recent = Array(model.rides.prefix(3))
        if recent.isEmpty {
            lines.append("本机暂无骑行记录。")
        } else {
            lines.append("最近骑行摘要：")
            for ride in recent {
                let date = ride.startAt.map { Self.shortDate($0) } ?? "日期未知"
                let duration = ride.movingSec ?? ride.durationSec ?? 0
                var values = [date, ride.title, rideZoneClock(duration)]
                if let tss = ride.tss { values.append(String(format: "TSS %.0f", tss)) }
                if let power = ride.avgPower { values.append(String(format: "平均功率 %.0fW", power)) }
                if let hr = ride.avgHR { values.append(String(format: "平均心率 %.0f", hr)) }
                lines.append("- " + values.joined(separator: " · "))
            }
        }
        let upcoming = state.workouts
            .filter { $0.date >= Calendar.current.startOfDay(for: Date()) }
            .sorted { $0.date < $1.date }
            .prefix(5)
        if !upcoming.isEmpty {
            lines.append("已安排课表：")
            for workout in upcoming {
                lines.append("- \(Self.shortDate(workout.date)) · \(workout.title) · \(workout.targetPercentLow)–\(workout.targetPercentHigh)% FTP · \(workout.structure)")
            }
        } else {
            lines.append("当前还没有已安排的课表。")
        }
        if !profile.notes.isEmpty {
            lines.append("用户备注：\(profile.notes)")
        }
        return lines.joined(separator: "\n")
    }

    private var resolvedFTP: Double? {
        if let override = state.profile.ftpOverride, override > 0 { return override }
        if let ftp = model.zoneSettings?.ftp, ftp > 0 { return ftp }
        return nil
    }

    private static func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }
}

private struct ChatBubble: View {
    let message: AIChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.role == .assistant {
                Image(systemName: "graduationcap.fill")
                    .font(.inraSystem(size: 12, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                    .frame(width: 24, height: 24)
                    .background(Color.inraAccent.opacity(0.12), in: Circle())
            }
            if message.role == .user { Spacer(minLength: 40) }
            Text(message.content)
                .font(.inraSystem(size: 15))
                .foregroundStyle(message.role == .user ? Color.white : Color.inraText)
                .textSelection(.enabled)
                .padding(.horizontal, 13)
                .padding(.vertical, 10)
                .background(
                    message.role == .user ? Color.inraAccent : Color.inraCard,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
            if message.role == .assistant { Spacer(minLength: 24) }
        }
    }
}
