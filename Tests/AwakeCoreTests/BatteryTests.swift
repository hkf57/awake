import AwakeCore
import Testing

@Suite
struct BatteryTests {
    @Test
    func batteryThresholdIsInclusive() {
        #expect(BatteryPolicy.shouldEnd(currentCapacity: 9, maximumCapacity: 100, thresholdPercent: 10))
        #expect(BatteryPolicy.shouldEnd(currentCapacity: 10, maximumCapacity: 100, thresholdPercent: 10))
        #expect(!BatteryPolicy.shouldEnd(currentCapacity: 11, maximumCapacity: 100, thresholdPercent: 10))
    }

    @Test
    func batteryThresholdUsesCapacityRatio() {
        #expect(BatteryPolicy.shouldEnd(currentCapacity: 500, maximumCapacity: 5000, thresholdPercent: 10))
        #expect(!BatteryPolicy.shouldEnd(currentCapacity: 501, maximumCapacity: 5000, thresholdPercent: 10))
        #expect(!BatteryPolicy.shouldEnd(currentCapacity: 0, maximumCapacity: 0, thresholdPercent: 10))
    }
}
