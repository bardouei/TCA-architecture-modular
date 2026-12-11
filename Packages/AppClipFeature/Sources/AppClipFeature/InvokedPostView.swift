import ComposableArchitecture
import DomainCore
import SwiftUI

/// Renders the single-post experience shared by the Clip and the installed app.
public struct InvokedPostView: View {
    private let store: StoreOf<ClipRootFeature>

    public init(store: StoreOf<ClipRootFeature>) {
        self.store = store
    }

    public var body: some View {
        Group {
            if store.isLoading {
                ProgressView {
                    Text("Loading…", bundle: .module)
                }
            } else if let failure = store.failure {
                failureView(failure)
            } else if let post = store.post {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(post.title)
                            .font(.title2.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("invoked-post-title")
                        Text(post.body)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
            } else {
                // The view's task begins loading before the first request.
                ProgressView {
                    Text("Loading…", bundle: .module)
                }
            }
        }
        .task { await store.send(.task).finish() }
    }

    private func failureView(_ failure: ClipRootFeature.Failure) -> some View {
        ContentUnavailableView {
            Label {
                switch failure {
                case .invalidLink:
                    Text("Invalid Post Link", bundle: .module)
                case .notFound:
                    Text("Post Not Found", bundle: .module)
                case .connection, .invalidData, .unavailable:
                    Text("Unable to Load Post", bundle: .module)
                }
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
        } description: {
            switch failure {
            case .invalidLink:
                Text("This link does not identify a post.", bundle: .module)
            case .notFound:
                Text("This post is no longer available.", bundle: .module)
            case .connection:
                Text("Check your internet connection and try again.", bundle: .module)
            case .invalidData:
                Text("The post data could not be read.", bundle: .module)
            case .unavailable:
                Text("This post is temporarily unavailable.", bundle: .module)
            }
        } actions: {
            switch failure {
            case .invalidLink, .notFound:
                Button {
                    store.send(.openSampleTapped)
                } label: {
                    Text("Open Sample Post", bundle: .module)
                }
                .accessibilityIdentifier("invoked-post-open-sample")
            case .connection, .invalidData, .unavailable:
                Button {
                    store.send(.retryTapped)
                } label: {
                    Text("Retry", bundle: .module)
                }
                .accessibilityIdentifier("invoked-post-retry")
            }
        }
    }
}
