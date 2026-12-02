import Foundation

public enum LidClosedAction: Equatable, Sendable {
    case enable
    case disable
    case none
}

public enum LidClosedPolicy {
    public static func action(
        sessionNeedsLidClosed: Bool,
        sleepDisabledNow: Bool?,
        awakeMarkerExists: Bool
    ) -> LidClosedAction {
        // A failed pmset read must never make Awake claim another owner's setting.
        guard let sleepDisabledNow else { return .none }
        if sessionNeedsLidClosed {
            // Another owner may already have disabled sleep. Never take ownership of its setting.
            return sleepDisabledNow ? .none : .enable
        }
        // The marker is the only proof that Awake may restore SleepDisabled.
        return awakeMarkerExists ? .disable : .none
    }
}

public enum SleepDisabledParser {
    public static func parse(_ pmsetOutput: String) -> Bool {
        for line in pmsetOutput.split(whereSeparator: \.isNewline) {
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.first == "SleepDisabled" else { continue }
            return fields.dropFirst().first.flatMap { Int($0) } == 1
        }
        return false
    }
}
