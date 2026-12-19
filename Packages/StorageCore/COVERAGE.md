# StorageCore test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**90.88% line coverage** · 498 of 548 executable lines covered · 50 uncovered.

**29 tests passed**, 0 failed, 0 skipped in `StorageCoreTests`.

## Suite results

| Suite | Passed |
|---|---:|
| CoreDataStoreTests | 7 |
| DeleteEntityUseCaseTests | 1 |
| PreferenceAndAuthUseCaseTests | 3 |
| DiskCacheTests | 2 |
| InMemoryDatabaseStoreTests | 3 |
| KeychainStoreTests | 1 |
| LoadEntityUseCaseTests | 2 |
| SaveEntityUseCaseTests | 1 |
| StorageErrorTests | 2 |
| StorageKeyTests | 3 |
| UserDefaultsStoreTests | 4 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [StorageFacade.swift](Sources/Infrastructure/Facade/StorageFacade.swift) | 0 | 5 | 5 | 0.00% |
| [UserDefaultsStore.swift](Sources/Infrastructure/UserDefaults/UserDefaultsStore.swift) | 55 | 66 | 11 | 83.33% |
| [DiskCache.swift](Sources/Infrastructure/Cache/DiskCache.swift) | 53 | 61 | 8 | 86.89% |
| [KeychainStore.swift](Sources/Infrastructure/Keychain/KeychainStore.swift) | 71 | 81 | 10 | 87.65% |
| [CoreDataStack.swift](Sources/Infrastructure/CoreData/CoreDataStack.swift) | 96 | 105 | 9 | 91.43% |
| [CoreDataStore.swift](Sources/Infrastructure/CoreData/CoreDataStore.swift) | 158 | 165 | 7 | 95.76% |
| [KeychainQuery.swift](Sources/Infrastructure/Keychain/KeychainQuery.swift) | 7 | 7 | 0 | 100.00% |
| [StorageKey.swift](Sources/Models/StorageKey.swift) | 1 | 1 | 0 | 100.00% |
| [StorageLoggerProtocol.swift](Sources/Protocols/StorageLoggerProtocol.swift) | 4 | 4 | 0 | 100.00% |
| [ClearAuthTokenUseCase.swift](Sources/UseCases/Auth/ClearAuthTokenUseCase.swift) | 6 | 6 | 0 | 100.00% |
| [LoadAuthTokenUseCase.swift](Sources/UseCases/Auth/LoadAuthTokenUseCase.swift) | 10 | 10 | 0 | 100.00% |
| [SaveAuthTokenUseCase.swift](Sources/UseCases/Auth/SaveAuthTokenUseCase.swift) | 7 | 7 | 0 | 100.00% |
| [DeleteEntityUseCase.swift](Sources/UseCases/Database/DeleteEntityUseCase.swift) | 6 | 6 | 0 | 100.00% |
| [LoadEntityUseCase.swift](Sources/UseCases/Database/LoadEntityUseCase.swift) | 6 | 6 | 0 | 100.00% |
| [SaveEntityUseCase.swift](Sources/UseCases/Database/SaveEntityUseCase.swift) | 6 | 6 | 0 | 100.00% |
| [LoadPreferenceUseCase.swift](Sources/UseCases/Preferences/LoadPreferenceUseCase.swift) | 6 | 6 | 0 | 100.00% |
| [SavePreferenceUseCase.swift](Sources/UseCases/Preferences/SavePreferenceUseCase.swift) | 6 | 6 | 0 | 100.00% |

### Sources without executable lines in this report

These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.

- [StorageError.swift](Sources/Models/StorageError.swift)
- [CacheService.swift](Sources/Protocols/CacheService.swift)
- [DatabaseStore.swift](Sources/Protocols/DatabaseStore.swift)
- [KeyValueStore.swift](Sources/Protocols/KeyValueStore.swift)
- [SecureStore.swift](Sources/Protocols/SecureStore.swift)
- [StorageFacadeProtocol.swift](Sources/Protocols/StorageFacadeProtocol.swift)

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `UserDefaultsStore.swift` has 11 uncovered lines.
- `KeychainStore.swift` has 10 uncovered lines.
- `CoreDataStack.swift` has 9 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
