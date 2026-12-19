# Using BaseCore

[Overview](README.md) · [Coverage](COVERAGE.md)

BaseCore is the lowest-level internal package. It contains small, stable, framework-independent primitives that can be reused by every other package.

It uses Foundation and the system logging framework. Keep domain rules and infrastructure in their owning modules.

## Directory structure

```text
Sources/
├── Concurrency/
│   └── LockIsolated.swift
├── Errors/
│   └── CoreError.swift
├── Extensions/
│   ├── Collection+Extensions.swift
│   ├── Date+Extensions.swift
│   ├── Optional+Extensions.swift
│   └── String+Extensions.swift
├── Logging/
│   ├── Logger.swift
│   ├── LogDestination.swift
│   └── LogLevel.swift
└── Utilities/
    └── AppEnvironment.swift
```

## Logging

`Logger` uses a destination abstraction and writes to Apple's unified logging system by default. The default destination marks message bodies private and records source locations. Inject a custom destination for tests or specialized application logging.

```swift
import BaseCore

let logger = Logger(
    subsystem: "com.example.app",
    category: "Authentication",
    minimumLevel: .info
)

logger.log(.info, "Authentication started")
logger.log(.error, "Authentication failed")
```

Never include access tokens, passwords, secrets, or personal payloads in log messages.

## Lock-isolated state

Use `LockIsolated` for small pieces of synchronous mutable state accessed from multiple threads. Keep related properties in one state value so a mutation remains atomic.

```swift
import BaseCore

struct TransferState: Sendable {
    var bytesReceived = 0
    var isFinished = false
}

let state = LockIsolated(TransferState())

state.withValue {
    $0.bytesReceived += 128
}
```

Use an actor for asynchronous workflows. Keep lock closures short and synchronous. Keep mutable references within the protected state and use `snapshot()` for Sendable values.

## Environments

`AppEnvironment` represents deployment environments and exposes conservative policies:

```swift
let environment = AppEnvironment.staging

if environment.enablesVerboseLogging {
    // Enable additional development diagnostics.
}
```

URLs, credentials, and feature flags should remain in application configuration rather than being hard-coded into BaseCore.

## Extensions

Available helpers include:

- `Collection.isNotEmpty`
- `Collection[safe:]`
- `String.trimmed()`
- `Optional.isNil` and `Optional.isNotNil`
- `Date.nowTimestamp`

Only add an extension when it is domain-independent and used by multiple modules. Feature-specific helpers belong beside their feature.

## Errors

`CoreError` contains only generic technical failures. Network, storage, domain, and UI errors must remain in their owning packages.

## Testing

Test lock-isolated state with concurrent mutations and check the final snapshot after all tasks finish. For logging tests, inject a `LogDestination` that records `LogRecord` values and assert severity, source metadata and whether filtered messages are evaluated. The package also checks environments, errors and extensions.

```sh
swift test --package-path Packages/BaseCore
```

## Handle failures inside a critical section

`LockIsolated<Value: Sendable>` uses `Synchronization.Mutex`. The operation passed to `withValue` propagates its typed error. Mutations performed before a throw remain in the value. Validate first if the caller needs an all-or-nothing update. Avoid re-entering the same lock from the closure.
