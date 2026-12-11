# MyAppClip

MyAppClip is the iOS host for [AppClipFeature](../Packages/AppClipFeature/README.md). It opens a single JSONPlaceholder post. The full app opens the same post in a sheet when it receives the invocation. Both hosts handle browsing user activities and open-URL events. The Clip also offers the corresponding full app through StoreKit after a post loads.

## Run from Xcode

Open `TCAtest.xcodeproj`, select `MyAppClip` and pick an iOS 26 or newer simulator. A launch with no invocation loads sample post 2. To deliver an invocation through Xcode, edit the scheme, open **Run > Arguments**, and enable the existing `_XCAppClipURL` entry. Change the value to exercise these cases. [Apple's launch testing guide](https://developer.apple.com/documentation/appclip/testing-the-launch-experience-of-your-app-clip)

| Example invocation | Expected result |
|---|---|
| `https://example.com/clip?postId=12` | Load post 12 |
| `https://example.com/posts/42` | Load post 42 |
| `https://example.com/posts/99999` | Show Post Not Found and offer the sample |
| `https://example.com/clip?postId=bad` | Show Invalid Post Link and offer the sample |

The host forwards the URL to a reducer. The post client uses its independently configured API origin. The published invocation host can therefore be different from the API host. For offline host testing, launch the Debug app with `--ui-testing` and set `TCATEST_INVOCATION_URL` to a supported URI. This uses a deterministic post client.

## Set up a signed website experience

1. Select your development team for both targets. Configure a parent bundle identifier and a distinct App Clip bundle identifier with the parent identifier as its prefix. Update the parent entry in `MyAppClip.entitlements` to match. Keep the Clip in the parent target's **Embed App Clips** phase.
2. Add **Associated Domains** to both targets. Add `appclips:posts.example.com` to both and `applinks:posts.example.com` to the full app so its universal links can open the same route. Replace the example host with a domain you control. [Associate an App Clip with a website](https://developer.apple.com/documentation/appclip/associating-your-app-clip-with-your-website) · [Support associated domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains)
3. Serve a JSON file named `apple-app-site-association` at `/.well-known/apple-app-site-association` over HTTPS. Replace the identifiers below with the signed application identifiers. Use the application identifier prefix from the provisioning configuration.

```json
{
  "appclips": {
    "apps": ["ABCDE12345.com.example.ModularTCA.Clip"]
  },
  "applinks": {
    "details": [{
      "appIDs": ["ABCDE12345.com.example.ModularTCA"],
      "components": [{ "/": "/clip" }, { "/": "/posts/*" }]
    }]
  }
}
```

4. Run the signed Clip on an iPhone. Register a local experience under **Settings > Developer > Local Experiences** using the test URL and Clip bundle identifier. Check a cold launch, an invocation to a different post while the Clip is open, an invalid link, a missing post and an offline retry. With the full app installed, confirm the same website link opens the matching sheet.
5. Archive the **TCAtest** scheme and verify that the archive contains the embedded Clip. Configure the experience, card artwork and invocation URL in App Store Connect, then validate the association and the StoreKit overlay using an appropriate signed build. [Configure an App Clip experience](https://developer.apple.com/documentation/appclip/configuring-the-launch-experience-of-your-app-clip)

```sh
swift test --package-path Packages/AppClipFeature
xcodebuild build -project TCAtest.xcodeproj -scheme MyAppClip \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```
