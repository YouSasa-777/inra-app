import Combine
import CryptoKit
import Foundation
import SwiftUI

enum InraTab: String, CaseIterable, Identifiable, Hashable {
    case today
    case activity
    case capacity
    case coach
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "摘要"
        case .activity: return "运动"
        case .capacity: return "体能"
        case .coach: return "教练"
        case .profile: return "我的"
        }
    }

    var systemImage: String {
        switch self {
        case .today: return "sun.max.fill"
        case .activity: return "figure.outdoor.cycle"
        case .capacity: return "chart.line.uptrend.xyaxis"
        case .coach: return "graduationcap.fill"
        case .profile: return "person.crop.circle"
        }
    }

    var tabDescription: String {
        switch self {
        case .today: return "可自定义、可调整大小的模块化身体摘要"
        case .activity: return "近期运动与运动类型"
        case .capacity: return "从骑行数据里长出来的体能轮廓"
        case .coach: return "训练目标、长期计划与课表日历"
        case .profile: return "账号、设置与关于"
        }
    }

    /// "我的" stays visible so the navigation settings are always reachable.
    var isFixed: Bool { self == .profile }
}

@MainActor
final class InraAppModel: ObservableObject {
    @Published var selectedTab: InraTab = .today
    @Published private(set) var visibleTabs: [InraTab] = InraTab.allCases
    @Published private(set) var activityShowRecent = true
    @Published private(set) var activityRecentCount = 3
    @Published private(set) var activitySportPreviewCount = 3
    @Published private(set) var activityShowTypes = true
    @Published private(set) var activityPreviewMetrics: [ActivityPreviewMetric] = [.duration, .heartRate, .calories]
    @Published private(set) var activityPreviewMetricsBySport: [String: [ActivityPreviewMetric]] = [:]
    @Published private(set) var activityEnabledSportIDs: [String] = ActivitySportCatalog.defaultEnabledIDs
    @Published private(set) var rides: [RideSummary] = []
    @Published private(set) var health = HealthSnapshot.empty
    @Published private(set) var healthStatus = "尚未读取 Apple 健康"
    @Published private(set) var healthUpdatedAt: Date?
    @Published private(set) var healthIsShowingCachedSnapshot = false
    @Published private(set) var healthHistoryStatus = "尚未同步健康历史"
    @Published private(set) var activityHistoryWorkouts: [HealthWorkoutSummary] = []
    @Published private(set) var activityHistoryUpdatedAt: Date?
    @Published private(set) var activityHistoryStatus = "尚未读取完整训练历史"
    @Published private(set) var isRefreshingActivityHistory = false
    @Published private(set) var recovery = RecoveryAssessment.empty
    @Published private(set) var trendData = RecoveryTrendData.empty
    @Published private(set) var sleepNights: [SleepNightSummary] = []
    @Published private(set) var todayCheckIn: DailyCheckIn?
    @Published private(set) var summaryLayout: [SummaryModuleConfig] = SummaryLayoutStore.load()
    @Published private(set) var themeColor: InraThemeColor = InraThemeColor.current
    @Published private(set) var colorMode: InraColorMode = InraColorMode.current
    @Published private(set) var appearanceMode: InraAppearanceMode = InraAppearanceMode.current
    @Published private(set) var glowTheme: InraGlowTheme = InraGlowTheme.current
    @Published private(set) var glowIntensity: Double = InraGlowTheme.intensity
    @Published private(set) var glowMotionEnabled: Bool = InraGlowTheme.motionEnabled
    @Published var moduleColors: [String: String] = [:]
    @Published var moduleBackgroundColors: [String: String] = [:]
    @Published var userAppearancePresets: [InraAppearancePreset] = InraAppearancePresetStore.loadUserPresets()
    @Published private(set) var trainingLoadFormDisplay: TrainingLoadFormDisplay = TrainingLoadFormDisplay.current
    @Published private(set) var trainingAnalysisEnabled: Bool = UserDefaults.standard.bool(forKey: "inra.training_load_analysis_enabled.v1")
    @Published private(set) var zoneSettings: WorkoutZoneSettings? = nil
    @Published private(set) var isSyncing = false
    @Published private(set) var syncMessage = "尚未同步 iGPSPORT"
    @Published private(set) var signInError: String?
    @Published private(set) var hasIGPSPORTCredentials = false
    @Published private(set) var accountLabel = ""
    @Published private(set) var storeError: String?
    @Published private(set) var isWritingBack = false
    @Published private(set) var writebackRideID: Int64?
    @Published private(set) var writebackMessage = ""
    @Published private(set) var workoutRPEs: [String: Int] = WorkoutRPEStore.load()

    private let db: RideDatabase?
    private let healthService = HealthSummaryService()
    private let healthSyncService = HealthKitSyncService()
    private let healthWriter = HealthKitWriter()
    private var bootstrapped = false
    private var isRefreshingHealth = false
    private var lastActivityHistoryAttemptAt: Date?
    private var isPerformingFullRefresh = false
    private var lastAutomaticRefreshAt: Date?
    private static let visibleTabsKey = "inra.visible_tabs.v1"
    private static let coachTabSeededKey = "inra.coach_tab_seeded.v1"
    private static let zoneSettingsKey = "inra.igpsport.zone_settings.v1"
    static let moduleColorsKey = "inra.summary_module_colors.v1"
    static let moduleBackgroundColorsKey = "inra.summary_module_background_colors.v1"
    private static let activityShowRecentKey = "inra.activity.show_recent.v1"
    private static let activityRecentCountKey = "inra.activity.recent_count.v1"
    private static let activitySportPreviewCountKey = "inra.activity.sport_preview_count.v1"
    private static let activityShowTypesKey = "inra.activity.show_types.v1"
    private static let activityPreviewMetricsKey = "inra.activity.preview_metrics.v1"
    private static let activityPreviewMetricsBySportKey = "inra.activity.preview_metrics_by_sport.v1"
    private static let activitySportsKey = "inra.activity.enabled_sports.v1"

    init() {
        var opened: RideDatabase?
        var failure: String?
        do {
            opened = try RideDatabase()
        } catch {
            failure = error.localizedDescription
        }
        self.db = opened
        self.storeError = failure
        if let saved = IGPSPORTCredentialsStore.load() {
            self.hasIGPSPORTCredentials = true
            self.accountLabel = saved.username
        }

        let defaults = UserDefaults.standard
        let savedTabs = defaults.stringArray(forKey: Self.visibleTabsKey) ?? []
        var candidateTabs = savedTabs.compactMap(InraTab.init(rawValue:))
        if !defaults.bool(forKey: Self.coachTabSeededKey) {
            if candidateTabs.isEmpty {
                candidateTabs = InraTab.allCases
            } else if !candidateTabs.contains(.coach) {
                candidateTabs.append(.coach)
            }
            defaults.set(true, forKey: Self.coachTabSeededKey)
        }
        let restored = Self.normalizedTabs(candidateTabs)
        self.visibleTabs = restored
        self.selectedTab = restored.first ?? .today
        if restored.map(\.rawValue) != savedTabs {
            defaults.set(restored.map(\.rawValue), forKey: Self.visibleTabsKey)
        }

        if let value = defaults.object(forKey: Self.activityShowRecentKey) as? Bool {
            self.activityShowRecent = value
        }
        if let value = defaults.object(forKey: Self.activityShowTypesKey) as? Bool {
            self.activityShowTypes = value
        }
        if defaults.object(forKey: Self.activityRecentCountKey) != nil {
            self.activityRecentCount = min(max(defaults.integer(forKey: Self.activityRecentCountKey), 1), 7)
        }
        if defaults.object(forKey: Self.activitySportPreviewCountKey) != nil {
            self.activitySportPreviewCount = min(max(defaults.integer(forKey: Self.activitySportPreviewCountKey), 1), 7)
        }
        if let saved = defaults.stringArray(forKey: Self.activityPreviewMetricsKey) {
            var seen = Set<ActivityPreviewMetric>()
            let parsed = saved.compactMap(ActivityPreviewMetric.init(rawValue:)).filter { seen.insert($0).inserted }
            if !parsed.isEmpty { self.activityPreviewMetrics = parsed }
        }
        if let data = defaults.data(forKey: Self.activityPreviewMetricsBySportKey),
           let saved = try? JSONDecoder().decode([String: [String]].self, from: data) {
            self.activityPreviewMetricsBySport = saved.reduce(into: [String: [ActivityPreviewMetric]]()) { result, pair in
                let parsed = pair.value.compactMap(ActivityPreviewMetric.init(rawValue:))
                if !parsed.isEmpty { result[pair.key] = parsed }
            }
        }
        if let savedSports = defaults.stringArray(forKey: Self.activitySportsKey) {
            var seen = Set<String>()
            self.activityEnabledSportIDs = savedSports.filter {
                ActivitySportCatalog.sport(id: $0) != nil && seen.insert($0).inserted
            }
        }

        if let data = UserDefaults.standard.data(forKey: Self.zoneSettingsKey),
           let savedZones = try? JSONDecoder().decode(WorkoutZoneSettings.self, from: data) {
            self.zoneSettings = savedZones
        }
        if let data = UserDefaults.standard.data(forKey: Self.moduleColorsKey),
           let savedColors = try? JSONDecoder().decode([String: String].self, from: data) {
            self.moduleColors = savedColors.reduce(into: [:]) { result, pair in
                if let normalized = pair.value.inraNormalizedHex {
                    result[pair.key] = normalized
                }
            }
        }
        if let data = UserDefaults.standard.data(forKey: Self.moduleBackgroundColorsKey),
           let savedColors = try? JSONDecoder().decode([String: String].self, from: data) {
            self.moduleBackgroundColors = savedColors.reduce(into: [:]) { result, pair in
                if let normalized = pair.value.inraNormalizedHex {
                    result[pair.key] = normalized
                }
            }
        }

        if let cache = HealthSnapshotCacheStore.load() {
            self.health = cache.snapshot
            self.healthUpdatedAt = cache.updatedAt
            self.healthIsShowingCachedSnapshot = true
            self.healthStatus = "上次快照 · \(Self.snapshotTimestamp(cache.updatedAt))"
        }
        if let cache = HealthWorkoutHistoryCacheStore.load() {
            self.activityHistoryWorkouts = cache.workouts
            self.activityHistoryUpdatedAt = cache.updatedAt
            self.activityHistoryStatus = "上次完整历史 · \(cache.workouts.count) 条 · \(Self.snapshotTimestamp(cache.updatedAt))"
        }
    }

    // MARK: Lifecycle

    func bootstrap() async {
        guard !bootstrapped else { return }
        bootstrapped = true

        if let db {
            do {
                rides = try db.fetchRideSummaries()
            } catch {
                storeError = error.localizedDescription
            }
        }
        // Show the locally persisted dashboard immediately. The fresh HealthKit
        // read and network sync below can take seconds, and must not leave the
        // first screen empty while they are in flight.
        rebuildRecoveryState()
        lastAutomaticRefreshAt = Date()
        await performFullRefresh()
    }

    func refreshAll() async {
        lastAutomaticRefreshAt = Date()
        await performFullRefresh()
    }

    /// Called when the app returns to the foreground. A short throttle avoids
    /// double work for transient inactive/active transitions (e.g. Control
    /// Center), while every real re-open refreshes Health and connected rides.
    func refreshOnAppActivation() async {
        guard bootstrapped, !isPerformingFullRefresh else { return }
        let now = Date()
        if let lastAutomaticRefreshAt,
           now.timeIntervalSince(lastAutomaticRefreshAt) < 15 {
            return
        }
        lastAutomaticRefreshAt = now
        await performFullRefresh()
    }

    private func performFullRefresh() async {
        guard !isPerformingFullRefresh else { return }
        isPerformingFullRefresh = true
        defer { isPerformingFullRefresh = false }
        await refreshHealth(requestAuth: true)
        if hasIGPSPORTCredentials {
            await syncNow()
        }
    }

    // MARK: Health

    func refreshHealth(requestAuth: Bool) async {
        guard !isRefreshingHealth else { return }
        isRefreshingHealth = true
        defer { isRefreshingHealth = false }

        if requestAuth {
            healthStatus = "正在请求 Apple 健康授权…"
            do {
                try await healthService.requestAuthorization()
            } catch {
                healthStatus = "HealthKit 授权失败：\(error.localizedDescription)"
                return
            }
        }
        healthStatus = "正在读取 Apple 健康…"
        do {
            let fresh = try await healthService.readSnapshot()
            let now = Date()
            if fresh.hasAnyValue {
                let merged = fresh.fillingMissing(from: health, cachedAt: healthUpdatedAt, now: now)
                health = merged
                let usedCachedValues = merged != fresh
                healthUpdatedAt = now
                healthIsShowingCachedSnapshot = usedCachedValues
                HealthSnapshotCacheStore.save(merged, updatedAt: now)
                healthStatus = usedCachedValues
                    ? "已更新部分数据 · 其余来自上次快照"
                    : "已更新 \(now.formatted(date: .omitted, time: .shortened))"
            } else if health.hasAnyValue {
                healthIsShowingCachedSnapshot = true
                let timestamp = healthUpdatedAt.map(Self.snapshotTimestamp) ?? "上次"
                healthStatus = "Apple 健康尚未更新 · 显示上次快照（\(timestamp)）"
            } else {
                healthIsShowingCachedSnapshot = false
                healthStatus = "Apple 健康暂无新数据"
            }
        } catch {
            if health.hasAnyValue {
                healthIsShowingCachedSnapshot = true
                let timestamp = healthUpdatedAt.map(Self.snapshotTimestamp) ?? "上次"
                healthStatus = "读取失败 · 显示上次快照（\(timestamp)）：\(error.localizedDescription)"
            } else {
                healthStatus = "读取失败：\(error.localizedDescription)"
            }
        }
        await syncHealthHistory()
        rebuildRecoveryState()
    }

    /// Loads all Apple Health workouts on demand for the sport history pages.
    /// The normal 42-day `health.recentWorkouts` snapshot stays untouched so
    /// load and readiness calculations keep their original time window.
    func refreshActivityHistory(force: Bool = false) async {
        guard !isRefreshingActivityHistory else { return }
        let attemptAt = Date()
        if !force, let previous = lastActivityHistoryAttemptAt,
           attemptAt.timeIntervalSince(previous) < 300 {
            return
        }
        lastActivityHistoryAttemptAt = attemptAt
        isRefreshingActivityHistory = true
        defer { isRefreshingActivityHistory = false }
        activityHistoryStatus = activityHistoryWorkouts.isEmpty
            ? "正在读取全部 Apple 健康训练…"
            : "正在更新全部 Apple 健康训练…"
        do {
            let fresh = try await healthService.readAllActivityHistoryWorkouts()
            if fresh.isEmpty, !activityHistoryWorkouts.isEmpty {
                activityHistoryStatus = "Apple 健康未返回新记录 · 继续显示上次完整历史"
                return
            }
            let finishedAt = Date()
            activityHistoryWorkouts = fresh
            activityHistoryUpdatedAt = finishedAt
            lastActivityHistoryAttemptAt = finishedAt
            HealthWorkoutHistoryCacheStore.save(fresh, updatedAt: finishedAt)
            activityHistoryStatus = "已更新全部历史 · \(fresh.count) 条"
        } catch {
            if activityHistoryWorkouts.isEmpty {
                activityHistoryStatus = "读取完整历史失败：\(error.localizedDescription)"
            } else {
                let timestamp = activityHistoryUpdatedAt.map(Self.snapshotTimestamp) ?? "上次"
                activityHistoryStatus = "读取失败 · 显示上次完整历史（\(timestamp)）：\(error.localizedDescription)"
            }
        }
    }

    private func syncHealthHistory() async {
        guard let db else { return }
        healthHistoryStatus = "正在回补最近 90 天健康历史…"
        do {
            let summary = try await healthSyncService.sync(database: db)
            var text = "已缓存 HRV \(summary.hrvCount) 条 · 静息心率 \(summary.restingHeartRateCount) 条 · 睡眠 \(summary.sleepCount) 段"
            if let warning = summary.warning, !warning.isEmpty {
                text += " · \(warning)"
            }
            healthHistoryStatus = text
        } catch {
            healthHistoryStatus = "健康历史同步失败：\(error.localizedDescription)"
        }
    }

    func saveCheckIn(energy: Int, fatigue: Int, soreness: Int, stress: Int) {
        guard let db else { return }
        let checkIn = DailyCheckIn(
            dateKey: InraFormat.dayKey(Date()),
            energy: min(max(energy, 1), 5),
            fatigue: min(max(fatigue, 1), 5),
            soreness: min(max(soreness, 1), 5),
            stress: min(max(stress, 1), 5),
            updatedAt: Date()
        )
        do {
            try db.saveCheckIn(checkIn)
            todayCheckIn = checkIn
            rebuildRecoveryState()
        } catch {
            storeError = error.localizedDescription
        }
    }

    func setWorkoutRPE(_ rpe: Int?, for workoutID: UUID) {
        setWorkoutRPE(rpe, forKey: workoutID.uuidString)
    }

    func setWorkoutRPE(_ rpe: Int?, forRideID rideID: Int64) {
        setWorkoutRPE(rpe, forKey: WorkoutRPEStore.rideKey(rideID))
    }

    func setWorkoutRPE(_ rpe: Int?, forKey key: String) {
        var updated = workoutRPEs
        if let rpe, (1...10).contains(rpe) {
            updated[key] = rpe
        } else {
            updated.removeValue(forKey: key)
        }
        workoutRPEs = updated
        WorkoutRPEStore.save(updated)
    }

    private func rebuildRecoveryState(now: Date = Date()) {
        guard let db else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -95, to: today)
            ?? today.addingTimeInterval(-95 * 86_400)

        do {
            let checkIn = try db.fetchCheckIn(dateKey: InraFormat.dayKey(now))
            todayCheckIn = checkIn
            let hrv = try db.fetchHealthSamples(kind: "hrv_sdnn", from: start, to: now)
            let rhr = try db.fetchHealthSamples(kind: "resting_heart_rate", from: start, to: now)
            let sleep = try db.fetchHealthSamples(kind: "sleep_analysis", from: start, to: now)
            let previousRecovery = recovery
            var nextRecovery = RecoveryEngine.assess(
                hrvSamples: hrv,
                rhrSamples: rhr,
                sleepSamples: sleep,
                rides: rides,
                checkIn: checkIn,
                stepsToday: health.stepsToday,
                hourlySteps: health.hourlySteps ?? [],
                now: now
            )
            // The battery is a continuous state, not a calendar-day value.
            // After 00:00 the latest sleep record still carries yesterday's
            // wake time. Keep today's chart anchored to the last trustworthy
            // value before midnight until a new morning reading exists.
            if nextRecovery.bodyBatteryCurrent == nil,
               let previous = previousRecovery.bodyBatteryCurrent {
                nextRecovery.bodyBatteryMorning = previousRecovery.bodyBatteryMorning
                nextRecovery.bodyBatteryCurrent = previous
                nextRecovery.batteryAwakeHours = previousRecovery.batteryAwakeHours
                nextRecovery.batterySteps = previousRecovery.batterySteps
                nextRecovery.batteryTodayTSS = previousRecovery.batteryTodayTSS
                nextRecovery.wakeTime = previousRecovery.wakeTime
                nextRecovery.lastNightSleepSeconds = previousRecovery.lastNightSleepSeconds
                nextRecovery.bodyBatteryMidnightAnchor = previousRecovery.bodyBatteryMidnightAnchor
                nextRecovery.bodyBatteryMidnightAnchorDay = previousRecovery.bodyBatteryMidnightAnchorDay
            }
            let hasWokenToday = nextRecovery.wakeTime.map { $0 >= today } ?? false
            if hasWokenToday {
                nextRecovery.bodyBatteryMidnightAnchor = nil
                nextRecovery.bodyBatteryMidnightAnchorDay = nil
                BodyBatteryContinuityStore.clearAnchor()
            } else {
                var anchor: Int?
                if let anchorDay = previousRecovery.bodyBatteryMidnightAnchorDay,
                   calendar.isDate(anchorDay, inSameDayAs: today) {
                    anchor = previousRecovery.bodyBatteryMidnightAnchor
                }
                if anchor == nil, previousRecovery.computedAt < today {
                    anchor = previousRecovery.bodyBatteryCurrent
                }
                if anchor == nil {
                    anchor = BodyBatteryContinuityStore.midnightAnchor(for: today, calendar: calendar)
                }
                if anchor == nil {
                    anchor = BodyBatteryContinuityStore.lastValue(before: today, calendar: calendar)
                }
                if anchor == nil {
                    anchor = nextRecovery.bodyBatteryCurrent
                }
                if let anchor {
                    nextRecovery.bodyBatteryMidnightAnchor = anchor
                    nextRecovery.bodyBatteryMidnightAnchorDay = today
                    let elapsed = max(0, now.timeIntervalSince(today) / 3600)
                    nextRecovery.bodyBatteryCurrent = max(
                        5,
                        Int((Double(anchor) - min(55, elapsed * 2.0)).rounded())
                    )
                    BodyBatteryContinuityStore.saveAnchor(anchor, day: today)
                }
            }
            if let current = nextRecovery.bodyBatteryCurrent {
                BodyBatteryContinuityStore.recordLast(value: current, at: now)
            }
            recovery = nextRecovery
            trendData = RecoveryEngine.trends(
                hrvSamples: hrv,
                rhrSamples: rhr,
                sleepSamples: sleep,
                now: now
            )
            sleepNights = SleepAnalysis.nights(samples: sleep, now: now)
        } catch {
            storeError = error.localizedDescription
        }
    }

    // MARK: iGPSPORT

    func signInIGPSPORT(username: String, password: String) async {
        guard !isSyncing else { return }
        let account = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !account.isEmpty, !password.isEmpty else {
            signInError = "请输入 iGPSPORT 账号和密码"
            return
        }

        isSyncing = true
        signInError = nil
        syncMessage = "正在登录 iGPSPORT…"
        defer { isSyncing = false }

        let client = IGPSPORTClient(username: account, password: password)
        do {
            try await client.login()
            try IGPSPORTCredentialsStore.save(IGPSPORTCredentials(username: account, password: password))
            hasIGPSPORTCredentials = true
            accountLabel = account
            await refreshZoneSettings(using: client)
        } catch {
            let message = Self.describe(error)
            signInError = message
            syncMessage = "登录失败：\(message)"
            return
        }

        do {
            try await importNewActivities(using: client)
        } catch {
            syncMessage = "已登录，但同步失败：\(Self.describe(error))"
        }
    }

    func syncNow() async {
        guard !isSyncing else { return }
        guard let credentials = IGPSPORTCredentialsStore.load() else {
            hasIGPSPORTCredentials = false
            syncMessage = "还没有连接 iGPSPORT"
            return
        }

        isSyncing = true
        signInError = nil
        syncMessage = "正在登录 iGPSPORT…"
        defer { isSyncing = false }

        let client = IGPSPORTClient(username: credentials.username, password: credentials.password)
        do {
            try await client.login()
            await refreshZoneSettings(using: client)
            try await importNewActivities(using: client)
        } catch {
            if Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled {
                syncMessage = "已暂停历史回补 · 已保存 \(rides.filter { $0.source == "igpsport" }.count) 条 iGPSPORT 骑行，可再次同步继续"
            } else {
                syncMessage = "同步失败：\(Self.describe(error))"
            }
        }
    }

    func signOutIGPSPORT() {
        IGPSPORTCredentialsStore.clear()
        hasIGPSPORTCredentials = false
        accountLabel = ""
        signInError = nil
        syncMessage = "已退出 iGPSPORT；本地已同步的骑行仍保留"
    }

    // MARK: Navigation bar

    // MARK: Appearance

    func setThemeColor(_ theme: InraThemeColor) {
        guard theme != themeColor else { return }
        InraThemeColor.persist(theme)
        themeColor = theme
    }

    func setColorMode(_ mode: InraColorMode) {
        guard mode != colorMode else { return }
        InraColorMode.persist(mode)
        colorMode = mode
    }

    func setAppearanceMode(_ mode: InraAppearanceMode) {
        guard mode != appearanceMode else { return }
        InraAppearanceMode.persist(mode)
        appearanceMode = mode
    }

    func setGlowTheme(_ theme: InraGlowTheme) {
        guard theme != glowTheme else { return }
        InraGlowTheme.persist(theme)
        glowTheme = theme
    }

    func setGlowIntensity(_ intensity: Double) {
        let clamped = min(max(intensity, 0.30), 1.0)
        guard abs(clamped - glowIntensity) > 0.0001 else { return }
        InraGlowTheme.persistIntensity(clamped)
        glowIntensity = clamped
    }

    func setGlowMotionEnabled(_ enabled: Bool) {
        guard enabled != glowMotionEnabled else { return }
        InraGlowTheme.persistMotion(enabled)
        glowMotionEnabled = enabled
    }

    func customModuleColor(for kind: SummaryModuleKind) -> Color? {
        guard let hex = moduleColors[kind.rawValue],
              let uiColor = UIColor(inraHex: hex) else { return nil }
        return Color(uiColor: uiColor)
    }

    func moduleColorHex(for kind: SummaryModuleKind) -> String? {
        moduleColors[kind.rawValue]
    }

    func setModuleColor(_ hex: String?, for kind: SummaryModuleKind) {
        var updated = moduleColors
        if let hex, let normalized = hex.inraNormalizedHex {
            updated[kind.rawValue] = normalized
        } else {
            updated.removeValue(forKey: kind.rawValue)
        }
        guard updated != moduleColors else { return }
        moduleColors = updated
        if let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: Self.moduleColorsKey)
        }
    }

    func customModuleBackground(for kind: SummaryModuleKind) -> Color? {
        guard let hex = moduleBackgroundColors[kind.rawValue],
              let uiColor = UIColor(inraHex: hex) else { return nil }
        return Color(uiColor: uiColor)
    }

    func moduleBackgroundHex(for kind: SummaryModuleKind) -> String? {
        moduleBackgroundColors[kind.rawValue]
    }

    func setModuleBackgroundColor(_ hex: String?, for kind: SummaryModuleKind) {
        var updated = moduleBackgroundColors
        if let hex, let normalized = hex.inraNormalizedHex {
            updated[kind.rawValue] = normalized
        } else {
            updated.removeValue(forKey: kind.rawValue)
        }
        guard updated != moduleBackgroundColors else { return }
        moduleBackgroundColors = updated
        if let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: Self.moduleBackgroundColorsKey)
        }
    }

    func setAllModuleColors(_ hex: String?) {
        if let hex, let normalized = hex.inraNormalizedHex {
            moduleColors = Dictionary(
                uniqueKeysWithValues: SummaryModuleKind.allCases.map { ($0.rawValue, normalized) }
            )
            if let data = try? JSONEncoder().encode(moduleColors) {
                UserDefaults.standard.set(data, forKey: Self.moduleColorsKey)
            }
        } else {
            moduleColors = [:]
            UserDefaults.standard.removeObject(forKey: Self.moduleColorsKey)
        }
    }

    func setAllModuleBackgroundColors(_ hex: String?) {
        if let hex, let normalized = hex.inraNormalizedHex {
            moduleBackgroundColors = Dictionary(
                uniqueKeysWithValues: SummaryModuleKind.allCases.map { ($0.rawValue, normalized) }
            )
            if let data = try? JSONEncoder().encode(moduleBackgroundColors) {
                UserDefaults.standard.set(data, forKey: Self.moduleBackgroundColorsKey)
            }
        } else {
            moduleBackgroundColors = [:]
            UserDefaults.standard.removeObject(forKey: Self.moduleBackgroundColorsKey)
        }
    }

    func resetModuleColors() {
        guard !moduleColors.isEmpty || !moduleBackgroundColors.isEmpty else { return }
        moduleColors = [:]
        moduleBackgroundColors = [:]
        UserDefaults.standard.removeObject(forKey: Self.moduleColorsKey)
        UserDefaults.standard.removeObject(forKey: Self.moduleBackgroundColorsKey)
    }

    func setTrainingLoadFormDisplay(_ display: TrainingLoadFormDisplay) {
        guard display != trainingLoadFormDisplay else { return }
        TrainingLoadFormDisplay.persist(display)
        trainingLoadFormDisplay = display
    }

    func setTrainingAnalysisEnabled(_ enabled: Bool) {
        guard enabled != trainingAnalysisEnabled else { return }
        UserDefaults.standard.set(enabled, forKey: "inra.training_load_analysis_enabled.v1")
        trainingAnalysisEnabled = enabled
    }

    func setTabVisible(_ tab: InraTab, visible: Bool) {
        guard !tab.isFixed else { return }
        var selection = Set(visibleTabs)
        if visible {
            selection.insert(tab)
        } else {
            selection.remove(tab)
        }
        let normalized = Self.normalizedTabs(Array(selection))
        guard normalized != visibleTabs else { return }
        visibleTabs = normalized
        UserDefaults.standard.set(normalized.map(\.rawValue), forKey: Self.visibleTabsKey)
        if !normalized.contains(selectedTab) {
            selectedTab = normalized.first ?? .today
        }
    }

    private static func normalizedTabs(_ tabs: [InraTab]) -> [InraTab] {
        var chosen = Set(tabs)
        chosen.insert(.profile)
        var ordered = InraTab.allCases.filter { chosen.contains($0) }
        if ordered.filter({ $0 != .profile }).isEmpty {
            ordered = [.today, .profile]
        }
        ordered.removeAll { $0 == .profile }
        ordered.append(.profile)
        return ordered
    }

    // MARK: Activity page customization

    func setActivityShowRecent(_ visible: Bool) {
        guard visible != activityShowRecent else { return }
        activityShowRecent = visible
        UserDefaults.standard.set(visible, forKey: Self.activityShowRecentKey)
    }

    func setActivityRecentCount(_ count: Int) {
        let clamped = min(max(count, 1), 7)
        guard clamped != activityRecentCount else { return }
        activityRecentCount = clamped
        UserDefaults.standard.set(clamped, forKey: Self.activityRecentCountKey)
    }

    func setActivitySportPreviewCount(_ count: Int) {
        let clamped = min(max(count, 1), 7)
        guard clamped != activitySportPreviewCount else { return }
        activitySportPreviewCount = clamped
        UserDefaults.standard.set(clamped, forKey: Self.activitySportPreviewCountKey)
    }

    func setActivityShowTypes(_ visible: Bool) {
        guard visible != activityShowTypes else { return }
        activityShowTypes = visible
        UserDefaults.standard.set(visible, forKey: Self.activityShowTypesKey)
    }

    func setActivityPreviewMetric(_ metric: ActivityPreviewMetric, enabled: Bool) {
        var updated = activityPreviewMetrics
        if enabled {
            if !updated.contains(metric) { updated.append(metric) }
        } else {
            updated.removeAll { $0 == metric }
        }
        guard !updated.isEmpty, updated != activityPreviewMetrics else { return }
        activityPreviewMetrics = updated
        UserDefaults.standard.set(updated.map(\.rawValue), forKey: Self.activityPreviewMetricsKey)
    }

    func supportedActivityPreviewMetrics(for sportID: String) -> [ActivityPreviewMetric] {
        if sportID == "cycling" || sportID == "indoorCycling" {
            return ActivityPreviewMetric.allCases
        }
        return [.duration, .heartRate, .calories]
    }

    func previewMetrics(for sportID: String) -> [ActivityPreviewMetric] {
        let supported = supportedActivityPreviewMetrics(for: sportID)
        let candidate = activityPreviewMetricsBySport[sportID] ?? activityPreviewMetrics
        let filtered = candidate.filter { supported.contains($0) }
        if !filtered.isEmpty { return filtered }
        let fallback = [ActivityPreviewMetric.duration, .heartRate, .calories].filter { supported.contains($0) }
        return fallback.isEmpty ? Array(supported.prefix(1)) : fallback
    }

    func setActivityPreviewMetric(_ metric: ActivityPreviewMetric, enabled: Bool, for sportID: String) {
        guard supportedActivityPreviewMetrics(for: sportID).contains(metric) else { return }
        var updated = previewMetrics(for: sportID)
        if enabled {
            if !updated.contains(metric) { updated.append(metric) }
        } else {
            updated.removeAll { $0 == metric }
        }
        guard !updated.isEmpty else { return }
        activityPreviewMetricsBySport[sportID] = updated
        if let data = try? JSONEncoder().encode(activityPreviewMetricsBySport.mapValues { $0.map(\.rawValue) }) {
            UserDefaults.standard.set(data, forKey: Self.activityPreviewMetricsBySportKey)
        }
    }

    func setActivitySportEnabled(_ id: String, enabled: Bool) {
        guard ActivitySportCatalog.sport(id: id) != nil else { return }
        var updated = activityEnabledSportIDs
        if enabled {
            guard !updated.contains(id) else { return }
            updated.append(id)
        } else {
            guard updated.contains(id) else { return }
            updated.removeAll { $0 == id }
        }
        activityEnabledSportIDs = updated
        UserDefaults.standard.set(updated, forKey: Self.activitySportsKey)
    }

    /// Long-press drag: moving down drops after the target, moving up drops
    /// before the target (the same feel as a native reorderable list).
    func moveActivitySport(id: String, before targetID: String) {
        guard id != targetID,
              let from = activityEnabledSportIDs.firstIndex(of: id),
              let to = activityEnabledSportIDs.firstIndex(of: targetID) else { return }
        var updated = activityEnabledSportIDs
        let moved = updated.remove(at: from)
        updated.insert(moved, at: to)
        guard updated != activityEnabledSportIDs else { return }
        activityEnabledSportIDs = updated
        UserDefaults.standard.set(updated, forKey: Self.activitySportsKey)
    }

    /// Single-pointer / VoiceOver alternative to dragging an enabled sport.
    @discardableResult
    func moveActivitySport(_ id: String, by offset: Int) -> Bool {
        guard offset != 0,
              let index = activityEnabledSportIDs.firstIndex(of: id) else { return false }
        let target = index + offset
        guard activityEnabledSportIDs.indices.contains(target) else { return false }
        var updated = activityEnabledSportIDs
        updated.swapAt(index, target)
        activityEnabledSportIDs = updated
        UserDefaults.standard.set(updated, forKey: Self.activitySportsKey)
        return true
    }

    // MARK: Summary dashboard layout

    func setSummaryModuleSize(_ kind: SummaryModuleKind, size: GridSize) {
        guard kind.allowedSizes.contains(size) else { return }
        guard let index = summaryLayout.firstIndex(where: { $0.kind == kind }) else { return }
        var updated = summaryLayout
        updated[index].size = size
        summaryLayout = updated
        SummaryLayoutStore.save(updated)
    }

    func moveSummaryModule(_ kind: SummaryModuleKind, by offset: Int) {
        guard let index = summaryLayout.firstIndex(where: { $0.kind == kind }) else { return }
        let target = index + offset
        guard summaryLayout.indices.contains(target) else { return }
        var updated = summaryLayout
        updated.swapAt(index, target)
        summaryLayout = updated
        SummaryLayoutStore.save(updated)
    }

    /// Drag-and-drop reorder in the summary grid.
    /// Moving down inserts after the target; moving up inserts before it.
    func moveSummaryModule(_ source: SummaryModuleKind, onto target: SummaryModuleKind) {
        guard source != target,
              let sourceIndex = summaryLayout.firstIndex(where: { $0.kind == source }),
              let targetIndex = summaryLayout.firstIndex(where: { $0.kind == target }) else { return }
        var updated = summaryLayout
        let moving = updated.remove(at: sourceIndex)
        guard let targetAfterRemoval = updated.firstIndex(where: { $0.kind == target }) else { return }
        let insertionIndex = sourceIndex < targetIndex ? targetAfterRemoval + 1 : targetAfterRemoval
        updated.insert(moving, at: min(max(insertionIndex, 0), updated.count))
        summaryLayout = updated
        SummaryLayoutStore.save(updated)
    }

    /// Live drag reorder across the visible modules. Hidden modules keep their
    /// slots in the overall layout.
    func reorderVisibleSummaryModules(_ orderedKinds: [SummaryModuleKind]) {
        let visibleKinds = summaryLayout.filter(\.visible).map(\.kind)
        guard orderedKinds.count == visibleKinds.count,
              Set(orderedKinds) == Set(visibleKinds),
              orderedKinds != visibleKinds else { return }
        let configs = Dictionary(uniqueKeysWithValues: summaryLayout.map { ($0.kind, $0) })
        var iterator = orderedKinds.makeIterator()
        var updated = summaryLayout
        for index in updated.indices where updated[index].visible {
            guard let next = iterator.next(), let config = configs[next] else { return }
            updated[index] = config
        }
        summaryLayout = updated
        SummaryLayoutStore.save(updated)
    }

    func setSummaryModuleVisible(_ kind: SummaryModuleKind, visible: Bool) {
        guard let index = summaryLayout.firstIndex(where: { $0.kind == kind }) else { return }
        var updated = summaryLayout
        updated[index].visible = visible
        if visible, !kind.allowedSizes.contains(updated[index].size) {
            updated[index].size = kind.defaultSize
        }
        summaryLayout = updated
        SummaryLayoutStore.save(updated)
    }

    func resetSummaryLayout() {
        let defaults = SummaryLayoutStore.defaultLayout
        summaryLayout = defaults
        SummaryLayoutStore.save(defaults)
    }

    private func importNewActivities(using client: IGPSPORTClient) async throws {
        guard let db else {
            throw RideDatabaseError.open(storeError ?? "数据仓库不可用")
        }

        // Refresh the published list on every exit path, including user
        // cancellation halfway through the backfill. Imported rides in the
        // database are the checkpoint: the next run skips them and continues
        // with the remaining pages.
        defer {
            rides = (try? db.fetchRideSummaries()) ?? rides
            rebuildRecoveryState()
        }

        syncMessage = "正在读取 iGPSPORT 历史目录 1/…"
        let firstPage = try await client.fetchActivities(pageNo: 1, pageSize: IGPSPORTActivityPaging.pageSize)
        let pageCount = IGPSPORTActivityPaging.pageCount(
            totalRows: firstPage.totalRows,
            pageSize: IGPSPORTActivityPaging.pageSize
        )
        var pages = [firstPage]
        if pageCount > 1 {
            for pageNo in 2...pageCount {
                try Task.checkCancellation()
                syncMessage = "正在读取 iGPSPORT 历史目录 \(pageNo)/\(pageCount)…"
                let nextPage = try await client.fetchActivities(
                    pageNo: pageNo,
                    pageSize: IGPSPORTActivityPaging.pageSize
                )
                guard !nextPage.rows.isEmpty else { break }
                pages.append(nextPage)
            }
        }

        // TEMP diagnostic: inspect the target account's exerciseType values
        // before finalizing the cycling filter. Import every missing row back
        // into the store so the classification can be re-applied afterwards.
        let allPageRows = IGPSPORTActivityPaging.distinctActivities(in: pages)
        let typeCounts = Dictionary(grouping: allPageRows, by: { $0.exerciseType ?? -1 })
        let diagnostic = typeCounts.keys.sorted().map { key in
            let rows = typeCounts[key] ?? []
            let km = rows.compactMap(\.distanceM).reduce(0, +) / 1000
            return "\(key)=\(rows.count)条/\(String(format: "%.1f", km))km"
        }.joined(separator: "；")
        let nonCycling: [IGPSPORTActivity] = []
        let excludedCount = 0
        let existing = Set(rides.map(\.sourceRideId))
        let pending = IGPSPORTActivityPaging.pendingAllActivities(in: pages, excluding: existing)
        guard !pending.isEmpty else {
            let igpsportCount = rides.filter { $0.source == "igpsport" }.count
            let excludedText = excludedCount > 0 ? " · 已排除 \(excludedCount) 条非骑行" : ""
            syncMessage = "已是最新 · 本地 \(igpsportCount) 条 iGPSPORT 骑行\(excludedText) · 类型诊断 \(diagnostic)"
            await autoWriteBackRecentRides()
            return
        }

        let batch = pending
        var failures: [String] = []
        var importedIDs: [Int64] = []
        var importedCount = 0
        for (index, activity) in batch.enumerated() {
            try Task.checkCancellation()
            syncMessage = "正在回补全部历史 \(index + 1)/\(batch.count) · 已导入 \(importedCount) 条 · \(activity.title)"
            do {
                let detail = try await client.fetchActivityDetail(rideId: activity.rideId)
                guard let fitURL = detail.fitURL else { throw IGPSPORTError.missingFit }
                let fitData = try await client.downloadFit(from: fitURL)
                let parsed = try FITParser.parse(fitData)
                let filename = try db.storeRawFit(fitData, rideId: activity.rideId)
                let hash = SHA256.hash(data: fitData).map { String(format: "%02x", $0) }.joined()
                let title = (detail.title?.isEmpty == false ? detail.title! : activity.title)
                let savedRide = try db.insertParsedRide(
                    source: "igpsport",
                    sourceRideId: activity.rideId,
                    title: title,
                    parsed: parsed,
                    rawFilename: filename,
                    rawSHA256: hash
                )
                importedIDs.append(savedRide.id)
                importedCount += 1
                if importedCount % 5 == 0 {
                    rides = (try? db.fetchRideSummaries()) ?? rides
                }
            } catch {
                failures.append("\(activity.rideId): \(Self.describe(error))")
            }
        }

        rides = (try? db.fetchRideSummaries()) ?? rides
        await autoWriteBackRecentRides(importedIDs: importedIDs)
        let failureText = failures.isEmpty ? "" : " · \(failures.count) 条失败（\(failures[0])）"
        let remaining = max(0, batch.count - importedCount)
        let igpsportCount = rides.filter { $0.source == "igpsport" }.count
        if remaining > 0 {
            let excludedText = excludedCount > 0 ? " · 排除 \(excludedCount) 条非骑行" : ""
            syncMessage = "本次回补 \(importedCount) 条\(failureText) · 仍有 \(remaining) 条失败，可再次同步补齐\(excludedText) · 本地 iGPSPORT \(igpsportCount) 条"
        } else {
            let excludedText = excludedCount > 0 ? " · 已排除 \(excludedCount) 条非骑行" : ""
            syncMessage = "全部历史同步完成\(failureText) · 共 \(igpsportCount) 条 iGPSPORT 骑行\(excludedText) · 类型诊断 \(diagnostic)"
        }
    }

    // MARK: Local detail

    func rideDetail(id: Int64) -> RideDetail? {
        guard let db else { return nil }
        do {
            return try db.fetchRideDetail(id: id)
        } catch {
            storeError = error.localizedDescription
            return nil
        }
    }

    func rawFileURL(for ride: RideSummary) -> URL? {
        guard let db, let filename = ride.rawRelativePath else { return nil }
        return try? db.rawFileURL(forFilename: filename)
    }

    /// Imports a FIT export from another service (Garmin, COROS, Magene, …)
    /// without touching the iGPSPORT sync path. The content hash makes a
    /// re-import of the same file a no-op, and the original bytes are stored
    /// unchanged so every outbound bridge can forward the same full activity.
    func importExternalFit(from url: URL, sourceLabel: String) throws -> (ride: RideSummary, isNew: Bool) {
        guard url.pathExtension.lowercased() == "fit" else {
            throw ExternalFitImportError.unsupportedFile
        }
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        let source = "file-\(sourceLabel.lowercased())"
        let sourceRideID = "fit-\(hash.prefix(32))"
        if let existing = rides.first(where: { $0.source == source && $0.sourceRideId == sourceRideID }) {
            return (existing, false)
        }
        guard let db else {
            throw ExternalFitImportError.storeUnavailable(storeError ?? "数据仓库不可用")
        }
        let parsed = try FITParser.parse(data)
        let rawFilename = try db.storeRawFit(data, rideId: sourceRideID, source: source)
        let title = url.deletingPathExtension().lastPathComponent
        let saved = try db.insertParsedRide(
            source: source,
            sourceRideId: sourceRideID,
            title: title.isEmpty ? "\(sourceLabel) 导入的骑行" : title,
            parsed: parsed,
            rawFilename: rawFilename,
            rawSHA256: hash
        )
        rides = (try? db.fetchRideSummaries()) ?? rides
        rebuildRecoveryState()
        return (saved, true)
    }

    // MARK: Apple Health writeback

    /// Writes one ride to Apple Health as a single workout with every writable
    /// sample attached. The local UUID mapping makes a second tap a no-op.
    /// With `replacingExisting`, the old Inra workout and its samples are
    /// removed first so a corrected write does not leave duplicates behind.
    func writeRideToHealthKit(id: Int64, replacingExisting: Bool = false) async {
        guard !isWritingBack else { return }
        guard let detail = rideDetail(id: id) else {
            writebackRideID = id
            writebackMessage = "找不到这条骑行的本地数据。"
            return
        }
        if !replacingExisting && (detail.summary.hkWorkoutUUID != nil || detail.summary.writebackStatus == "written") {
            writebackRideID = id
            writebackMessage = "这次骑行已经写入过 Apple 健康，不会重复写入。"
            return
        }

        writebackRideID = id
        isWritingBack = true
        defer { isWritingBack = false }

        do {
            if replacingExisting {
                writebackMessage = "正在移除旧的 Apple 健康记录…"
                if let uuidString = detail.summary.hkWorkoutUUID, let uuid = UUID(uuidString: uuidString) {
                    try await healthWriter.deleteWorkout(uuid: uuid)
                }
                if let db {
                    try db.setWriteback(id: id, status: "pending", workoutUUID: nil, error: nil)
                    rides = try db.fetchRideSummaries()
                }
            }

            let pauseInfo = loadPauseInfo(from: detail)
            let zones = await ensureZoneSettings()
            let zonePreferences = RideZonePreferences.load()
            let writebackZones = zones.map { base -> WorkoutZoneSettings in
                guard base.hasPowerZones else { return base }
                let power = RideZoneResolver.boundaries(
                    for: .power,
                    preferences: zonePreferences,
                    ride: detail.summary,
                    restingHeartRate: health.restingHeartRate?.value,
                    zoneSettings: base
                )
                return WorkoutZoneSettings(
                    heartRateBoundaries: base.heartRateBoundaries,
                    powerBoundaries: power,
                    ftp: base.ftp
                )
            }

            writebackMessage = "正在把这次骑行写回 Apple 健康…"
            let outcome = try await healthWriter.write(
                detail,
                pauses: pauseInfo.pauses,
                timerStartAt: pauseInfo.timerStartAt,
                zoneSettings: writebackZones
            )
            let warningText = outcome.warnings.isEmpty ? nil : outcome.warnings.joined(separator: "；")
            if let db {
                do {
                    try db.setWriteback(
                        id: id,
                        status: "written",
                        workoutUUID: outcome.workoutUUID.uuidString,
                        error: warningText
                    )
                    rides = try db.fetchRideSummaries()
                } catch {
                    writebackMessage = "已写入 Apple 健康，但本地映射保存失败：\(error.localizedDescription)"
                    return
                }
            }
            var message = (replacingExisting ? "已重新写入" : "已写入") + " Apple 健康 · \(outcome.samplesWritten) 条样本"
            if outcome.routeSaved { message += " · 路线已保存" }
            var zoneLabels: [String] = []
            if outcome.heartRateZonesWritten { zoneLabels.append("心率区间") }
            if outcome.powerZonesWritten { zoneLabels.append("功率区间") }
            if !zoneLabels.isEmpty { message += " · " + zoneLabels.joined(separator: "/") + "已写入" }
            if let warningText { message += " · \(warningText)" }
            writebackMessage = message
        } catch {
            let message = Self.describe(error)
            if let db {
                do {
                    try db.setWriteback(id: id, status: "failed", workoutUUID: nil, error: message)
                    rides = try db.fetchRideSummaries()
                } catch {
                    storeError = error.localizedDescription
                }
            }
            writebackMessage = "写入失败：\(message)"
        }
    }

    /// After the iGPSPORT sync imports a ride, write it to Apple Health without
    /// waiting for a manual tap. Only recent rides are swept so a first login
    /// with a long history does not flood Apple Health with old workouts.
    private func autoWriteBackRecentRides(importedIDs: [Int64] = []) async {
        let now = Date()
        let recentCutoff = now.addingTimeInterval(-48 * 3600)
        let importedSet = Set(importedIDs)
        let candidates = rides.filter { ride in
            guard ride.hkWorkoutUUID == nil,
                  ride.writebackStatus != "written",
                  let start = ride.startAt,
                  start >= recentCutoff,
                  start <= now.addingTimeInterval(300) else { return false }
            return importedSet.contains(ride.id) || start >= recentCutoff
        }
        .sorted { ($0.startAt ?? .distantPast) > ($1.startAt ?? .distantPast) }
        for ride in candidates.prefix(3) {
            guard !isWritingBack else { break }
            await writeRideToHealthKit(id: ride.id)
        }
    }

    private func loadPauseInfo(from detail: RideDetail) -> (pauses: [RidePauseInterval], timerStartAt: Date?) {
        guard let db,
              let filename = detail.summary.rawRelativePath,
              let url = try? db.rawFileURL(forFilename: filename),
              let data = try? Data(contentsOf: url),
              let parsed = try? FITParser.parse(data) else {
            return ([], nil)
        }
        return (parsed.pauses, parsed.timerStartAt)
    }

    private func refreshZoneSettings(using client: IGPSPORTClient) async {
        do {
            let settings = try await client.fetchZoneSettings()
            zoneSettings = settings
            if let data = try? JSONEncoder().encode(settings) {
                UserDefaults.standard.set(data, forKey: Self.zoneSettingsKey)
            }
        } catch {
            // Zone configuration is supplementary: never fail a ride sync for it.
        }
    }

    private func ensureZoneSettings() async -> WorkoutZoneSettings? {
        if let zoneSettings { return zoneSettings }
        guard let credentials = IGPSPORTCredentialsStore.load() else { return nil }
        let client = IGPSPORTClient(username: credentials.username, password: credentials.password)
        do {
            try await client.login()
            let settings = try await client.fetchZoneSettings()
            zoneSettings = settings
            if let data = try? JSONEncoder().encode(settings) {
                UserDefaults.standard.set(data, forKey: Self.zoneSettingsKey)
            }
            return settings
        } catch {
            return nil
        }
    }

    private static func describe(_ error: Error) -> String {
        if let localized = error as? LocalizedError, let message = localized.errorDescription {
            return message
        }
        return error.localizedDescription
    }

    static func snapshotTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = .current
        formatter.dateFormat = Calendar.current.isDateInToday(date) ? "HH:mm" : "M月d日 HH:mm"
        return formatter.string(from: date)
    }
}

/// Small persisted bridge for the minutes after midnight, before recovery
/// records a new wake/morning value. The recovery assessment itself is rebuilt
/// from health data, so these two values need their own tiny store.
private enum BodyBatteryContinuityStore {
    private static let anchorValueKey = "inra.body_battery.continuity.v1.anchor.value"
    private static let anchorDayKey = "inra.body_battery.continuity.v1.anchor.day"
    private static let lastValueKey = "inra.body_battery.continuity.v1.last.value"
    private static let lastAtKey = "inra.body_battery.continuity.v1.last.at"

    static func midnightAnchor(for day: Date, calendar: Calendar = .current) -> Int? {
        let defaults = UserDefaults.standard
        guard let storedDay = defaults.object(forKey: anchorDayKey) as? Date,
              calendar.isDate(storedDay, inSameDayAs: day),
              let value = defaults.object(forKey: anchorValueKey) as? Int else { return nil }
        return value
    }

    static func lastValue(before day: Date, calendar: Calendar = .current) -> Int? {
        let defaults = UserDefaults.standard
        guard let lastAt = defaults.object(forKey: lastAtKey) as? Date,
              let value = defaults.object(forKey: lastValueKey) as? Int,
              lastAt < day,
              let previousDay = calendar.date(byAdding: .day, value: -1, to: day),
              calendar.isDate(lastAt, inSameDayAs: previousDay) else { return nil }
        return value
    }

    static func saveAnchor(_ value: Int, day: Date) {
        UserDefaults.standard.set(value, forKey: anchorValueKey)
        UserDefaults.standard.set(day, forKey: anchorDayKey)
    }

    static func clearAnchor() {
        UserDefaults.standard.removeObject(forKey: anchorValueKey)
        UserDefaults.standard.removeObject(forKey: anchorDayKey)
    }

    static func recordLast(value: Int, at date: Date) {
        UserDefaults.standard.set(value, forKey: lastValueKey)
        UserDefaults.standard.set(date, forKey: lastAtKey)
    }
}
