import AppClipFeature
import ComposableArchitecture
import StoreKit
import SwiftUI

struct AppClipView: View {
    let store: StoreOf<ClipRootFeature>
    @State private var showsFullApp = false

    var body: some View {
        NavigationStack {
            InvokedPostView(store: store)
                .toolbar {
                    if store.post != nil {
                        ToolbarItem(placement: .bottomBar) {
                            Button("Get the Full App") { showsFullApp = true }
                        }
                    }
                }
        }
        .appStoreOverlay(isPresented: $showsFullApp) {
            SKOverlay.AppClipConfiguration(position: .bottom)
        }
        .onOpenURL { url in
            store.send(.invocationURLReceived(url))
        }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let url = activity.webpageURL {
                store.send(.invocationURLReceived(url))
            }
        }
        .onDisappear { store.send(.cancelLoading) }
    }
}
