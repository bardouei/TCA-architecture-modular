//
//  HomeView.swift
//  FeatureHome
//
//  Created by baner on 12/12/25.
//

import SwiftUI
import ComposableArchitecture
import PostDetailFeature

public struct HomeView: View {

    let store: StoreOf<HomeFeature>

    public init(store: StoreOf<HomeFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStackStore(
            store.scope(
                state: \.path,
                action: \.path
            )
        ) {
            List(store.posts) { post in
                Button {
                    store.send(.postTapped(post))
                } label: {
                    Text(post.title)
                }
            }
            .navigationTitle("Home")
            .onAppear {
                store.send(.onAppear)
            }
        } destination: { store in
            switch store.case {
            case let .postDetail(store):
                PostDetailView(store: store)
            }
        }
    }
}
