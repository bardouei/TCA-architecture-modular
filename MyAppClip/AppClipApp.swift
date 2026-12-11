//
//  AppClipApp.swift
//  TCAtest
//
//  Created by baner on 2/1/26.
//

import AppClipFeature
import ComposableArchitecture
import DomainCore
import Foundation
import SwiftUI

@main
struct AppClipApp: App {
    private let store = Store(initialState: ClipRootFeature.State(postId: ClipRootFeature.samplePostID)) {
        ClipRootFeature()
    } withDependencies: {
        #if DEBUG
        if CommandLine.arguments.contains("--ui-testing") {
            $0.appClipPostClient.fetchPost = { id in
                EntityPost(id: id, title: "Demo post \(id)", body: "A deterministic post for UI tests.")
            }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            AppClipView(store: store)
                #if DEBUG
                .task {
                    if CommandLine.arguments.contains("--ui-testing"),
                       let rawURL = ProcessInfo.processInfo.environment["TCATEST_INVOCATION_URL"],
                       let url = URL(string: rawURL) {
                        store.send(.invocationURLReceived(url))
                    }
                }
                #endif
        }
    }
}
