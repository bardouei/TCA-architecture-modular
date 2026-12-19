# AppDependencies

Expose scoped networking and cache clients to feature code.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Import `AppDependencies` where a reducer reads `networkClient` or `cache`. A feature-specific client can translate a transport response into a smaller result for its reducer.

- Add the `AppDependencies` library product and `import AppDependencies` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 18+, macOS 26+.
- Local packages in the [manifest](Package.swift) — [BaseCore](../BaseCore/README.md), [DomainCore](../DomainCore/README.md), [NetworkCore](../NetworkCore/README.md), [StorageCore](../StorageCore/README.md).
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

Configure live endpoints at the app boundary. Override dependency values on the store or task that consumes them. No global mutable test configuration is necessary.

## Verification

Override clients for each test. Verify test defaults, cache round trips and isolation between concurrent scopes.

Run the following command from the repository root.

```sh
swift test --package-path Packages/AppDependencies --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
