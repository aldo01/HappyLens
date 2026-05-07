// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "HappyLensCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "HappyLensCore", targets: ["HappyLensCore"]),
    ],
    targets: [
        .target(
            name: "HappyLensCore",
            path: "Sources/HappyLensCore"
        ),
        .testTarget(
            name: "HappyLensCoreTests",
            dependencies: ["HappyLensCore"],
            path: "Tests/HappyLensCoreTests"
        )
    ]
)
