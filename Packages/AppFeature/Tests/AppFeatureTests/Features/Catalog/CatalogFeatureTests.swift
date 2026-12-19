import ComposableArchitecture
import Foundation
import NetworkCore
@testable import AppFeature
import Testing

@MainActor
struct CatalogFeatureTests {
    @Test func `Task loads products`() async {
        let product = makeProduct()
        let store = TestStore(initialState: CatalogFeature.State()) {
            CatalogFeature()
        } withDependencies: {
            $0.catalogClient.fetchProducts = { _ in [product] }
        }

        await store.send(.task) {
            $0.isLoading = true
            $0.failure = nil
        }
        await store.receive(\.response) {
            $0.products = [product]
            $0.loadedQuery = ""
            $0.isLoading = false
        }
    }

    @Test func `Product tap pushes detail`() async {
        let product = makeProduct()
        let store = TestStore(initialState: CatalogFeature.State()) {
            CatalogFeature()
        }

        await store.send(.productTapped(product)) {
            $0.path.append(.detail(.init(product: product)))
        }
    }

    @Test func `Favorite tap toggles state`() async {
        let product = makeProduct()
        let store = TestStore(initialState: ProductDetailFeature.State(product: product)) {
            ProductDetailFeature()
        }

        await store.send(.favoriteTapped) {
            $0.isFavorite = true
        }
    }

    @Test func `Search cancels the previous request and debounces the latest query`() async {
        let clock = TestClock()
        let product = makeProduct()
        let store = TestStore(initialState: CatalogFeature.State()) {
            CatalogFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.catalogClient.fetchProducts = { query in
                if query == "" {
                    try await clock.sleep(for: .milliseconds(100))
                    return []
                }
                #expect(query == "camera")
                return [product]
            }
        }

        await store.send(.task) { $0.isLoading = true }
        await store.send(.searchQueryChanged("cam")) {
            $0.searchQuery = "cam"
            $0.isLoading = false
        }
        await clock.advance(by: .milliseconds(150))
        await store.send(.searchQueryChanged("camera")) { $0.searchQuery = "camera" }
        await clock.advance(by: .milliseconds(350))
        await store.receive(\.searchDebounceFinished) { $0.isLoading = true }
        await store.receive(\.response) {
            $0.products = [product]
            $0.loadedQuery = "camera"
            $0.isLoading = false
        }
    }

    @Test func refreshReplacesDebounceAndClearsPreviousFailure() async {
        let clock = TestClock()
        var state = CatalogFeature.State()
        state.failure = .connection
        let store = TestStore(initialState: state) {
            CatalogFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.catalogClient.fetchProducts = { query in
                #expect(query == "tripod")
                return []
            }
        }

        await store.send(.searchQueryChanged("tripod")) {
            $0.searchQuery = "tripod"
            $0.failure = nil
        }
        await store.send(.refresh) { $0.isLoading = true }
        await store.receive(\.response) {
            $0.loadedQuery = "tripod"
            $0.isLoading = false
        }
        await clock.advance(by: .seconds(1))
        await store.finish()
    }

    @Test func disappearingCancelsPendingSearch() async {
        let clock = TestClock()
        let store = TestStore(initialState: CatalogFeature.State()) {
            CatalogFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.catalogClient.fetchProducts = { _ in
                Issue.record("A canceled search must not reach the catalog client")
                return []
            }
        }

        await store.send(.searchQueryChanged("tripod")) { $0.searchQuery = "tripod" }
        await store.send(.cancelLoading)
        await clock.advance(by: .seconds(1))
        await store.finish()
    }

    @Test func reappearingResumesCancelledQueryEvenWithPreviousProducts() async {
        let product = makeProduct()
        let clock = TestClock()
        var state = CatalogFeature.State()
        state.products = [product]
        state.loadedQuery = ""
        let store = TestStore(initialState: state) {
            CatalogFeature()
        } withDependencies: {
            $0.continuousClock = clock
            $0.catalogClient.fetchProducts = { query in
                #expect(query == "tripod")
                return []
            }
        }

        await store.send(.searchQueryChanged("tripod")) { $0.searchQuery = "tripod" }
        await store.send(.cancelLoading)
        await store.send(.task) { $0.isLoading = true }
        await store.receive(\.response) {
            $0.loadedQuery = "tripod"
            $0.products = []
            $0.isLoading = false
        }
        await store.send(.task)
    }

    @Test func closingProductDetailsDiscardsTheTemporaryFavorite() async {
        let product = makeProduct()
        let store = TestStore(initialState: CatalogFeature.State()) { CatalogFeature() }

        await store.send(.productTapped(product)) {
            $0.path.append(.detail(.init(product: product)))
        }
        await store.send(.path(.element(id: 0, action: .detail(.favoriteTapped)))) {
            $0.path[id: 0, case: \.detail]?.isFavorite = true
        }
        await store.send(.path(.popFrom(id: 0))) { $0.path.removeAll() }
        await store.send(.productTapped(product)) {
            $0.path.append(.detail(.init(product: product)))
        }
    }

    @Test func failedCatalogRefreshRetainsPreviousResultsAndAllowsRetry() async {
        var state = CatalogFeature.State()
        state.searchQuery = "books"
        state.loadedQuery = "books"
        state.products = [makeProduct()]
        let store = TestStore(initialState: state) {
            CatalogFeature()
        } withDependencies: {
            $0.catalogClient.fetchProducts = { _ in throw NetworkError.serviceUnavailable }
        }
        await store.send(.refresh) { $0.isLoading = true }
        await store.receive(\.response) {
            $0.isLoading = false
            $0.failure = .unavailable
        }
        store.dependencies.catalogClient.fetchProducts = { _ in [] }
        await store.send(.refresh) {
            $0.isLoading = true
            $0.failure = nil
        }
        await store.receive(\.response) {
            $0.isLoading = false
            $0.products = []
        }
    }

    private func makeProduct() -> Product {
        Product(
            id: 1,
            title: "Sample",
            description: "Description",
            category: "demo",
            price: 10,
            rating: 4.5,
            stock: 2,
            thumbnail: URL(string: "https://example.com/thumbnail.jpg")!,
            images: [URL(string: "https://example.com/image.jpg")!]
        )
    }
}
