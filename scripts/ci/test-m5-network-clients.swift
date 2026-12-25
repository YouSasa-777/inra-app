import Foundation

final class MockURLProtocol: URLProtocol {
    struct Reply {
        var status: Int
        var headers: [String: String] = ["Content-Type": "application/json"]
        var data: Data
    }

    static var handler: ((URLRequest) -> Reply)?
    static var lastRequest: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        var captured = request
        if captured.httpBody == nil, let stream = captured.httpBodyStream {
            captured.httpBody = Self.read(stream)
        }
        Self.lastRequest = captured
        guard let reply = Self.handler?(captured) else {
            client?.urlProtocol(self, didFailWithError: NSError(domain: "MockURLProtocol", code: 1))
            return
        }
        guard let url = captured.url,
              let response = HTTPURLResponse(
                url: url,
                statusCode: reply.status,
                httpVersion: "HTTP/1.1",
                headerFields: reply.headers
              ) else {
            client?.urlProtocol(self, didFailWithError: NSError(domain: "MockURLProtocol", code: 2))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while true {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count > 0 {
                data.append(buffer, count: count)
            } else {
                break
            }
        }
        return data
    }
}

@main
struct M5NetworkClientTests {
    static func main() async {
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if !condition() {
                print("FAILED: \(message)")
                exit(1)
            }
        }

        func makeSession() -> URLSession {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = [MockURLProtocol.self]
            return URLSession(configuration: configuration)
        }

        func jsonReply(_ text: String, status: Int = 200) -> MockURLProtocol.Reply {
            .init(status: status, data: Data(text.utf8))
        }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        func utcDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
            utc.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }

        // MARK: AI endpoint normalisation
        let deepseek = OpenAICompatibleAIService(
            config: AIConnectionConfig(provider: .deepseek, baseURL: "https://api.deepseek.com", model: "deepseek-chat"),
            apiKey: "test"
        )
        check(deepseek.endpointURL?.absoluteString == "https://api.deepseek.com/chat/completions", "DeepSeek endpoint")
        let openai = OpenAICompatibleAIService(
            config: AIConnectionConfig(provider: .openAI, baseURL: "https://api.openai.com/v1/", model: "gpt-test"),
            apiKey: "test"
        )
        check(openai.endpointURL?.absoluteString == "https://api.openai.com/v1/chat/completions", "OpenAI v1 endpoint")
        let alreadyComplete = OpenAICompatibleAIService(
            config: AIConnectionConfig(provider: .custom, baseURL: "https://example.com/v1/chat/completions", model: "m"),
            apiKey: "test"
        )
        check(alreadyComplete.endpointURL?.absoluteString == "https://example.com/v1/chat/completions", "complete endpoint is not doubled")
        let badEndpoint = OpenAICompatibleAIService(
            config: AIConnectionConfig(provider: .custom, baseURL: "not a url", model: "m"),
            apiKey: "test"
        )
        check(badEndpoint.endpointURL == nil, "invalid endpoint")

        // MARK: AI chat request body / response / HTTP error
        do {
            let session = makeSession()
            defer { session.invalidateAndCancel() }
            let service = OpenAICompatibleAIService(
                config: AIConnectionConfig(provider: .custom, baseURL: "https://example.com/v1", model: "test-model"),
                apiKey: "secret-ai-key",
                session: session
            )
            MockURLProtocol.handler = { _ in jsonReply(#"{"choices":[{"message":{"content":"  OK  "}}]}"#) }
            let result = try await service.complete(
                messages: [AIChatMessage(role: .user, content: "ping")],
                systemPrompt: "system instructions"
            )
            check(result == "OK", "AI trims response")
            let request = MockURLProtocol.lastRequest
            check(request?.httpMethod == "POST", "AI POST")
            check(request?.url?.absoluteString == "https://example.com/v1/chat/completions", "AI URL")
            check(request?.value(forHTTPHeaderField: "Authorization") == "Bearer secret-ai-key", "AI bearer")
            check(request?.value(forHTTPHeaderField: "Content-Type") == "application/json", "AI content type")
            let body = try JSONSerialization.jsonObject(with: request?.httpBody ?? Data()) as? [String: Any]
            check(body?["model"] as? String == "test-model", "AI model")
            check(body?["stream"] as? Bool == false, "AI stream=false")
            let messages = body?["messages"] as? [[String: String]]
            check(messages?.count == 2, "AI system + user messages")
            check(messages?.first?["role"] == "system", "AI system role")
            check(messages?.first?["content"] == "system instructions", "AI system content")
            check(messages?.last?["role"] == "user", "AI user role")
            check(messages?.last?["content"] == "ping", "AI user content")

            MockURLProtocol.handler = { _ in jsonReply(#"{"error":{"message":"bad key"}}"#, status: 401) }
            do {
                _ = try await service.complete(messages: [AIChatMessage(role: .user, content: "ping")])
                check(false, "AI HTTP error should throw")
            } catch AIConnectionError.httpError(let statusCode, let message) {
                check(statusCode == 401, "AI 401 status")
                check(message == "bad key", "AI error envelope message")
            }

            MockURLProtocol.handler = { _ in jsonReply(#"{"choices":[{"message":{"content":"   "}}]}"#) }
            do {
                _ = try await service.complete(messages: [AIChatMessage(role: .user, content: "ping")])
                check(false, "AI empty response should throw")
            } catch AIConnectionError.emptyResponse {
                // Expected.
            }
        } catch {
            print("FAILED: unexpected AI client error \(error)")
            exit(1)
        }

        // MARK: Intervals.icu identity and authentication
        do {
            let session = makeSession()
            defer { session.invalidateAndCancel() }
            let connection = IntervalsICUConnection(athleteID: "", athleteName: "")
            let client = IntervalsICUClient(connection: connection, apiKey: "icu-secret", session: session)
            // The live /profile endpoint wraps the athlete inside an object.
            // Regression: the old parser looked for a top-level `id` and
            // reported "没有返回 Athlete ID" even for a valid key.
            MockURLProtocol.handler = { _ in jsonReply(#"{"athlete":{"id":"i123456","name":"Rider"},"sharedFolders":[],"customItems":[]}"#) }
            let identity = try await client.testConnection()
            check(identity.id == "i123456", "ICU detected athlete id from nested profile")
            check(identity.name == "Rider", "ICU athlete name")
            let request = MockURLProtocol.lastRequest
            check(request?.url?.absoluteString == "https://intervals.icu/api/v1/athlete/0/profile", "ICU profile URL")
            check(request?.value(forHTTPHeaderField: "Authorization") == "Basic \(Data("API_KEY:icu-secret".utf8).base64EncodedString())", "ICU Basic API_KEY auth")

            let explicitID = IntervalsICUClient(
                connection: IntervalsICUConnection(athleteID: "i123456", athleteName: "Rider"),
                apiKey: "icu-secret",
                session: session
            )
            MockURLProtocol.handler = { _ in jsonReply(#"{"athlete":{"id":"i123456","name":"Rider"},"sharedFolders":[],"customItems":[]}"#) }
            let explicitIdentity = try await explicitID.testConnection()
            check(explicitIdentity.id == "i123456", "ICU keeps explicit six-digit athlete id")
            check(MockURLProtocol.lastRequest?.url?.absoluteString == "https://intervals.icu/api/v1/athlete/i123456/profile", "ICU explicit athlete profile URL")

            // MARK: FIT multipart upload
            MockURLProtocol.handler = { _ in jsonReply(#"{"id":"activity-1"}"#) }
            let fitBytes = Data([0x0E, 0x10, 0x2E, 0x46, 0x49, 0x54, 0x00])
            try await client.uploadActivity(
                fitData: fitBytes,
                filename: "ride.fit",
                name: "晨骑",
                externalID: "inra-ride-1"
            )
            let upload = MockURLProtocol.lastRequest
            check(upload?.httpMethod == "POST", "ICU upload POST")
            let uploadURL = URLComponents(url: upload!.url!, resolvingAgainstBaseURL: false)!
            check(uploadURL.path == "/api/v1/athlete/0/activities", "ICU upload path")
            let query = Dictionary(uniqueKeysWithValues: (uploadURL.queryItems ?? []).map { ($0.name, $0.value ?? "") })
            check(query["external_id"] == "inra-ride-1", "ICU upload external id")
            check(query["name"] == "晨骑", "ICU upload name")
            let contentType = upload?.value(forHTTPHeaderField: "Content-Type") ?? ""
            check(contentType.hasPrefix("multipart/form-data; boundary="), "ICU upload multipart")
            let uploadBody = upload?.httpBody ?? Data()
            check(String(data: uploadBody, encoding: .isoLatin1)?.contains("name=\"file\"; filename=\"ride.fit\"") == true, "ICU upload file field")
            check(uploadBody.range(of: fitBytes) != nil, "ICU upload preserves FIT bytes")
        } catch {
            print("FAILED: unexpected Intervals.icu client error \(error)")
            exit(1)
        }

        // MARK: Planned workout upload description
        do {
            let session = makeSession()
            defer { session.invalidateAndCancel() }
            let connection = IntervalsICUConnection(athleteID: "i12345", athleteName: "Rider")
            let client = IntervalsICUClient(connection: connection, apiKey: "icu-secret", session: session)
            let workout = CoachWorkout(
                date: utcDate(2026, 12, 28),
                title: "Sweet Spot 60",
                intensity: .sweetSpot,
                durationMinutes: 60,
                targetPercentLow: 88,
                targetPercentHigh: 94,
                structure: "test structure",
                purpose: "test purpose"
            )
            MockURLProtocol.handler = { _ in jsonReply(#"{"id":123}"#) }
            try await client.createPlannedWorkout(workout, calendar: utc)
            let request = MockURLProtocol.lastRequest
            check(request?.httpMethod == "POST", "ICU event POST")
            let eventURL = URLComponents(url: request!.url!, resolvingAgainstBaseURL: false)!
            check(eventURL.path == "/api/v1/athlete/i12345/events", "ICU event path")
            check((eventURL.queryItems ?? []).contains(URLQueryItem(name: "upsert", value: "true")), "ICU event upsert")
            let body = try JSONSerialization.jsonObject(with: request?.httpBody ?? Data()) as? [String: Any]
            check(body?["category"] as? String == "WORKOUT", "ICU event category")
            check(body?["type"] as? String == "Ride", "ICU event type")
            check(body?["start_date_local"] as? String == "2026-12-28T00:00:00", "ICU local date has no timezone")
            check(body?["external_id"] as? String == "inra-workout-\(workout.id.uuidString)", "ICU event external id")
            check(body?["description"] as? String == "- 15m 50-60%\n- 35m 88-94%\n- 10m 50-60%", "ICU workout-builder description")
        } catch {
            print("FAILED: unexpected ICU planned-workout error \(error)")
            exit(1)
        }

        // MARK: Import ICU calendar events and parse a structured ride workout
        do {
            let session = makeSession()
            defer { session.invalidateAndCancel() }
            let connection = IntervalsICUConnection(athleteID: "i12345", athleteName: "Rider")
            let client = IntervalsICUClient(connection: connection, apiKey: "icu-secret", session: session)
            let response = #"[{"id":123,"category":"WORKOUT","start_date_local":"2026-12-29T10:00:00","name":"Sweet spot","type":"Ride","description":"- 15m 55-65%\n- 30m 88-94%\n- 10m 50-60%"},{"id":124,"category":"NOTE","start_date_local":"2026-12-29T11:00:00","name":"Note","type":"Ride","description":"ignore"},{"id":"ev-5","category":"WORKOUT","start_date_local":"2026-12-31","name":"Run plan","type":"Run","description":"- 30m 70-80%"}]"#
            MockURLProtocol.handler = { _ in jsonReply(response) }
            let imported = try await client.fetchPlannedWorkouts(
                from: utcDate(2026, 12, 20),
                to: utcDate(2027, 2, 1),
                calendar: utc
            )
            let request = MockURLProtocol.lastRequest
            let requestURL = URLComponents(url: request!.url!, resolvingAgainstBaseURL: false)!
            check(requestURL.path == "/api/v1/athlete/i12345/events", "ICU events GET path")
            let query = Dictionary(uniqueKeysWithValues: (requestURL.queryItems ?? []).map { ($0.name, $0.value ?? "") })
            check(query["oldest"] == "2026-12-20", "ICU events oldest")
            check(query["newest"] == "2027-02-01", "ICU events newest")
            check(query["fields"]?.contains("description") == true, "ICU events fields include description")
            check(imported.count == 1, "ICU import skips NOTE and non-ride events")
            let workout = imported[0]
            check(workout.title == "Sweet spot", "ICU imported title")
            check(workout.durationMinutes == 55, "ICU imported duration sum")
            check(workout.intensity == .tempo, "ICU imported intensity estimate")
            check(workout.targetPercentLow == 72, "ICU imported weighted low")
            check(workout.targetPercentHigh == 80, "ICU imported weighted high")
            check(workout.source == "Intervals.icu · 123", "ICU imported provenance")
            let importedDay = utc.dateComponents([.year, .month, .day], from: workout.date)
            check(importedDay.year == 2026 && importedDay.month == 12 && importedDay.day == 29, "ICU imported local day")
        } catch {
            print("FAILED: unexpected ICU event import error \(error)")
            exit(1)
        }

        // MARK: Deterministic local cycling plan invariants
        let start = utcDate(2026, 12, 28)
        let draft = CoachPlanEngine.generate(
            profile: CoachProfile(),
            startDate: start,
            now: start,
            ftp: 200,
            ctl: nil,
            calendar: utc
        )
        check(draft.weeks.count == 4, "aerobic plan horizon")
        check(draft.workouts.count == 16, "aerobic plan respects 4 selected weekdays across 4 weeks")
        check(draft.workouts.allSatisfy { $0.date >= start }, "plan never schedules before today")
        check(draft.weeks.map(\.phase) == [.base, .base, .build, .recovery], "aerobic phases include build and recovery")
        let firstWeek = draft.workouts.filter { $0.date >= draft.weeks[0].weekStart && $0.date < draft.weeks[1].weekStart }
        check(firstWeek.count == 4, "first week scheduled days")
        check(firstWeek.reduce(0) { $0 + $1.durationMinutes } == 300, "first week durations honour 300 minute budget")
        check(firstWeek.sorted { $0.date < $1.date }.last?.intensity == .endurance, "last selected day is the long endurance day")
        let recoveryWeek = draft.workouts.filter { $0.date >= draft.weeks[3].weekStart && $0.date < (utc.date(byAdding: .day, value: 7, to: draft.weeks[3].weekStart) ?? draft.weeks[3].weekStart) }
        let buildWeek = draft.workouts.filter { $0.date >= draft.weeks[2].weekStart && $0.date < draft.weeks[3].weekStart }
        check(recoveryWeek.allSatisfy { $0.intensity == .recovery }, "recovery week only schedules recovery rides")
        check(recoveryWeek.reduce(0) { $0 + $1.durationMinutes } < buildWeek.reduce(0) { $0 + $1.durationMinutes }, "recovery volume is reduced")

        var eventProfile = CoachProfile()
        eventProfile.goal = .event
        eventProfile.eventName = "Test race"
        eventProfile.targetDate = utc.date(byAdding: .day, value: 48, to: start)
        let eventPlan = CoachPlanEngine.generate(
            profile: eventProfile,
            startDate: start,
            now: start,
            ftp: 200,
            ctl: 50,
            calendar: utc
        )
        check(eventPlan.weeks.count == 7, "event horizon rounds days to weeks")
        check(eventPlan.weeks.last?.phase == .taper, "event plan tapers into target week")
        check(eventPlan.weeks.contains(where: { $0.phase == .peak }), "event plan has peak weeks")
        check(eventPlan.workouts.allSatisfy { $0.date >= start }, "event plan never schedules the past")

        print("M5 network client + coach plan tests passed")
    }
}
