import Foundation

public struct AwakePaths: Sendable {
    public let directory: URL
    public let config: URL
    public let state: URL
    public let lidClosedMarker: URL

    public init(directory: URL) {
        self.directory = directory
        self.config = directory.appendingPathComponent("config.json")
        self.state = directory.appendingPathComponent("state.json")
        self.lidClosedMarker = directory.appendingPathComponent("lid-closed.marker")
    }

    public static func applicationSupport(fileManager: FileManager = .default) -> AwakePaths {
        let root = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return AwakePaths(directory: root.appendingPathComponent("Awake", isDirectory: true))
    }
}

public struct ConfigStore: Sendable {
    public let paths: AwakePaths

    public init(paths: AwakePaths) {
        self.paths = paths
    }

    public func load() throws -> Config {
        let data = try Data(contentsOf: paths.config)
        return try JSONDecoder.awake.decode(Config.self, from: data)
    }

    public func loadOrCreateDefault() throws -> Config {
        if FileManager.default.fileExists(atPath: paths.config.path) {
            return try load()
        }
        let config = Config.default
        try save(config)
        return config
    }

    public func save(_ config: Config) throws {
        try FileManager.default.createDirectory(at: paths.directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.awake.encode(config)
        try data.write(to: paths.config, options: .atomic)
    }
}

public struct StateStore: Sendable {
    public let paths: AwakePaths

    public init(paths: AwakePaths) {
        self.paths = paths
    }

    public func load() -> AwakeState {
        guard let data = try? Data(contentsOf: paths.state),
              let state = try? JSONDecoder.awake.decode(AwakeState.self, from: data)
        else { return AwakeState() }
        return state
    }

    public func save(_ state: AwakeState) throws {
        try FileManager.default.createDirectory(at: paths.directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.awake.encode(state)
        try data.write(to: paths.state, options: .atomic)
    }
}

extension JSONEncoder {
    static var awake: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

extension JSONDecoder {
    static var awake: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
