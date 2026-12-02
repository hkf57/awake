// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Awake",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "AwakeCore", targets: ["AwakeCore"]),
        .executable(name: "Awake", targets: ["Awake"]),
    ],
    targets: [
        .target(name: "AwakeCore"),
        .executableTarget(
            name: "Awake",
            dependencies: ["AwakeCore"]
        ),
        .testTarget(
            name: "AwakeCoreTests",
            dependencies: ["AwakeCore"],
            swiftSettings: [
                .unsafeFlags([
                    "-plugin-path",
                    "/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing",
                ]),
            ]
        ),
    ]
)
