# Xcode and runtime settings

The main and App Clip targets enable Enhanced Security, pointer authentication and the hardware-checked pointer arithmetic slice. The project uses Swift 6 for the app targets. SDK, device and signing configuration determine which protections apply at runtime.

The shared Xcode workspace settings enable `iOSPackagesShouldBuildARM64e`. This lets Xcode compile iOS Swift package dependencies for the architecture required by the app targets in device archives. Simulator builds use simulator architectures. [Apple's workspace setting for Swift packages](https://developer.apple.com/documentation/browserenginekit/creating-browser-extensions-in-xcode)

## Data handling

- BaseCore marks unified log message bodies private. NetworkCore redacts credential headers and URL credentials, and logs payload sizes.
- The response cache skips credential-bearing requests and private response directives. Use separate cache instances or explicit request origins for independent services.
- Keychain writes update existing values and handle competing inserts. The accessibility class is After First Unlock, This Device Only.
- Downloads validate HTTP status before publishing a file. The transfer delegate resolves cancellation and completion through one continuation.
- Multipart values are checked before encoding. The 20 MiB limit includes headers, delimiters and payloads.
- Showcase tasks cancel when their view disappears. UI errors use presentation copy in the string catalog.

## Validation

CI runs the independent SwiftPM suites, builds both app targets, executes the main app tests and runs static analysis. The App Clip parser and reducer live in the hostless AppClipFeature package. Scheduled jobs run Address Sanitizer and Thread Sanitizer.

See [Testing](TESTING.md) and [App Clip configuration](MyAppClip/README.md) for the applicable commands and device checks.
