# StorageCore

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

Preferences store supported primitives directly and encode other Codable types as JSON. Read a key with its declared type. Missing values throw `StorageError.notFound` and incompatible values throw `.decoding`.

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
struct Draft: Codable, Sendable {
    let text: String
}

let stack = try await CoreDataStack()
let database = CoreDataStore(stack: stack)
try await database.save(Draft(text: "Draft"), id: "draft-1")
let draft = try await database.fetch(Draft.self, id: "draft-1")
try await database.delete(Draft.self, id: "draft-1")
```

The packaged model is `CoreDataModel`. The default initializer creates the persistent store. Pass `storeURL:` to select an explicit SQLite file. Set `inMemory: true` for tests and ephemeral demonstrations. An explicit file URL is reserved for disk stores. The database upserts records by Swift type name and caller-provided ID. Keep type names distinct and plan a data migration before renaming a persisted type. Reuse one database store for a feature or app so its Core Data context schedules writes consistently.

```sh
swift test --package-path Packages/StorageCore
```
