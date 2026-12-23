// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LooseLabels",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "LabelsCore", targets: ["LabelsCore"]),
    ],
    dependencies: [
        .package(path: "Packages/ColorBook"),
    ],
    targets: [
        .target(name: "LabelsCore", dependencies: ["ColorBook"]),
        .executableTarget(name: "labels-tool", dependencies: ["LabelsCore"]),
        .testTarget(name: "LabelsCoreTests", dependencies: ["LabelsCore", "ColorBook"]),
    ]
)
