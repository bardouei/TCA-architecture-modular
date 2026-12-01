# AppFeature

AppFeature owns the main application's TCA composition. The root destination moves from `.splash` to `.main` when the splash finishes. The main reducer scopes Home and Catalog. Each feature owns its navigation stack.

| Screen | Owner | Inputs |
|---|---|---|
| Launch | `SplashFeature` | Injected clock |
| Home and post detail | `HomeFeature` / `PostDetail` | `PostsClient` |
| Catalog and product detail | `CatalogFeature` / `ProductDetailFeature` | `CatalogClient` and clock |
| Modules | `ModuleShowcaseModel` | Live network and storage demonstrations |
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

Home supports initial load, refresh, retry and cancellation. Catalog cancels an older request as soon as the query changes and waits 350 milliseconds before sending the latest query. Refresh starts immediately. Product details display images, price and the favorite toggle. Favorite state belongs to the current detail destination and is discarded when that destination is popped.

Use the Modules tab to exercise design components, app settings, HTTP requests, the request queue, file transfers and storage. The UI starts one demo operation at a time and cancels that task when its screen disappears.

## Test

Override `.postsClient` or `.catalogClient` in a `TestStore`. Use `TestClock` to advance splash timing or search debounce. Check reducer effects and state transitions with the macOS SwiftPM target.

```sh
swift test --package-path Packages/AppFeature
```
