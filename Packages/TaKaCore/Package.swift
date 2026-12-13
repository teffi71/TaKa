// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TaKaCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "TaKaCore", targets: ["TaKaCore"])
    ],
    targets: [
        .target(name: "TaKaCore"),
        .testTarget(name: "TaKaCoreTests", dependencies: ["TaKaCore"])
    ]
)
