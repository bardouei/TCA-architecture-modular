# BaseCore test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**97.41% line coverage** · 113 of 116 executable lines covered · 3 uncovered.

**13 tests passed**, 0 failed, 0 skipped in `BaseCoreTests`.

## Suite results

| Suite | Passed |
|---|---:|
| CoreTypesTests | 3 |
| ExtensionsTests | 3 |
| LockIsolatedTests | 2 |
| LoggerTests | 2 |
| SystemLoggingTests | 3 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [LogDestination.swift](Sources/Logging/LogDestination.swift) | 38 | 40 | 2 | 95.00% |
| [Logger.swift](Sources/Logging/Logger.swift) | 27 | 28 | 1 | 96.43% |
| [LockIsolated.swift](Sources/Concurrency/LockIsolated.swift) | 11 | 11 | 0 | 100.00% |
| [CoreError.swift](Sources/Errors/CoreError.swift) | 10 | 10 | 0 | 100.00% |
| [Collection+Extensions.swift](Sources/Extensions/Collection+Extensions.swift) | 6 | 6 | 0 | 100.00% |
| [Date+Extensions.swift](Sources/Extensions/Date+Extensions.swift) | 3 | 3 | 0 | 100.00% |
| [Optional+Extensions.swift](Sources/Extensions/Optional+Extensions.swift) | 6 | 6 | 0 | 100.00% |
| [String+Extensions.swift](Sources/Extensions/String+Extensions.swift) | 3 | 3 | 0 | 100.00% |
| [LogLevel.swift](Sources/Logging/LogLevel.swift) | 3 | 3 | 0 | 100.00% |
| [AppEnvironment.swift](Sources/Utilities/AppEnvironment.swift) | 6 | 6 | 0 | 100.00% |

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `LogDestination.swift` has 2 uncovered lines.
- `Logger.swift` has 1 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
