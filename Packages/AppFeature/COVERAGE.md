# AppFeature test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**78.77% line coverage** · 1584 of 2011 executable lines covered · 427 uncovered.

**33 tests passed**, 0 failed, 0 skipped in `AppFeatureTests`.

## Suite results

| Suite | Passed |
|---|---:|
| AppFeatureTests | 3 |
| CatalogFeatureTests | 9 |
| ClientIntegrationTests | 5 |
| HomeFeatureTests | 5 |
| MainFeatureTests | 1 |
| ModuleShowcaseFeatureTests | 3 |
| ScreenTests | 5 |
| SplashFeatureTests | 2 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [AppView.swift](Sources/AppFeature/App/AppView.swift) | 0 | 92 | 92 | 0.00% |
| [SplashView.swift](Sources/AppFeature/Features/Splash/SplashView.swift) | 0 | 19 | 19 | 0.00% |
| [PostDetail.swift](Sources/AppFeature/Features/Home/PostDetail/PostDetail.swift) | 4 | 19 | 15 | 21.05% |
| [ModuleShowcaseRunner.swift](Sources/AppFeature/Features/Showcase/ModuleShowcaseRunner.swift) | 84 | 183 | 99 | 45.90% |
| [HomeView.swift](Sources/AppFeature/Features/Home/HomeView.swift) | 282 | 381 | 99 | 74.02% |
| [CatalogView.swift](Sources/AppFeature/Features/Catalog/CatalogView.swift) | 174 | 225 | 51 | 77.33% |
| [ProductDetailView.swift](Sources/AppFeature/Features/Catalog/ProductDetail/ProductDetailView.swift) | 82 | 102 | 20 | 80.39% |
| [PostsClient.swift](Sources/AppFeature/Features/Home/PostsClient.swift) | 13 | 16 | 3 | 81.25% |
| [AppSettings.swift](Sources/AppFeature/Shared/Settings/AppSettings.swift) | 15 | 18 | 3 | 83.33% |
| [ModuleShowcaseFeature.swift](Sources/AppFeature/Features/Showcase/ModuleShowcaseFeature.swift) | 99 | 105 | 6 | 94.29% |
| [CatalogClient.swift](Sources/AppFeature/Features/Catalog/CatalogClient.swift) | 21 | 22 | 1 | 95.45% |
| [ModuleShowcaseView.swift](Sources/AppFeature/Features/Showcase/ModuleShowcaseView.swift) | 463 | 482 | 19 | 96.06% |
| [AppFeature.swift](Sources/AppFeature/App/AppFeature.swift) | 54 | 54 | 0 | 100.00% |
| [MainFeature.swift](Sources/AppFeature/App/MainFeature.swift) | 25 | 25 | 0 | 100.00% |
| [CatalogFeature.swift](Sources/AppFeature/Features/Catalog/CatalogFeature.swift) | 116 | 116 | 0 | 100.00% |
| [ProductDetailFeature.swift](Sources/AppFeature/Features/Catalog/ProductDetail/ProductDetailFeature.swift) | 7 | 7 | 0 | 100.00% |
| [HomeFeature.swift](Sources/AppFeature/Features/Home/HomeFeature.swift) | 61 | 61 | 0 | 100.00% |
| [HomeState.swift](Sources/AppFeature/Features/Home/HomeState.swift) | 4 | 4 | 0 | 100.00% |
| [PostDetailView.swift](Sources/AppFeature/Features/Home/PostDetail/PostDetailView.swift) | 36 | 36 | 0 | 100.00% |
| [SplashFeature.swift](Sources/AppFeature/Features/Splash/SplashFeature.swift) | 44 | 44 | 0 | 100.00% |

### Sources without executable lines in this report

These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.

- [Product.swift](Sources/AppFeature/Features/Catalog/Product.swift)
- [HomeAction.swift](Sources/AppFeature/Features/Home/HomeAction.swift)
- [HomeDestination.swift](Sources/AppFeature/Features/Home/HomeDestination.swift)

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `ModuleShowcaseRunner.swift` has 99 uncovered lines.
- `HomeView.swift` has 99 uncovered lines.
- `AppView.swift` has 92 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
