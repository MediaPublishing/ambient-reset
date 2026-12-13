// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "AmbientReset",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "AmbientResetCore", targets: ["AmbientResetCore"]),
        .executable(name: "AmbientReset", targets: ["AmbientResetApp"]),
        .executable(name: "AmbientResetCoreChecks", targets: ["AmbientResetCoreChecks"])
    ],
    targets: [
        .target(name: "AmbientResetCore"),
        .executableTarget(
            name: "AmbientResetApp",
            dependencies: ["AmbientResetCore"]
        ),
        .executableTarget(
            name: "AmbientResetCoreChecks",
            dependencies: ["AmbientResetCore"]
        ),
        .testTarget(name: "AmbientResetAppTests", dependencies: ["AmbientResetApp", "AmbientResetCore"])
    ]
)
