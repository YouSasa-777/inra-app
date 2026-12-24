import Foundation
import Security

struct IntervalsICUConnection: Codable, Equatable {
    var athleteID: String = ""
    var athleteName: String = ""
}

enum IntervalsICUConnectionStore {
    private static let connectionKey = "inra.intervals.connection.v1"

    static func load() -> IntervalsICUConnection {
        guard let data = UserDefaults.standard.data(forKey: connectionKey),
              let value = try? JSONDecoder().decode(IntervalsICUConnection.self, from: data) else {
            return IntervalsICUConnection()
        }
        return value
    }

    static func save(_ connection: IntervalsICUConnection) {
        guard let data = try? JSONEncoder().encode(connection) else { return }
        UserDefaults.standard.set(data, forKey: connectionKey)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: connectionKey)
    }

    static var isConnected: Bool {
        !(IntervalsICUKeychainStore.load() ?? "").isEmpty
    }
}

enum IntervalsICUKeychainStore {
    private static let service = "com.yousasa777.inra.intervals"
    private static let account = "personal-api-key"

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
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: Data(apiKey.utf8),
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw IntervalsICUError.keychain(status) }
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

struct IntervalsAthleteIdentity: Equatable {
    let id: String
    let name: String
}

enum IntervalsICUError: LocalizedError {
    case missingAPIKey
    case missingAthleteID
    case invalidResponse
    case httpError(statusCode: Int, message: String)
    case keychain(OSStatus)
    case noRideData

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "还没有填写 Intervals.icu API Key。"
        case .missingAthleteID: return "Intervals.icu 没有返回 Athlete ID，请手动填写（例如 i12345）。"
        case .invalidResponse: return "Intervals.icu 返回了无法识别的响应。"
        case let .httpError(statusCode, message):
            return "Intervals.icu 请求失败（HTTP \(statusCode)）：\(message)"
        case let .keychain(status): return "无法把 Intervals.icu API Key 保存到钥匙串（\(status)）。"
        case .noRideData: return "这条骑行没有可上传的原始 FIT 文件。"
        }
    }
}

/// Small direct client for the user's own Intervals.icu account. It uses Basic
/// auth with username `API_KEY`, and `0` means "the athlete of this key".
struct IntervalsICUClient {
    let connection: IntervalsICUConnection
    let apiKey: String
    var session: URLSession = .shared

    private var apiRoot: URL { URL(string: "https://intervals.icu/api/v1")! }

    private var athletePath: String {
        let value = connection.athleteID.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "0" : value
    }

    func testConnection() async throws -> IntervalsAthleteIdentity {
        let data = try await send(path: "athlete/\(athletePath)/profile")
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw IntervalsICUError.invalidResponse
        }
        let id = (json["id"] as? String)
            ?? (json["id"] as? NSNumber)?.stringValue
            ?? ""
        guard !id.isEmpty else { throw IntervalsICUError.missingAthleteID }
        let name = (json["name"] as? String)
            ?? (json["displayName"] as? String)
            ?? id
        return IntervalsAthleteIdentity(id: id, name: name)
    }

    func uploadActivity(fitData: Data, filename: String, name: String, externalID: String) async throws {
        let boundary = "InraBoundary-\(UUID().uuidString)"
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fitData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        var components = URLComponents(
            url: apiRoot.appendingPathComponent("athlete/\(athletePath)/activities"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "device_name", value: "Inra"),
            URLQueryItem(name: "external_id", value: externalID),
        ]
        guard let url = components?.url else { throw IntervalsICUError.invalidResponse }
        var request = authorizedRequest(url: url, method: "POST")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        _ = try await send(request)
    }

    /// Intervals.icu accepts a compact workout-builder description. The
    /// first pass exports a warm-up, a main set at the coach intensity and a
    /// cool-down; it stays valid syntax even before we expose per-step editing.
    func createPlannedWorkout(_ workout: CoachWorkout, calendar: Calendar = .current) async throws {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd'T'00:00:00"
        let start = formatter.string(from: workout.date)
        let payload: [String: Any] = [
            "category": "WORKOUT",
            "start_date_local": start,
            "type": "Ride",
            "name": workout.title,
            "description": Self.intervalsDescription(for: workout),
            "external_id": "inra-workout-\(workout.id.uuidString)",
        ]
        let body = try JSONSerialization.data(withJSONObject: payload)
        var components = URLComponents(
            url: apiRoot.appendingPathComponent("athlete/\(athletePath)/events"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [URLQueryItem(name: "upsert", value: "true")]
        guard let url = components?.url else { throw IntervalsICUError.invalidResponse }
        var request = authorizedRequest(url: url, method: "POST")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        _ = try await send(request)
    }

    static func intervalsDescription(for workout: CoachWorkout) -> String {
        let total = max(workout.durationMinutes, 20)
        let warmup = min(15, max(5, total / 4))
        let cooldown = min(10, max(5, total / 6))
        let main = max(1, total - warmup - cooldown)
        let low = min(workout.targetPercentLow, workout.targetPercentHigh)
        let high = max(workout.targetPercentLow, workout.targetPercentHigh)
        return [
            "- \(warmup)m 50-60%",
            "- \(main)m \(low)-\(high)%",
            "- \(cooldown)m 50-60%",
        ].joined(separator: "\n")
    }

    private func authorizedRequest(url: URL, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 45
        request.setValue("Basic \(Data("API_KEY:\(apiKey)".utf8).base64EncodedString())", forHTTPHeaderField: "Authorization")
        request.setValue("inra-ios", forHTTPHeaderField: "User-Agent")
        return request
    }

    @discardableResult
    private func send(path: String) async throws -> Data {
        let url = apiRoot.appendingPathComponent(path)
        return try await send(authorizedRequest(url: url, method: "GET"))
    }

    @discardableResult
    private func send(_ request: URLRequest) async throws -> Data {
        guard !apiKey.isEmpty else { throw IntervalsICUError.missingAPIKey }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw IntervalsICUError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8)
                .map { String($0.prefix(240)) }
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw IntervalsICUError.httpError(statusCode: http.statusCode, message: message)
        }
        return data
    }
}
