// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Otso",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/WhisperKit", from: "0.9.0"),
        .package(url: "https://github.com/soffes/HotKey", from: "0.2.0")
    ],
    targets: [
        .executableTarget(
            name: "Otso",
            dependencies: ["WhisperKit", "HotKey"],
            path: "Sources/Otso"
        )
    ]
)
