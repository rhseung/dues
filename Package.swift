// swift-tools-version: 6.4
import PackageDescription

// 멤버만 쓰는 파일도 그 모듈을 import해야 한다. 무엇에 기대는지 import만 보고 알 수 있다.
let strict: [SwiftSetting] = [
    .treatAllWarnings(as: .error), .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "Dues",
    defaultLocalization: "ko",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "DuesCore", targets: ["DuesCore"]),
        .library(name: "DuesData", targets: ["DuesData"]),
        .library(name: "DuesFeatures", targets: ["DuesFeatures"]),
        .library(name: "DuesCLIText", targets: ["DuesCLIText"]),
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
        .target(
            name: "DuesFeatures", dependencies: ["DuesCore", "DuesData"], swiftSettings: strict),
        .target(
            name: "DuesCLIText", resources: [.process("Localizable.xcstrings")],
            swiftSettings: strict),
        .executableTarget(
            name: "DuesCLI",
            dependencies: [
                "DuesCLIText", "DuesCore", "DuesData",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "MCP", package: "swift-sdk"),
            ],
            swiftSettings: strict
        ),
        .testTarget(name: "CatalogTests", swiftSettings: strict),
        .testTarget(name: "DuesCoreTests", dependencies: ["DuesCore"], swiftSettings: strict),
        .testTarget(
            name: "DuesDataTests", dependencies: ["DuesCore", "DuesData"], swiftSettings: strict),
        .testTarget(
            name: "DuesFeaturesTests", dependencies: ["DuesCore", "DuesData", "DuesFeatures"],
            swiftSettings: strict),
        .testTarget(
            name: "DuesCLITests", dependencies: ["DuesCLI"], exclude: ["Expected"],
            swiftSettings: strict),
    ],
    swiftLanguageModes: [.v6]
)
