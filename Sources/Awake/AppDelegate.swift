import AppKit
import AwakeCore
import Foundation
import IOKit.ps

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let paths: AwakePaths
    private let configStore: ConfigStore
    private let stateStore: StateStore
    private let assertions = PowerAssertions()
    private var config: Config
    private var state: AwakeState
    private var statusItem: NSStatusItem?
    private var timer: Timer?

    init(paths: AwakePaths, config: Config) {
        self.paths = paths
        self.config = config
        self.configStore = ConfigStore(paths: paths)
        self.stateStore = StateStore(paths: paths)
        self.state = StateStore(paths: paths).load()
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        item.button?.target = self
        item.button?.action = #selector(showMenu)

        let center = DistributedNotificationCenter.default()
        center.addObserver(self, selector: #selector(startFromCLI), name: .awakeStart, object: nil)
        center.addObserver(self, selector: #selector(stopFromCLI), name: .awakeStop, object: nil)

        if state.currentSession?.hasExpired(at: Date()) == true {
            state.currentSession = nil
            try? stateStore.save(state)
        }
        reconcile()
        timer = Timer.scheduledTimer(
            timeInterval: 30,
            target: self,
            selector: #selector(reconcileTimer),
            userInfo: nil,
            repeats: true
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        assertions.stop()
        state.currentSession = nil
        try? stateStore.save(state)
    }

    @objc private func showMenu() {
        rebuildMenu()
        if let item = statusItem, let button = item.button {
            item.menu?.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
        }
    }

    @objc private func reconcileTimer() {
        reconcile()
    }

    @objc private func startFromCLI() {
        startManualSession()
    }

    @objc private func stopFromCLI() {
        endSession(suppressSchedule: true)
    }

    @objc private func startSession() {
        startManualSession()
    }

    @objc private func endSessionFromMenu() {
        endSession(suppressSchedule: true)
    }

    @objc private func toggleSchedule() {
        config.schedule.enabled.toggle()
        do {
            try configStore.save(config)
        } catch {
            FileHandle.standardError.write(Data("Awake: could not save config: \(error)\n".utf8))
        }
        reconcile()
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func startManualSession() {
        guard state.currentSession == nil else { return }
        state.currentSession = Session(startDate: Date(), source: .manual)
        saveAndUpdate()
    }

    private func endSession(suppressSchedule: Bool) {
        guard let session = state.currentSession else { return }
        if suppressSchedule, session.source == .schedule {
            state.suppressedWindowStart = session.scheduleWindowStart
        }
        state.currentSession = nil
        saveAndUpdate()
    }

    private func reconcile() {
        let now = Date()
        if state.currentSession?.hasExpired(at: now) == true {
            endSession(suppressSchedule: false)
        }
        if state.currentSession == nil {
            do {
                if let session = try config.schedule.sessionToStart(
                    at: now,
                    currentSession: state.currentSession,
                    suppressedWindowStart: state.suppressedWindowStart
                ) {
                    state.currentSession = session
                    saveAndUpdate()
                }
            } catch {
                FileHandle.standardError.write(Data("Awake: invalid schedule: \(error)\n".utf8))
            }
        }
        if shouldEndForBattery() {
            endSession(suppressSchedule: true)
        }
        updateUI()
    }

    private func saveAndUpdate() {
        do {
            try stateStore.save(state)
        } catch {
            FileHandle.standardError.write(Data("Awake: could not save state: \(error)\n".utf8))
        }
        updateUI()
    }

    private func updateUI() {
        let active = state.currentSession != nil
        assertions.update(active: active, allowDisplaySleep: config.allowDisplaySleep)
        let symbol = active ? "sun.max.fill" : "sun.max"
        statusItem?.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Awake")
        rebuildMenu()
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        let status: String
        if let session = state.currentSession {
            status = "Active: \(session.source.rawValue)" + (session.endDate.map { ", ends at \(Self.timeFormatter.string(from: $0))" } ?? "")
        } else {
            status = "Inactive"
        }
        let statusMenuItem = NSMenuItem(title: status, action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        menu.addItem(.separator())

        let start = NSMenuItem(title: "Start Session", action: #selector(startSession), keyEquivalent: "")
        start.target = self
        start.isEnabled = state.currentSession == nil
        menu.addItem(start)
        let end = NSMenuItem(title: "End Session", action: #selector(endSessionFromMenu), keyEquivalent: "")
        end.target = self
        end.isEnabled = state.currentSession != nil
        menu.addItem(end)
        menu.addItem(.separator())

        let schedule = NSMenuItem(title: "Schedule enabled", action: #selector(toggleSchedule), keyEquivalent: "")
        schedule.target = self
        schedule.state = config.schedule.enabled ? .on : .off
        menu.addItem(schedule)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit Awake", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        statusItem?.menu = menu
    }

    private func shouldEndForBattery() -> Bool {
        guard state.currentSession != nil,
              let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sourceList = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef]
        else { return false }

        for source in sourceList {
            guard let description = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = description[kIOPSMaxCapacityKey] as? Int
            else { continue }
            if BatteryPolicy.shouldEnd(
                currentCapacity: current,
                maximumCapacity: maximum,
                thresholdPercent: config.lowBatteryPercent
            ) {
                return true
            }
        }
        return false
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

private extension Notification.Name {
    static let awakeStart = Notification.Name("com.charleslee.awake.start")
    static let awakeStop = Notification.Name("com.charleslee.awake.stop")
}
