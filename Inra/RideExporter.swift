import Foundation

private struct RideExportPayload: Codable {
    let summary: RideSummary
    let records: [RideRecordPoint]
    let laps: [RideLapSummary]
}

enum RideExporter {
    struct Files {
        let csv: URL
        let json: URL
    }

    static func export(detail: RideDetail) throws -> Files {
        let directory = FileManager.default.temporaryDirectory
        let stem = "Inra-\(detail.summary.sourceRideId)-\(Int(Date().timeIntervalSince1970))"
        let csvURL = directory.appendingPathComponent(stem + ".csv")
        let jsonURL = directory.appendingPathComponent(stem + ".json")

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        let payload = RideExportPayload(
            summary: detail.summary,
            records: detail.records,
            laps: detail.laps
        )
        try encoder.encode(payload).write(to: jsonURL, options: .atomic)
        try csv(detail).write(to: csvURL, options: .atomic)
        return Files(csv: csvURL, json: jsonURL)
    }

    private static func csv(_ detail: RideDetail) -> Data {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        var lines = [
            "timestamp_utc,distance_m,speed_mps,heart_rate_bpm,cadence_rpm,power_w,altitude_m,temperature_c,latitude,longitude",
        ]
        for record in detail.records {
            let fields: [String] = [
                formatter.string(from: record.timestamp),
                number(record.distanceMeters, digits: 2),
                number(record.speedMPS, digits: 3),
                number(record.heartRate, digits: 0),
                number(record.cadence, digits: 0),
                number(record.power, digits: 0),
                number(record.altitudeMeters, digits: 2),
                number(record.temperatureC, digits: 0),
                number(record.latitude, digits: 7),
                number(record.longitude, digits: 7),
            ]
            lines.append(fields.joined(separator: ","))
        }
        return Data((lines.joined(separator: "\n") + "\n").utf8)
    }

    private static func number(_ value: Double?, digits: Int) -> String {
        guard let value, value.isFinite else { return "" }
        return String(format: "%.\(digits)f", value)
    }
}
