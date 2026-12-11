import AppClipFeature
import ComposableArchitecture
import DomainCore
import Foundation
import NetworkCore
import Testing

@MainActor
struct ClipRootFeatureTests {
    @Test(arguments: [
        "https://example.com/clip?postId=12",
        "https://example.com/clip?id=12",
        "https://example.com/posts/12",
        "https://example.com/posts/5?id=12"
    ])
    func acceptsSinglePositiveIdentifier(_ url: String) throws {
        #expect(AppClipInvocation.postID(from: try #require(URL(string: url))) == 12)
    }

    @Test(arguments: [
        "https://example.com/posts/12?id=0",
        "https://example.com/clip?postId=1&id=2",
        "https://example.com/clip?postId=1&postId=1",
        "https://example.com/posts/-12",
        "https://example.com/clip?id=%2B12",
        "https://example.com/clip?id=99999999999999999999999",
        "https://example.com/orders/12",
        "https://example.com/not-a-post?id=12",
        "http://example.com/posts/12",
        "https://username@example.com/posts/12"
    ])
    func rejectsInvalidOrAmbiguousIdentifier(_ url: String) throws {
        #expect(AppClipInvocation.postID(from: try #require(URL(string: url))) == nil)
    }

    @Test func invocationClearsPreviousPostAndLoadsNewOne() async throws {
        let previous = EntityPost(id: 1, title: "Previous", body: "First")
        let current = EntityPost(id: 12, title: "Current", body: "Second")
        let url = try #require(URL(string: "https://example.com/clip?postId=12"))
        let store = TestStore(initialState: ClipRootFeature.State(postId: 1, post: previous)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { id in
                #expect(id == current.id)
                return current
            }
        }

        await store.send(.invocationURLReceived(url)) {
            $0.postId = current.id
            $0.post = nil
            $0.isLoading = true
        }
        await store.receive(\.postResponse) {
            $0.isLoading = false
            $0.post = current
        }
    }

    @Test func retryClearsFailureAndCancellationStopsLoading() async {
        let clock = TestClock()
        let store = TestStore(initialState: ClipRootFeature.State(postId: 1, failure: .connection)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { _ in
                try await clock.sleep(for: .seconds(2))
                return EntityPost(id: 1, title: "Post", body: "Body")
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

    @Test func malformedResponseProducesStableFailure() async {
        let store = TestStore(initialState: ClipRootFeature.State(postId: 1)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { _ in
                _ = try JSONDecoder().decode(EntityPost.self, from: Data())
                return EntityPost(id: 1, title: "Unexpected", body: "")
            }
        }

        await store.send(.task) { $0.isLoading = true }
        await store.receive(\.postResponse) {
            $0.isLoading = false
            $0.failure = .invalidData
        }
    }
    @Test func latestInvocationCancelsThePreviousPostRequest() async throws {
        let clock = TestClock()
        let url = try #require(URL(string: "https://example.com/posts/12"))
        let current = EntityPost(id: 12, title: "Current", body: "Body")
        let store = TestStore(initialState: ClipRootFeature.State(postId: 1)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { id in
                if id == 1 {
                    try await clock.sleep(for: .seconds(5))
                    return EntityPost(id: 1, title: "Stale", body: "Body")
                }
                return current
            }
        }

        await store.send(.task) { $0.isLoading = true }
        await store.send(.invocationURLReceived(url)) { $0.postId = 12 }
        await store.receive(\.postResponse) {
            $0.post = current
            $0.isLoading = false
        }
        await clock.advance(by: .seconds(5))
        await store.finish()
    }

    @Test func responseForAnotherPostIsRejected() async {
        let store = TestStore(initialState: ClipRootFeature.State(postId: 12)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { _ in EntityPost(id: 1, title: "Wrong", body: "Body") }
        }

        await store.send(.task) { $0.isLoading = true }
        await store.receive(\.postResponse) {
            $0.isLoading = false
            $0.failure = .invalidData
        }
    }

    @Test func missingPostCanOpenTheSample() async throws {
        let sample = EntityPost(id: ClipRootFeature.samplePostID, title: "Sample", body: "Body")
        let store = TestStore(initialState: ClipRootFeature.State(postId: 999)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { id in
                guard id == sample.id else { throw NetworkError.notFound }
                return sample
            }
        }

        await store.send(.task) { $0.isLoading = true }
        await store.receive(\.postResponse) {
            $0.isLoading = false
            $0.failure = .notFound
        }
        await store.send(.openSampleTapped) {
            $0.postId = sample.id
            $0.failure = nil
            $0.isLoading = true
        }
        await store.receive(\.postResponse) {
            $0.isLoading = false
            $0.post = sample
        }
    }

    @Test func invalidInvocationCancelsPendingRequest() async throws {
        let clock = TestClock()
        let url = try #require(URL(string: "https://example.com/posts/invalid"))
        let store = TestStore(initialState: ClipRootFeature.State(postId: 2)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { id in
                try await clock.sleep(for: .seconds(2))
                return EntityPost(id: id, title: "Sample", body: "Body")
            }
        }

        await store.send(.task) { $0.isLoading = true }
        await store.send(.invocationURLReceived(url)) {
            $0.failure = .invalidLink
            $0.isLoading = false
        }
        await store.send(.task)
        await clock.advance(by: .seconds(2))
        await store.finish()
    }

    @Test func duplicateInvocationAndViewTaskKeepTheCurrentLoad() async throws {
        let clock = TestClock()
        let url = try #require(URL(string: "https://example.com/posts/12"))
        let post = EntityPost(id: 12, title: "Invoked post", body: "Body")
        let store = TestStore(initialState: ClipRootFeature.State(postId: 2)) {
            ClipRootFeature()
        } withDependencies: {
            $0.appClipPostClient.fetchPost = { id in
                #expect(id == post.id)
                try await clock.sleep(for: .seconds(1))
                return post
            }
        }

        await store.send(.invocationURLReceived(url)) {
            $0.postId = post.id
            $0.isLoading = true
        }
        await store.send(.task)
        await store.send(.invocationURLReceived(url))
        await clock.advance(by: .seconds(1))
        await store.receive(\.postResponse) {
            $0.isLoading = false
            $0.post = post
        }
        await store.send(.invocationURLReceived(url))
    }
}
