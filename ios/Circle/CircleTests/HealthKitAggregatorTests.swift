import XCTest
@testable import Circle

final class HealthKitAggregatorTests: XCTestCase {
    private let personID = UUID(uuidString: "3ABBA768-5B23-49AA-85D8-2F42E891FA71")!

    func testAggregatesStepSamplesForDay() {
        let calendar = calendar(identifier: "Australia/Sydney")
        let day = date(2026, 7, 2, 0, 0, calendar: calendar)
        let samples = HealthSampleBatch(
            quantities: [
                HealthQuantitySample(kind: .steps, value: 1200, startDate: date(2026, 7, 2, 8, 0, calendar: calendar), endDate: date(2026, 7, 2, 8, 30, calendar: calendar)),
                HealthQuantitySample(kind: .steps, value: 800, startDate: date(2026, 7, 2, 17, 0, calendar: calendar), endDate: date(2026, 7, 2, 17, 20, calendar: calendar))
            ],
            sleepIntervals: [],
            workouts: []
        )

        let drafts = aggregate(from: day, through: day, calendar: calendar, samples: samples)

        XCTAssertEqual(drafts.count, 1)
        XCTAssertEqual(drafts[0].snapshotDate, "2026-07-02")
        XCTAssertEqual(drafts[0].steps, 2000)
    }

    func testSleepCrossingMidnightSplitsAcrossCalendarDays() {
        let calendar = calendar(identifier: "Australia/Sydney")
        let start = date(2026, 7, 2, 0, 0, calendar: calendar)
        let end = date(2026, 7, 3, 0, 0, calendar: calendar)
        let samples = HealthSampleBatch(
            quantities: [],
            sleepIntervals: [
                HealthIntervalSample(kind: .sleep, startDate: date(2026, 7, 2, 23, 0, calendar: calendar), endDate: date(2026, 7, 3, 1, 0, calendar: calendar))
            ],
            workouts: []
        )

        let drafts = aggregate(from: start, through: end, calendar: calendar, samples: samples)

        XCTAssertEqual(drafts.map(\.snapshotDate), ["2026-07-02", "2026-07-03"])
        XCTAssertEqual(drafts[0].sleepMinutes, 60)
        XCTAssertEqual(drafts[1].sleepMinutes, 60)
    }

    func testOverlappingSleepIntervalsAreMerged() {
        let calendar = calendar(identifier: "Australia/Sydney")
        let day = date(2026, 7, 2, 0, 0, calendar: calendar)
        let samples = HealthSampleBatch(
            quantities: [],
            sleepIntervals: [
                HealthIntervalSample(kind: .sleep, startDate: date(2026, 7, 2, 10, 0, calendar: calendar), endDate: date(2026, 7, 2, 12, 0, calendar: calendar)),
                HealthIntervalSample(kind: .sleep, startDate: date(2026, 7, 2, 11, 0, calendar: calendar), endDate: date(2026, 7, 2, 13, 0, calendar: calendar))
            ],
            workouts: []
        )

        let drafts = aggregate(from: day, through: day, calendar: calendar, samples: samples)

        XCTAssertEqual(drafts[0].sleepMinutes, 180)
    }

    func testLatestWeightSelectionForDay() {
        let calendar = calendar(identifier: "Australia/Sydney")
        let day = date(2026, 7, 2, 0, 0, calendar: calendar)
        let samples = HealthSampleBatch(
            quantities: [
                HealthQuantitySample(kind: .weight, value: 74.2, startDate: date(2026, 7, 2, 7, 0, calendar: calendar), endDate: date(2026, 7, 2, 7, 1, calendar: calendar)),
                HealthQuantitySample(kind: .weight, value: 73.8, startDate: date(2026, 7, 2, 20, 0, calendar: calendar), endDate: date(2026, 7, 2, 20, 1, calendar: calendar))
            ],
            sleepIntervals: [],
            workouts: []
        )

        let drafts = aggregate(from: day, through: day, calendar: calendar, samples: samples)

        XCTAssertEqual(drafts[0].weightKg, 73.8)
    }

    func testDaylightSavingTimezoneBoundaryUsesCalendarDays() {
        let calendar = calendar(identifier: "Australia/Sydney")
        let start = date(2025, 10, 4, 0, 0, calendar: calendar)
        let end = date(2025, 10, 6, 0, 0, calendar: calendar)
        let samples = HealthSampleBatch(
            quantities: [
                HealthQuantitySample(kind: .steps, value: 1200, startDate: date(2025, 10, 4, 23, 30, calendar: calendar), endDate: date(2025, 10, 5, 0, 30, calendar: calendar)),
                HealthQuantitySample(kind: .exerciseMinutes, value: 30, startDate: date(2025, 10, 5, 1, 30, calendar: calendar), endDate: date(2025, 10, 5, 3, 30, calendar: calendar))
            ],
            sleepIntervals: [],
            workouts: []
        )

        let drafts = aggregate(from: start, through: end, calendar: calendar, samples: samples)

        XCTAssertEqual(drafts.map(\.snapshotDate), ["2025-10-04", "2025-10-05", "2025-10-06"])
        XCTAssertEqual(drafts[0].steps, 600)
        XCTAssertEqual(drafts[1].steps, 600)
        XCTAssertEqual(drafts[1].exerciseMinutes, 30)
    }

    func testNilEmptyDataKeepsNoInventedScores() {
        let calendar = calendar(identifier: "Australia/Sydney")
        let day = date(2026, 7, 2, 0, 0, calendar: calendar)

        let drafts = aggregate(from: day, through: day, calendar: calendar, samples: .empty)

        XCTAssertEqual(drafts.count, 1)
        XCTAssertNil(drafts[0].steps)
        XCTAssertNil(drafts[0].sleepMinutes)
        XCTAssertNil(drafts[0].recoveryScore)
        XCTAssertEqual(drafts[0].primarySource, "apple_health")
    }

    func testUpsertMappingUsesDailyHealthSnapshotColumns() throws {
        let draft = DailyHealthSnapshotDraft(
            personID: personID,
            snapshotDate: "2026-07-02",
            steps: 1000,
            activeEnergyKcal: 230.5,
            exerciseMinutes: 25,
            sleepMinutes: 420,
            restingHeartRate: 58,
            averageHeartRate: 72,
            hrvMs: 64,
            weightKg: 73.8,
            workoutsCount: 1
        )

        let payload = DailyHealthSnapshotUpsert(draft)
        let encoded = try JSONEncoder().encode(payload)
        let json = String(decoding: encoded, as: UTF8.self)

        XCTAssertEqual(payload.personID, personID)
        XCTAssertEqual(payload.snapshotDate, "2026-07-02")
        XCTAssertEqual(payload.primarySource, "apple_health")
        XCTAssertNil(payload.recoveryScore)
        XCTAssertTrue(json.contains("\"person_id\""))
        XCTAssertTrue(json.contains("\"snapshot_date\""))
        XCTAssertTrue(json.contains("\"primary_source\""))
    }

    private func aggregate(
        from start: Date,
        through end: Date,
        calendar: Calendar,
        samples: HealthSampleBatch
    ) -> [DailyHealthSnapshotDraft] {
        HealthKitAggregator(calendar: calendar)
            .aggregate(personID: personID, from: start, through: end, calendar: calendar, samples: samples)
    }

    private func calendar(identifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: identifier)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int,
        _ minute: Int,
        calendar: Calendar
    ) -> Date {
        DateComponents(calendar: calendar, timeZone: calendar.timeZone, year: year, month: month, day: day, hour: hour, minute: minute).date!
    }
}
