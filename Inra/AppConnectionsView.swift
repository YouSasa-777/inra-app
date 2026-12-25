import SwiftUI
import UniformTypeIdentifiers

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
        case .intervalsICU: return "API Key · 活动上传 / 课表双向"
        case .trainingPeaks: return "API 需审批 · 先文件导入导出"
        case .outbase: return "公开 API 未确认 · 先文件导出分享"
        }
    }
}

struct BridgeFileImportView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var sourceName = "Garmin"
    @State private var isPickerPresented = false
    @State private var isWorking = false
    @State private var messages: [String] = []
    @State private var hasError = false

    private let sources = ["Garmin", "COROS", "迈金", "其他 App"]

    var body: some View {
        List {
            Section {
                Picker("文件来自", selection: $sourceName) {
                    ForEach(sources, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                Picker("文件类型", selection: .constant("FIT")) {
                    Text("FIT").tag("FIT")
                }
            } header: {
                Text("来源")
            } footer: {
                Text("先在 Garmin Connect / COROS / 迈金 App 里导出原始 FIT，再用系统文件选择器选进来。目前只接收 .fit；不解析私有的云端接口。")
            }
            .listRowBackground(Color.inraCard)

            Section {
                Button {
                    isPickerPresented = true
                } label: {
                    HStack {
                        Label("选择 FIT 文件", systemImage: "doc.badge.plus")
                            .font(.inraSystem(size: 16, weight: .medium))
                        Spacer()
                        if isWorking { ProgressView() }
                    }
                }
                .disabled(isWorking)
            } footer: {
                Text("同一文件的 SHA-256 只导入一次；原始字节不改写，来源记为 file-<来源>，因此后续仍可上传完整活动。")
            }
            .listRowBackground(Color.inraCard)

            if !messages.isEmpty {
                Section("导入结果") {
                    ForEach(messages, id: \.self) { message in
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(hasError ? Color.red : Color.inraSecondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .listRowBackground(Color.inraCard)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("导入 FIT")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $isPickerPresented,
            allowedContentTypes: [UTType(filenameExtension: "fit") ?? .data],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case let .success(urls):
                importFiles(urls)
            case let .failure(error):
                hasError = true
                messages = ["选择文件失败：\(error.localizedDescription)"]
            }
        }
    }

    private func importFiles(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        isWorking = true
        hasError = false
        messages = []
        let source = sourceName
        Task { @MainActor in
            for url in urls {
                do {
                    let outcome = try model.importExternalFit(from: url, sourceLabel: source)
                    messages.append(outcome.isNew
                        ? "已导入：\(outcome.ride.title)"
                        : "文件已存在，跳过：\(outcome.ride.title)")
                } catch {
                    hasError = true
                    messages.append("\(url.lastPathComponent) 导入失败：\(error.localizedDescription)")
                }
            }
            isWorking = false
        }
    }
}

struct BridgeFileExportView: View {
    @EnvironmentObject private var model: InraAppModel

    private var rides: [RideSummary] {
        model.rides.sorted {
            ($0.startAt ?? .distantPast) > ($1.startAt ?? .distantPast)
        }
    }

    var body: some View {
        List {
            Section {
                Text("把原始 FIT 通过系统分享面板交给 Strava、Outbase 或其它已安装的 App。导出的是完整原始记录，不是摘要截图或 CSV。")
                    .font(.footnote)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .listRowBackground(Color.inraCard)

            Section("最近骑行") {
                if rides.isEmpty {
                    Text("本机还没有骑行记录。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .listRowBackground(Color.inraCard)
                } else {
                    ForEach(Array(rides.prefix(50))) { ride in
                        if let url = model.rawFileURL(for: ride) {
                            ShareLink(item: url) {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ride.title)
                                            .font(.inraSystem(size: 15, weight: .medium))
                                            .foregroundStyle(Color.inraText)
                                            .lineLimit(2)
                                        Text(Self.subtitle(for: ride))
                                            .font(.caption)
                                            .foregroundStyle(Color.inraSecondaryText)
                                    }
                                    Spacer(minLength: 6)
                                    Label("分享 FIT", systemImage: "square.and.arrow.up")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(Color.inraAccent)
                                }
                            }
                            .listRowBackground(Color.inraCard)
                        } else {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ride.title)
                                    .font(.inraSystem(size: 15, weight: .medium))
                                    .foregroundStyle(Color.inraText)
                                Text("没有原始 FIT 文件，无法导出。")
                                    .font(.caption)
                                    .foregroundStyle(Color.inraSecondaryText)
                            }
                            .listRowBackground(Color.inraCard)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("FIT 文件导出")
        .navigationBarTitleDisplayMode(.inline)
    }

    private static func subtitle(for ride: RideSummary) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        let day = ride.startAt.map { formatter.string(from: $0) } ?? "日期未知"
        let duration = ride.movingSec ?? ride.durationSec ?? 0
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        return "\(day) · \(hours) 小时 \(minutes) 分"
    }
}

struct AppConnectionsView: View {
    @EnvironmentObject private var model: InraAppModel
    @State private var flows = BridgeFlowStore.load()
    @State private var runningFlowID: UUID?
    @State private var intervalsConnected = IntervalsICUConnectionStore.isConnected
    @State private var intervalsName = IntervalsICUConnectionStore.load().athleteName

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("连接是账号，数据流才是桥", systemImage: "arrow.triangle.branch")
                        .font(.inraSystem(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text("连接负责保存账号授权；数据流决定哪类数据从哪里流向哪里。一个数据流只做一件事，失败不会标记为已发送，重复运行不会重复上传。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.inraCard)
            }

            Section {
                if flows.isEmpty {
                    Text("还没有数据流。先连接 Intervals.icu，再新建「Inra 本机 → Intervals.icu」。")
                        .font(.footnote)
                        .foregroundStyle(Color.inraSecondaryText)
                        .listRowBackground(Color.inraCard)
                } else {
                    ForEach(Array(flows.enumerated()), id: \.element.id) { index, flow in
                        flowRow(flow, index: index)
                            .listRowBackground(Color.inraCard)
                    }
                    .onDelete { offsets in
                        flows.remove(atOffsets: offsets)
                        BridgeFlowStore.save(flows)
                    }
                }
                NavigationLink {
                    BridgeFlowEditorView { flow in
                        flows.append(flow)
                        BridgeFlowStore.save(flows)
                    }
                } label: {
                    Label("新建数据流", systemImage: "plus.circle.fill")
                        .font(.inraSystem(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraAccent)
                }
                .listRowBackground(Color.inraCard)
            } header: {
                Text("数据流")
            } footer: {
                Text("当前已接通：Inra → Intervals.icu 的骑行活动和教练课表，以及 Intervals.icu → Inra 的未来课表。Apple / iGPSPORT → Inra 仍走现有导入路径；其余平台将在后续接入。")
            }

            Section {
                NavigationLink {
                    BridgeFileImportView()
                } label: {
                    Label("导入 Garmin / COROS / 迈金 FIT 文件", systemImage: "square.and.arrow.down")
                        .font(.inraSystem(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraText)
                }
                .listRowBackground(Color.inraCard)
                NavigationLink {
                    BridgeFileExportView()
                } label: {
                    Label("分享 FIT 文件到 Strava / Outbase", systemImage: "square.and.arrow.up")
                        .font(.inraSystem(size: 15, weight: .medium))
                        .foregroundStyle(Color.inraText)
                }
                .listRowBackground(Color.inraCard)
            } header: {
                Text("文件路径 · 立即可用")
            } footer: {
                Text("来源 App 有 FIT 导出时用第一条；没有 API 或尚未接入直连时，用第二条把原始 FIT 交给系统分享面板。文件路径不冒充自动同步。")
            }

            Section("已有数据来源") {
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
                NavigationLink {
                    IntervalsICUConnectionView()
                } label: {
                    connectionRow(
                        platform: .intervalsICU,
                        status: intervalsConnected
                            ? "已连接：\(intervalsName.isEmpty ? "Intervals.icu 账号" : intervalsName)"
                            : "未连接 · 用 API Key 连接，可上传活动并双向同步课表",
                        isConnected: intervalsConnected
                    )
                }
                .listRowBackground(Color.inraCard)

                connectionRow(
                    platform: .trainingPeaks,
                    status: BridgePlatform.trainingPeaks.feasibility,
                    isConnected: false
                )
                .listRowBackground(Color.inraCard)
            } header: {
                Text("训练平台 / 中转")
            } footer: {
                Text("Intervals.icu 是当前第一个可运行的桥：活动从本机 FIT 上传，教练课表上传为 ICU 事件，也能把 ICU 日历里的骑行课表导入教练日历。")
                    .font(.caption)
            }

            Section {
                ForEach([BridgePlatform.garmin, .coros, .magene], id: \.self) { platform in
                    connectionRow(platform: platform, status: platform.feasibility, isConnected: false)
                        .listRowBackground(Color.inraCard)
                }
            } header: {
                Text("运动记录来源")
            } footer: {
                Text("这些平台以导入 Inra 为主。自动同步要在 OAuth / 合作伙伴授权或文件导入之间逐个落地。")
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
                Text("Strava 官方 API 支持 OAuth 活动上传；Outbase 暂未确认公开 API。两者的自动上传还没有接入。")
                    .font(.caption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("关联应用")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            intervalsConnected = IntervalsICUConnectionStore.isConnected
            intervalsName = IntervalsICUConnectionStore.load().athleteName
        }
    }

    private func flowRow(_ flow: BridgeFlow, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: flow.dataKind.symbol)
                    .font(.inraSystem(size: 15, weight: .semibold))
                    .foregroundStyle(Color.inraAccent)
                    .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(flow.title)
                        .font(.inraSystem(size: 15, weight: .semibold))
                        .foregroundStyle(Color.inraText)
                    Text(flow.dataKind.title)
                        .font(.caption)
                        .foregroundStyle(Color.inraSecondaryText)
                }
                Spacer(minLength: 6)
                Toggle("", isOn: Binding(
                    get: { flows.indices.contains(index) ? flows[index].isEnabled : false },
                    set: { value in
                        guard flows.indices.contains(index) else { return }
                        flows[index].isEnabled = value
                        BridgeFlowStore.save(flows)
                    }
                ))
                .labelsHidden()
                .tint(Color.inraAccent)
                .accessibilityLabel("启用数据流 \(flow.title)")
            }
            if let result = flow.lastResult {
                Text(result)
                    .font(.caption2)
                    .foregroundStyle(Color.inraSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                if let lastRun = flow.lastRunAt {
                    Text(Self.relativeRunText(lastRun))
                        .font(.caption2)
                        .foregroundStyle(Color.inraTertiaryText)
                }
                Spacer(minLength: 4)
                Button {
                    runFlow(at: index)
                } label: {
                    HStack(spacing: 5) {
                        if runningFlowID == flow.id { ProgressView().controlSize(.mini) }
                        Text(runningFlowID == flow.id ? "运行中" : "立即运行")
                    }
                    .font(.inraSystem(size: 13, weight: .medium))
                    .foregroundStyle(Color.inraAccent)
                }
                .disabled(runningFlowID != nil || !flow.isEnabled)
            }
        }
        .padding(.vertical, 3)
    }

    private func runFlow(at index: Int) {
        guard runningFlowID == nil, flows.indices.contains(index) else { return }
        let flow = flows[index]
        runningFlowID = flow.id
        Task { @MainActor in
            let result = await BridgeRunner.run(flow, model: model)
            if let current = flows.firstIndex(where: { $0.id == flow.id }) {
                flows[current].lastRunAt = Date()
                flows[current].lastResult = result
                BridgeFlowStore.save(flows)
            }
            runningFlowID = nil
        }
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

    private static func relativeRunText(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return "上次运行：" + formatter.localizedString(for: date, relativeTo: Date())
    }
}

private struct BridgeFlowEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var source: BridgeEndpoint = .inra
    @State private var destination: BridgeEndpoint = .intervalsICU
    @State private var dataKind: BridgeDataKind = .activity
    @State private var validationMessage: String?
    let onAdd: (BridgeFlow) -> Void

    var body: some View {
        Form {
            Section("来源") {
                Picker("从哪里来", selection: $source) {
                    ForEach(BridgeEndpoint.allCases) { endpoint in
                        Label(endpoint.title, systemImage: endpoint.symbol).tag(endpoint)
                    }
                }
            }
            .listRowBackground(Color.inraCard)

            Section("数据类型") {
                Picker("传什么", selection: $dataKind) {
                    ForEach(BridgeDataKind.allCases) { kind in
                        Label(kind.title, systemImage: kind.symbol).tag(kind)
                    }
                }
            }
            .listRowBackground(Color.inraCard)

            Section("去向") {
                Picker("到哪里去", selection: $destination) {
                    ForEach(BridgeEndpoint.allCases) { endpoint in
                        Label(endpoint.title, systemImage: endpoint.symbol).tag(endpoint)
                    }
                }
            }
            .listRowBackground(Color.inraCard)

            Section {
                Button("保存数据流") { save() }
                    .font(.inraSystem(size: 16, weight: .semibold))
                if let validationMessage {
                    Text(validationMessage)
                        .font(.footnote)
                        .foregroundStyle(Color.red)
                }
            } footer: {
                Text("当前运行能力：Inra → Intervals.icu 的骑行活动、教练课表，以及 Intervals.icu → Inra 的课表。其余组合可以保存，但运行时会明确显示尚未接入，不会假装传输成功。")
            }
            .listRowBackground(Color.inraCard)
        }
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("新建数据流")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func save() {
        guard source != destination else {
            validationMessage = "来源和去向不能是同一个。"
            return
        }
        onAdd(BridgeFlow(source: source, destination: destination, dataKind: dataKind))
        dismiss()
    }
}

private struct IntervalsICUConnectionView: View {
    @State private var athleteID: String
    @State private var apiKey: String
    @State private var athleteName: String
    @State private var isWorking = false
    @State private var statusMessage: String?
    @State private var statusIsError = false

    init() {
        let connection = IntervalsICUConnectionStore.load()
        _athleteID = State(initialValue: connection.athleteID)
        _athleteName = State(initialValue: connection.athleteName)
        _apiKey = State(initialValue: IntervalsICUKeychainStore.load() ?? "")
    }

    var body: some View {
        List {
            Section {
                TextField("Athlete ID（例如 i123456，以实际为准，可留空自动获取）", text: $athleteID)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Intervals.icu API Key", text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("连接凭据")
            } footer: {
                Text("在 Intervals.icu 的 Settings → Developer Settings 生成 API Key。API Key 存在本机钥匙串；Inra 直接向 intervals.icu 发请求，没有自建服务器。")
            }
            .listRowBackground(Color.inraCard)

            Section {
                Button {
                    testAndSave()
                } label: {
                    HStack {
                        Label("测试并保存连接", systemImage: "antenna.radiowaves.left.and.right")
                            .font(.inraSystem(size: 16, weight: .medium))
                        Spacer()
                        if isWorking { ProgressView() }
                    }
                }
                .disabled(isWorking)
                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(statusIsError ? Color.red : Color.inraAccent)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if IntervalsICUConnectionStore.isConnected {
                    Button("断开 Intervals.icu", role: .destructive) {
                        IntervalsICUKeychainStore.clear()
                        IntervalsICUConnectionStore.clear()
                        apiKey = ""
                        athleteID = ""
                        athleteName = ""
                        statusIsError = false
                        statusMessage = "已断开 Intervals.icu。已有数据流不会删除，只会暂停发送。"
                    }
                }
            } header: {
                Text("验证")
            } footer: {
                Text("连接只负责授权。回到「关联应用」新建数据流，才会真正上传活动和课表。")
            }
            .listRowBackground(Color.inraCard)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("Intervals.icu")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func testAndSave() {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedID = athleteID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            statusIsError = true
            statusMessage = IntervalsICUError.missingAPIKey.localizedDescription
            return
        }
        let client = IntervalsICUClient(
            connection: IntervalsICUConnection(athleteID: trimmedID, athleteName: athleteName),
            apiKey: trimmedKey
        )
        isWorking = true
        statusIsError = false
        statusMessage = "正在向 Intervals.icu 验证账号…"
        Task { @MainActor in
            do {
                let identity = try await client.testConnection()
                try IntervalsICUKeychainStore.save(trimmedKey)
                let connection = IntervalsICUConnection(athleteID: identity.id, athleteName: identity.name)
                IntervalsICUConnectionStore.save(connection)
                athleteID = identity.id
                athleteName = identity.name
                statusIsError = false
                statusMessage = "连接成功：\(identity.name)（\(identity.id)）"
                InraHaptics.impact(.light, intensity: 0.8)
            } catch {
                statusIsError = true
                statusMessage = error.localizedDescription
            }
            isWorking = false
        }
    }
}
