# Using DesignSystem

[Overview](README.md) · [Coverage](COVERAGE.md)

DesignSystem provides SwiftUI tokens, semantic colors and shared components for iOS and macOS.

| Token | Use |
|---|---|
| `DSColor` | Adaptive surface, text and separator colors plus semantic accents |
| `DSTypography` | Dynamic Type text styles |
| `DSSpacing` | Shared layout spacing |
| `DSRadius` | Corner radii |

| Component | Use |
|---|---|
| `DSContainer`, `DSCard` | Screen padding and grouped content surfaces |
| `DSSectionHeader` | Section title with optional subtitle and symbol |
| `DSButton` | Accessible primary, secondary and destructive actions |
| `DSBadge` | Semantic status and labels |
| `DSLoadingView`, `DSEmptyStateView` | Loading and empty content |

```swift
import DesignSystem
import SwiftUI

struct AccountCard: View {
    let accountName: String
    let isSaving: Bool
    let onSave: () -> Void

    var body: some View {
        DSContainer {
            VStack(spacing: DSSpacing.md) {
                DSSectionHeader("Account", systemImage: "person")
                DSCard {
                    Text(accountName).font(DSTypography.body)
                }
                DSBadge(verbatim: accountName)
                DSButton("Save", systemImage: "checkmark", isLoading: isSaving, action: onSave)
            }
        }
    }
}
```

Pass localized resources for authored copy and `DSBadge(verbatim:)` for display values from the server or user. Buttons provide a minimum 44-point hit area. Use the destructive style for an action that removes data. A loading button disables repeated activation and exposes a loading value to accessibility. Check new screens at larger Dynamic Type sizes and in both color schemes. Use the Modules showcase to exercise component variants in the app. Tests also render a representative component group with an accessibility text size in dark mode.

```sh
swift test --package-path Packages/DesignSystem
```

## Loading and motion

Use `DSLoadingView("Loading", icon: "map")` to announce an in-progress request. Keep the label visible when Reduce Motion is on. Trigger an action once and let the feature clear the busy state after either success or failure.
