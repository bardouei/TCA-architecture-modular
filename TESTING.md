# Testing

## Mac verification

Run the [package suite](COVERAGE.md) from the repository root with `python3 Scripts/package-coverage.py --output "$(mktemp -d)/run"`. Review [host results](HOST-TESTS.md) separately. This path requires no iOS runtime. Device and simulator commands below are optional and have separate prerequisites.

## Platform workflows

Run commands from the repository root with Xcode selected. The package script runs all eight test roots, continues after a failed suite and returns a nonzero exit status if any suite fails. It forwards SwiftPM arguments.

```sh
./Scripts/test-all-packages.sh --jobs 4
swift test --package-path Packages/StorageCore --filter CoreDataStoreTests
swift test --package-path Packages/AppClipFeature
```

Use `xcrun simctl list devices available` to select a simulator. The main app tests cover launch, the Modules tab and presentation of an invoked post. The App Clip scheme verifies the embedded host can build independently.

```sh
xcodebuild test -project TCAtest.xcodeproj -scheme TCAtest \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -parallel-testing-enabled NO \
  -only-testing:TCAtestTests -only-testing:TCAtestUITests/TCAtestUITests \
  CODE_SIGNING_ALLOWED=NO

xcodebuild build -project TCAtest.xcodeproj -scheme MyAppClip \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO

xcodebuild archive -project TCAtest.xcodeproj -scheme TCAtest \
  -destination 'generic/platform=iOS' -archivePath /tmp/TCAtest.xcarchive \
  CODE_SIGNING_ALLOWED=NO
```

## Fixtures and coverage

| Module | Exercise | Fixture |
|---|---|---|
| BaseCore | Concurrent mutations, logging thresholds and lazy messages | Lock-isolated counters and an in-memory log destination |
| DomainCore | Entity serialization, email validation and repository failures | JSON fixtures and a mock repository |
| NetworkCore | HTTP mapping, escaping, request policy, retries, priority, authenticated uploads and cancellation | Injected sessions, gated tasks and temporary files |
| StorageCore | Legacy preferences, typed replacement, cache cleanup, record isolation and SQLite reopening | Unique UserDefaults suites, injected secure stores and temporary Core Data stores |
| DesignSystem | Tokens and rendering at an accessibility text size | SwiftUI ImageRenderer |
| AppDependencies | Cache adapters and dependency override scope | Temporary cache directory and local dependency contexts |
| AppFeature | Reducer scoping, view reentry, search debounce, showcase cancellation and installed-app invocation | TCA TestStore, injected endpoint clients and TestClock |
| AppClipFeature | URL parsing, duplicate and superseded invocations, missing posts, retries and response identity | TCA TestStore and injected post client |

Unit and UI tests exercise deterministic fixtures. Use the Modules tab for live demo checks. The signed experience, domain association and StoreKit overlay require an iPhone and the configuration described in the [App Clip guide](MyAppClip/README.md).

## Reproduce CI problems

CI runs the package matrix, simulator tests, App Clip build, static analysis and an unsigned device archive. Scheduled jobs also run the main app unit tests with Address Sanitizer and Thread Sanitizer. Project app and test targets treat Swift warnings as errors. Third-party packages use their own compiler flags.

Xcode uses the checked-in workspace lockfile. Standalone SwiftPM test roots use their own resolution and can select different transitive versions. When comparing environments, record the toolchain, SDK, package pins and first failing diagnostic.

The application CI commands resolve strictly from the workspace lockfile and pass `-skipMacroValidation` for the pinned SwiftPM macros on the fresh runner. The workflow retains a read-only repository token. Local Xcode settings continue to control macro approval during interactive builds. CI boots a dedicated iPhone 17 before building, waits for boot to finish, and targets its UDID throughout. [The simulator script](Scripts/test-simulator.sh) runs the unit and UI suites serially with separate result bundles. Only an XCTest runner bootstrap crash in `handleStalledWait` before any UI case starts can trigger one clean restart of this disposable device. Other failures stop the job immediately. Failed test runs and bootstrap retries retain their logs and result bundles in the simulator-results artifact for seven days. The unsigned archive requires the package and application jobs to pass.

The [simulator job](.github/workflows/ci.yml) currently runs four tests. Its two filters select the following suites.

| Filter | Tests | Coverage |
|---|---:|---|
| `TCAtestTests` | 2 | [Localization keys and message interpolation](TCAtestTests/TCAtestTests.swift) |
| `TCAtestUITests/TCAtestUITests` | 2 | [Opening and closing an invoked post, navigating to the Modules tab](TCAtestUITests/TCAtestUITests.swift) |

The UI filter selects a single class. Running the entire UI test target also includes [the separate launch test](TCAtestUITests/TCAtestUITestsLaunchTests.swift).

Some SwiftPM versions copy the Core Data source model into the resource bundle. StorageCore uses an equivalent programmatic schema in that case. Build with Xcode or the Swift Build engine to check the compiled model, and use the native engine where available to exercise the alternate resource layout.
