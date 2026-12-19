# BaseCore

Protect synchronous state and provide shared logging, errors and value helpers.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Use `LockIsolated` when a small, Sendable value must change atomically. Use `Logger` with an injected destination when the consumer needs to verify filtering or source information.

- Add the `BaseCore` library product and `import BaseCore` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 18+, macOS 26+.
- Local packages in the [manifest](Package.swift) — None.
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

Keep transport code, persistence and business policy outside this package. Avoid blocking work inside the lock. Never log credentials, request bodies or map data.

## Verification

Test concurrent increments, typed errors, log level filtering and lazy evaluation. Read the final snapshot after all writers finish.

Run the following command from the repository root.

```sh
swift test --package-path Packages/BaseCore --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
