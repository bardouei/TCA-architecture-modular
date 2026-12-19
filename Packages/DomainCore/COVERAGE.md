# DomainCore test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**98.45% line coverage** · 381 of 387 executable lines covered · 6 uncovered.

**13 tests passed**, 0 failed, 0 skipped in `DomainCoreTests`.

## Suite results

| Suite | Passed |
|---|---:|
| EmailTests | 6 |
| GetUserUseCaseTests | 3 |
| MapNavigationTests | 2 |
| RoomBoundaryTests | 2 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [FloorScan.swift](Sources/Entities/FloorScan.swift) | 66 | 69 | 3 | 95.65% |
| [Email.swift](Sources/ValueObjects/Email.swift) | 52 | 54 | 2 | 96.30% |
| [MapNavigation.swift](Sources/Entities/MapNavigation.swift) | 242 | 243 | 1 | 99.59% |
| [EntityPost.swift](Sources/Entities/EntityPost.swift) | 5 | 5 | 0 | 100.00% |
| [User.swift](Sources/Entities/User.swift) | 5 | 5 | 0 | 100.00% |
| [GetUserUseCaseImpl.swift](Sources/UseCases/GetUserUseCaseImpl.swift) | 11 | 11 | 0 | 100.00% |

### Sources without executable lines in this report

These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.

- [DomainError.swift](Sources/Errors/DomainError.swift)
- [UserRepository.swift](Sources/Repositories/UserRepository.swift)
- [GetUserUseCase.swift](Sources/UseCases/GetUserUseCase.swift)

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `FloorScan.swift` has 3 uncovered lines.
- `Email.swift` has 2 uncovered lines.
- `MapNavigation.swift` has 1 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
