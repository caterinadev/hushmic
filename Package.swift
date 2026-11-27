// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "hushmic",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "hushmic",
            path: "Sources/hushmic"
        )
    ]
)
