import Foundation
import IOKit.pwr_mgt

@MainActor
final class PowerAssertions {
    private var systemAssertion = IOPMAssertionID(0)
    private var displayAssertion = IOPMAssertionID(0)

    func update(active: Bool, allowDisplaySleep: Bool) {
        updateAssertion(
            &systemAssertion,
            type: kIOPMAssertionTypePreventUserIdleSystemSleep,
            name: "Awake session",
            needed: active
        )
        updateAssertion(
            &displayAssertion,
            type: kIOPMAssertionTypePreventUserIdleDisplaySleep,
            name: "Awake display",
            needed: active && !allowDisplaySleep
        )
    }

    func stop() {
        update(active: false, allowDisplaySleep: true)
    }

    private func updateAssertion(
        _ id: inout IOPMAssertionID,
        type: String,
        name: String,
        needed: Bool
    ) {
        if needed {
            guard id == 0 else { return }
            let result = IOPMAssertionCreateWithName(
                type as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                name as CFString,
                &id
            )
            if result != kIOReturnSuccess {
                FileHandle.standardError.write(Data("Awake: could not create power assertion \(name) (\(result))\n".utf8))
                id = 0
            }
        } else if id != 0 {
            IOPMAssertionRelease(id)
            id = 0
        }
    }
}
