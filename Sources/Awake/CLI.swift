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
        let deadline = Date().addingTimeInterval(2)
        repeat {
            if !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty {
                DistributedNotificationCenter.default().postNotificationName(
                    name,
                    object: nil,
                    userInfo: nil,
                    deliverImmediately: true
                )
                let session = StateStore(paths: .applicationSupport()).load().currentSession
                if (name == startNotification && session != nil) || (name == stopNotification && session == nil) {
                    return 0
                }
            }
            Thread.sleep(forTimeInterval: 0.05)
        } while Date() < deadline

        FileHandle.standardError.write(Data("Awake is not running or did not respond.\n".utf8))
        return 1
    }

    private static func printStatus() {
        let paths = AwakePaths.applicationSupport()
        let state = StateStore(paths: paths).load()
        let config = (try? ConfigStore(paths: paths).load()) ?? .default
        if let session = state.currentSession {
            print("Active: \(session.source.rawValue)")
            print("Started: \(ISO8601DateFormatter().string(from: session.startDate))")
            if let endDate = session.endDate {
                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm"
                print("Ends at: \(formatter.string(from: endDate))")
            } else {
                print("Ends at: indefinite")
            }
        } else {
            print("Inactive")
        }
        let lidClosed = LidClosedController.currentStatus(paths: paths, config: config, state: state)
        print("Lid closed: \(lidClosed.rawValue)")
        if lidClosed == .needsSetup {
            print(LidClosedController.setupMessage)
        }
    }

    private static func usage() -> Int32 {
        FileHandle.standardError.write(Data("Usage: awake start|stop|status\n".utf8))
        return 64
    }
}
