import Foundation
import Synchronization
import XCTest
@testable import NetworkCore

// Only installed on the ephemeral test session, including its delegate-backed copies.
private final class FixtureProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, url.host == "transfer.invalid" else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        if url.path == "/offline" {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let status: Int
        switch url.path {
        case "/missing": status = 404
        case "/map": status = request.value(forHTTPHeaderField: "Accept") == "application/json" ? 200 : 403
        case "/upload":
            status = request.httpMethod == "POST" &&
                request.value(forHTTPHeaderField: "Content-Type") == "application/json" ? 201 : 415
        default: status = 200
        }
        let parts = [Data(#"{"path":""#.utf8), Data((url.path + "\"}").utf8)]
        let length = parts.reduce(0) { $0 + $1.count }
        guard let response = HTTPURLResponse(
            url: url, statusCode: status, httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json", "Content-Length": String(length)]
        ) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        for part in parts { client?.urlProtocol(self, didLoad: part) }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class SessionTransferTests: XCTestCase {
    private let base = URL(string: "https://transfer.invalid")!

    private func makeClient() -> URLSessionNetworkClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FixtureProtocol.self]
        config.timeoutIntervalForResource = 5
        let session = URLSession(configuration: config)
        addTeardownBlock { session.invalidateAndCancel() }
        return URLSessionNetworkClient(
            configuration: .init(baseURL: base, maxRetries: 0),
            session: session, logger: NetworkLogger(includeMetrics: true)
        )
    }

    private func upload(_ file: URL, path: String = "/upload") throws -> UploadRequest {
        try Data(#"{"floor":1}"#.utf8).write(to: file)
        return UploadRequest(request: .init(method: .post, path: path), fileURL: file, mimeType: "application/json")
    }

    func testProgressTransferReplacesFileAndAssemblesUploadResponse() async throws {
        let file = try makeTemporaryDirectory().appending(path: "scan.json")
        let client = makeClient()
        let input = try upload(file)
        let response = try await UploadUseCase(client: client).uploadFile(input) { _ in }
        XCTAssertEqual(response.statusCode, 201)
        XCTAssertEqual(response.data, Data(#"{"path":"/upload"}"#.utf8))

        let request = DownloadRequest(url: base.appending(path: "map"), destinationURL: file,
                                      headers: [.init(name: "Accept", value: "application/json")])
        let result = try await client.download(request) { _ in }
        XCTAssertEqual(result.localURL, file)
        XCTAssertEqual(result.progress, 1)
        XCTAssertEqual(try Data(contentsOf: file), Data(#"{"path":"/map"}"#.utf8))
    }

    func testRejectedDownloadPreservesPreviousMapAndUploadReportsOffline() async throws {
        let file = try makeTemporaryDirectory().appending(path: "scan.json")
        let input = try upload(file, path: "/offline")
        let original = try Data(contentsOf: file)
        let client = makeClient()
        do {
            _ = try await client.download(.init(url: base.appending(path: "missing"), destinationURL: file)) { _ in }
            XCTFail("Missing map must fail")
        } catch NetworkError.notFound {}
        XCTAssertEqual(try Data(contentsOf: file), original)
        do {
            _ = try await client.upload(input) { _ in }
            XCTFail("Offline upload must fail")
        } catch NetworkError.noInternetConnection {}
    }

    func testErasedClientPreservesBatchOrderAndTransferDestinations() async throws {
        let directory = try makeTemporaryDirectory()
        let client = AnyNetworkClient(makeClient())
        let first = NetworkRequest(method: .post, path: "/a", headers: [.contentType("application/json")],
                                   body: Data("{}".utf8))
        let second = NetworkRequest(method: .get, path: "/b")
        let single = try await client.send(first)
        let batch = try await client.sendMultiple([second, first], maxConcurrent: 2)
        XCTAssertEqual(batch.map(\.request.id), [second.id, first.id])
        XCTAssertEqual(batch.last?.data, single.data)
        let result = try await client.download(.init(url: base.appending(path: "a"),
                                                     destinationURL: directory.appending(path: "a")))
        XCTAssertEqual(try Data(contentsOf: result.localURL), single.data)
        let uploaded = try await client.upload(upload(directory.appending(path: "b")))
        XCTAssertEqual(uploaded.statusCode, 201)
        do {
            _ = try await client.send(.init(method: .get, path: "/offline"))
            XCTFail("Erasure must propagate transport errors")
        } catch NetworkError.noInternetConnection {}
    }

    func testBatchUseCasesKeepAllFilesAndRequestIdentities() async throws {
        let directory = try makeTemporaryDirectory()
        let client = makeClient()
        let downloads = ["one", "two"].map {
            DownloadRequest(url: base.appending(path: $0), destinationURL: directory.appending(path: $0))
        }
        let files = try await DownloadUseCase(client: client).downloadMultiple(downloads, maxConcurrent: 2)
        XCTAssertEqual(Set(files.map(\.localURL)), Set(downloads.map(\.destinationURL)))
        let uploads = files.map {
            UploadRequest(request: .init(method: .post, path: "/upload"), fileURL: $0.localURL,
                          mimeType: "application/json")
        }
        let results = try await UploadUseCase(client: client).uploadMultiple(uploads, maxConcurrent: 1)
        XCTAssertEqual(Set(results.map(\.request.id)), Set(uploads.map(\.request.id)))
        XCTAssertTrue(results.allSatisfy { $0.statusCode == 201 })
    }

    func testDelegatesReportCumulativeProgressAndHandleUnknownLengths() throws {
        let file = try makeTemporaryDirectory().appending(path: "map")
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let downloads = Mutex<[DownloadProgress]>([])
        let uploads = Mutex<[UploadProgress]>([])
        let reader = DownloadTransferDelegate(request: .init(url: base, destinationURL: file)) { event in
            downloads.withLock { $0.append(event) }
        }
        let writer = UploadTransferDelegate(request: try upload(file)) { event in
            uploads.withLock { $0.append(event) }
        }
        let task = session.downloadTask(with: base)
        let uploadTask = session.uploadTask(with: URLRequest(url: base), fromFile: file)
        for size: Int64 in [NSURLSessionTransferSizeUnknown, 80] {
            reader.urlSession(session, downloadTask: task, didWriteData: 10,
                              totalBytesWritten: 20, totalBytesExpectedToWrite: size)
            writer.urlSession(session, task: uploadTask, didSendBodyData: 10,
                              totalBytesSent: 60, totalBytesExpectedToSend: size)
        }
        XCTAssertEqual(downloads.withLock { $0.map(\.progress) }, [0, 0.25])
        XCTAssertEqual(uploads.withLock { $0.map(\.progress) }, [0, 0.75])
    }

    func testCancelledTransferDoesNotStartOrCreateDestination() async throws {
        let file = try makeTemporaryDirectory().appending(path: "map")
        let reader = DownloadTransferDelegate(request: .init(url: base, destinationURL: file)) { _ in
            XCTFail("Cancelled transfer should not report progress")
        }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FixtureProtocol.self]
        let session = URLSession(configuration: config, delegate: reader, delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        do {
            let request = URLRequest(url: base)
            _ = try await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                return try await reader.start(with: session, request: request)
            }.value
            XCTFail("Cancellation must be propagated")
        } catch is CancellationError {}
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }
}
