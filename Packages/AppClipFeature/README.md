# AppClipFeature

Parse invocation links and display a single post in either host.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Route URLs to `ClipRootFeature` and display `InvokedPostView`. New valid IDs replace pending requests. Missing and malformed posts have separate recovery paths.

- Add the `AppClipFeature` library product and `import AppClipFeature` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 26+, macOS 26+.
- Local packages in the [manifest](Package.swift) — [AppDependencies](../AppDependencies/README.md), [DomainCore](../DomainCore/README.md), [NetworkCore](../NetworkCore/README.md).
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

The platform host configures associated domains. The parser extracts a positive post ID. The client uses its own configured service for requests.

## Verification

Cover malformed and repeated parameters, unsupported schemes, request replacement, missing posts and retries with a deterministic client.

Run the following command from the repository root.

```sh
swift test --package-path Packages/AppClipFeature --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
