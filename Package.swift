// swift-tools-version: 6.4
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "Dues",
    defaultLocalization: "ko",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "DuesCore", targets: ["DuesCore"]),
        .library(name: "DuesData", targets: ["DuesData"]),
        .library(name: "DuesFeatures", targets: ["DuesFeatures"]),
        .executable(name: "dues", targets: ["DuesCLI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.2"),
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk", from: "1.0.0"),
    ],
    targets: [
        .target(name: "DuesCore", swiftSettings: strict),
        .target(
            name: "DuesData", dependencies: ["DuesCore"], resources: [.process("Resources")],
            swiftSettings: strict),
        .target(name: "DuesFeatures", dependencies: ["DuesData"], swiftSettings: strict),
        .executableTarget(
            name: "DuesCLI",
            dependencies: [
                "DuesCore", "DuesData",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "MCP", package: "swift-sdk"),
            ],
            swiftSettings: strict
        ),
        .testTarget(name: "DuesCoreTests", dependencies: ["DuesCore"], swiftSettings: strict),
        .testTarget(name: "DuesDataTests", dependencies: ["DuesData"], swiftSettings: strict),
        .testTarget(
            name: "DuesFeaturesTests", dependencies: ["DuesFeatures"], swiftSettings: strict),
        .testTarget(
            name: "DuesCLITests", dependencies: ["DuesCLI"], exclude: ["Expected"],
            swiftSettings: strict),
    ],
    swiftLanguageModes: [.v6]
)
