import Dependencies
import Foundation
import NetworkCore
import Testing
@testable import AppDependencies

struct DependencyIsolationTests {
    private actor FixtureClient: NetworkClientProtocol {
        func send(_ request: NetworkRequest) async throws -> NetworkResponse {
            .init(request: request, statusCode: 200, data: Data(request.path.utf8), headers: [:])
        }

        func download(_ request: DownloadRequest) async throws -> DownloadResponse {
            throw NetworkError.notFound
        }

        func upload(_ request: UploadRequest) async throws -> NetworkResponse {
            throw NetworkError.forbidden
        }
    }

    @Test func scopedClientDoesNotLeakIntoNextOperation() async throws {
        let request = NetworkRequest(path: "/maps")
        try await withDependencies {
            $0.context = .test
        } operation: {
            let response = try await withDependencies {
                $0.networkClient = AnyNetworkClient(FixtureClient())
            } operation: {
                @Dependency(\.networkClient) var client
                return try await client.send(request)
            }
            #expect(response.request.id == request.id)
            #expect(response.data == Data("/maps".utf8))
            @Dependency(\.networkClient) var defaultClient
            do {
                _ = try await defaultClient.send(request)
                Issue.record("An override escaped its scope")
            } catch NetworkError.invalidRequest {}
        }
    }

    @Test func testDefaultsKeepTransfersAndCacheLocal() async throws {
        try await withDependencies {
            $0.context = .test
        } operation: {
            @Dependency(\.networkClient) var client
            @Dependency(\.cache) var cache
            let key = UUID().uuidString
            let file = FileManager.default.temporaryDirectory.appending(path: key)
            let url = try #require(URL(string: "https://fixture.invalid/maps"))
            do {
                _ = try await client.download(DownloadRequest(url: url, destinationURL: file))
                Issue.record("Default test client should reject downloads")
            } catch NetworkError.invalidRequest {}
            #expect(!FileManager.default.fileExists(atPath: file.path))
            do {
                _ = try await client.upload(UploadRequest(request: .init(method: .post, path: "/maps"), fileURL: file))
                Issue.record("Default test client should reject uploads")
            } catch NetworkError.invalidRequest {}
            try await cache.save(key, Data([1]))
            #expect(try await cache.load(key) == nil)
            try await cache.remove(key)
            #expect(try await cache.load(key) == nil)
        }
    }
}
