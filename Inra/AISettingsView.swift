import SwiftUI

struct AISettingsView: View {
    @State private var provider: AIProviderPreset = .deepseek
    @State private var baseURL = ""
    @State private var model = ""
    @State private var apiKey = ""
    @State private var allowHealthContext = false
    @State private var didLoad = false
    @State private var isWorking = false
    @State private var statusMessage: String?
    @State private var statusIsError = false
    @State private var hasSavedKey = false

    init() {
        let config = AIConnectionStore.load()
        let key = AIKeychainStore.load() ?? ""
        _provider = State(initialValue: config.provider)
        _baseURL = State(initialValue: config.baseURL)
        _model = State(initialValue: config.model)
        _allowHealthContext = State(initialValue: config.allowHealthContext)
        _apiKey = State(initialValue: key)
        _hasSavedKey = State(initialValue: !key.isEmpty)
        _didLoad = State(initialValue: true)
    }

    var body: some View {
        List {
            Section {
                Picker("服务商", selection: $provider) {
                    ForEach(AIProviderPreset.allCases) { preset in
                        Text(preset.title).tag(preset)
                    }
                }
                TextField("服务地址 Base URL", text: $baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                TextField("模型名", text: $model)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("服务")
            } footer: {
                Text("第一阶段支持 OpenAI 兼容的 /chat/completions 接口。自建服务或中转服务请选择「OpenAI 兼容服务」。")
            }
            .listRowBackground(Color.inraCard)

            Section {
                SecureField(hasSavedKey ? "已保存在钥匙串，留空不修改" : "API Key", text: $apiKey)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("凭据")
            } footer: {
                Text("API Key 只保存在本机钥匙串，不进入普通设置。请求会从这台手机直接发送到你填写的服务地址。")
            }
            .listRowBackground(Color.inraCard)

            Section {
                Toggle("允许把健康摘要用于教练回答", isOn: $allowHealthContext)
                    .tint(Color.inraAccent)
            } header: {
                Text("教练可以使用")
            } footer: {
                Text("开启后会发送 HRV、静息心率、睡眠、恢复程度等摘要；不会默认发送 GPS 轨迹或原始健康样本。关闭时仍可发送训练负荷、课表和骑行摘要。")
            }
            .listRowBackground(Color.inraCard)

            Section {
                Button {
                    saveConfiguration()
                } label: {
                    Label("保存并启用", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Color.inraAccent)
                        .font(.inraSystem(size: 16, weight: .medium))
                }
                .disabled(isWorking)

                Button {
                    testConnection()
                } label: {
                    HStack {
                        Label("测试连接", systemImage: "antenna.radiowaves.left.and.right")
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
            } header: {
                Text("连接")
            } footer: {
                Text("先点「测试连接」确认地址、模型和 Key 可用，再点「保存并启用」。保存后教练页才会使用这个 AI。")
            }
            .listRowBackground(Color.inraCard)

            if hasSavedKey {
                Section {
                    Button("清除 AI 配置与密钥", role: .destructive) {
                        clearConfiguration()
                    }
                } footer: {
                    Text("清除后教练页回到本地计划与本地建议，不会影响你的训练数据和课表。")
                }
                .listRowBackground(Color.inraCard)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(InraAmbientBackground())
        .navigationTitle("接入 AI")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: provider) { _, newValue in
            guard didLoad, newValue != .custom else { return }
            baseURL = newValue.defaultBaseURL
            model = newValue.defaultModel
        }
    }

    private func editableConfig() -> AIConnectionConfig {
        AIConnectionConfig(
            provider: provider,
            baseURL: baseURL.trimmingCharacters(in: .whitespacesAndNewlines),
            model: model.trimmingCharacters(in: .whitespacesAndNewlines),
            allowHealthContext: allowHealthContext
        )
    }

    private func effectiveKey() -> String {
        let typed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? (AIKeychainStore.load() ?? "") : typed
    }

    private func saveConfiguration() {
        let config = editableConfig()
        let key = effectiveKey()
        guard OpenAICompatibleAIService(config: config, apiKey: key).endpointURL != nil else {
            statusIsError = true
            statusMessage = AIConnectionError.invalidEndpoint.localizedDescription
            return
        }
        guard !config.model.isEmpty else {
            statusIsError = true
            statusMessage = "请填写模型名。"
            return
        }
        guard !key.isEmpty else {
            statusIsError = true
            statusMessage = "请填写 API Key。"
            return
        }
        do {
            try AIKeychainStore.save(key)
            AIConnectionStore.save(config)
            apiKey = key
            hasSavedKey = true
            statusIsError = false
            statusMessage = "已保存并启用。教练页现在可以使用 \(config.provider.title) · \(config.model)。"
            InraHaptics.impact(.light, intensity: 0.8)
        } catch {
            statusIsError = true
            statusMessage = error.localizedDescription
        }
    }

    private func testConnection() {
        let config = editableConfig()
        let key = effectiveKey()
        let service = OpenAICompatibleAIService(config: config, apiKey: key)
        guard service.endpointURL != nil else {
            statusIsError = true
            statusMessage = AIConnectionError.invalidEndpoint.localizedDescription
            return
        }
        guard !config.model.isEmpty else {
            statusIsError = true
            statusMessage = "请填写模型名。"
            return
        }
        guard !key.isEmpty else {
            statusIsError = true
            statusMessage = "请填写 API Key。"
            return
        }
        isWorking = true
        statusMessage = "正在连接 \(config.provider.title) …"
        statusIsError = false
        Task { @MainActor in
            do {
                let reply = try await service.test()
                statusIsError = false
                statusMessage = "连接成功：\(reply)"
                InraHaptics.impact(.light, intensity: 0.8)
            } catch {
                statusIsError = true
                statusMessage = error.localizedDescription
            }
            isWorking = false
        }
    }

    private func clearConfiguration() {
        AIKeychainStore.clear()
        AIConnectionStore.save(.default)
        apiKey = ""
        hasSavedKey = false
        provider = .deepseek
        baseURL = AIProviderPreset.deepseek.defaultBaseURL
        model = AIProviderPreset.deepseek.defaultModel
        allowHealthContext = false
        statusIsError = false
        statusMessage = "已清除 AI 配置与密钥。"
    }
}
