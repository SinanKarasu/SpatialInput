// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SpatialInput",
    platforms: [
        .macOS(.v14),
        .visionOS(.v2),
    ],
    products: [
        .library(name: "SpatialInput", targets: ["SpatialInput"]),
    ],
    targets: [
        .target(name: "SpatialInput"),
        .testTarget(name: "SpatialInputTests", dependencies: ["SpatialInput"]),
    ]
)
