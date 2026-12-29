// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScoutCI",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "ci", path: "Sources"),
        .testTarget(name: "ChecksTests", dependencies: ["ci"], path: "Tests"),
    ]
)
