import AwakeCore
import Foundation
import Testing

@Suite
struct ScheduleTests {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    @Test
    func weekdayAndOutsideDays() throws {
        let schedule = ScheduleConfig()
        #expect(try schedule.window(containing: date(2026, 11, 30, 12, 0), calendar: calendar) != nil)
        #expect(try schedule.window(containing: date(2026, 11, 29, 12, 0), calendar: calendar) == nil)
        #expect(try schedule.window(containing: date(2026, 12, 5, 12, 0), calendar: calendar) == nil)
    }

    @Test
    func startAndStopBoundaries() throws {
        let schedule = ScheduleConfig()
        let start = try #require(try schedule.window(containing: date(2026, 12, 2, 7, 0), calendar: calendar))
        #expect(start.start == date(2026, 12, 2, 7, 0))
        #expect(start.stop == date(2026, 12, 2, 17, 0))
        #expect(try schedule.window(containing: date(2026, 12, 2, 16, 59), calendar: calendar) != nil)
        #expect(try schedule.window(containing: date(2026, 12, 2, 17, 0), calendar: calendar) == nil)
        #expect(try schedule.window(containing: date(2026, 12, 2, 6, 59), calendar: calendar) == nil)
    }

    @Test
    func windowCrossingMidnightUsesStartingWeekday() throws {
        let schedule = ScheduleConfig(days: [2], start: "22:00", stop: "06:00")
        let window = try #require(try schedule.window(containing: date(2026, 12, 1, 5, 59), calendar: calendar))
        #expect(window.start == date(2026, 11, 30, 22, 0))
        #expect(window.stop == date(2026, 12, 1, 6, 0))
        #expect(try schedule.window(containing: date(2026, 12, 1, 6, 0), calendar: calendar) == nil)
        #expect(try schedule.window(containing: date(2026, 12, 1, 22, 0), calendar: calendar) == nil)
    }

    @Test
    func manualSessionAndManualEndSuppressionPreventScheduleStart() throws {
        let schedule = ScheduleConfig()
        let now = date(2026, 12, 2, 8, 0)
        let manual = Session(startDate: now, source: .manual)
        #expect(try schedule.sessionToStart(at: now, currentSession: manual, suppressedWindowStart: nil, calendar: calendar) == nil)

        let first = try #require(try schedule.sessionToStart(at: now, currentSession: nil, suppressedWindowStart: nil, calendar: calendar))
        #expect(first.source == .schedule)
        #expect(first.endDate == date(2026, 12, 2, 17, 0))
        #expect(try schedule.sessionToStart(
            at: now,
            currentSession: nil,
            suppressedWindowStart: first.scheduleWindowStart,
            calendar: calendar
        ) == nil)
        #expect(try schedule.sessionToStart(
            at: date(2026, 12, 3, 8, 0),
            currentSession: nil,
            suppressedWindowStart: first.scheduleWindowStart,
            calendar: calendar
        ) != nil)
    }

    @Test
    func manualEndInsideWindowSuppressesCurrentWindow() throws {
        let schedule = ScheduleConfig()
        let manual = Session(startDate: date(2026, 12, 2, 6, 50), source: .manual)
        let suppression = schedule.suppressionAfterUserEnd(
            at: date(2026, 12, 2, 8, 0),
            session: manual,
            current: nil,
            calendar: calendar
        )
        #expect(suppression == date(2026, 12, 2, 7, 0))
        #expect(try schedule.sessionToStart(
            at: date(2026, 12, 2, 8, 0).addingTimeInterval(30),
            currentSession: nil,
            suppressedWindowStart: suppression,
            calendar: calendar
        ) == nil)
        #expect(try schedule.sessionToStart(
            at: date(2026, 12, 3, 8, 0),
            currentSession: nil,
            suppressedWindowStart: suppression,
            calendar: calendar
        ) != nil)
    }

    @Test
    func manualEndOutsideWindowKeepsExistingSuppression() throws {
        let schedule = ScheduleConfig()
        let existing = date(2026, 12, 1, 7, 0)
        let manual = Session(startDate: date(2026, 12, 2, 17, 30), source: .manual)
        let suppression = schedule.suppressionAfterUserEnd(
            at: date(2026, 12, 2, 18, 0),
            session: manual,
            current: existing,
            calendar: calendar
        )
        #expect(suppression == existing)
    }

    @Test
    func scheduleSessionSuppressionUsesItsOwnWindowStart() throws {
        let schedule = ScheduleConfig()
        let scheduled = Session(
            startDate: date(2026, 12, 2, 7, 0),
            source: .schedule,
            scheduleWindowStart: date(2026, 12, 2, 7, 0)
        )
        let suppression = schedule.suppressionAfterUserEnd(
            at: date(2026, 12, 2, 8, 0),
            session: scheduled,
            current: nil,
            calendar: calendar
        )
        #expect(suppression == date(2026, 12, 2, 7, 0))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
