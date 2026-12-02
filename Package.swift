// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Dots",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "DotsCore"),
        .executableTarget(name: "Dots", dependencies: ["DotsCore"]),
        .testTarget(name: "DotsCoreTests", dependencies: ["DotsCore"]),
    ]
)
