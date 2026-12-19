# Package coverage

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**210 tests passed across 8 packages.** No failures or skips.

| Package | Passed | Covered | Executable | Missed | Line coverage |
|---|---:|---:|---:|---:|---:|
| [AppClipFeature](Packages/AppClipFeature/COVERAGE.md) | 10 | 181 | 399 | 218 | 45.36% |
| [AppDependencies](Packages/AppDependencies/COVERAGE.md) | 5 | 32 | 32 | 0 | 100.00% |
| [AppFeature](Packages/AppFeature/COVERAGE.md) | 20 | 396 | 2011 | 1615 | 19.69% |
| [BaseCore](Packages/BaseCore/COVERAGE.md) | 13 | 113 | 116 | 3 | 97.41% |
| [DesignSystem](Packages/DesignSystem/COVERAGE.md) | 10 | 288 | 292 | 4 | 98.63% |
| [DomainCore](Packages/DomainCore/COVERAGE.md) | 13 | 381 | 387 | 6 | 98.45% |
| [NetworkCore](Packages/NetworkCore/COVERAGE.md) | 110 | 1627 | 1723 | 96 | 94.43% |
| [StorageCore](Packages/StorageCore/COVERAGE.md) | 29 | 498 | 548 | 50 | 90.88% |
| **Total** | **210** | **3516** | **5508** | **1992** | **63.83%** |

## Method

Xcode ran one test target per package on Apple Silicon. Each result uses the matching test target and its own Sources directory. This avoids counting the same source again when a dependency is linked into another test bundle. The total divides the sum of covered lines by the sum of executable lines. Parameterized tests count once per test case.

This measures line execution. Tests, generated accessors, dependencies, application entry points and iOS-only code outside the macOS binary are excluded. Open [host results](HOST-TESTS.md) for separate checks.

## Reproduce

From the repository root with Xcode selected and Python 3.9 or newer, run

```sh
python3 Scripts/package-coverage.py --output "$(mktemp -d)/run"
```

The script creates a temporary workspace and Modules.xcresult in the specified new folder. It only replaces the Markdown reports after checking the target list and test counts. Use `--result PATH.xcresult` to reprocess a run from the same checkout. Keep raw bundles outside version control.

[Package index](Packages/README.md)
