# Modular TCA App

[Package guide](Packages/README.md) · [Coverage by package](COVERAGE.md) · [Application checks](HOST-TESTS.md)

This SwiftUI project contains a main application, an App Clip and eight Swift packages. The main app has a posts feed, a searchable product catalog and a Modules tab that exercises the shared packages.

## Where TCA fits

The five shared packages work independently of The Composable Architecture (TCA). BaseCore and DomainCore provide utilities and domain types. NetworkCore and StorageCore handle I/O. AppDependencies exposes clients through Swift Dependencies. DesignSystem contains reusable SwiftUI components.

Only AppFeature and AppClipFeature use TCA to manage state and effects. You can test a change to an HTTP client with SwiftPM before opening the app in Xcode.

## Run locally

1. Install Xcode with an iOS Simulator runtime compatible with the project's deployment targets. The package manifests require Swift 6.4 or newer. Both app targets support iOS 26.0 and newer.
2. Open `TCAtest.xcodeproj` and let Xcode resolve packages.
3. Select `TCAtest` and run on an iPhone simulator. Use `MyAppClip` to run the single-post App Clip. The installed app handles the same invocation links. See [App Clip setup](MyAppClip/README.md).

The feed and App Clip use JSONPlaceholder. The catalog uses DummyJSON. The Modules demonstrations make live requests when selected. The package tests use injected clients, local fixtures and controllable clocks.

## Test

```sh
./Scripts/test-all-packages.sh
swift test --package-path Packages/NetworkCore
swift test --package-path Packages/AppClipFeature
```

[Architecture, dependency graph and module guides](DOCUMENTATION.md) · [Test strategy and commands](TESTING.md)

[Contributing and versioning](CONTRIBUTING.md) · [Change log](CHANGELOG.md)
