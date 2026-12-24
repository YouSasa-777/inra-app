import Foundation
import Security

enum AIProviderPreset: String, CaseIterable, Identifiable, Codable {
    case deepseek
    case openAI
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deepseek: return "DeepSeek"
        case .openAI: return "OpenAI"
        case .custom: return "OpenAI 兼容服务"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .deepseek: return "https://api.deepseek.com"
        case .openAI: return "https://api.openai.com/v1"
        case .custom: return ""
        }
    }

    var defaultModel: String {
        switch self {
        case .deepseek: return "deepseek-chat"
        case .openAI: return "gpt-4.1-mini"
        case .custom: return ""
        }
    }
}

struct AIConnectionConfig: Codable, Equatable {
    var provider: AIProviderPreset = .deepseek
    var baseURL: String = "https://api.deepseek.com"
    var model: String = "deepseek-chat"
    var allowHealthContext: Bool = false

    static let `default` = AIConnectionConfig()
}

enum AIConnectionStore {
    private static let key = "inra.ai.connection.v1"

    static func load() -> AIConnectionConfig {
        guard let data = UserDefaults.standard.data(forKey: key),
              let value = try? JSONDecoder().decode(AIConnectionConfig.self, from: data) else {
            return .default
        }
        return value
    }

    static func save(_ config: AIConnectionConfig) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

enum AIKeychainStore {
    private static let service = "com.yousasa777.inra.ai"
    private static let account = "openai-compatible"

    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else { return nil }
        return value
    }

    static func save(_ apiKey: String) throws {
        clear()
        let data = Data(apiKey.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data,
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw AIConnectionError.keychain(status) }
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum AIConnectionError: LocalizedError {
    case missingAPIKey
    case invalidEndpoint
    case invalidResponse
    case httpError(statusCode: Int, message: String)
    case emptyResponse
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "还没有填写 API Key。"
        case .invalidEndpoint:
            return "服务地址不是有效的 URL，请在地址前补上 https://。"
        case .invalidResponse:
            return "服务器返回了无法识别的响应。"
        case let .httpError(statusCode, message):
            return "请求失败（HTTP \(statusCode)）：\(message)"
        case .emptyResponse:
            return "AI 返回了空回复。"
        case let .keychain(status):
            return "无法把 API Key 保存到钥匙串（\(status)）。"
        }
    }
}

struct AIChatMessage: Codable, Identifiable, Equatable {
    enum Role: String, Codable {
        case user
        case assistant
    }

    let id: UUID
    let role: Role
    let content: String
    let createdAt: Date

    init(id: UUID = UUID(), role: Role, content: String, createdAt: Date = Date()) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }
}

/// Minimal OpenAI-compatible chat-completions client for the user-supplied
/// endpoint and model. It never falls back to an environment variable or a
/// hidden provider: if the user has not configured AI, the coach remains local.
struct OpenAICompatibleAIService {
    let config: AIConnectionConfig
    let apiKey: String
    var session: URLSession = .shared

    var endpointURL: URL? {
        let trimmed = config.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http", url.host != nil else { return nil }
        if url.path.lowercased().hasSuffix("/chat/completions") { return url }
        if url.path.hasSuffix("/v1") || url.path.hasSuffix("/v1/") {
            return url.appendingPathComponent("chat").appendingPathComponent("completions")
        }
        return url.appendingPathComponent("chat").appendingPathComponent("completions")
    }

    func complete(messages: [AIChatMessage], systemPrompt: String? = nil) async throws -> String {
        guard !apiKey.isEmpty else { throw AIConnectionError.missingAPIKey }
        guard let endpoint = endpointURL else { throw AIConnectionError.invalidEndpoint }
        let model = config.model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty else {
            throw AIConnectionError.httpError(statusCode: 0, message: "请先填写模型名。")
        }

        var wire: [WireMessage] = []
        if let systemPrompt, !systemPrompt.isEmpty {
            wire.append(WireMessage(role: "system", content: systemPrompt))
        }
        wire.append(contentsOf: messages.map { WireMessage(role: $0.role.rawValue, content: $0.content) })

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(RequestBody(model: model, messages: wire, stream: false))

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AIConnectionError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data).error.message)
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw AIConnectionError.httpError(statusCode: http.statusCode, message: message)
        }
        let decoded = try JSONDecoder().decode(ResponseBody.self, from: data)
        guard let content = decoded.choices.first?.message.content?
            .trimmingCharacters(in: .whitespacesAndNewlines), !content.isEmpty else {
            throw AIConnectionError.emptyResponse
        }
        return content
    }

    func test() async throws -> String {
        try await complete(
            messages: [AIChatMessage(role: .user, content: "只回复 OK")],
            systemPrompt: "这是一次连接测试。"
        )
    }
}

private extension OpenAICompatibleAIService {
    struct RequestBody: Encodable {
        let model: String
        let messages: [WireMessage]
        let stream: Bool
    }

    struct WireMessage: Encodable {
        let role: String
        let content: String
    }

    struct ResponseBody: Decodable {
        struct Choice: Decodable {
            let message: Message
        }

        struct Message: Decodable {
            let content: String?
        }

        let choices: [Choice]
    }

    struct ErrorEnvelope: Decodable {
        struct APIError: Decodable {
            let message: String
        }

        let error: APIError
    }
}
