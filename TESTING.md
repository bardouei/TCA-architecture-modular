# Testing

## Local commands

Run these commands from the repository root with Xcode selected.

```sh
./Scripts/test-all-packages.sh
swift test --package-path Packages/AppFeature
swift test --package-path Packages/AppClipFeature
```

The script runs all eight packages, reports every failed package and returns a nonzero exit status if any suite fails. It forwards SwiftPM flags such as `--jobs 4`.

Run the application tests on an available simulator. Use `xcrun simctl list devices available` to choose a destination.

```sh
xcodebuild test -project TCAtest.xcodeproj -scheme TCAtest \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:TCAtestTests \
  -only-testing:TCAtestUITests/TCAtestUITests/testLaunchAndNavigateToModuleShowcase

xcodebuild build -project TCAtest.xcodeproj -scheme MyAppClip \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

## Coverage and isolation

| Layer | What to exercise | Fixture |
|---|---|---|
| Base and domain | Value validation, serialization and repository error propagation | In-memory values and mock repositories |
| Network | HTTP mapping, retry budgets, request identity, cancellation, priority and FIFO scheduling, and transfer files | Injected sessions, gated tasks and temporary files |
| Storage | Primitive types, preference and token use cases, cache cleanup, Core Data upserts and reopening SQLite stores | Unique UserDefaults suites, injected secure stores and temporary SQLite files |
| App dependencies | Adapters and dependency overrides | Temporary disk directory and test dependency context |
| Main feature and App Clip | Loading, errors, navigation, debounce cancellation, refresh, superseded invocations and response identity | TCA `TestStore`, injected clients and `TestClock` |
| Main application | App composition and navigation to the Modules tab | `--ui-testing` with deterministic clients |

App Clip reducer tests run in SwiftPM. Test invocation from an actual App Clip experience separately on a signed device. The public demo endpoints are used for manual checks.

## Dependencies and CI

The manifests pin TCA 1.26.2, swift-dependencies 1.17.1 and xctest-dynamic-overlay 1.13.0. Xcode uses its workspace lockfile. Independent SwiftPM test roots resolve within their manifests and may select different transitive versions. When debugging a discrepancy, record the SDK, Swift version and resolved pins.

CI runs the package matrix, application tests, App Clip build and static analysis on macOS. Scheduled jobs run the main app tests with Address Sanitizer and Thread Sanitizer.

On Xcode 27.2 with Swift 6.4.2, the iOS package build can fail in the transitive `swift-perception` dependency with an unavailable `Bindable` conformance. The SwiftPM macOS suites and the iOS application builds are separate checks. Record the first compiler error and resolved version when evaluating an Xcode upgrade.
