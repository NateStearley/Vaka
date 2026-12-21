// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Vaka",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "Vaka", swiftSettings: [.defaultIsolation(MainActor.self)]),
        .testTarget(
            name: "VakaTests", dependencies: ["Vaka"],
            swiftSettings: [.defaultIsolation(MainActor.self)]),
    ]
)
