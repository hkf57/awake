import AwakeCore
import Foundation

enum LidClosedStatus: String {
    case on
    case off
    case needsSetup = "needs setup"
}

@MainActor
final class LidClosedController {
    static let setupMessage = "Lid-closed mode needs setup: sudo ~/src/awake/scripts/install-privileged.sh"

    private let paths: AwakePaths
    private let fileManager: FileManager
    private(set) var status: LidClosedStatus = .off

    init(paths: AwakePaths, fileManager: FileManager = .default) {
        self.paths = paths
        self.fileManager = fileManager
    }

    func update(sessionNeedsLidClosed: Bool) {
        let sleepDisabledNow = Self.sleepDisabledNow()
        let markerExists = fileManager.fileExists(atPath: paths.lidClosedMarker.path)
        switch LidClosedPolicy.action(
            sessionNeedsLidClosed: sessionNeedsLidClosed,
            sleepDisabledNow: sleepDisabledNow,
            awakeMarkerExists: markerExists
        ) {
        case .enable:
            guard writeMarker() else {
                status = .needsSetup
                return
            }
            if Self.setSleepDisabled(true) {
                status = .on
            } else {
                try? fileManager.removeItem(at: paths.lidClosedMarker)
                status = .needsSetup
            }
        case .disable:
            if Self.setSleepDisabled(false) {
                do {
                    try fileManager.removeItem(at: paths.lidClosedMarker)
                } catch {
                    FileHandle.standardError.write(Data("Awake: could not remove lid-closed marker: \(error)\n".utf8))
                }
                status = .off
            } else {
                status = .needsSetup
            }
        case .none:
            guard let sleepDisabledNow else { return }
            if sleepDisabledNow && (sessionNeedsLidClosed || markerExists) {
                status = .on
            } else {
                status = .off
            }
        }
    }

    static func currentStatus(paths: AwakePaths, config: Config, state: AwakeState) -> LidClosedStatus {
        let needsLidClosed = state.currentSession.map { config.requiresLidClosedMode(for: $0.source) } ?? false
        let sleepDisabled = sleepDisabledNow()
        let markerExists = FileManager.default.fileExists(atPath: paths.lidClosedMarker.path)
        guard let sleepDisabled else {
            return needsLidClosed || markerExists ? .needsSetup : .off
        }
        if needsLidClosed {
            return sleepDisabled ? .on : .needsSetup
        }
        if markerExists && sleepDisabled {
            return .needsSetup
        }
        return .off
    }

    private func writeMarker() -> Bool {
        do {
            try fileManager.createDirectory(at: paths.directory, withIntermediateDirectories: true)
            try Data("Awake set SleepDisabled=1\n".utf8).write(to: paths.lidClosedMarker, options: .atomic)
            return true
        } catch {
            FileHandle.standardError.write(Data("Awake: could not write lid-closed marker: \(error)\n".utf8))
            return false
        }
    }

    private static func sleepDisabledNow() -> Bool? {
        guard let output = commandOutput(executable: "/usr/bin/pmset", arguments: ["-g"]) else {
            return nil
        }
        return SleepDisabledParser.parse(output)
    }

    private static func setSleepDisabled(_ disabled: Bool) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        process.arguments = ["-n", "/usr/bin/pmset", "-a", "disablesleep", disabled ? "1" : "0"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }

    private static func commandOutput(executable: String, arguments: [String]) -> String? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)
        } catch {
            return nil
        }
    }
}
