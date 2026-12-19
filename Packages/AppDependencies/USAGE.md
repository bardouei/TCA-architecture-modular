# Using AppDependencies

[Overview](README.md) · [Coverage](COVERAGE.md)

This package registers the NetworkCore and StorageCore adapters with the Dependencies library. TCA features can use the same dependency keys. Feature code can receive a shared transport or cache and expose a narrower endpoint client beside its consumer.

| Dependency | Live | Test default |
|---|---|---|
| `networkClient` | `AnyNetworkClient.live` | A client that throws `NetworkError.invalidRequest` |
| `cache` | `CacheClient.disk()` | A cache miss with inert writes and deletes |

## Use an adapter

```swift
import AppDependencies
import ComposableArchitecture
import NetworkCore

@Reducer
struct FeedFeature {
    @Dependency(\.networkClient) var networkClient
    @Dependency(\.cache) var cache

    @ObservableState
    struct State: Equatable {}

    enum Action {
        case refresh
        case refreshFinished(Result<Int, Error>)
    }

    var body: some ReducerOf<Self> {
        Reduce { _, action in
            switch action {
            case .refresh:
                return .run { [networkClient, cache] send in
                    do {
                        let response = try await networkClient.send(NetworkRequest(path: "/posts"))
                        try await cache.save("feed", response.data)
                        await send(.refreshFinished(.success(response.data.count)))
                    } catch {
                        await send(.refreshFinished(.failure(error)))
                    }
                }
            case .refreshFinished:
                // Update screen state from the result in a real feature.
                return .none
            }
        }
    }
}
```

Override `networkClient` with `AnyNetworkClient` wrapping a fixture actor, or override the feature client at a higher level. For cache tests, use `CacheClient.disk(directory:)` with a temporary directory, or supply closures for the exact behavior under test.

```swift
let store = TestStore(initialState: FeedFeature.State()) {
    FeedFeature()
} withDependencies: {
    $0.cache = CacheClient(load: { _ in nil }, save: { _, _ in }, remove: { _ in })
}
```

Choose the live endpoint at the composition or client boundary. Convert infrastructure errors to user-facing failure cases in the owning reducer.

```sh
swift test --package-path Packages/AppDependencies
```

## Verify isolation

Start two test stores with different cache closures and the same logical key. Write a value through the first and confirm a miss in the second. For failures, return a transport error from the injected client and assert that the reducer leaves its loading state. Set overrides before starting any effect that captures the client.
