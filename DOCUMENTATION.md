# Architecture and module guide

The two applications own SwiftUI entry points, assets, target settings and signing. Swift packages own features, contracts and implementations. Feature reducers receive clients through TCA dependencies. The packages use async/await for I/O and pass `Sendable` values across isolation boundaries.

## Module index

[Integration guides](Packages/README.md) · [Package coverage](COVERAGE.md) · [Application checks](HOST-TESTS.md)

The sample keeps its own tabs, post invocation and component gallery. DomainCore also includes shared floor-plan models. Those models are reusable library code and do not add a scanner to this sample.

| Module | Responsibility | Internal dependencies |
|---|---|---|
| [BaseCore](Packages/BaseCore/README.md) | Logging, synchronization and shared utility types | — |
| [DomainCore](Packages/DomainCore/README.md) | Entities, repository contracts, floor geometry and navigation validation | — |
| [NetworkCore](Packages/NetworkCore/README.md) | HTTP, transfers, bounded concurrency and response caching | BaseCore |
| [StorageCore](Packages/StorageCore/README.md) | Preferences, Keychain, file cache and Core Data | — |
| [DesignSystem](Packages/DesignSystem/README.md) | SwiftUI tokens, components and layout | — |
| [AppDependencies](Packages/AppDependencies/README.md) | Wiring for network and cache clients in TCA | BaseCore, DomainCore, NetworkCore, StorageCore |
| [AppFeature](Packages/AppFeature/README.md) | Splash, Home, Catalog, settings, Modules showcase and post presentation | AppClipFeature, AppDependencies, DesignSystem, DomainCore, NetworkCore, StorageCore |
| [AppClipFeature](Packages/AppClipFeature/README.md) | Invocation parsing, single-post reducer and shared post screen | AppDependencies, DomainCore, NetworkCore |

`TCAtest` builds and embeds `MyAppClip`. The app root owns tabs and sheet presentation. The clip host imports the reusable single-post package directly. Both hosts render the same single-post view and use the same client. AppDependencies uses the Dependencies library to register shared adapters.

## Dependency graph

Arrows point from the consumer to its dependency. The module index lists the internal edges. App features also use TCA.

```mermaid
flowchart TD
    App[TCAtest] --> AppFeature
    Clip[MyAppClip] --> AppClipFeature
    App -. embeds .-> Clip
    AppFeature --> AppClipFeature
    AppFeature --> AppDependencies
    AppFeature --> DomainCore
    AppFeature --> DesignSystem
    AppFeature --> NetworkCore
    AppFeature --> StorageCore
    AppClipFeature --> AppDependencies
    AppClipFeature --> DomainCore
    AppClipFeature --> NetworkCore
    AppDependencies --> BaseCore
    AppDependencies --> DomainCore
    AppDependencies --> NetworkCore
    AppDependencies --> StorageCore
    NetworkCore --> BaseCore
```

## Use a module in another target

In Xcode, add the local package from `Packages/<Module>` and link the product with the matching name. For another local Swift package, declare a path dependency in its manifest and add the product to the consuming target. For example, a sibling package can use `.package(path: "../NetworkCore")` and `.product(name: "NetworkCore", package: "NetworkCore")`. Import the module where you use it.

Each module guide includes an API example and its test command. Start with the smallest dependency that provides what the target needs. Add dependency registration in AppDependencies for a shared capability and keep endpoint-specific clients beside their owning feature.

## Request flow

1. A view sends an action to its scoped store.
2. The reducer captures the input and starts a cancellable effect.
3. Its injected client builds a request, delegates to NetworkCore and maps the response to feature or domain models.
4. The reducer converts success or failure into state. Views render stable presentation errors and accessibility labels.

## Add a feature

1. Decide which values express domain rules and place them in DomainCore. Keep endpoint DTOs and UI state with their owning client or feature.
2. Use NetworkCore or StorageCore for I/O and expose a narrow feature client. Add a shared adapter to AppDependencies when multiple features use the same contract.
3. Implement state, actions and navigation in the owning reducer. Scope tab reducers in `AppFeature.MainFeature`. Keep transient presentation such as the invoked post at the app root.
4. Add success, error and cancellation coverage with `TestStore`. Inject a clock for timing behavior.
5. Use DesignSystem tokens and components in the view. Register main-app strings in `TCAtest/LocalizationKeys.swift` and `TCAtest/Localizable.xcstrings`. Shared post strings live in AppClipFeature’s package catalog. Clip-only controls use the MyAppClip catalog.

See [Testing](TESTING.md) for executable checks and [App Clip](MyAppClip/README.md) for host and signing requirements.
