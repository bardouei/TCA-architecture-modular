# Using AppClipFeature

[Overview](README.md) · [Coverage](COVERAGE.md)

AppClipFeature owns the single-post reducer, post client, invocation parser and localized SwiftUI content shared by [MyAppClip](../../MyAppClip/README.md) and the full app. Add the `AppClipFeature` product to a host that needs the single-post flow. The host owns delivery of invocation URLs and any platform-specific controls.

```swift
import AppClipFeature
import ComposableArchitecture
import SwiftUI

struct ClipScreen: View {
    let store = Store(initialState: ClipRootFeature.State(postId: ClipRootFeature.samplePostID)) {
        ClipRootFeature()
    }

    var body: some View {
        InvokedPostView(store: store)
            .onOpenURL { store.send(.invocationURLReceived($0)) }
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                if let url = activity.webpageURL {
                    store.send(.invocationURLReceived(url))
                }
            }
    }
}
```

| Input | Behavior |
|---|---|
| Initial view appearance | Load the current post once the view is visible |
| New valid invocation | Clear the prior post and replace the active request |
| Duplicate invocation | Keep a loaded post or its active request |
| Invalid invocation | Cancel pending work and offer the sample post |
| HTTP 404 or 410 | Show the missing-post state and offer the sample post |
| Connection or payload failure | Show an explanatory message and allow retry |

Accepted routes are HTTPS `/clip?postId=<id>`, `/clip?id=<id>`, and `/posts/<id>`. A recognized query ID takes precedence on a post route. The ID must consist of ASCII decimal digits, fit in an `Int`, and be greater than zero. Missing, duplicate and malformed IDs, unrelated routes and credential-bearing URLs are rejected. Hosts choose their actual associated domains. The parser extracts an ID and the client requests it from the API already configured in `networkClient`.

Override `appClipPostClient.fetchPost` in a `TestStore` for deterministic replies. Use `TestClock` for delayed replies. Test a later invocation while there is an active request, and verify a reply's post ID matches the requested value.

```sh
swift test --package-path Packages/AppClipFeature
```
