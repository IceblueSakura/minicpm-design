// swift-tools-version: 6.3
import PackageDescription

// Shared content and interaction pieces for the iOS and macOS apps: the theme environment, resource and model-switch
// views, measurements and the Markdown renderer. Its words live in Resources/Localizable.xcstrings and are read from
// `Bundle.module` through `L(_:)`, so both apps show the same translations. Nothing here opens a sheet, popover, inspector or navigation stack:
// the platform shells own the containers, and these views fill them.
let swiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "MiniCPMUI",
    defaultLocalization: "zh-Hans",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    products: [.library(name: "MiniCPMUI", targets: ["MiniCPMUI"])],
    dependencies: [.package(path: "../MiniCPMCore")],
    targets: [
        .target(
            name: "MiniCPMUI",
            dependencies: [.product(name: "MiniCPMCore", package: "MiniCPMCore")],
            resources: [.process("Resources")],
            swiftSettings: swiftSettings
        ),
    ]
)
