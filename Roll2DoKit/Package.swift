// swift-tools-version: 6.2

import PackageDescription

/// What the app and its widgets share. The app keeps its screens.
let package = Package(
    name: "Roll2DoKit",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "Roll2DoCore", targets: ["Roll2DoCore"]),
        .library(name: "Roll2DoUI", targets: ["Roll2DoUI"]),
    ],
    targets: [
        // Tasks, the database and the rules. Never imports SwiftUI.
        .target(name: "Roll2DoCore", swiftSettings: concurrency),
        // The die and its ring. They draw what they're given and store nothing.
        .target(name: "Roll2DoUI", dependencies: ["Roll2DoCore"], swiftSettings: concurrency),
    ]
)

/// The same rules as the app target ("Approachable Concurrency" in Xcode), so
/// code behaves the same on both sides.
var concurrency: [SwiftSetting] {
    [
        .enableUpcomingFeature("InferIsolatedConformances"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
    ]
}
