import Foundation

public enum SessionSource: String, Codable, Sendable {
    case manual
    case schedule
}

public struct Session: Codable, Equatable, Sendable {
    public var startDate: Date
    public var endDate: Date?
    public var source: SessionSource
    public var scheduleWindowStart: Date?

    public init(
        startDate: Date,
        endDate: Date? = nil,
        source: SessionSource,
        scheduleWindowStart: Date? = nil
    ) {
        self.startDate = startDate
        self.endDate = endDate
        self.source = source
        self.scheduleWindowStart = scheduleWindowStart
    }

    public func hasExpired(at date: Date) -> Bool {
        guard let endDate else { return false }
        return date >= endDate
    }
}

public struct AwakeState: Codable, Equatable, Sendable {
    public var currentSession: Session?
    public var suppressedWindowStart: Date?

    public init(currentSession: Session? = nil, suppressedWindowStart: Date? = nil) {
        self.currentSession = currentSession
        self.suppressedWindowStart = suppressedWindowStart
    }
}

public enum BatteryPolicy {
    public static func shouldEnd(currentCapacity: Int, maximumCapacity: Int, thresholdPercent: Int) -> Bool {
        guard maximumCapacity > 0 else { return false }
        return currentCapacity * 100 <= thresholdPercent * maximumCapacity
    }
}
