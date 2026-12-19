// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "AppClipFeature",
    defaultLocalization: "en",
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
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "AppClipFeatureTests",
            dependencies: [
                "AppClipFeature",
                "DomainCore",
                "NetworkCore",
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
