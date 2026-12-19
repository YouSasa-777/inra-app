import Foundation

/// DeepSeek Chat Completions API 的最小网络层。
///
/// 目前只发送一条文本消息并取回纯文本回复；流式输出、多轮历史和重试暂未实现。
struct DeepSeekService {
    private let apiKey: String
    private let baseURL: URL
    private let session: URLSession

    /// - Parameters:
    ///   - apiKey: DeepSeek API Key，默认从环境变量 `DEEPSEEK_API_KEY` 读取。
    ///   - baseURL: API 根地址。
    ///   - session: 实际发送请求使用的会话。
    init(
        apiKey: String = ProcessInfo.processInfo.environment["DEEPSEEK_API_KEY"] ?? "",
        baseURL: URL = URL(string: "https://api.deepseek.com")!,
        session: URLSession = .shared
    ) {
        self.apiKey = apiKey
        self.baseURL = baseURL
        self.session = session
    }

    /// 发送一条用户消息，返回 DeepSeek 的文本回复。
    func send(prompt: String) async throws -> String {
        guard !apiKey.isEmpty else {
            throw DeepSeekError.missingAPIKey
        }

        let payload = Request(
            model: "deepseek-flash",
            messages: [Message(role: "user", content: prompt)],
            thinking: Thinking(type: "disabled"),
            stream: false
        )

        let endpoint = baseURL
            .appendingPathComponent("chat")
            .appendingPathComponent("completions")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw DeepSeekError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data).error.message)
                ?? HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
            throw DeepSeekError.httpError(statusCode: httpResponse.statusCode, message: message)
        }

        let decoded = try JSONDecoder().decode(Response.self, from: data)
        guard let content = decoded.choices.first?.message.content, !content.isEmpty else {
            throw DeepSeekError.emptyResponse
        }
        return content
    }
}

enum DeepSeekError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case httpError(statusCode: Int, message: String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "未找到 DeepSeek API Key，请在 Scheme 中设置环境变量 DEEPSEEK_API_KEY。"
        case .invalidResponse:
            return "服务器返回了无法识别的响应。"
        case let .httpError(statusCode, message):
            return "请求失败（HTTP \(statusCode)）：\(message)"
        case .emptyResponse:
            return "DeepSeek 返回了空回复。"
        }
    }
}

private extension DeepSeekService {
    struct Request: Encodable {
        let model: String
        let messages: [Message]
        let thinking: Thinking
        let stream: Bool
    }

    struct Thinking: Encodable {
        let type: String
    }

    struct Message: Codable {
        let role: String
        let content: String?
    }

    struct Response: Decodable {
        struct Choice: Decodable {
            let message: Message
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
