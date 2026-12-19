import Foundation

enum FITParserError: LocalizedError {
    case invalidHeader
    case truncated(String)
    case unsupported(String)
    case noRecords

    var errorDescription: String? {
        switch self {
        case .invalidHeader:
            return "不是有效的 FIT 文件（文件头不正确）"
        case .truncated(let detail):
            return "FIT 文件被截断：\(detail)"
        case .unsupported(let detail):
            return "暂不支持的 FIT 内容：\(detail)"
        case .noRecords:
            return "FIT 文件里没有逐段记录"
        }
    }
}

/// A small, dependency-free reader for the FIT messages Inra needs:
/// file_id, device info, record, lap and session. Unknown messages are skipped.
struct FITParser {
    private static let fitEpoch: TimeInterval = 631_065_600 // 1989-12-31T00:00:00Z

    private struct FieldDefinition {
        let number: Int
        let size: Int
        let baseType: UInt8
    }

    private struct MessageDefinition {
        let global: Int
        let bigEndian: Bool
        let fields: [FieldDefinition]
        let developerFields: [FieldDefinition]
    }

    private enum Value {
        case uint(UInt64)
        case int(Int64)
        case double(Double)
    }

    static func parse(_ data: Data) throws -> ParsedFit {
        let bytes = [UInt8](data)
        guard bytes.count >= 14 else { throw FITParserError.invalidHeader }

        let headerSize = Int(bytes[0])
        guard headerSize == 12 || headerSize == 14, bytes.count >= headerSize else {
            throw FITParserError.invalidHeader
        }
        guard Array(bytes[8..<12]) == Array(".FIT".utf8) else {
            throw FITParserError.invalidHeader
        }

        let dataSize = Int(Self.unsigned(bytes, 4, 4, bigEndian: false))
        let dataEnd = headerSize + dataSize
        guard dataEnd <= bytes.count else {
            throw FITParserError.truncated("数据长度超过了文件末尾")
        }

        var definitions: [Int: MessageDefinition] = [:]
        var position = headerSize
        var lastTimestamp: UInt32?
        var parsed = ParsedFit()

        @inline(__always)
        func number(_ fields: [Int: Value], _ field: Int) -> Double? {
            guard let value = fields[field] else { return nil }
            switch value {
            case .double(let d):
                return d.isFinite ? d : nil
            case .uint(let u):
                return Double(u)
            case .int(let i):
                return Double(i)
            }
        }

        func integer(_ fields: [Int: Value], _ field: Int) -> Int? {
            guard let value = number(fields, field), value.isFinite else { return nil }
            return Int(value)
        }

        func fitDate(_ fields: [Int: Value], _ field: Int) -> Date? {
            guard let raw = number(fields, field), raw >= 0 else { return nil }
            let date = Date(timeIntervalSince1970: Self.fitEpoch + raw)
            return date.timeIntervalSince1970 > 946_684_800 ? date : nil
        }

        func readMessage(
            _ definition: MessageDefinition,
            from start: Int,
            compressedTimestamp: UInt32?
        ) throws -> ([Int: Value], Int) {
            var cursor = start
            var decoded: [Int: Value] = [:]

            for field in definition.fields {
                // With a compressed timestamp header the timestamp field's bytes
                // are omitted from the payload and regenerated from the header.
                if compressedTimestamp != nil && field.number == 253 {
                    continue
                }
                guard cursor + field.size <= dataEnd else {
                    throw FITParserError.truncated("字段越过了消息末尾")
                }
                if field.size <= 8 && field.baseType != 0x07 {
                    let raw = Self.unsigned(bytes, cursor, field.size, bigEndian: definition.bigEndian)
                    if let value = Self.decode(baseType: field.baseType, raw: raw, size: field.size) {
                        decoded[field.number] = value
                    }
                }
                cursor += field.size
            }
            cursor += definition.developerFields.reduce(0) { $0 + $1.size }
            guard cursor <= dataEnd else {
                throw FITParserError.truncated("开发者字段越过了消息末尾")
            }
            if let compressedTimestamp {
                decoded[253] = .uint(UInt64(compressedTimestamp))
            }
            return (decoded, cursor)
        }

        while position < dataEnd {
            let header = Int(bytes[position])
            position += 1

            if (header & 0x80) != 0 {
                // Compressed timestamp header: 2-bit offset + 5-bit local type.
                let local = header & 0x1F
                guard let definition = definitions[local] else {
                    throw FITParserError.unsupported("压缩时间戳引用了未定义的本地消息 \(local)")
                }
                guard let last = lastTimestamp else {
                    throw FITParserError.unsupported("压缩时间戳出现在首个时间戳之前")
                }
                let offset = UInt32((header >> 5) & 0x03)
                var timestamp = (last & ~UInt32(0x1F)) | offset
                if timestamp < last { timestamp = timestamp &+ 0x20 }
                lastTimestamp = timestamp

                let (fields, next) = try readMessage(definition, from: position, compressedTimestamp: timestamp)
                position = next
                try consume(
                    global: definition.global,
                    fields: fields,
                    number: number,
                    integer: integer,
                    fitDate: fitDate,
                    parsed: &parsed
                )
                continue
            }

            if (header & 0x40) != 0 {
                // Definition message.
                let local = header & 0x0F
                guard position + 4 <= dataEnd else { throw FITParserError.truncated("定义消息不完整") }
                position += 1 // reserved
                let architecture = bytes[position]
                position += 1
                let bigEndian = architecture == 1
                let global = Int(Self.unsigned(bytes, position, 2, bigEndian: bigEndian))
                position += 2
                let count = Int(bytes[position])
                position += 1
                guard position + count * 3 <= dataEnd else {
                    throw FITParserError.truncated("字段定义不完整")
                }
                var fields: [FieldDefinition] = []
                fields.reserveCapacity(count)
                for _ in 0..<count {
                    fields.append(
                        FieldDefinition(
                            number: Int(bytes[position]),
                            size: Int(bytes[position + 1]),
                            baseType: bytes[position + 2]
                        )
                    )
                    position += 3
                }

                var developerFields: [FieldDefinition] = []
                if (header & 0x20) != 0 {
                    guard position < dataEnd else { throw FITParserError.truncated("缺少开发者字段数量") }
                    let devCount = Int(bytes[position])
                    position += 1
                    guard position + devCount * 3 <= dataEnd else {
                        throw FITParserError.truncated("开发者字段定义不完整")
                    }
                    for _ in 0..<devCount {
                        developerFields.append(
                            FieldDefinition(
                                number: Int(bytes[position]),
                                size: Int(bytes[position + 1]),
                                baseType: 0xFF
                            )
                        )
                        position += 3
                    }
                }

                definitions[local] = MessageDefinition(
                    global: global,
                    bigEndian: bigEndian,
                    fields: fields,
                    developerFields: developerFields
                )
                continue
            }

            let local = header & 0x0F
            guard let definition = definitions[local] else {
                throw FITParserError.unsupported("数据消息引用了未定义的本地类型 \(local)")
            }
            let (fields, next) = try readMessage(definition, from: position, compressedTimestamp: nil)
            position = next

            if let raw = number(fields, 253), raw > 0, raw <= Double(UInt32.max) {
                lastTimestamp = UInt32(raw)
            }

            try consume(
                global: definition.global,
                fields: fields,
                number: number,
                integer: integer,
                fitDate: fitDate,
                parsed: &parsed
            )
        }

        guard !parsed.records.isEmpty else { throw FITParserError.noRecords }
        parsed.records.sort { $0.timestamp < $1.timestamp }
        fillFallbackSession(&parsed)
        fillTimerData(&parsed)
        return parsed
    }

    // MARK: - Messages

    private static func consume(
        global: Int,
        fields: [Int: Value],
        number: ([Int: Value], Int) -> Double?,
        integer: ([Int: Value], Int) -> Int?,
        fitDate: ([Int: Value], Int) -> Date?,
        parsed: inout ParsedFit
    ) throws {
        switch global {
        case 20:
            guard let timestamp = fitDate(fields, 253) else { return }
            func value(_ field: Int) -> Double? { number(fields, field) }
            let speed = value(73).map { $0 / 1000.0 } ?? value(6).map { $0 / 1000.0 }
            let altitude = value(78).map { $0 / 5.0 - 500.0 } ?? value(2).map { $0 / 5.0 - 500.0 }
            let lat = value(0).map { $0 * (180.0 / 2_147_483_648.0) }
            let lon = value(1).map { $0 * (180.0 / 2_147_483_648.0) }
            parsed.records.append(
                RideRecordPoint(
                    timestamp: timestamp,
                    distanceMeters: value(5).map { $0 / 100.0 },
                    speedMPS: speed,
                    heartRate: value(3),
                    cadence: value(4),
                    power: value(7),
                    altitudeMeters: altitude,
                    temperatureC: value(13),
                    latitude: lat,
                    longitude: lon
                )
            )

        case 19:
            let avgSpeed = number(fields, 110).map { $0 / 1000.0 } ?? number(fields, 13).map { $0 / 1000.0 }
            let maxSpeed = number(fields, 111).map { $0 / 1000.0 } ?? number(fields, 14).map { $0 / 1000.0 }
            parsed.laps.append(
                RideLapSummary(
                    startAt: fitDate(fields, 2),
                    endAt: fitDate(fields, 253),
                    durationSec: number(fields, 8).map { $0 / 1000.0 },
                    distanceM: number(fields, 9).map { $0 / 100.0 },
                    avgHR: number(fields, 15),
                    maxHR: number(fields, 16),
                    avgPower: number(fields, 19),
                    maxPower: number(fields, 20),
                    normalizedPower: number(fields, 33),
                    avgCadence: number(fields, 17),
                    maxCadence: number(fields, 18),
                    avgSpeedMPS: avgSpeed,
                    maxSpeedMPS: maxSpeed,
                    ascentM: number(fields, 21),
                    descentM: number(fields, 22),
                    avgAltitudeM: number(fields, 42).map { $0 / 5.0 - 500.0 },
                    avgTemperatureC: number(fields, 50)
                )
            )

        case 18:
            let avgSpeed = number(fields, 124).map { $0 / 1000.0 } ?? number(fields, 14).map { $0 / 1000.0 }
            let maxSpeed = number(fields, 125).map { $0 / 1000.0 } ?? number(fields, 15).map { $0 / 1000.0 }
            parsed.session = RideSessionSummary(
                startAt: fitDate(fields, 2),
                endAt: fitDate(fields, 253),
                elapsedSec: number(fields, 7).map { $0 / 1000.0 },
                timerSec: number(fields, 8).map { $0 / 1000.0 },
                movingSec: number(fields, 59).map { $0 / 1000.0 },
                distanceM: number(fields, 9).map { $0 / 100.0 },
                calories: number(fields, 11),
                avgHR: number(fields, 16),
                maxHR: number(fields, 17),
                avgPower: number(fields, 20),
                maxPower: number(fields, 21),
                normalizedPower: number(fields, 34),
                avgCadence: number(fields, 18),
                maxCadence: number(fields, 19),
                avgSpeedMPS: avgSpeed,
                maxSpeedMPS: maxSpeed,
                ascentM: number(fields, 22),
                descentM: number(fields, 23),
                avgAltitudeM: number(fields, 49).map { $0 / 5.0 - 500.0 },
                minAltitudeM: number(fields, 71).map { $0 / 5.0 - 500.0 },
                maxAltitudeM: number(fields, 50).map { $0 / 5.0 - 500.0 },
                avgTemperatureC: number(fields, 57),
                maxTemperatureC: number(fields, 58),
                tss: number(fields, 35).map { $0 / 10.0 },
                intensityFactor: number(fields, 36).map { $0 / 1000.0 },
                sport: integer(fields, 5),
                subSport: integer(fields, 6)
            )

        case 0:
            parsed.manufacturerID = integer(fields, 1)
            parsed.productID = integer(fields, 2)
            parsed.fileCreatedAt = fitDate(fields, 4)

        case 23:
            if parsed.manufacturerID == nil { parsed.manufacturerID = integer(fields, 2) }
            if parsed.productID == nil { parsed.productID = integer(fields, 4) }
            if let version = number(fields, 5) {
                parsed.softwareVersion = String(format: "%.2f", version / 100.0)
            }

        case 49:
            if parsed.softwareVersion == nil, let version = number(fields, 0) {
                parsed.softwareVersion = String(format: "%.2f", version / 100.0)
            }

        case 21:
            // event message: event == 0 is the timer; event_type 0 = start,
            // 1 = stop, 4 = stop_all. Other event messages are irrelevant here.
            guard let timestamp = fitDate(fields, 253), integer(fields, 0) == 0 else { return }
            let eventType = integer(fields, 1) ?? -1
            parsed.timerEvents.append(RideTimerEvent(timestamp: timestamp, type: eventType))

        default:
            break
        }
    }

    private static func fillFallbackSession(_ parsed: inout ParsedFit) {
        var session = parsed.session ?? RideSessionSummary()
        if session.startAt == nil { session.startAt = parsed.records.first?.timestamp }
        if session.endAt == nil { session.endAt = parsed.records.last?.timestamp }
        if session.timerSec == nil, let start = session.startAt, let end = session.endAt {
            session.timerSec = max(0, end.timeIntervalSince(start))
        }
        if session.movingSec == nil { session.movingSec = session.timerSec }
        if session.distanceM == nil {
            session.distanceM = parsed.records.compactMap(\.distanceMeters).last
                ?? parsed.laps.compactMap(\.distanceM).reduce(0, +)
        }
        if session.avgHR == nil {
            let values = parsed.records.compactMap(\.heartRate)
            if !values.isEmpty { session.avgHR = values.reduce(0, +) / Double(values.count) }
        }
        if session.maxHR == nil { session.maxHR = parsed.records.compactMap(\.heartRate).max() }
        if session.avgPower == nil {
            let values = parsed.records.compactMap(\.power)
            if !values.isEmpty { session.avgPower = values.reduce(0, +) / Double(values.count) }
        }
        if session.maxPower == nil { session.maxPower = parsed.records.compactMap(\.power).max() }
        if session.avgCadence == nil {
            let values = parsed.records.compactMap(\.cadence)
            if !values.isEmpty { session.avgCadence = values.reduce(0, +) / Double(values.count) }
        }
        if session.maxCadence == nil { session.maxCadence = parsed.records.compactMap(\.cadence).max() }
        parsed.session = session
    }

    private static func fillTimerData(_ parsed: inout ParsedFit) {
        let events = parsed.timerEvents.sorted { $0.timestamp < $1.timestamp }
        guard !events.isEmpty else { return }
        if let firstStart = events.first(where: { $0.type == 0 })?.timestamp {
            parsed.timerStartAt = firstStart
        }

        var pauses: [RidePauseInterval] = []
        var pendingPauseStart: Date?
        for event in events {
            switch event.type {
            case 0: // timer start (or resume)
                if let pending = pendingPauseStart, event.timestamp > pending {
                    pauses.append(RidePauseInterval(start: pending, end: event.timestamp))
                }
                pendingPauseStart = nil
            case 1: // timer stop (pause)
                pendingPauseStart = event.timestamp
            case 4: // timer stop_all (end of activity)
                pendingPauseStart = nil
            default:
                break
            }
        }
        parsed.pauses = pauses
    }

    // MARK: - FIT scalar decoding

    private static func unsigned(
        _ bytes: [UInt8],
        _ offset: Int,
        _ size: Int,
        bigEndian: Bool
    ) -> UInt64 {
        var value: UInt64 = 0
        if bigEndian {
            for index in 0..<size {
                value = (value << 8) | UInt64(bytes[offset + index])
            }
        } else {
            for index in stride(from: size - 1, through: 0, by: -1) {
                value = (value << 8) | UInt64(bytes[offset + index])
            }
        }
        return value
    }

    private static func decode(baseType: UInt8, raw: UInt64, size: Int) -> Value? {
        // FIT uses the largest positive value of unsigned types as "invalid".
        switch baseType {
        case 0x00, 0x02:
            guard raw != 0xFF else { return nil }
            return .uint(raw)
        case 0x84:
            guard raw != 0xFFFF else { return nil }
            return .uint(raw)
        case 0x86:
            guard raw != 0xFFFF_FFFF else { return nil }
            return .uint(raw)
        case 0x0A, 0x8B, 0x8C, 0x90:
            guard raw != 0 else { return nil }
            return .uint(raw)
        case 0x0D:
            return .uint(raw)
        case 0x8F:
            guard raw != UInt64.max else { return nil }
            return .uint(raw)

        case 0x01, 0x83, 0x85, 0x8E:
            let bits: Int
            switch size {
            case 1: bits = 8
            case 2: bits = 16
            case 4: bits = 32
            case 8: bits = 64
            default: return nil
            }
            let shift = UInt64(64 - bits)
            let signed = (shift == 0) ? Int64(bitPattern: raw) : (Int64(bitPattern: raw << shift) >> Int64(shift))
            let maxPositive: Int64 = bits == 64 ? Int64.max : (Int64(1) << Int64(bits - 1)) - 1
            guard signed != maxPositive else { return nil }
            return .int(signed)

        case 0x88:
            guard size == 4 else { return nil }
            let value = Double(Float(bitPattern: UInt32(truncatingIfNeeded: raw)))
            return value.isFinite ? .double(value) : nil

        case 0x89:
            guard size == 8 else { return nil }
            let value = Double(bitPattern: raw)
            return value.isFinite ? .double(value) : nil

        default:
            return nil
        }
    }
}
