# NetworkCore

Send requests, transfer files and control caching and concurrency.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Configure a `URLSessionNetworkClient` for the intended service. Pass `AnyNetworkClient` through the dependency boundary and map responses to domain values in the calling client.

- Add the `NetworkCore` library product and `import NetworkCore` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 18+, macOS 26+.
- Local packages in the [manifest](Package.swift) — [BaseCore](../BaseCore/README.md).
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

The caller owns session credentials, validation of service-specific payloads and presentation of errors. Keep private responses out of shared caches.

## Verification

Use an isolated session and deterministic responses to check status handling, cancellation, progress, cache policy and cleanup of temporary files.

Run the following command from the repository root.

```sh
swift test --package-path Packages/NetworkCore --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
