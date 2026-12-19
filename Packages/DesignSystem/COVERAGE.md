# DesignSystem test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**98.63% line coverage** · 288 of 292 executable lines covered · 4 uncovered.

**10 tests passed**, 0 failed, 0 skipped in `DesignSystemTests`.

## Suite results

| Suite | Passed |
|---|---:|
| ComponentRenderingTests | 5 |
| Design system foundations | 5 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [DSLoadingView.swift](Sources/Components/DSLoadingView.swift) | 86 | 90 | 4 | 95.56% |
| [DSBadge.swift](Sources/Components/DSBadge.swift) | 25 | 25 | 0 | 100.00% |
| [DSButton.swift](Sources/Components/DSButton.swift) | 75 | 75 | 0 | 100.00% |
| [DSCard.swift](Sources/Components/DSCard.swift) | 10 | 10 | 0 | 100.00% |
| [DSEmptyStateView.swift](Sources/Components/DSEmptyStateView.swift) | 33 | 33 | 0 | 100.00% |
| [DSSectionHeader.swift](Sources/Components/DSSectionHeader.swift) | 51 | 51 | 0 | 100.00% |
| [DSContainer.swift](Sources/Layout/DSContainer.swift) | 8 | 8 | 0 | 100.00% |

### Sources without executable lines in this report

These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.

- [DSColor.swift](Sources/Tokens/DSColor.swift)
- [DSRadius.swift](Sources/Tokens/DSRadius.swift)
- [DSSpacing.swift](Sources/Tokens/DSSpacing.swift)
- [DSTypography.swift](Sources/Tokens/DSTypography.swift)

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `DSLoadingView.swift` has 4 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
