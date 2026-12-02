import Foundation

public struct Config: Codable, Equatable, Sendable {
    public var schedule: ScheduleConfig
    public var allowDisplaySleep: Bool
    public var lowBatteryPercent: Int
    public var keepAwakeWithLidClosed: Bool

    public init(
        schedule: ScheduleConfig = ScheduleConfig(),
        allowDisplaySleep: Bool = false,
        lowBatteryPercent: Int = 10,
        keepAwakeWithLidClosed: Bool = false
    ) {
        self.schedule = schedule
        self.allowDisplaySleep = allowDisplaySleep
        self.lowBatteryPercent = lowBatteryPercent
        self.keepAwakeWithLidClosed = keepAwakeWithLidClosed
    }

    private enum CodingKeys: String, CodingKey {
        case schedule, allowDisplaySleep, lowBatteryPercent, keepAwakeWithLidClosed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schedule = try container.decode(ScheduleConfig.self, forKey: .schedule)
        allowDisplaySleep = try container.decode(Bool.self, forKey: .allowDisplaySleep)
        lowBatteryPercent = try container.decode(Int.self, forKey: .lowBatteryPercent)
        keepAwakeWithLidClosed = try container.decodeIfPresent(Bool.self, forKey: .keepAwakeWithLidClosed) ?? false
    }

    public func requiresLidClosedMode(for source: SessionSource) -> Bool {
        switch source {
        case .manual:
            return keepAwakeWithLidClosed
        case .schedule:
            return schedule.keepAwakeWithLidClosed
        }
    }

    public static let `default` = Config()
}

public struct ScheduleConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var days: [Int]
    public var start: String
    public var stop: String
    public var keepAwakeWithLidClosed: Bool

    public init(
        enabled: Bool = true,
        days: [Int] = [2, 3, 4, 5, 6],
        start: String = "07:00",
        stop: String = "17:00",
        keepAwakeWithLidClosed: Bool = true
    ) {
        self.enabled = enabled
        self.days = days
        self.start = start
        self.stop = stop
        self.keepAwakeWithLidClosed = keepAwakeWithLidClosed
    }

    private enum CodingKeys: String, CodingKey {
        case enabled, days, start, stop, keepAwakeWithLidClosed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try container.decode(Bool.self, forKey: .enabled)
        days = try container.decode([Int].self, forKey: .days)
        start = try container.decode(String.self, forKey: .start)
        stop = try container.decode(String.self, forKey: .stop)
        keepAwakeWithLidClosed = try container.decodeIfPresent(Bool.self, forKey: .keepAwakeWithLidClosed) ?? true
    }
}
