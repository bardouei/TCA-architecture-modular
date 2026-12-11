import AppClipFeature
import ComposableArchitecture
import DesignSystem
import SwiftUI

public struct AppView: View {
    @Bindable private var store: StoreOf<AppFeature>

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            switch store.scope(state: \.destination, action: \.destination).case {
            case let .splash(splashStore):
                SplashView(store: splashStore)
            case let .main(mainStore):
                MainContentView(store: mainStore)
            }
        }
        .sheet(item: $store.scope(state: \.invokedPost, action: \.invokedPost)) { postStore in
            InvokedPostSheet(store: postStore)
        }
        .onOpenURL { store.send(.invocationURLReceived($0)) }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let url = activity.webpageURL {
                store.send(.invocationURLReceived(url))
            }
        }
    }
}

private struct InvokedPostSheet: View {
    let store: StoreOf<ClipRootFeature>
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            InvokedPostView(store: store)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
        }
    }
}

private struct MainContentView: View {
    let store: StoreOf<AppFeature.MainFeature>

    var body: some View {
        TabView {
            HomeView(store: store.scope(state: \.home, action: \.home))
                .tabItem { Label("Home", systemImage: "house") }

            CatalogView(store: store.scope(state: \.catalog, action: \.catalog))
                .tabItem { Label("Explore", systemImage: "square.grid.2x2") }

            ModuleShowcaseView(store: store.scope(state: \.showcase, action: \.showcase))
                .tabItem { Label("Modules", systemImage: "shippingbox") }
        }
        .tint(DSColor.primary)
    }
}
