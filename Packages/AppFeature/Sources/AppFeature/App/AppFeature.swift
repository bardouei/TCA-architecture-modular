import AppClipFeature
import ComposableArchitecture
import Foundation

@Reducer
public struct AppFeature {
    public init() {}

    @ObservableState
    public struct State: Equatable {
        public var destination: Destination.State
        @Presents public var invokedPost: ClipRootFeature.State?

        public init() {
            self.destination = .splash(.init())
        }
    }

    @Reducer
    public enum Destination {
        case splash(SplashFeature)
        case main(MainFeature)
    }

    @CasePathable
    public enum Action {
        case destination(Destination.Action)
        case invocationURLReceived(URL)
        case invokedPost(PresentationAction<ClipRootFeature.Action>)
    }

    public var body: some ReducerOf<Self> {
        Scope(state: \.destination, action: \.destination) {
            Destination.body
        }
        Reduce { state, action in
            switch action {
            case .destination(.splash(.finished)):
                state.destination = .main(.init())
                return .none

            case let .invocationURLReceived(url):
                guard let id = AppClipInvocation.postID(from: url) else { return .none }
                if state.invokedPost != nil {
                    return .send(.invokedPost(.presented(.invocationURLReceived(url))))
                }
                state.invokedPost = ClipRootFeature.State(postId: id)
                return .none

            case .destination, .invokedPost:
                return .none
            }
        }
        .ifLet(\.$invokedPost, action: \.invokedPost) {
            ClipRootFeature()
        }
    }
}

extension AppFeature.Destination.State: Equatable {}
