// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GolfScoring",
    platforms: [.iOS("26.0"), .macOS("15.0")],
    products: [
        .library(name: "GolfScoring", targets: ["GolfScoring"]),
    ],
    targets: [
        .target(name: "GolfScoring"),
        .testTarget(name: "GolfScoringTests", dependencies: ["GolfScoring"]),
    ]
)
