# DesignSystem

Share native SwiftUI tokens and components across the sample screens.

[Usage guide](USAGE.md) · [Test and coverage report](COVERAGE.md) · [Package index](../README.md)

## Integration

Use `DSContainer`, `DSCard` and `DSSectionHeader` to group content. Surface transient states with `DSLoadingView`, `DSButton`, `DSBadge` and `DSEmptyStateView`.

- Add the `DesignSystem` library product and `import DesignSystem` in the consumer.
- Swift tools 6.4, Swift 6 language mode. iOS 26+, macOS 26+.
- Local packages in the [manifest](Package.swift) — None.
- [Implementation](Sources/) · [Tests](Tests/)

## Responsibilities

The component library adapts to appearance and motion preferences. The host supplies localized labels. The feature supplies actions and storage.

## Verification

Exercise the component gallery, large Dynamic Type, light and dark appearances, loading labels and reduced motion.

Run the following command from the repository root.

```sh
swift test --package-path Packages/DesignSystem --enable-code-coverage
```

See the [repository coverage method](../../COVERAGE.md) for the full macOS run and its exclusions.
