# DomainCore

Validate user records, floor geometry and navigation plans.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Use `Email` when converting an external record. Inject a `UserRepository` into `GetUserUseCaseImpl`. Pass a validated `FloorScan` to `MapNavigation.isValid(in:)` before submitting a plan.

- Add the `DomainCore` library product and `import DomainCore` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 18+, macOS 26+.
- Local packages in the [manifest](Package.swift) — None.
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

Keep coordinates in the scan frame, in metres. Convert view points in the presentation layer. The domain model has no camera session, UI or endpoint configuration.

## Verification

Exercise invalid email decoding, missing users, broken boundaries and inaccessible destinations. Add small synthetic rooms for routing regressions.

Run the following command from the repository root.

```sh
swift test --package-path Packages/DomainCore --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
