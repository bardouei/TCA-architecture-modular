@testable import AppFeature
import ComposableArchitecture
import DomainCore
import Foundation
import NetworkCore
import Testing

@MainActor
struct MainFeatureTests {
    @Test func navigationAndNetworkFailuresStayInTheirOwnTab() async throws {
        let post = EntityPost(id: 7, title: "Test", body: "Body")
        let store = TestStore(initialState: AppFeature.MainFeature.State()) {
            AppFeature.MainFeature()
        } withDependencies: {
            $0.postsClient.fetchPosts = { [post] }
            $0.catalogClient.fetchProducts = { _ in throw NetworkError.noInternetConnection }
            $0.moduleShowcaseClient.run = { _ in .init(message: "Saved") }
        }

        await store.send(.home(.task)) { $0.home.isLoading = true }
        await store.receive(\.home.postsResponse) {
            $0.home.isLoading = false
            $0.home.posts = [post]
        }
        await store.send(.home(.postTapped(post))) {
            $0.home.path.append(.postDetail(.init(post: post)))
        }
        let id = try #require(store.state.home.path.ids.first)
        await store.send(.catalog(.task)) { $0.catalog.isLoading = true }
        await store.receive(\.catalog.response) {
            $0.catalog.isLoading = false
            $0.catalog.failure = .connection
        }
        await store.send(.showcase(.operationTapped(.database))) {
            $0.showcase.activeOperation = .database
            $0.showcase.storageStatus = .running
        }
        await store.receive(\.showcase.operationFinished) {
            $0.showcase.activeOperation = nil
            $0.showcase.storageStatus = .success("Saved")
        }
        await store.send(.home(.path(.popFrom(id: id)))) { $0.home.path.removeAll() }
    }
}
