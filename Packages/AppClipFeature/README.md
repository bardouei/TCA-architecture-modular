# AppClipFeature

AppClipFeature contains the hostless App Clip reducer, post client and invocation parser. [MyAppClip](../../MyAppClip/README.md) supplies the SwiftUI host, target configuration and assets.

```swift
import AppClipFeature
import ComposableArchitecture

let store = Store(initialState: ClipRootFeature.State(postId: 2)) {
    ClipRootFeature()
}
```

| Action | Behavior |
|---|---|
| `.task` | Start loading the current post |
| `.invocationURLReceived(URL)` | Parse a new ID, clear the old post and replace the active request |
| `.retryTapped` | Clear the failure and load the current ID again |
| `.cancelLoading` | Cancel the request and clear the loading indicator |
| `.postResponse` | Store the matching post or map the failure to a presentation state |

The parser uses a single `postId` or `id` query item when provided. Otherwise it reads the last path component. IDs must contain decimal digits, fit in an `Int` and be greater than zero. Duplicate or malformed recognized query items reject the invocation.

Override `.appClipPostClient.fetchPost` in `TestStore` to exercise reducers without HTTP requests. Tests cover URL variants, state replacement, malformed payloads, retry and cancellation.

```sh
swift test --package-path Packages/AppClipFeature
```
