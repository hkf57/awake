import Foundation

public struct Config: Codable, Equatable, Sendable {
    public var schedule: ScheduleConfig
    public var allowDisplaySleep: Bool
    public var lowBatteryPercent: Int

    public init(
        schedule: ScheduleConfig = ScheduleConfig(),
        allowDisplaySleep: Bool = false,
        lowBatteryPercent: Int = 10
    ) {
        self.schedule = schedule
        self.allowDisplaySleep = allowDisplaySleep
        self.lowBatteryPercent = lowBatteryPercent
    }

    public static let `default` = Config()
}

public struct ScheduleConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var days: [Int]
    public var start: String
    public var stop: String

    public init(
        enabled: Bool = true,
        days: [Int] = [2, 3, 4, 5, 6],
        start: String = "07:00",
        stop: String = "17:00"
    ) {
        self.enabled = enabled
        self.days = days
        self.start = start
        self.stop = stop
    }
}
