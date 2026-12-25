import Foundation

@main
struct ActivityHistoryTests {
    static func main() {
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if !condition() {
                print("FAILED: \(message)")
                exit(1)
            }
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }

        // Month grouping is calendar-driven (not UTC-only in production), newest
        // first, and keeps every individual record inside its month.
        let newest = ActivityHistorySample(id: "d2", start: date(2026, 12, 25, 10), durationSec: 3_600, distanceM: 30_000, calories: 700)
        let older = ActivityHistorySample(id: "d1", start: date(2026, 12, 1, 8), durationSec: 1_800, distanceM: 15_000, calories: 300)
        let november = ActivityHistorySample(id: "n1", start: date(2026, 11, 30, 23), durationSec: 5_400, distanceM: 50_000, calories: nil)
        let lastYear = ActivityHistorySample(id: "y1", start: date(2025, 12, 31, 23), durationSec: 600, distanceM: nil, calories: 120)
        let months = ActivityHistoryMonthGrouping.months(from: [older, newest, november, lastYear], calendar: calendar)

        check(months.count == 3, "three month groups")
        check(months.map(\.id) == [202612, 202611, 202512], "newest year/month first")
        check(months[0].count == 2, "two December 2026 sessions")
        check(months[0].samples.map(\.id) == ["d2", "d1"], "newest session first within month")
        check(months[0].totalDurationSec == 5_400, "month duration total")
        check(months[0].totalDistanceM == 45_000, "month distance total")
        check(months[0].totalCalories == 1_000, "month calorie total")
        check(months[1].id == 202611, "same December date in prior year is separate")
        check(months[1].samples.count == 1, "November contains only its session")
        check(months[2].totalDistanceM == nil, "no distance stays unavailable instead of zero")

let totals = ActivityHistoryTotals(samples: months.flatMap(\.samples))
check(totals.count == 4, "all-history count")
check(totals.durationSec == 11_400, "all-history duration")
check(totals.distanceM == 95_000, "all-history distance")
check(totals.calories == 1_120, "all-history calories")

// History lookup: year + multi-month + indoor/outdoor + title query are pure
// filters on stored records. Filtered totals and month groups must only see
// matching records. This models the user's "June or July 2024, maybe named
// 香山探路" lookup without touching the underlying history.
let june24 = ActivityHistorySample(id: "jun24", start: date(2024, 6, 15), durationSec: 3_600, distanceM: 47_000, calories: 1_100)
let july24 = ActivityHistorySample(id: "jul24", start: date(2024, 7, 20), durationSec: 2_400, distanceM: 25_000, calories: 600)
let july24b = ActivityHistorySample(id: "jul24b", start: date(2024, 7, 2), durationSec: 1_800, distanceM: 18_000, calories: 450)
func filterRecord(_ sample: ActivityHistorySample, title: String, indoor: Bool? = false) -> ActivityHistoryFilterRecord {
    ActivityHistoryFilterRecord(sample: sample, title: title, isIndoorRide: indoor)
}
let filterRecords = [
    filterRecord(newest, title: "户外骑行", indoor: false),
    filterRecord(older, title: "室内骑行", indoor: true),
    filterRecord(november, title: "香山探路", indoor: false),
    filterRecord(lastYear, title: "夜骑", indoor: false),
    filterRecord(june24, title: "香山探路", indoor: false),
    filterRecord(july24, title: "室内骑行", indoor: true),
    filterRecord(july24b, title: "夜骑", indoor: false),
]
check(ActivityHistoryFiltering.availableYears(from: filterRecords, calendar: calendar) == [2026, 2025, 2024], "available years are newest first")

var historyFilter = ActivityHistoryFilter()
check(!historyFilter.isActive, "empty filter is inactive")
check(ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar).count == filterRecords.count, "empty filter keeps all records")

historyFilter.selectYear(2024)
check(ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar).map(\.id) == ["jun24", "jul24", "jul24b"], "year filter keeps only 2024 in source order")
check(historyFilter.additionalCriteriaCount == 0, "year shortcut alone is not an extra sheet filter")

historyFilter.months = [6, 7]
let summer24 = ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar)
check(summer24.map(\.id) == ["jun24", "jul24", "jul24b"], "multi-month filter keeps June and July only")
check(historyFilter.additionalCriteriaCount == 1, "month set counts as one sheet filter")
historyFilter.months = [6]
check(ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar).map(\.id) == ["jun24"], "single month filter keeps June only")

historyFilter.scene = .indoor
check(ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar).isEmpty, "indoor June match is empty")
historyFilter.scene = .outdoor
check(ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar).map(\.id) == ["jun24"], "outdoor June match")

historyFilter.titleQuery = " 香山 "
check(ActivityHistoryFiltering.records(matching: historyFilter, from: filterRecords, calendar: calendar).map(\.id) == ["jun24"], "trimmed title query matches the named ride")
check(historyFilter.normalizedTitleQuery == "香山", "title query ignores surrounding whitespace")
check(historyFilter.additionalCriteriaCount == 3, "months, scene and title query are three filter facets")

historyFilter.scene = .all
historyFilter.titleQuery = ""
check(historyFilter.additionalCriteriaCount == 1, "blank query is not an active filter")
let countsByMonth = ActivityHistoryFiltering.monthCounts(in: 2024, from: filterRecords, filter: historyFilter, calendar: calendar)
check(countsByMonth == [6: 1, 7: 2], "month picker counts reflect all months for the chosen year, not only selected ones")
historyFilter.scene = .indoor
let indoorCounts = ActivityHistoryFiltering.monthCounts(in: 2024, from: filterRecords, filter: historyFilter, calendar: calendar)
check(indoorCounts == [7: 1], "month picker counts respect scene before month selection")
let summerTotals = ActivityHistoryTotals(samples: summer24.map(\.sample))
check(summerTotals.count == 3 && summerTotals.distanceM == 90_000, "filtered totals use only matched records")
check(ActivityHistoryMonthGrouping.months(from: summer24.map(\.sample), calendar: calendar).map(\.id) == [202407, 202406], "filtered groups keep newest month first")
historyFilter.months = [7]
historyFilter.selectYear(2026)
check(historyFilter.months.isEmpty && historyFilter.year == 2026, "changing year clears previous month choices")
let strengthOnly = [filterRecord(june24, title: "力量训练", indoor: nil)]
historyFilter = ActivityHistoryFilter(year: 2024, scene: .all)
check(ActivityHistoryFiltering.records(matching: historyFilter, from: strengthOnly, calendar: calendar).count == 1, "non-cycling workout works with year filter")
historyFilter.scene = .indoor
check(ActivityHistoryFiltering.records(matching: historyFilter, from: strengthOnly, calendar: calendar).isEmpty, "scene filter never treats missing cycling metadata as indoor")

// iGPSPORT caps pages at 20 rows even when asked for 100 (confirmed
        // on-device: asking 100 for 510 rows only reached the first 120).
        // The request size and page-count arithmetic must both use 20.
        check(IGPSPORTActivityPaging.pageSize == 20, "request the server's real page cap")
        check(IGPSPORTActivityPaging.pageCount(totalRows: 0) == 1, "zero total still reads one page")
        check(IGPSPORTActivityPaging.pageCount(totalRows: 1) == 1, "single row page")
        check(IGPSPORTActivityPaging.pageCount(totalRows: 20) == 1, "full first page")
        check(IGPSPORTActivityPaging.pageCount(totalRows: 21) == 2, "second page boundary")
        check(IGPSPORTActivityPaging.pageCount(totalRows: 100) == 5, "100 activities need five 20-row pages")
        check(IGPSPORTActivityPaging.pageCount(totalRows: 510) == 26, "510 activities require all 26 pages")

        func activity(_ rideID: String, status: Int? = nil) -> IGPSPORTActivity {
            IGPSPORTActivity(
                rideId: rideID,
                title: "Ride \(rideID)",
                dayLabel: nil,
                distanceM: nil,
                movingTimeSec: nil,
                avgSpeedMPS: nil,
                dataStatus: status
            )
        }
        func page(_ ids: [String], total: Int, number: Int) -> IGPSPORTActivityPage {
            IGPSPORTActivityPage(rows: ids.map { activity($0) }, totalRows: total, pageNo: number, pageSize: 20)
        }
        let pending = IGPSPORTActivityPaging.pendingActivities(
            in: [page(["a", "b"], total: 4, number: 1), page(["b", "c"], total: 4, number: 2)],
            excluding: ["b"]
        )
        check(pending.map(\.rideId) == ["a", "c"], "keep page order, exclude existing and deduplicate pages")

        // On-device audit: exerciseType 0 (outdoor) and 1 (indoor) are both
        // counted by the official app, so it is not a sport filter. The real
        // 510-vs-502 difference is dataStatus: the account has 500 rows with
        // dataStatus 1 + 2 with dataStatus 0 = 502 shown/count; the 8 rows
        // with dataStatus 4 are absent from the official totals. Verify that
        // only status 4 is excluded and legacy callers without it still work.
        let statuses = IGPSPORTActivityPage(
            rows: [
                activity("normal", status: 1),
                activity("shows-with-error", status: 0),
                activity("not-counted-a", status: 4),
                activity("not-counted-b", status: 4),
                activity("legacy-unknown", status: nil),
            ],
            totalRows: 5,
            pageNo: 1,
            pageSize: 20
        )
        let counted = IGPSPORTActivityPaging.pendingActivities(in: [statuses], excluding: ["normal"])
        check(counted.map(\.rideId) == ["shows-with-error", "legacy-unknown"], "match official count: include status 0 and 1, exclude only status 4")
        let excluded = IGPSPORTActivityPaging.excludedActivities(in: [statuses])
        check(excluded.map(\.rideId) == ["not-counted-a", "not-counted-b"], "identify previously imported rows that the official totals exclude")
        print("Activity history tests passed")
    }
}
