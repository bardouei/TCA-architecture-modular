# StorageCore

Persist preferences, secrets, cache entries and structured records.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Use `StorageFacade` at the composition boundary. Choose `UserDefaultsStore` for preferences, `KeychainStore` for secrets, `DiskCache` for replaceable files and `CoreDataStore` for durable records.

- Add the `StorageCore` library product and `import StorageCore` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 18+, macOS 26+.
- Local packages in the [manifest](Package.swift) — None.
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

Define ownership and retention before choosing a store. A cache miss is recoverable. Keep credentials and user-created drafts out of evictable caches.

## Verification

Use isolated defaults suites, temporary directories and test stores. Check corrupt records, missing keys, re-opening a store and concurrent updates.

Run the following command from the repository root.

```sh
swift test --package-path Packages/StorageCore --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
