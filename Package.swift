// swift-tools-version:6.0
import PackageDescription

// Layers (each depends only on the ones above it):
//
//   Core             notes, melodies, pitch detection, practice scoring, storage — Foundation only, unit-tested
//   Platform         macOS integrations: piano synth, microphone, appearance, interface language
//   UI               design system, strings, environment values, staff & keyboard drawing — SwiftUI, no app state
//   Features/*       one module per screen: Library, Practice, Settings
//   Fasol            the app: composition root, windows, menus
let package = Package(
    name: "Fasol",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Fasol", targets: ["Fasol"]),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "Platform", dependencies: ["Core"]),
        .target(name: "UI", dependencies: ["Core"]),
        .target(name: "LibraryFeature", dependencies: ["Core", "UI"], path: "Sources/Features/Library"),
        .target(name: "PracticeFeature", dependencies: ["Core", "Platform", "UI"], path: "Sources/Features/Practice"),
        .target(name: "SettingsFeature", dependencies: ["Core", "Platform", "UI"], path: "Sources/Features/Settings"),
        .executableTarget(
            name: "Fasol",
            dependencies: ["Core", "Platform", "UI", "LibraryFeature", "PracticeFeature", "SettingsFeature"]
        ),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
    ],
    swiftLanguageModes: [.v5]
)
