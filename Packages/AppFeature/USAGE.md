# Using AppFeature

[Overview](README.md) · [Coverage](COVERAGE.md)

AppFeature owns the main application's TCA composition. The root destination moves from `.splash` to `.main` when the splash finishes. The main reducer scopes Home, Catalog and Modules. Each feature owns its navigation stack.

| Screen | Owner | Inputs |
|---|---|---|
| Launch | `SplashFeature` | Injected clock |
| Home and post detail | `HomeFeature` / `PostDetail` | `PostsClient` |
| Catalog and product detail | `CatalogFeature` / `ProductDetailFeature` | `CatalogClient` and clock |
| Modules | `ModuleShowcaseFeature` | Injected demo client and live runner |
| Invoked post | `ClipRootFeature` from AppClipFeature | Parsed URL and an injected post client |
| Appearance and language | `AppSettings`, `AppearanceMode`, `AppLanguage` | Stable app storage keys |

## Compose the store

```swift
import AppFeature
import ComposableArchitecture
import SwiftUI

@main
struct ExampleApp: App {
    private let store = Store(initialState: AppFeature.State()) {
        AppFeature()
    }

    var body: some Scene {
        WindowGroup { AppView(store: store) }
    }
}
```

Create the root store once per app instance. Keep the reducer destination and the `AppView` case switch in sync when adding a root screen.

## Load, search and navigate

Home supports initial load, refresh, retry and cancellation. Catalog cancels an older request as soon as the query changes and waits 350 milliseconds before sending the latest query. The reducer tracks which query produced the displayed results and resumes a canceled query when the tab reappears. Refresh starts immediately. Product details display images, price and the favorite toggle. Favorite state belongs to the current detail destination and is discarded when that destination is popped.

Use the Modules tab to exercise design components, app settings, HTTP requests, the request queue, file transfers and storage. The Modules reducer tracks status and downloaded files. It allows one demo at a time and cancels active work when its screen disappears. The runner owns the concrete module calls. Use the injected demo client to test status and cancellation without reaching a demo endpoint.

Forward URLs to `.invocationURLReceived` if the host receives them outside the normal SwiftUI view lifecycle. AppView presents a scoped post store for a supported URL while preserving the underlying tab state. A later invocation updates the presented post.

## Test

Override `.postsClient` or `.catalogClient` in a `TestStore`. Use `TestClock` to advance splash timing or search debounce. Check reducer effects and state transitions with the macOS SwiftPM target.

```sh
swift test --package-path Packages/AppFeature
```

Run the client tests in isolation with `swift test --package-path Packages/AppFeature --filter ClientIntegrationTests`. The tests use the production request builders and decoders with an injected in-memory transport. They do not contact the demo services.

On macOS, `ScreenTests` measures SwiftUI layouts in an offscreen hosting view. It compares content heights across widths, row counts, and download states. These checks complement the app's UI tests, which exercise user interactions.
