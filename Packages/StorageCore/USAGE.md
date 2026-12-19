# Using StorageCore

[Overview](README.md) · [Coverage](COVERAGE.md)

StorageCore provides persistence contracts, concrete stores and small use cases. `StorageFacade` groups preferences, secure storage and the database at the composition boundary.

| Requirement | API | Typical data |
|---|---|---|
| Preferences | `KeyValueStore` / `UserDefaultsStore` | Theme, flags and last selection |
| Secrets | `SecureStore` / `KeychainStore` | Credentials and auth tokens |
| Rebuildable data | `CacheService` / `DiskCache` | Encoded responses and images |
| Durable records | `DatabaseStore` / `CoreDataStore` | Codable application values |

## Preferences and secure data

```swift
import Foundation
import StorageCore

let preferences = UserDefaultsStore()
let appearance = StorageKey("appearance.mode")
try await preferences.set("dark", for: appearance)
let mode = try await preferences.get(String.self, for: appearance)
```

Use the store to read and write keys it owns. It can read earlier raw Boolean, string, numeric and JSON values. New Boolean values carry a type marker so a same-valued number and Boolean can replace one another reliably. Use separate keys for direct `@AppStorage` bindings. Missing values throw `StorageError.notFound` and incompatible values throw `.decoding`.

```swift
func storeToken(_ token: String) async throws {
    let secureStore = KeychainStore(service: "com.example.app.auth")
    try await DefaultSaveAuthTokenUseCase(secureStore: secureStore).execute(token: token)
    _ = try await DefaultLoadAuthTokenUseCase(secureStore: secureStore).execute()
}
```

Keep a stable Keychain service name. Items use `AfterFirstUnlockThisDeviceOnly`. Clear tokens with `DefaultClearAuthTokenUseCase`. Keep credentials out of general caches and logs.

## Cache and database

```swift
let directory = FileManager.default.temporaryDirectory.appending(path: "ExampleCache")
let cache = DiskCache(directory: directory)
try await cache.save("feed", Data("sample".utf8))
let bytes = try await cache.load("feed")
try await cache.remove("feed")
```

A cache miss returns `nil`. Use a dedicated directory and reuse one store for that directory when operation ordering matters. Writes are atomic, and removing an absent entry succeeds. The existing encoded filename format stays compatible with earlier cached data.

```swift
struct Draft: StorageRecord {
    static let storageTypeIdentifier = "com.example.notes.draft"
    let text: String
}

let stack = try await CoreDataStack()
let database = CoreDataStore(stack: stack)
try await database.save(Draft(text: "Draft"), id: "draft-1")
let draft = try await database.fetch(Draft.self, id: "draft-1")
try await database.delete(Draft.self, id: "draft-1")
```

The packaged model is `CoreDataModel`. The default initializer creates the persistent store. Pass `storeURL:` to select an explicit SQLite file. Set `inMemory: true` for tests and ephemeral demonstrations. An explicit file URL is reserved for disk stores. The database upserts records by type identifier and caller-provided ID. The default type identifier includes the Swift module and type nesting. Use `StorageRecord` with a unique stable identifier for durable records that can move across modules or change names. Keep one identifier per record schema and handle schema changes in its Codable implementation.

Xcode compiles the packaged schema into `CoreDataModel.momd`. SwiftPM versions that bundle the source directory instead use an equivalent in-code model. The regression suite checks that the two models identify the same SQLite store schema.

Earlier versions used an unqualified type name. A read or write adopts a legacy row when the requested type can decode its payload. Legacy data already overwritten by an earlier name collision cannot be recovered by this upgrade. For old same-named types with compatible payloads, use a migration that knows which type owns the record before invoking the generic store. Test upgrades against a copy of the real SQLite database.

Reuse one database store for a feature or app so its Core Data context schedules writes consistently. The package includes the privacy manifest for app-local preferences. [Apple's privacy manifest guide](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)

```sh
swift test --package-path Packages/StorageCore
```

## Isolate test data

Give each test a unique cache directory and preference suite. Await outstanding writes before reading back or deleting fixtures. Simulate a missing item separately from a decoding failure. For a logout, clear only records owned by the active account and verify that another account can still open its own records.
