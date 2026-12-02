import AppKit
import AwakeCore
import Foundation

@main
struct AwakeMain {
    @MainActor
    static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if !arguments.isEmpty {
            exit(AwakeCLI.run(arguments))
        }

        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let paths = AwakePaths.applicationSupport()
        let config: Config
        do {
            config = try ConfigStore(paths: paths).loadOrCreateDefault()
        } catch {
            FileHandle.standardError.write(Data("Awake: invalid config; using defaults: \(error)\n".utf8))
            config = .default
        }
        let delegate = AppDelegate(paths: paths, config: config)
        application.delegate = delegate
        application.run()
    }
}
