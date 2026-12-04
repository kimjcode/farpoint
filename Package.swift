// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Farpoint",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Farpoint",
            path: "Sources/Farpoint"
        )
    ]
)
