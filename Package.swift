// swift-tools-version: 6.4
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "Dues",
    defaultLocalization: "ko",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "DuesCore", targets: ["DuesCore"]),
        .library(name: "DuesData", targets: ["DuesData"]),
        .executable(name: "dues", targets: ["DuesCLI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.2")
    ],
    targets: [
        .target(name: "DuesCore", swiftSettings: strict),
        .target(name: "DuesData", dependencies: ["DuesCore"], swiftSettings: strict),
        .executableTarget(
            name: "DuesCLI",
            dependencies: [
                "DuesCore", "DuesData",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            swiftSettings: strict
        ),
        .testTarget(name: "DuesCoreTests", dependencies: ["DuesCore"], swiftSettings: strict),
        .testTarget(name: "DuesDataTests", dependencies: ["DuesData"], swiftSettings: strict),
    ],
    swiftLanguageModes: [.v6]
)
