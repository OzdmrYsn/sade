// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Sade",
    defaultLocalization: "tr",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "SadeCore",
            path: "Sources/SadeCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "Sade",
            dependencies: ["SadeCore"],
            path: "Sources/Sade",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "SadeTests",
            dependencies: ["SadeCore"],
            path: "Tests/SadeTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
