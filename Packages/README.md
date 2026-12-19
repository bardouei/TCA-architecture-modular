# Package guide

All eight packages build with Swift tools 6.4 and Swift 6 language mode. Preserve the sibling directory names when moving a package with relative dependencies. Use Xcode to open the application project or the individual Package.swift.

| Package | Responsibility | Integration | Tests |
|---|---|---|---|
| [AppClipFeature](AppClipFeature/README.md) | Parse invocation links and display a single post in either host. | [Guide](AppClipFeature/USAGE.md) | [Results](AppClipFeature/COVERAGE.md) |
| [AppDependencies](AppDependencies/README.md) | Expose scoped networking and cache clients to feature code. | [Guide](AppDependencies/USAGE.md) | [Results](AppDependencies/COVERAGE.md) |
| [AppFeature](AppFeature/README.md) | Compose the sample feed, product catalog and module showcase. | [Guide](AppFeature/USAGE.md) | [Results](AppFeature/COVERAGE.md) |
| [BaseCore](BaseCore/README.md) | Protect synchronous state and provide shared logging, errors and value helpers. | [Guide](BaseCore/USAGE.md) | [Results](BaseCore/COVERAGE.md) |
| [DesignSystem](DesignSystem/README.md) | Share native SwiftUI tokens and components across the sample screens. | [Guide](DesignSystem/USAGE.md) | [Results](DesignSystem/COVERAGE.md) |
| [DomainCore](DomainCore/README.md) | Validate user records, floor geometry and navigation plans. | [Guide](DomainCore/USAGE.md) | [Results](DomainCore/COVERAGE.md) |
| [NetworkCore](NetworkCore/README.md) | Send requests, transfer files and control caching and concurrency. | [Guide](NetworkCore/USAGE.md) | [Results](NetworkCore/COVERAGE.md) |
| [StorageCore](StorageCore/README.md) | Persist preferences, secrets, cache entries and structured records. | [Guide](StorageCore/USAGE.md) | [Results](StorageCore/COVERAGE.md) |

## Where to make a change

1. Put portable values, validation and routing rules in DomainCore. Use BaseCore for small cross-cutting primitives.
2. Implement transport and persistence in NetworkCore and StorageCore. Register their adapters in AppDependencies. Override clients per test.
3. Compose workflows in AppFeature and compact experiences in AppClipFeature. Keep reusable presentation components in DesignSystem.
4. Keep lifecycle, platform capabilities and signing in the application host.

The five shared packages are BaseCore, DomainCore, NetworkCore, StorageCore and AppDependencies. Feedar Scan and Feedar Map Studio also share AppFeature, AppClipFeature and the Feedar design resources. The TCA sample retains its feed, catalog, post invocation and native component gallery. When synchronizing, compare sources, tests and manifests separately from measured coverage.

[Run all packages](../COVERAGE.md) · [Host checks and limitations](../HOST-TESTS.md)
