//
//  AppFeatureTests.swift
//  AppFeature
//

@testable import AppFeature
import AppClipFeature
import ComposableArchitecture
import DomainCore
import Foundation
import Testing

struct AppFeatureTests {
    @Test func `Splash completion transitions atomically to home`() async {
        await splashCompletionTransitionsAtomicallyToHome()
    }

    @MainActor
    private func splashCompletionTransitionsAtomicallyToHome() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        }

        await store.send(.destination(.splash(.finished))) {
            $0.destination = .main(AppFeature.MainFeature.State())
        }
    }

    @Test @MainActor func invocationPresentsPostAndSurvivesSplashCompletion() async throws {
        let supported = try #require(URL(string: "https://example.com/clip?postId=12"))
        let unrelated = try #require(URL(string: "https://example.com/orders/12"))
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        }

        await store.send(.invocationURLReceived(unrelated))
        await store.send(.invocationURLReceived(supported)) {
            $0.invokedPost = ClipRootFeature.State(postId: 12)
        }
        await store.send(.destination(.splash(.finished))) {
            $0.destination = .main(AppFeature.MainFeature.State())
        }
        await store.send(.invokedPost(.dismiss)) {
            $0.invokedPost = nil
        }
    }

    @Test @MainActor func laterInvocationReplacesThePresentedPost() async throws {
        let url = try #require(URL(string: "https://example.com/posts/42"))
        let previous = EntityPost(id: 12, title: "Previous", body: "Post")
        let next = EntityPost(id: 42, title: "Next", body: "Post")
        var initial = AppFeature.State()
        initial.invokedPost = ClipRootFeature.State(postId: previous.id, post: previous)
        let store = TestStore(initialState: initial) {
            AppFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { id in
                #expect(id == next.id)
                return next
            }
        }

        await store.send(.invocationURLReceived(url))
        await store.receive(\.invokedPost.presented.invocationURLReceived) {
            $0.invokedPost = ClipRootFeature.State(postId: next.id, isLoading: true)
        }
        await store.receive(\.invokedPost.presented.postResponse) {
            $0.invokedPost = ClipRootFeature.State(postId: next.id, post: next)
        }
    }
}
