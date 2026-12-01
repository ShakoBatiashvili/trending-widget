// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TrendingKit",
    platforms: [.macOS(.v14)],
    products: [.library(name: "TrendingKit", targets: ["TrendingKit"])],
    targets: [
        .target(name: "TrendingKit"),
        .executableTarget(name: "trendingctl", dependencies: ["TrendingKit"]),
        .testTarget(
            name: "TrendingKitTests",
            dependencies: ["TrendingKit"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
