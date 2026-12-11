import AppDependencies
import ComposableArchitecture
import Foundation

@Reducer
public struct ModuleShowcaseFeature {
    public enum Operation: Equatable, Sendable {
        case singleRequest
        case concurrentRequests
        case sequentialRequests
        case priorityQueue
        case responseCache
        case downloadImage
        case downloadImages
        case upload
        case preferencesAndDiskCache
        case keychain
        case database

        var usesStorage: Bool {
            switch self {
            case .preferencesAndDiskCache, .keychain, .database: true
            default: false
            }
        }
    }

    public struct Output: Equatable, Sendable {
        let message: LocalizedStringResource
        var files: [URL]? = nil
    }

    enum Status: Equatable {
        case idle
        case running
        case success(LocalizedStringResource)
        case failure
    }

    @ObservableState
    public struct State: Equatable {
        var networkStatus: Status = .idle
        var storageStatus: Status = .idle
        var activeOperation: Operation?
        var downloadedImageURLs: [URL] = []

        public init() {}

        mutating func setStatus(_ status: Status, for operation: Operation) {
            if operation.usesStorage {
                storageStatus = status
            } else {
                networkStatus = status
            }
        }
    }

    public enum Action {
        case operationTapped(Operation)
        case operationFinished(Operation, TaskResult<Output>)
        case disappeared
    }

    @Dependency(\.moduleShowcaseClient) private var client
    private nonisolated enum CancelID { case operation }

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .operationTapped(operation):
                guard state.activeOperation == nil else { return .none }
                state.activeOperation = operation
                state.setStatus(.running, for: operation)
                return .run { [client] send in
                    await send(.operationFinished(operation, TaskResult {
                        try await client.run(operation)
                    }))
                }
                .cancellable(id: CancelID.operation)

            case let .operationFinished(operation, result):
                guard state.activeOperation == operation else { return .none }
                state.activeOperation = nil
                switch result {
                case let .success(output):
                    state.setStatus(.success(output.message), for: operation)
                    if let files = output.files {
                        state.downloadedImageURLs = files
                    }
                case .failure:
                    state.setStatus(.failure, for: operation)
                }
                return .none

            case .disappeared:
                guard let operation = state.activeOperation else { return .none }
                state.activeOperation = nil
                state.setStatus(.idle, for: operation)
                return .cancel(id: CancelID.operation)
            }
        }
    }
}

struct ModuleShowcaseClient: Sendable {
    var run: @Sendable (ModuleShowcaseFeature.Operation) async throws -> ModuleShowcaseFeature.Output
}

extension ModuleShowcaseClient: DependencyKey {
    static let liveValue = Self { operation in
        @Dependency(\.networkClient) var networkClient
        let runner = ModuleShowcaseRunner(client: networkClient)
        return try await runner.run(operation)
    }
    static let testValue = Self(run: unimplemented("ModuleShowcaseClient.run"))
}

extension DependencyValues {
    var moduleShowcaseClient: ModuleShowcaseClient {
        get { self[ModuleShowcaseClient.self] }
        set { self[ModuleShowcaseClient.self] = newValue }
    }
}
