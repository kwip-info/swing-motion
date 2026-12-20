// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SwingMotion",
    platforms: [.macOS(.v14), .iOS(.v17), .watchOS(.v10)],
    products: [
        .library(name: "SwingMotion", targets: ["SwingMotion"]),
        .executable(name: "replay", targets: ["Replay"]),
        .executable(name: "swing-trace", targets: ["SwingTrace"])
    ],
    targets: [
        .target(name: "SwingMotion"),
        .executableTarget(name: "Replay", dependencies: ["SwingMotion"]),
        .executableTarget(name: "SwingTrace", dependencies: ["SwingMotion"]),
        .testTarget(name: "SwingMotionTests", dependencies: ["SwingMotion"])
    ]
)
