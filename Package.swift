// swift-tools-version: 6.0
import PackageDescription

// Builds the macOS app. The iOS app lives in iOS/Disque.xcodeproj; both compile Sources/Shared.
let package = Package(
    name: "Disque",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Disque", targets: ["Disque"])
    ],
    targets: [
        .executableTarget(
            name: "Disque",
            path: "Sources",
            sources: ["Disque", "Shared"]
        ),
        .testTarget(
            name: "DisqueTests",
            dependencies: ["Disque"],
            path: "Tests/DisqueTests"
        )
    ],
    swiftLanguageModes: [.v5]
)
