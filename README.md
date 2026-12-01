# Modular TCA App

This SwiftUI project contains a main application, an App Clip and eight Swift packages. The main app has a posts feed, a searchable product catalog and a Modules tab that exercises the shared packages.

## Run locally

1. Install Xcode with an iOS Simulator runtime compatible with the project's deployment targets. The package manifests require Swift 6.2 or newer. The main app targets iOS 26.0 and the App Clip targets iOS 26.2.
2. Open `TCAtest.xcodeproj` and let Xcode resolve packages.
3. Select `TCAtest` and run on an iPhone simulator. Use `MyAppClip` to build the App Clip. On-device invocation requires a signed App Clip experience. See [App Clip setup](MyAppClip/README.md).

The feed and App Clip use JSONPlaceholder. The catalog uses DummyJSON. The Modules demonstrations make live requests when selected. The package tests use injected clients, local fixtures and controllable clocks.

## Test

```sh
./Scripts/test-all-packages.sh
swift test --package-path Packages/NetworkCore
swift test --package-path Packages/AppClipFeature
```

[Architecture and module index](DOCUMENTATION.md) · [Test strategy and commands](TESTING.md)
