# AppFeature

Compose the sample feed, product catalog and module showcase.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Create the root store in the host and pass it to `AppView`. The splash effect opens the main tabs. Each tab owns its navigation state. Supported invocation URLs present a post from AppClipFeature.

- Add the `AppFeature` library product and `import AppFeature` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 26+, macOS 26+.
- Local packages in the [manifest](Package.swift) — [NetworkCore](../NetworkCore/README.md), [StorageCore](../StorageCore/README.md), [DesignSystem](../DesignSystem/README.md), [DomainCore](../DomainCore/README.md), [AppDependencies](../AppDependencies/README.md), [AppClipFeature](../AppClipFeature/README.md).
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

Scope actions to the tab that owns them. Keep persistence and requests behind injected clients. The host registers system entry points and controls platform settings.

## Verification

Use a test clock for launch and debouncing. Cover failed requests, retries, search replacement, and transitions between posts and tabs.

Run the following command from the repository root.

```sh
swift test --package-path Packages/AppFeature --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
