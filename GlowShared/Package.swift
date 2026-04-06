// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GlowShared",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "GlowShared", targets: ["GlowShared"]),
    ],
    targets: [
        .target(name: "GlowShared", path: "Sources/GlowShared"),
    ]
)
