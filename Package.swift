// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HapticHover",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "HapticHover",
            path: "Sources"
        )
    ]
)
