// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Meter",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "MeterCore", targets: ["MeterCore"]),
        .executable(name: "Meter", targets: ["Meter"]),
    ],
    targets: [
        .target(name: "MeterCore"),
        .executableTarget(name: "Meter", dependencies: ["MeterCore"]),
        .executableTarget(name: "meter-selftest", dependencies: ["MeterCore"]),
    ],
    swiftLanguageVersions: [.v5]
)
