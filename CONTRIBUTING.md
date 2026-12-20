# Contributing

Start a branch from current `main` and open a focused pull request. Describe the affected packages, the behavior before and after the change and the checks you ran.

## Choose a test boundary

- For a reusable client or domain rule, add a SwiftPM test in the owning package. Keep TCA in the two feature packages.
- For a reducer, control the clock and override the relevant client. Test both a successful response and cancellation or failure.
- For navigation or an invocation link, exercise the host and the App Clip as appropriate. Record the simulator model and OS in the pull request.

From the repository root with Swift 6.4 or newer, run the affected package and then the package suite.

```sh
swift test --package-path Packages/NetworkCore
./Scripts/test-all-packages.sh --jobs 4
```

[Testing](TESTING.md) covers simulator and archive commands. CI checks the eight packages, the application and its UI, static analysis and an unsigned archive. Sanitizers run on the weekly schedule.

## Versioning

The application and App Clip share a marketing version and build number. Keep both targets aligned for a release. The sibling Swift packages use relative paths and ship together in this repository. Pin a commit for reproducible checkouts.

Describe incompatible API or storage changes and the migration in [Unreleased](CHANGELOG.md#unreleased). When preparing a version, record the date, supported platforms and corresponding commit. CI verifies unsigned archives. App Store distribution is a separate step.
