// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Farpoint",
    platforms: [.macOS(.v14)],
    targets: [
        // Pure timing and state logic. No AppKit, fully unit-tested.
        .target(
            name: "FarpointCore",
            path: "Sources/FarpointCore"
        ),
        // The menu bar app: wires system events in, draws state out.
        .executableTarget(
            name: "Farpoint",
            dependencies: ["FarpointCore"],
            path: "Sources/Farpoint"
        ),
        .testTarget(
            name: "FarpointCoreTests",
            dependencies: ["FarpointCore"],
            path: "Tests/FarpointCoreTests"
        ),
    ]
)
