# Architecture and module guide

The two applications own SwiftUI entry points, assets, target settings and signing. Swift packages own features, contracts and implementations. Feature reducers receive clients through TCA dependencies. The packages use async/await for I/O and pass `Sendable` values across isolation boundaries.

## Module index

| Module | Responsibility | Internal dependencies |
|---|---|---|
| [BaseCore](Packages/BaseCore/README.md) | Logging, synchronization and shared utility types | — |
| [DomainCore](Packages/DomainCore/README.md) | Entities, value objects, repository contracts and domain rules | — |
| [NetworkCore](Packages/NetworkCore/README.md) | HTTP, transfers, bounded concurrency and response caching | BaseCore |
| [StorageCore](Packages/StorageCore/README.md) | Preferences, Keychain, file cache and Core Data | — |
| [DesignSystem](Packages/DesignSystem/README.md) | SwiftUI tokens, components and layout | — |
| [AppDependencies](Packages/AppDependencies/README.md) | Wiring for network and cache clients in TCA | NetworkCore, StorageCore |
| [AppFeature](Packages/AppFeature/README.md) | Splash, Home, Catalog, settings and Modules showcase | AppDependencies, DesignSystem, DomainCore, NetworkCore, StorageCore |
| [AppClipFeature](Packages/AppClipFeature/README.md) | Invocation parsing and single-post reducer | AppDependencies, DomainCore, NetworkCore |

`TCAtest` builds and embeds `MyAppClip`. Each application depends on its own feature package. AppDependencies and the feature packages depend on The Composable Architecture or its dependency libraries.

## Request flow

1. A view sends an action to its scoped store.
2. The reducer captures the input and starts a cancellable effect.
3. Its injected client builds a request, delegates to NetworkCore and maps the response to feature or domain models.
4. The reducer converts success or failure into state. Views render stable presentation errors and accessibility labels.

## Add a feature

1. Decide which values express domain rules and place them in DomainCore. Keep endpoint DTOs and UI state with their owning client or feature.
2. Use NetworkCore or StorageCore for I/O and expose a narrow feature client. Add a shared adapter to AppDependencies when multiple features use the same contract.
3. Implement state, actions and navigation in the owning reducer. Compose app screens in `AppFeature.MainFeature`.
4. Add success, error and cancellation coverage with `TestStore`. Inject a clock for timing behavior.
5. Use DesignSystem tokens and components in the view. Register main-app strings in `TCAtest/LocalizationKeys.swift` and `TCAtest/Localizable.xcstrings`. App Clip strings live in its own catalog.

See [Testing](TESTING.md) for executable checks and [App Clip](MyAppClip/README.md) for host and signing requirements.
