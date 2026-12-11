// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AppDependencies",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(
            name: "AppDependencies",
            targets: ["AppDependencies"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-dependencies", exact: "1.17.1"),
        .package(path: "../NetworkCore"),
        .package(path: "../StorageCore")
    ],
    targets: [
        .target(
            name: "AppDependencies",
            dependencies: [
                .product(name: "Dependencies", package: "swift-dependencies"),
                "NetworkCore",
                "StorageCore"
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "AppDependenciesTests",
            dependencies: [
                "AppDependencies",
                "NetworkCore",
                .product(name: "Dependencies", package: "swift-dependencies"),
            ],
            path: "Tests/AppDependenciesTests"
        ),
    ]
)
