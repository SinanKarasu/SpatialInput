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
        .library(name: "SpatialInputRealityKit", targets: ["SpatialInputRealityKit"]),
    ],
    targets: [
        .target(name: "SpatialInput"),
        .target(name: "SpatialInputRealityKit", dependencies: ["SpatialInput"]),
        .testTarget(name: "SpatialInputTests", dependencies: ["SpatialInput"]),
    ]
)
