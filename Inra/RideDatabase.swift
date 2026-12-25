import Foundation
import SQLite3

enum RideDatabaseError: LocalizedError {
    case open(String)
    case query(String)

    var errorDescription: String? {
        switch self {
        case .open(let message):
            return "无法打开 Inra 数据仓库：\(message)"
        case .query(let message):
            return "Inra 数据仓库操作失败：\(message)"
        }
    }
}

private let inraSQLiteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// Local ride store.
///
/// The race summaries are columns (so lists and later trends can be queried
/// cheaply), while the full per-second records and laps are kept as JSON in the
/// same row. The raw FIT itself stays untouched on disk.
final class RideDatabase {
    private var db: OpaquePointer?

    private static let summaryColumns = """
        id, source, source_ride_id, title, start_at, duration_sec, moving_sec, distance_m,
        calories, avg_hr, max_hr, avg_power, max_power, normalized_power, avg_cadence,
        max_cadence, avg_speed_mps, max_speed_mps, ascent_m, descent_m, avg_temperature_c,
        tss, intensity_factor, sub_sport, raw_filename, raw_sha256, imported_at,
        hk_workout_uuid, writeback_status, writeback_error
        """

    // MARK: Lifecycle

    init() throws {
        let directory = try Self.dataDirectory()
        let fileURL = directory.appendingPathComponent("inra.sqlite3")
        var pointer: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(fileURL.path, &pointer, flags, nil) == SQLITE_OK, let pointer else {
            let message = pointer.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "未知错误"
            if let pointer { sqlite3_close(pointer) }
            throw RideDatabaseError.open(message)
        }
        db = pointer
        sqlite3_busy_timeout(pointer, 5_000)
        try migrate()
    }

    deinit {
        if let db { sqlite3_close(db) }
    }

    static func dataDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appendingPathComponent("Inra", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func rawDirectory() throws -> URL {
        let directory = try dataDirectory().appendingPathComponent("RawFIT", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func rawFileURL(filename: String) throws -> URL {
        try rawDirectory().appendingPathComponent(filename)
    }

    // MARK: Schema

    private func migrate() throws {
        try exec("""
        CREATE TABLE IF NOT EXISTS rides (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            source TEXT NOT NULL,
            source_ride_id TEXT NOT NULL,
            title TEXT NOT NULL,
            start_at REAL,
            duration_sec REAL,
            moving_sec REAL,
            distance_m REAL,
            calories REAL,
            avg_hr REAL,
            max_hr REAL,
            avg_power REAL,
            max_power REAL,
            normalized_power REAL,
            avg_cadence REAL,
            max_cadence REAL,
            avg_speed_mps REAL,
            max_speed_mps REAL,
            ascent_m REAL,
            descent_m REAL,
            avg_temperature_c REAL,
            tss REAL,
            intensity_factor REAL,
            sub_sport INTEGER,
            raw_filename TEXT,
            raw_sha256 TEXT,
            imported_at REAL NOT NULL,
            records_json TEXT NOT NULL,
            laps_json TEXT NOT NULL,
            hk_workout_uuid TEXT,
            writeback_status TEXT NOT NULL DEFAULT 'pending',
            writeback_error TEXT,
            UNIQUE(source, source_ride_id)
        );
        CREATE INDEX IF NOT EXISTS rides_start_at_idx ON rides(start_at DESC);
        CREATE TABLE IF NOT EXISTS health_samples (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            kind TEXT NOT NULL,
            uuid TEXT NOT NULL UNIQUE,
            start_at REAL NOT NULL,
            end_at REAL NOT NULL,
            value REAL,
            unit TEXT,
            source_name TEXT,
            source_bundle_id TEXT,
            synced_at REAL NOT NULL
        );
        CREATE INDEX IF NOT EXISTS health_samples_kind_start_idx
            ON health_samples(kind, start_at);
        CREATE TABLE IF NOT EXISTS daily_checkins (
            date_key TEXT PRIMARY KEY,
            energy INTEGER NOT NULL,
            fatigue INTEGER NOT NULL,
            soreness INTEGER NOT NULL,
            stress INTEGER NOT NULL,
            updated_at REAL NOT NULL
        );
        PRAGMA user_version = 3;
        """)
    }

    // MARK: Raw files

    /// Writes the untouched FIT bytes and returns the filename stored with the ride.
    @discardableResult
    func storeRawFit(_ data: Data, rideId: String, source: String = "igpsport") throws -> String {
        let filename = "\(source)-\(rideId).fit"
        let url = try Self.rawDirectory().appendingPathComponent(filename)
        try data.write(to: url, options: .atomic)
        return filename
    }

    func rawFileURL(forFilename filename: String) throws -> URL {
        try Self.rawFileURL(filename: filename)
    }

    // MARK: Insert

    @discardableResult
    func insertParsedRide(
        source: String,
        sourceRideId: String,
        title: String,
        parsed: ParsedFit,
        rawFilename: String,
        rawSHA256: String
    ) throws -> RideSummary {
        let session = parsed.session ?? RideSessionSummary()
        let encoder = JSONEncoder()
        let recordsData = try encoder.encode(parsed.records)
        let lapsData = try encoder.encode(parsed.laps)
        let recordsJSON = String(data: recordsData, encoding: .utf8) ?? "[]"
        let lapsJSON = String(data: lapsData, encoding: .utf8) ?? "[]"
        let importedAt = Date()

        let columns = """
            source, source_ride_id, title, start_at, duration_sec, moving_sec, distance_m,
            calories, avg_hr, max_hr, avg_power, max_power, normalized_power, avg_cadence,
            max_cadence, avg_speed_mps, max_speed_mps, ascent_m, descent_m, avg_temperature_c,
            tss, intensity_factor, sub_sport, raw_filename, raw_sha256, imported_at,
            records_json, laps_json
            """
        let placeholders = Array(repeating: "?", count: 28).joined(separator: ", ")
        let sql = "INSERT INTO rides (\(columns)) VALUES (\(placeholders))"
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }

        bindText(statement, 1, source)
        bindText(statement, 2, sourceRideId)
        bindText(statement, 3, title)
        bindDate(statement, 4, session.startAt)
        bindDouble(statement, 5, session.timerSec ?? session.elapsedSec)
        bindDouble(statement, 6, session.movingSec)
        bindDouble(statement, 7, session.distanceM)
        bindDouble(statement, 8, session.calories)
        bindDouble(statement, 9, session.avgHR)
        bindDouble(statement, 10, session.maxHR)
        bindDouble(statement, 11, session.avgPower)
        bindDouble(statement, 12, session.maxPower)
        bindDouble(statement, 13, session.normalizedPower)
        bindDouble(statement, 14, session.avgCadence)
        bindDouble(statement, 15, session.maxCadence)
        bindDouble(statement, 16, session.avgSpeedMPS)
        bindDouble(statement, 17, session.maxSpeedMPS)
        bindDouble(statement, 18, session.ascentM)
        bindDouble(statement, 19, session.descentM)
        bindDouble(statement, 20, session.avgTemperatureC)
        bindDouble(statement, 21, session.tss)
        bindDouble(statement, 22, session.intensityFactor)
        if let subSport = session.subSport {
            sqlite3_bind_int(statement, 23, Int32(subSport))
        } else {
            sqlite3_bind_null(statement, 23)
        }
        bindText(statement, 24, rawFilename)
        bindText(statement, 25, rawSHA256)
        sqlite3_bind_double(statement, 26, importedAt.timeIntervalSince1970)
        bindText(statement, 27, recordsJSON)
        bindText(statement, 28, lapsJSON)

        guard sqlite3_step(statement) == SQLITE_DONE else { throw queryError() }
        let id = sqlite3_last_insert_rowid(db)
        return RideSummary(
            id: id,
            source: source,
            sourceRideId: sourceRideId,
            title: title,
            startAt: session.startAt,
            durationSec: session.timerSec ?? session.elapsedSec,
            movingSec: session.movingSec,
            distanceM: session.distanceM,
            calories: session.calories,
            avgHR: session.avgHR,
            maxHR: session.maxHR,
            avgPower: session.avgPower,
            maxPower: session.maxPower,
            normalizedPower: session.normalizedPower,
            avgCadence: session.avgCadence,
            maxCadence: session.maxCadence,
            avgSpeedMPS: session.avgSpeedMPS,
            maxSpeedMPS: session.maxSpeedMPS,
            ascentM: session.ascentM,
            descentM: session.descentM,
            avgTemperatureC: session.avgTemperatureC,
            tss: session.tss,
            intensityFactor: session.intensityFactor,
            subSport: session.subSport,
            rawRelativePath: rawFilename,
            rawSHA256: rawSHA256,
            importedAt: importedAt,
            hkWorkoutUUID: nil,
            writebackStatus: "pending",
            writebackError: nil
        )
    }

    // MARK: Fetch

    func fetchRideSummaries() throws -> [RideSummary] {
        let sql = "SELECT \(Self.summaryColumns) FROM rides ORDER BY COALESCE(start_at, imported_at) DESC, id DESC"
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        var result: [RideSummary] = []
        while true {
            let step = sqlite3_step(statement)
            if step == SQLITE_ROW {
                if let summary = Self.summary(from: statement) { result.append(summary) }
            } else if step == SQLITE_DONE {
                break
            } else {
                throw queryError()
            }
        }
        return result
    }

    func fetchRideDetail(id: Int64) throws -> RideDetail? {
        let sql = "SELECT \(Self.summaryColumns), records_json, laps_json FROM rides WHERE id = ? LIMIT 1"
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int64(statement, 1, id)
        guard sqlite3_step(statement) == SQLITE_ROW else { return nil }
        guard let summary = Self.summary(from: statement) else { return nil }
        let recordsJSON = Self.text(statement, 30) ?? "[]"
        let lapsJSON = Self.text(statement, 31) ?? "[]"
        let decoder = JSONDecoder()
        let records = (try? decoder.decode([RideRecordPoint].self, from: Data(recordsJSON.utf8))) ?? []
        let laps = (try? decoder.decode([RideLapSummary].self, from: Data(lapsJSON.utf8))) ?? []
        return RideDetail(summary: summary, records: records, laps: laps)
    }

    // MARK: Writeback bookkeeping

    func setWriteback(id: Int64, status: String, workoutUUID: String?, error: String?) throws {
        let sql = "UPDATE rides SET writeback_status = ?, hk_workout_uuid = ?, writeback_error = ? WHERE id = ?"
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        bindText(statement, 1, status)
        bindText(statement, 2, workoutUUID)
        bindText(statement, 3, error)
        sqlite3_bind_int64(statement, 4, id)
        guard sqlite3_step(statement) == SQLITE_DONE else { throw queryError() }
    }

    // MARK: HealthKit history

    func upsertHealthSamples(_ samples: [StoredHealthSample]) throws {
        guard !samples.isEmpty else { return }
        let sql = """
            INSERT OR REPLACE INTO health_samples
                (kind, uuid, start_at, end_at, value, unit, source_name, source_bundle_id, synced_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        try exec("BEGIN IMMEDIATE")
        do {
            for sample in samples {
                bindText(statement, 1, sample.kind)
                bindText(statement, 2, sample.uuid)
                bindDate(statement, 3, sample.startAt)
                bindDate(statement, 4, sample.endAt)
                bindDouble(statement, 5, sample.value)
                bindText(statement, 6, sample.unit)
                bindText(statement, 7, sample.sourceName)
                bindText(statement, 8, sample.sourceBundleID)
                bindDouble(statement, 9, Date().timeIntervalSince1970)
                guard sqlite3_step(statement) == SQLITE_DONE else { throw queryError() }
                sqlite3_reset(statement)
                sqlite3_clear_bindings(statement)
            }
            try exec("COMMIT")
        } catch {
            _ = sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
            throw error
        }
    }

    func deleteHealthSamples(uuids: [String]) throws {
        guard !uuids.isEmpty else { return }
        let statement = try prepare("DELETE FROM health_samples WHERE uuid = ?")
        defer { sqlite3_finalize(statement) }
        try exec("BEGIN IMMEDIATE")
        do {
            for uuid in uuids {
                bindText(statement, 1, uuid)
                guard sqlite3_step(statement) == SQLITE_DONE else { throw queryError() }
                sqlite3_reset(statement)
                sqlite3_clear_bindings(statement)
            }
            try exec("COMMIT")
        } catch {
            _ = sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
            throw error
        }
    }

    /// Removes account activities that an earlier importer stored as rides
    /// although iGPSPORT's exerciseType says they are not cycling. Raw FIT
    /// files remain in the local archive; only the incorrect ride rows go.
    @discardableResult
    func deleteIGPSPORTRides(sourceRideIDs: [String]) throws -> Int {
        guard !sourceRideIDs.isEmpty else { return 0 }
        let statement = try prepare("DELETE FROM rides WHERE source = 'igpsport' AND source_ride_id = ?")
        defer { sqlite3_finalize(statement) }
        var removed = 0
        try exec("BEGIN IMMEDIATE")
        do {
            for rideID in sourceRideIDs {
                bindText(statement, 1, rideID)
                guard sqlite3_step(statement) == SQLITE_DONE else { throw queryError() }
                removed += Int(sqlite3_changes(db))
                sqlite3_reset(statement)
                sqlite3_clear_bindings(statement)
            }
            try exec("COMMIT")
        } catch {
            _ = sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
            throw error
        }
        return removed
    }

    func healthSampleCounts() throws -> [String: Int] {
        let statement = try prepare("SELECT kind, COUNT(*) FROM health_samples GROUP BY kind")
        defer { sqlite3_finalize(statement) }
        var result: [String: Int] = [:]
        while true {
            let step = sqlite3_step(statement)
            if step == SQLITE_ROW {
                if let kind = Self.text(statement, 0) {
                    result[kind] = Int(sqlite3_column_int(statement, 1))
                }
            } else if step == SQLITE_DONE {
                break
            } else {
                throw queryError()
            }
        }
        return result
    }

    func fetchHealthSamples(kind: String, from: Date, to: Date? = nil) throws -> [StoredHealthSample] {
        var sql = """
            SELECT kind, uuid, start_at, end_at, value, unit, source_name, source_bundle_id
            FROM health_samples
            WHERE kind = ? AND end_at >= ?
            """
        if to != nil { sql += " AND start_at <= ?" }
        sql += " ORDER BY start_at ASC"
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        bindText(statement, 1, kind)
        bindDate(statement, 2, from)
        if let to { bindDate(statement, 3, to) }

        var result: [StoredHealthSample] = []
        while true {
            let step = sqlite3_step(statement)
            if step == SQLITE_ROW {
                guard let kind = Self.text(statement, 0),
                      let uuid = Self.text(statement, 1),
                      let startAt = Self.date(statement, 2),
                      let endAt = Self.date(statement, 3),
                      let value = Self.double(statement, 4) else { continue }
                result.append(
                    StoredHealthSample(
                        kind: kind,
                        uuid: uuid,
                        startAt: startAt,
                        endAt: endAt,
                        value: value,
                        unit: Self.text(statement, 5),
                        sourceName: Self.text(statement, 6),
                        sourceBundleID: Self.text(statement, 7)
                    )
                )
            } else if step == SQLITE_DONE {
                break
            } else {
                throw queryError()
            }
        }
        return result
    }

    func saveCheckIn(_ checkIn: DailyCheckIn) throws {
        let sql = """
            INSERT INTO daily_checkins (date_key, energy, fatigue, soreness, stress, updated_at)
            VALUES (?, ?, ?, ?, ?, ?)
            ON CONFLICT(date_key) DO UPDATE SET
                energy = excluded.energy,
                fatigue = excluded.fatigue,
                soreness = excluded.soreness,
                stress = excluded.stress,
                updated_at = excluded.updated_at
            """
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        bindText(statement, 1, checkIn.dateKey)
        sqlite3_bind_int(statement, 2, Int32(checkIn.energy))
        sqlite3_bind_int(statement, 3, Int32(checkIn.fatigue))
        sqlite3_bind_int(statement, 4, Int32(checkIn.soreness))
        sqlite3_bind_int(statement, 5, Int32(checkIn.stress))
        bindDate(statement, 6, checkIn.updatedAt)
        guard sqlite3_step(statement) == SQLITE_DONE else { throw queryError() }
    }

    func fetchCheckIn(dateKey: String) throws -> DailyCheckIn? {
        let sql = """
            SELECT date_key, energy, fatigue, soreness, stress, updated_at
            FROM daily_checkins WHERE date_key = ? LIMIT 1
            """
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        bindText(statement, 1, dateKey)
        guard sqlite3_step(statement) == SQLITE_ROW else { return nil }
        guard let key = Self.text(statement, 0) else { return nil }
        return DailyCheckIn(
            dateKey: key,
            energy: Int(sqlite3_column_int(statement, 1)),
            fatigue: Int(sqlite3_column_int(statement, 2)),
            soreness: Int(sqlite3_column_int(statement, 3)),
            stress: Int(sqlite3_column_int(statement, 4)),
            updatedAt: Self.date(statement, 5) ?? Date()
        )
    }

    // MARK: C API helpers

    private func prepare(_ sql: String) throws -> OpaquePointer {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw queryError()
        }
        return statement
    }

    private func exec(_ sql: String) throws {
        var error: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &error) != SQLITE_OK {
            let message = error.map { String(cString: $0) } ?? "未知错误"
            if let error { sqlite3_free(error) }
            throw RideDatabaseError.query(message)
        }
    }

    private func queryError() -> RideDatabaseError {
        RideDatabaseError.query(db.map { String(cString: sqlite3_errmsg($0)) } ?? "数据库未打开")
    }

    private func bindText(_ statement: OpaquePointer?, _ index: Int32, _ value: String?) {
        guard let value else {
            sqlite3_bind_null(statement, index)
            return
        }
        value.withCString { pointer in
            sqlite3_bind_text(statement, index, pointer, -1, inraSQLiteTransient)
        }
    }

    private func bindDouble(_ statement: OpaquePointer?, _ index: Int32, _ value: Double?) {
        if let value, value.isFinite {
            sqlite3_bind_double(statement, index, value)
        } else {
            sqlite3_bind_null(statement, index)
        }
    }

    private func bindDate(_ statement: OpaquePointer?, _ index: Int32, _ value: Date?) {
        bindDouble(statement, index, value?.timeIntervalSince1970)
    }

    private static func text(_ statement: OpaquePointer?, _ column: Int32) -> String? {
        guard let pointer = sqlite3_column_text(statement, column) else { return nil }
        return String(cString: pointer)
    }

    private static func double(_ statement: OpaquePointer?, _ column: Int32) -> Double? {
        guard sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        return sqlite3_column_double(statement, column)
    }

    private static func date(_ statement: OpaquePointer?, _ column: Int32) -> Date? {
        guard let value = double(statement, column) else { return nil }
        return Date(timeIntervalSince1970: value)
    }

    private static func summary(from statement: OpaquePointer?) -> RideSummary? {
        guard let statement else { return nil }
        let id = sqlite3_column_int64(statement, 0)
        guard let source = text(statement, 1),
              let sourceRideId = text(statement, 2),
              let title = text(statement, 3) else { return nil }
        let subSport: Int? = sqlite3_column_type(statement, 23) == SQLITE_NULL
            ? nil : Int(sqlite3_column_int(statement, 23))
        return RideSummary(
            id: id,
            source: source,
            sourceRideId: sourceRideId,
            title: title,
            startAt: date(statement, 4),
            durationSec: double(statement, 5),
            movingSec: double(statement, 6),
            distanceM: double(statement, 7),
            calories: double(statement, 8),
            avgHR: double(statement, 9),
            maxHR: double(statement, 10),
            avgPower: double(statement, 11),
            maxPower: double(statement, 12),
            normalizedPower: double(statement, 13),
            avgCadence: double(statement, 14),
            maxCadence: double(statement, 15),
            avgSpeedMPS: double(statement, 16),
            maxSpeedMPS: double(statement, 17),
            ascentM: double(statement, 18),
            descentM: double(statement, 19),
            avgTemperatureC: double(statement, 20),
            tss: double(statement, 21),
            intensityFactor: double(statement, 22),
            subSport: subSport,
            rawRelativePath: text(statement, 24),
            rawSHA256: text(statement, 25),
            importedAt: date(statement, 26) ?? Date(),
            hkWorkoutUUID: text(statement, 27),
            writebackStatus: text(statement, 28) ?? "pending",
            writebackError: text(statement, 29)
        )
    }
}
