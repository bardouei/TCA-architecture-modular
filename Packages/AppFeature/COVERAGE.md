# AppFeature test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**19.69% line coverage** · 396 of 2011 executable lines covered · 1615 uncovered.

**20 tests passed**, 0 failed, 0 skipped in `AppFeatureTests`.

## Suite results

| Suite | Passed |
|---|---:|
| AppFeatureTests | 3 |
| CatalogFeatureTests | 7 |
| HomeFeatureTests | 5 |
| ModuleShowcaseFeatureTests | 3 |
| SplashFeatureTests | 2 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [AppView.swift](Sources/AppFeature/App/AppView.swift) | 0 | 92 | 92 | 0.00% |
| [CatalogView.swift](Sources/AppFeature/Features/Catalog/CatalogView.swift) | 0 | 225 | 225 | 0.00% |
| [ProductDetailView.swift](Sources/AppFeature/Features/Catalog/ProductDetail/ProductDetailView.swift) | 0 | 102 | 102 | 0.00% |
| [HomeView.swift](Sources/AppFeature/Features/Home/HomeView.swift) | 0 | 381 | 381 | 0.00% |
| [PostDetailView.swift](Sources/AppFeature/Features/Home/PostDetail/PostDetailView.swift) | 0 | 36 | 36 | 0.00% |
| [ModuleShowcaseRunner.swift](Sources/AppFeature/Features/Showcase/ModuleShowcaseRunner.swift) | 0 | 183 | 183 | 0.00% |
| [ModuleShowcaseView.swift](Sources/AppFeature/Features/Showcase/ModuleShowcaseView.swift) | 0 | 482 | 482 | 0.00% |
| [SplashView.swift](Sources/AppFeature/Features/Splash/SplashView.swift) | 0 | 19 | 19 | 0.00% |
| [AppSettings.swift](Sources/AppFeature/Shared/Settings/AppSettings.swift) | 0 | 18 | 18 | 0.00% |
| [MainFeature.swift](Sources/AppFeature/App/MainFeature.swift) | 5 | 25 | 20 | 20.00% |
| [PostDetail.swift](Sources/AppFeature/Features/Home/PostDetail/PostDetail.swift) | 4 | 19 | 15 | 21.05% |
| [CatalogClient.swift](Sources/AppFeature/Features/Catalog/CatalogClient.swift) | 5 | 22 | 17 | 22.73% |
| [PostsClient.swift](Sources/AppFeature/Features/Home/PostsClient.swift) | 5 | 16 | 11 | 31.25% |
| [ModuleShowcaseFeature.swift](Sources/AppFeature/Features/Showcase/ModuleShowcaseFeature.swift) | 98 | 105 | 7 | 93.33% |
| [CatalogFeature.swift](Sources/AppFeature/Features/Catalog/CatalogFeature.swift) | 110 | 116 | 6 | 94.83% |
| [HomeFeature.swift](Sources/AppFeature/Features/Home/HomeFeature.swift) | 60 | 61 | 1 | 98.36% |
| [AppFeature.swift](Sources/AppFeature/App/AppFeature.swift) | 54 | 54 | 0 | 100.00% |
| [ProductDetailFeature.swift](Sources/AppFeature/Features/Catalog/ProductDetail/ProductDetailFeature.swift) | 7 | 7 | 0 | 100.00% |
| [HomeState.swift](Sources/AppFeature/Features/Home/HomeState.swift) | 4 | 4 | 0 | 100.00% |
| [SplashFeature.swift](Sources/AppFeature/Features/Splash/SplashFeature.swift) | 44 | 44 | 0 | 100.00% |

### Sources without executable lines in this report

These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.

- [Product.swift](Sources/AppFeature/Features/Catalog/Product.swift)
- [HomeAction.swift](Sources/AppFeature/Features/Home/HomeAction.swift)
- [HomeDestination.swift](Sources/AppFeature/Features/Home/HomeDestination.swift)

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `ModuleShowcaseView.swift` has 482 uncovered lines.
- `HomeView.swift` has 381 uncovered lines.
- `CatalogView.swift` has 225 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
