import Foundation

public struct ScheduleWindow: Equatable, Sendable {
    public let start: Date
    public let stop: Date

    public init(start: Date, stop: Date) {
        self.start = start
        self.stop = stop
    }
}

public enum ScheduleError: Error, Equatable {
    case invalidTime(String)
    case invalidWeekday(Int)
}

extension ScheduleConfig {
    public static func minute(of time: String) throws -> Int {
        let parts = time.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute)
        else {
            throw ScheduleError.invalidTime(time)
        }
        return hour * 60 + minute
    }

    public func window(containing date: Date, calendar: Calendar = .current) throws -> ScheduleWindow? {
        let startMinute = try Self.minute(of: start)
        let stopMinute = try Self.minute(of: stop)
        for day in days where !(1...7).contains(day) {
            throw ScheduleError.invalidWeekday(day)
        }

        for offset in [0, -1] {
            guard let candidateDay = calendar.date(byAdding: .day, value: offset, to: date) else {
                continue
            }
            let weekday = calendar.component(.weekday, from: candidateDay)
            guard days.contains(weekday) else { continue }

            var components = calendar.dateComponents([.year, .month, .day], from: candidateDay)
            components.hour = startMinute / 60
            components.minute = startMinute % 60
            components.second = 0
            components.nanosecond = 0
            guard let windowStart = calendar.date(from: components) else { continue }

            let crossesMidnight = stopMinute <= startMinute
            guard let stopDay = crossesMidnight
                ? calendar.date(byAdding: .day, value: 1, to: candidateDay)
                : candidateDay
            else { continue }
            var stopComponents = calendar.dateComponents([.year, .month, .day], from: stopDay)
            stopComponents.hour = stopMinute / 60
            stopComponents.minute = stopMinute % 60
            stopComponents.second = 0
            stopComponents.nanosecond = 0
            guard let windowStop = calendar.date(from: stopComponents) else { continue }

            if date >= windowStart && date < windowStop {
                return ScheduleWindow(start: windowStart, stop: windowStop)
            }
        }
        return nil
    }

    public func suppressionAfterUserEnd(
        at date: Date,
        session: Session,
        current: Date?,
        calendar: Calendar = .current
    ) -> Date? {
        if session.source == .schedule {
            return session.scheduleWindowStart
        }
        guard let window = try? window(containing: date, calendar: calendar) else {
            return current
        }
        return window.start
    }

    public func sessionToStart(
        at date: Date,
        currentSession: Session?,
        suppressedWindowStart: Date?,
        calendar: Calendar = .current
    ) throws -> Session? {
        guard enabled, currentSession == nil else { return nil }
        guard let window = try window(containing: date, calendar: calendar),
              window.start != suppressedWindowStart
        else { return nil }
        return Session(
            startDate: date,
            endDate: window.stop,
            source: .schedule,
            scheduleWindowStart: window.start
        )
    }
}
