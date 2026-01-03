//
//  HomeFeature.swift
//  HomeFeature
//
//  Created by baner on 12/12/25.
//

import Foundation
import ComposableArchitecture
import DomainCore
import PostDetailFeature
import NetworkCore
import TCAAdapters

@Reducer
public struct HomeFeature : Sendable {

    public init() {}

    // MARK: - Destination (TCA 1.23)
    @Reducer
    public enum Destination {
        case postDetail(PostDetailFeature)
    }

    @Dependency(\.networkClient) var networkClient
    
    // MARK: - State
    @ObservableState
    public struct State: Equatable {
        public var posts: [EntityPost] = []
        public var path = StackState<Destination.State>()

        public init() {}
    }

    // MARK: - Action
    public enum Action {
        case onAppear
        case postsLoaded([EntityPost])
        case postTapped(EntityPost)
        case path(StackAction<Destination.State, Destination.Action>)
    }

    // MARK: - Reducer
    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {

            case .onAppear:
                return .run { send in
                    do {
                        let response = try await networkClient.send(
                            NetworkRequest(path: "/posts")
                        )

                        let posts = try JSONDecoder().decode(
                            [EntityPost].self,
                            from: response.data
                        )

                        await send(.postsLoaded(posts))

                    } catch {
                        print("❌ Network error:", error)
                    }
                }

            case let .postsLoaded(posts):
                state.posts = posts
                return .none

            case let .postTapped(post):
                state.path.append(
                    .postDetail(
                        PostDetailFeature.State(post: post)
                    )
                )
                return .none

            case .path:
                return .none
            }
        }
        .forEach(\.path, action: \.path)
    }
}

// MARK: - Required for TCA 1.23
extension HomeFeature.Destination.State: Equatable {}
