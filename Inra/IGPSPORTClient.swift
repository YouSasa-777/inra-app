import Foundation
import Security

// MARK: - Errors

enum IGPSPORTError: LocalizedError {
    case notLoggedIn
    case unauthorized
    case invalidCredentials(String)
    case server(String)
    case http(Int)
    case invalidResponse
    case missingFit
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .notLoggedIn:
            return "尚未登录 iGPSPORT"
        case .unauthorized:
            return "iGPSPORT 登录已失效，请重新登录"
        case .invalidCredentials(let message):
            return "iGPSPORT 登录失败：\(message)"
        case .server(let message):
            return "iGPSPORT 返回错误：\(message)"
        case .http(let code):
            return "iGPSPORT 网络请求失败：HTTP \(code)"
        case .invalidResponse:
            return "iGPSPORT 返回了无法识别的数据"
        case .missingFit:
            return "这条 iGPSPORT 活动没有可下载的 FIT 文件"
        case .keychain(let status):
            return "无法在本机安全保存 iGPSPORT 登录信息（Keychain \(status)）"
        }
    }
}

// MARK: - Wire models

struct IGPSPORTActivity: Identifiable, Hashable, Sendable {
    let rideId: String
    let title: String
    let dayLabel: String?
    let distanceM: Double?
    let movingTimeSec: Double?
    let avgSpeedMPS: Double?
    /// iGPSPORT's account-level sport classification. 0 = outdoor cycling,
    /// 6 = indoor cycling; other values include running, walking and strength.
    /// Values come from the native list API, not from FIT sub-sport guessing.
    let exerciseType: Int?

    var id: String { rideId }

    init(
        rideId: String,
        title: String,
        dayLabel: String?,
        distanceM: Double?,
        movingTimeSec: Double?,
        avgSpeedMPS: Double?,
        exerciseType: Int? = nil
    ) {
        self.rideId = rideId
        self.title = title
        self.dayLabel = dayLabel
        self.distanceM = distanceM
        self.movingTimeSec = movingTimeSec
        self.avgSpeedMPS = avgSpeedMPS
        self.exerciseType = exerciseType
    }

    /// Older callers/fixtures without the field remain accepted. Real rows
    /// from the account API include it and non-cycling sports must stay out
    /// of the ride database and cycling history.
    var isCycling: Bool {
        exerciseType == nil || exerciseType == 0 || exerciseType == 6
    }
}

struct IGPSPORTActivityPage: Sendable {
    let rows: [IGPSPORTActivity]
    let totalRows: Int
    let pageNo: Int
    let pageSize: Int
}

/// Pure paging helpers used by the full-history importer. Kept separate from
/// networking so the boundary and deduplication rules are unit-testable.
enum IGPSPORTActivityPaging {
    /// The server caps activity pages at 20 rows. Requesting 100 makes it
    /// return 20 rows but still advances by the server's cap, so our old
    /// page-count calculation (based on 100) stopped after the first 120
    /// records. Keep both the request and the arithmetic at the real cap.
    static let pageSize = 20

    static func pageCount(totalRows: Int, pageSize: Int = 20) -> Int {
        guard totalRows > 0, pageSize > 0 else { return 1 }
        return (totalRows + pageSize - 1) / pageSize
    }

    static func pendingActivities(
        in pages: [IGPSPORTActivityPage],
        excluding existingRideIDs: Set<String>
    ) -> [IGPSPORTActivity] {
        distinctActivities(in: pages).filter {
            $0.isCycling && !existingRideIDs.contains($0.rideId)
        }
    }

    static func distinctActivities(in pages: [IGPSPORTActivityPage]) -> [IGPSPORTActivity] {
        var seen = Set<String>()
        var activities: [IGPSPORTActivity] = []
        for page in pages {
            for activity in page.rows where seen.insert(activity.rideId).inserted {
                activities.append(activity)
            }
        }
        return activities
    }

    /// Temporary verification aid: returns every distinct new account row
    /// regardless of type. Used only while the target account's exerciseType
    /// values are being audited on-device.
    static func pendingAllActivities(
        in pages: [IGPSPORTActivityPage],
        excluding existingRideIDs: Set<String>
    ) -> [IGPSPORTActivity] {
        distinctActivities(in: pages).filter { !existingRideIDs.contains($0.rideId) }
    }

    /// Every distinct non-cycling account activity in the fetched pages, so
    /// a previous importer that treated all rows as rides can clean them up.
    static func nonCyclingActivities(in pages: [IGPSPORTActivityPage]) -> [IGPSPORTActivity] {
        var seen = Set<String>()
        var excluded: [IGPSPORTActivity] = []
        for page in pages {
            for activity in page.rows where !activity.isCycling && seen.insert(activity.rideId).inserted {
                excluded.append(activity)
            }
        }
        return excluded
    }
}

struct IGPSPORTActivityDetail: Sendable {
    let rideId: String
    let title: String?
    let fitURL: URL?
}

// MARK: - Client

/// iGPSPORT's web API, as used by the community projects we validated in M0.
/// Only the China site is wired up because the user's account lives there.
actor IGPSPORTClient {
    static let baseURLString = "https://prod.zh.igpsport.com/service"
    static let origin = "https://login.passport.igpsport.cn"
    static let referer = "https://login.passport.igpsport.cn/"
    static let userAgent = "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36"

    private let username: String
    private let password: String
    private var token: String?

    init(username: String, password: String) {
        self.username = username
        self.password = password
    }

    /// Logs in with the stored credentials and keeps the bearer token in memory.
    @discardableResult
    func login() async throws -> String {
        var request = URLRequest(url: try Self.url("auth/account/login"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.origin, forHTTPHeaderField: "Origin")
        request.setValue(Self.referer, forHTTPHeaderField: "Referer")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONSerialization.data(
            withJSONObject: ["username": username, "password": password, "appId": "igpsport-web"]
        )
        request.timeoutInterval = 25

        let data = try await Self.send(request)
        let envelope = try Self.envelope(data)
        guard let payload = envelope["data"] as? [String: Any],
              let accessToken = payload["access_token"] as? String,
              !accessToken.isEmpty else {
            throw IGPSPORTError.invalidResponse
        }
        token = accessToken
        return accessToken
    }

    func fetchActivities(pageNo: Int = 1, pageSize: Int = 100) async throws -> IGPSPORTActivityPage {
        guard let token else { throw IGPSPORTError.notLoggedIn }
        var components = URLComponents(string: Self.baseURLString + "/web-gateway/web-analyze/activity/queryMyActivity")
        components?.queryItems = [
            URLQueryItem(name: "pageNo", value: String(pageNo)),
            URLQueryItem(name: "pageSize", value: String(pageSize)),
            URLQueryItem(name: "reqType", value: "0"),
            URLQueryItem(name: "sort", value: "1"),
        ]
        guard let url = components?.url else { throw IGPSPORTError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 30

        let data = try await Self.send(request)
        let envelope = try Self.envelope(data)
        let payload = envelope["data"] as? [String: Any] ?? [:]
        let rawRows = payload["rows"] as? [[String: Any]] ?? []
        // TEMP audit: capture the native list rows so the 502-vs-510
        // discrepancy in the official cycling totals can be explained from
        // the actual response fields instead of guessed sport mappings.
        if let directory = try? RideDatabase.dataDirectory() {
            let url = directory.appendingPathComponent("igp-activity-audit-page-\(pageNo).json")
            if let data = try? JSONSerialization.data(withJSONObject: rawRows, options: [.prettyPrinted, .sortedKeys]) {
                try? data.write(to: url, options: .atomic)
            }
        }
        let rows: [IGPSPORTActivity] = rawRows.compactMap { row in
            guard let rideId = Self.stringValue(row["rideId"]) else { return nil }
            return IGPSPORTActivity(
                rideId: rideId,
                title: Self.stringValue(row["title"]) ?? "骑行",
                dayLabel: Self.stringValue(row["startTime"]),
                distanceM: Self.doubleValue(row["rideDistance"]),
                movingTimeSec: Self.doubleValue(row["totalMovingTime"]),
                avgSpeedMPS: Self.doubleValue(row["avgSpeed"]),
                exerciseType: Self.intValue(row["exerciseType"])
            )
        }
        let total = Self.intValue(payload["totalRows"]) ?? Self.intValue(payload["total"]) ?? rows.count
        return IGPSPORTActivityPage(rows: rows, totalRows: total, pageNo: pageNo, pageSize: pageSize)
    }

    func fetchActivityDetail(rideId: String) async throws -> IGPSPORTActivityDetail {
        guard let token else { throw IGPSPORTError.notLoggedIn }
        guard let url = URL(string: Self.baseURLString + "/web-gateway/web-analyze/activity/queryActivityDetail/" + rideId) else {
            throw IGPSPORTError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 30

        let data = try await Self.send(request)
        let envelope = try Self.envelope(data)
        guard let payload = envelope["data"] as? [String: Any] else { throw IGPSPORTError.invalidResponse }
        let fitString = (payload["fitUrl"] as? String) ?? (payload["fitOssPath"] as? String)
        let fitURL = fitString.flatMap { $0.isEmpty ? nil : URL(string: $0) }
        return IGPSPORTActivityDetail(
            rideId: rideId,
            title: Self.stringValue(payload["title"]),
            fitURL: fitURL
        )
    }

    func downloadFit(from url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 60
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw IGPSPORTError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw IGPSPORTError.http(http.statusCode) }
        guard !data.isEmpty else { throw IGPSPORTError.invalidResponse }
        return data
    }

    /// Athlete FTP / threshold heart rate and the active zone tables.
    /// `heartRateComputeMode` selects which heart-rate table iGPSPORT used:
    /// 0 = max HR, 1 = heart-rate reserve, 2 = lactate threshold.
    func fetchZoneSettings() async throws -> WorkoutZoneSettings {
        guard let token else { throw IGPSPORTError.notLoggedIn }
        let url = try Self.url("mobile/api/v2/User/UserIntervalInfo")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("Asia/Shanghai", forHTTPHeaderField: "timezone")
        request.setValue("https://app.igpsport.cn", forHTTPHeaderField: "Origin")
        request.setValue("https://app.igpsport.cn/", forHTTPHeaderField: "Referer")
        request.timeoutInterval = 30

        let data = try await Self.send(request)
        let envelope = try Self.envelope(data)
        guard let payload = envelope["data"] as? [String: Any] else { throw IGPSPORTError.invalidResponse }
        let member = payload["member"] as? [String: Any] ?? [:]
        let computeMode = Self.intValue(member["heartRateComputeMode"]) ?? 0
        let preferredKey: String
        switch computeMode {
        case 1: preferredKey = "heartRateReserve"
        case 2: preferredKey = "heartRateLactateThreshold"
        default: preferredKey = "heartRate"
        }
        let heartRate = Self.zoneBoundaries(from: payload[preferredKey])
            ?? Self.zoneBoundaries(from: payload["heartRate"])
            ?? []
        let power = Self.zoneBoundaries(from: payload["power"]) ?? []
        let ftp = Self.doubleValue(member["ftp"]) ?? Self.doubleValue(payload["ftp"])
        guard !heartRate.isEmpty || !power.isEmpty else {
            throw IGPSPORTError.server("没有找到心率／功率区间配置")
        }
        return WorkoutZoneSettings(heartRateBoundaries: heartRate, powerBoundaries: power, ftp: ftp)
    }

    // MARK: Helpers

    private static func url(_ path: String) throws -> URL {
        guard let url = URL(string: baseURLString + "/" + path) else { throw IGPSPORTError.invalidResponse }
        return url
    }

    private static func send(_ request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw IGPSPORTError.invalidResponse }
            if http.statusCode == 401 || http.statusCode == 403 { throw IGPSPORTError.unauthorized }
            guard (200..<300).contains(http.statusCode) else { throw IGPSPORTError.http(http.statusCode) }
            return data
        } catch let error as IGPSPORTError {
            throw error
        } catch {
            throw IGPSPORTError.server(error.localizedDescription)
        }
    }

    private static func envelope(_ data: Data) throws -> [String: Any] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw IGPSPORTError.invalidResponse
        }
        let code = intValue(json["code"]) ?? -1
        let message = stringValue(json["message"]) ?? "未知错误"
        guard code == 0 else {
            // Credential errors are the only ones worth a distinct message. Never
            // echo server text that might contain account details.
            if code == 401 || message.localizedCaseInsensitiveContains("password") || message.localizedCaseInsensitiveContains("login") {
                throw IGPSPORTError.invalidCredentials(message)
            }
            throw IGPSPORTError.server(message)
        }
        return json
    }

    private static func stringValue(_ value: Any?) -> String? {
        if let text = value as? String { return text }
        if let number = value as? NSNumber { return number.stringValue }
        return nil
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? NSNumber { return number.intValue }
        if let text = value as? String { return Int(text) }
        return nil
    }

    private static func doubleValue(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let text = value as? String { return Double(text) }
        return nil
    }

    /// iGPSPORT's zone tables are [{start, end}, ...] from zone 1 to zone N.
    /// A HealthKit zone configuration takes the upper boundary of every zone
    /// except the last, which equals the `start` of every zone after the first.
    private static func zoneBoundaries(from value: Any?) -> [Double]? {
        guard let rows = value as? [[String: Any]], rows.count >= 3 else { return nil }
        let starts = rows.dropFirst().compactMap { doubleValue($0["start"]) }.sorted()
        guard starts.count >= 2, starts.count <= 8 else { return nil }
        return starts
    }
}

// MARK: - Keychain credentials

struct IGPSPORTCredentials: Codable, Equatable {
    let username: String
    let password: String
}

enum IGPSPORTCredentialsStore {
    private static let service = "com.yousasa777.inra.igpsport"
    private static let account = "igpsport-cn"

    static func load() -> IGPSPORTCredentials? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(IGPSPORTCredentials.self, from: data)
    }

    static func save(_ credentials: IGPSPORTCredentials) throws {
        clear()
        let data = try JSONEncoder().encode(credentials)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data,
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw IGPSPORTError.keychain(status) }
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
