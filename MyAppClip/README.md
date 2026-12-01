# MyAppClip

MyAppClip is the iOS host for [AppClipFeature](../Packages/AppClipFeature/README.md). It starts with post 2 and forwards both `onOpenURL` and browsing user activities to the reducer.

```text
https://example.com/clip?postId=12
https://example.com/posts/12
```

Select `MyAppClip` in Xcode and build for an iOS 26.2 or newer target. For a signed device experience, configure the parent app and clip identifiers in your team, associate the invocation domain with the correct identifiers, and register an App Clip experience. The checked-in entitlement links the clip to its parent bundle identifier. Use your own domain and provisioning configuration for invocation validation.

Use the [AppClipFeature tests](../Packages/AppClipFeature/README.md) for parser and reducer changes. Validate the system invocation URL, signing and experience presentation on a configured device.
