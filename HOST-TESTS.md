# Modular TCA sample application checks

2026-12-19 UTC · Xcode 27.3 (27C47) · Swift 6.4.4 · macOS 27.3 on Apple Silicon

[Package results](COVERAGE.md) · [Guides](Packages/README.md)

## macOS host

**2 passed, 0 failed, 0 skipped.** The application entry files reached **91.43%** line coverage (96/105). The package sources have their own results.

| File | Covered | Executable | Coverage |
|---|---:|---:|---:|
| TCAtestApp.swift | 72 | 81 | 88.89% |
| LocalizationKeys.swift | 24 | 24 | 100.00% |

The hosted tests verify primary localization keys and interpolation of demo request results. `Scripts/test-macos-host.py` copies the Xcode project to a temporary directory, references the original sources and packages, switches the temporary app to macOS, isolates its bundle identifier and starts the sample in offline test mode. The original targets keep their iOS settings. This run excludes the embedded App Clip, UI automation and iOS-only code.

```sh
out="$(mktemp -d)"
python3 Scripts/test-macos-host.py "$out/Sample.xcresult"
xcrun xccov view --report "$out/Sample.xcresult"
```

## Generic iOS build

**Build for testing succeeded.** This check compiled the scheme for arm64 without signing, installation or test execution. There is no iOS host coverage measurement from this run. Use [the testing guide](TESTING.md) to plan runtime checks.

```sh
xcodebuild build-for-testing -project TCAtest.xcodeproj -scheme TCAtest \
  -destination 'generic/platform=iOS' -skipPackageUpdates \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO
```
