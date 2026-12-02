import AwakeCore
import Foundation
import Testing

@Suite
struct LidClosedTests {
    @Test
    func enablesOnlyWhenSleepIsNotAlreadyDisabled() {
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: true,
            sleepDisabledNow: false,
            awakeMarkerExists: false
        ) == .enable)
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: true,
            sleepDisabledNow: false,
            awakeMarkerExists: true
        ) == .enable)
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: true,
            sleepDisabledNow: true,
            awakeMarkerExists: false
        ) == .none)
    }

    @Test
    func disablesOnlyWithAwakeMarker() {
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: false,
            sleepDisabledNow: true,
            awakeMarkerExists: true
        ) == .disable)
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: false,
            sleepDisabledNow: false,
            awakeMarkerExists: true
        ) == .disable)
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: false,
            sleepDisabledNow: true,
            awakeMarkerExists: false
        ) == .none)
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: false,
            sleepDisabledNow: false,
            awakeMarkerExists: false
        ) == .none)
    }

    @Test
    func unknownSleepDisabledStateNeverChangesIt() {
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: true,
            sleepDisabledNow: nil,
            awakeMarkerExists: false
        ) == .none)
        #expect(LidClosedPolicy.action(
            sessionNeedsLidClosed: false,
            sleepDisabledNow: nil,
            awakeMarkerExists: true
        ) == .none)
    }

    @Test
    func parsesSleepDisabledValues() {
        #expect(SleepDisabledParser.parse("System-wide power settings:\n SleepDisabled\t\t1\n"))
        #expect(!SleepDisabledParser.parse("System-wide power settings:\n SleepDisabled         0\n"))
        #expect(!SleepDisabledParser.parse("System-wide power settings:\n sleep 0\n"))
    }

    @Test
    func existingConfigUsesAmphetamineLidClosedDefaults() throws {
        let oldConfig = """
        {
          "allowDisplaySleep": false,
          "lowBatteryPercent": 10,
          "schedule": {
            "days": [2, 3, 4, 5, 6],
            "enabled": true,
            "start": "07:00",
            "stop": "17:00"
          }
        }
        """
        let config = try JSONDecoder().decode(Config.self, from: Data(oldConfig.utf8))
        #expect(!config.keepAwakeWithLidClosed)
        #expect(config.schedule.keepAwakeWithLidClosed)

        let saved = try JSONEncoder().encode(config)
        let json = try JSONSerialization.jsonObject(with: saved)
        let object = try #require(json as? [String: Any])
        #expect(object["keepAwakeWithLidClosed"] as? Bool == false)
        let schedule = try #require(object["schedule"] as? [String: Any])
        #expect(schedule["keepAwakeWithLidClosed"] as? Bool == true)
    }
}
