// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Vaka",
    platforms: [.macOS(.v15)],
    targets: [
        // Rules and shared types. No UI, no side effects beyond a marker file.
        .target(name: "VakaCore"),
        // The menu bar app.
        .executableTarget(
            name: "Vaka",
            dependencies: ["VakaCore"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        // The root helper that keeps the Mac awake with the lid closed.
        .executableTarget(name: "VakaHelper", dependencies: ["VakaCore"]),
        .testTarget(name: "VakaCoreTests", dependencies: ["VakaCore"]),
    ]
)
