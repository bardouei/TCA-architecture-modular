// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "AppClipFeature",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [.library(name: "AppClipFeature", targets: ["AppClipFeature"])],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-composable-architecture", exact: "1.26.2"),
        .package(path: "../AppDependencies"),
        .package(path: "../DomainCore"),
        .package(path: "../NetworkCore"),
    ],
    targets: [
        .target(
            name: "AppClipFeature",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "AppDependencies",
                "DomainCore",
                "NetworkCore",
            ]
        ),
        .testTarget(
            name: "AppClipFeatureTests",
            dependencies: [
                "AppClipFeature",
                "DomainCore",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
    ]
)
