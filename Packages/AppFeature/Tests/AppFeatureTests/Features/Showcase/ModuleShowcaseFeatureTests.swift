@testable import AppFeature
import ComposableArchitecture
import Foundation
import Testing

@MainActor
struct ModuleShowcaseFeatureTests {
    @Test func completedDownloadPublishesItsFiles() async {
        let file = URL(filePath: "/tmp/example.jpg")
        let output = ModuleShowcaseFeature.Output(message: "Downloaded", files: [file])
        let store = TestStore(initialState: ModuleShowcaseFeature.State()) {
            ModuleShowcaseFeature()
        } withDependencies: {
            $0.moduleShowcaseClient.run = { operation in
                #expect(operation == .downloadImage)
                return output
            }
        }

        await store.send(.operationTapped(.downloadImage)) {
            $0.activeOperation = .downloadImage
            $0.networkStatus = .running
        }
        await store.receive(\.operationFinished) {
            $0.activeOperation = nil
            $0.networkStatus = .success(output.message)
            $0.downloadedImageURLs = [file]
        }
    }

    @Test func disappearingCancelsAndAnotherTapDoesNotStartWorkWhileBusy() async {
        let clock = TestClock()
        let store = TestStore(initialState: ModuleShowcaseFeature.State()) {
            ModuleShowcaseFeature()
        } withDependencies: {
            $0.moduleShowcaseClient.run = { operation in
                #expect(operation == .database)
                try await clock.sleep(for: .seconds(1))
                return .init(message: "Finished")
            }
        }

        await store.send(.operationTapped(.database)) {
            $0.activeOperation = .database
            $0.storageStatus = .running
        }
        await store.send(.operationTapped(.upload))
        await store.send(.disappeared) {
            $0.activeOperation = nil
            $0.storageStatus = .idle
        }
        await clock.advance(by: .seconds(1))
        await store.finish()
    }

    @Test func failureIsReportedInTheOwningSection() async {
        let store = TestStore(initialState: ModuleShowcaseFeature.State()) {
            ModuleShowcaseFeature()
        } withDependencies: {
            $0.moduleShowcaseClient.run = { _ in throw CocoaError(.fileReadUnknown) }
        }

        await store.send(.operationTapped(.keychain)) {
            $0.activeOperation = .keychain
            $0.storageStatus = .running
        }
        await store.receive(\.operationFinished) {
            $0.activeOperation = nil
            $0.storageStatus = .failure
        }
    }
}
