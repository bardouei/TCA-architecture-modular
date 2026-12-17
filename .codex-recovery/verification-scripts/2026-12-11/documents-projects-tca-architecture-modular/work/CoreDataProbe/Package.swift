// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "CoreDataProbe",
    platforms: [.macOS(.v26)],
    dependencies: [.package(path: "/Users/sadeq/Documents/Projects/TCA-architecture-modular/Packages/StorageCore")],
    targets: [.executableTarget(
        name: "CoreDataProbe",
        dependencies: [.product(name: "StorageCore", package: "StorageCore")]
    )]
)
