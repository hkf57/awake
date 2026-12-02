import AppKit
import AwakeCore
import Foundation

@MainActor
enum AwakeCLI {
    private static let bundleID = "com.charleslee.awake"
    private static let startNotification = Notification.Name("com.charleslee.awake.start")
    private static let stopNotification = Notification.Name("com.charleslee.awake.stop")

    static func run(_ arguments: [String]) -> Int32 {
        guard let command = arguments.first else { return usage() }
        switch command {
        case "start" where arguments.count == 1:
            return send(startNotification)
        case "stop" where arguments.count == 1:
            return send(stopNotification)
        case "status" where arguments.count == 1:
            printStatus()
            return 0
        default:
            return usage()
        }
    }

    private static func send(_ name: Notification.Name) -> Int32 {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty else {
            FileHandle.standardError.write(Data("Awake is not running. Open ~/Applications/Awake.app first.\n".utf8))
            return 1
        }
        DistributedNotificationCenter.default().postNotificationName(
            name,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
        return 0
    }

    private static func printStatus() {
        let state = StateStore(paths: .applicationSupport()).load()
        guard let session = state.currentSession else {
            print("Inactive")
            return
        }
        print("Active: \(session.source.rawValue)")
        print("Started: \(ISO8601DateFormatter().string(from: session.startDate))")
        if let endDate = session.endDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            print("Ends at: \(formatter.string(from: endDate))")
        } else {
            print("Ends at: indefinite")
        }
    }

    private static func usage() -> Int32 {
        FileHandle.standardError.write(Data("Usage: awake start|stop|status\n".utf8))
        return 64
    }
}
