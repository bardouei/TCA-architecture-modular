#if os(macOS)
import AppKit
@testable import AppFeature
import ComposableArchitecture
import DomainCore
import SwiftUI
import Testing

@MainActor
struct ScreenTests {
    // Ask SwiftUI for the ideal height at a fixed width, without opening a window.
    private func height(_ view: some View, width: CGFloat = 375) -> CGFloat {
        let host = NSHostingView(rootView: view.frame(width: width).environment(\.locale, Locale(identifier: "en_US")))
        host.frame = NSRect(x: 0, y: 0, width: width, height: 2400)
        host.layoutSubtreeIfNeeded()
        return host.fittingSize.height
    }

    @Test func longPostWrapsOnNarrowScreens() {
        let post = EntityPost(id: 12, title: "Test title", body: String(repeating: "A longer post body. ", count: 12))
        let store = Store(initialState: PostDetail.State(post: post)) { PostDetail() }
        let view = PostDetailView(store: store)
        #expect(height(view) > height(view, width: 720))
    }

    @Test func postListGrowsWithAdditionalRows() {
        func measure(_ count: Int) -> CGFloat {
            var state = HomeFeature.State()
            state.posts = (1...count).map { EntityPost(id: $0, title: "Post \($0)", body: "Body") }
            let store = Store(initialState: state) { HomeFeature() } withDependencies: {
                $0.postsClient.fetchPosts = { [] }
            }
            return height(HomeView(store: store))
        }
        #expect(measure(5) > measure(1))
    }

    private func product(id: Int, description: String = "Sample") -> Product {
        Product(id: id, title: "Book \(id)", description: description, category: "books",
                price: 10, rating: 4, stock: 5, thumbnail: URL(filePath: "/sample.jpg"), images: [])
    }

    @Test func catalogAddsRowsWhenProductsDoNotFitAcross() {
        func measure(_ count: Int) -> CGFloat {
            var state = CatalogFeature.State()
            state.loadedQuery = state.searchQuery
            state.products = (1...count).map { product(id: $0) }
            let store = Store(initialState: state) { CatalogFeature() }
            return height(CatalogView(store: store))
        }
        #expect(measure(6) > measure(1))
    }

    @Test func productDetailsExpandForLongDescriptions() {
        func measure(_ description: String) -> CGFloat {
            let item = product(id: 1, description: description)
            let store = Store(initialState: ProductDetailFeature.State(product: item)) { ProductDetailFeature() }
            return height(ProductDetailView(store: store))
        }
        #expect(measure(String(repeating: "Description. ", count: 40)) > measure("Description."))
    }

    @Test func showcaseMakesRoomForDownloadResults() {
        func measure(_ files: [URL]) -> CGFloat {
            var state = ModuleShowcaseFeature.State()
            state.downloadedImageURLs = files
            state.networkStatus = .success("Download complete")
            state.storageStatus = .failure
            let store = Store(initialState: state) { ModuleShowcaseFeature() }
            return height(ModuleShowcaseView(store: store))
        }
        let files = (1...3).map { URL(filePath: "/tmp/image-\($0).jpg") }
        #expect(measure(files) > measure([]))
    }
}
#endif
