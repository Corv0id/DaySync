// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DaySyncCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "DaySyncCore", targets: ["DaySyncCore"])
    ],
    targets: [
        .target(name: "DaySyncCore"),
        .testTarget(name: "DaySyncCoreTests", dependencies: ["DaySyncCore"])
    ]
)
