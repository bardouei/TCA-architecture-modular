//
//  HomeFeatureTests.swift
//  AppFeature
//

import ComposableArchitecture
import DomainCore
import Foundation
import NetworkCore
@testable import AppFeature
import Testing

struct HomeFeatureTests {
    @Test func `Task loads posts`() async {
        await taskLoadsPosts()
    }

    @MainActor
    private func taskLoadsPosts() async {
        let posts = [
            EntityPost(id: 1, title: "First", body: "Body")
        ]

        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.postsClient.fetchPosts = { posts }
        }

        await store.send(.task) {
            $0.isLoading = true
            $0.failure = nil
        }

        await store.receive(\.postsResponse) {
            $0.isLoading = false
            $0.posts = posts
            $0.failure = nil
        }
    }

    @Test func `Task stores classified failure`() async {
        await taskStoresClassifiedFailure()
    }

    @MainActor
    private func taskStoresClassifiedFailure() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.postsClient.fetchPosts = {
                throw TestError.failed
            }
        }

        await store.send(.task) {
            $0.isLoading = true
            $0.failure = nil
        }

        await store.receive(\.postsResponse) {
            $0.isLoading = false
            $0.failure = .unavailable
        }
    }

    @Test @MainActor func retryPreservesPostsAndCancellationSuppressesAnOldResult() async {
        let clock = TestClock()
        let cached = EntityPost(id: 1, title: "Cached", body: "Body")
        var state = HomeFeature.State()
        state.posts = [cached]
        state.failure = .connection
        let store = TestStore(initialState: state) {
            HomeFeature()
        } withDependencies: {
            $0.postsClient.fetchPosts = {
                try await clock.sleep(for: .seconds(1))
                return []
            }
        }

        await store.send(.retryTapped) {
            $0.failure = nil
            $0.isLoading = true
        }
        await store.send(.cancelLoading) { $0.isLoading = false }
        await clock.advance(by: .seconds(2))
        await store.finish()
    }

    @Test @MainActor func refreshClassifiesTransportFailure() async {
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        } withDependencies: {
            $0.postsClient.fetchPosts = { throw NetworkError.noInternetConnection }
        }

        await store.send(.refresh) { $0.isLoading = true }
        await store.receive(\.postsResponse) {
            $0.isLoading = false
            $0.failure = .connection
        }
    }

    @Test func `Post tap pushes detail`() async {
        await postTapPushesDetail()
    }

    @MainActor
    private func postTapPushesDetail() async {
        let post = EntityPost(id: 42, title: "Title", body: "Body")
        let store = TestStore(initialState: HomeFeature.State()) {
            HomeFeature()
        }

        await store.send(.postTapped(post)) {
            $0.path.append(.postDetail(PostDetail.State(post: post)))
        }
    }
}

private enum TestError: LocalizedError {
    case failed

    var errorDescription: String? {
        "Failed to load posts"
    }
}
