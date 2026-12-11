import Foundation
@testable import NetworkCore
import XCTest

final class NetworkRegressionTests: XCTestCase {
    func testCacheSeparatesRepresentationsAndSkipsAuthenticatedResponses() async {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = NetworkCache(diskDirectory: directory)
        let english = NetworkRequest(path: "/feed", headers: [.init(name: "Accept-Language", value: "en")])
        let german = NetworkRequest(path: "/feed", headers: [.init(name: "accept-language", value: "de")])

        await cache.store(
            NetworkResponse(request: english, statusCode: 200, data: Data([1]), headers: [:]),
            for: english,
            policy: .memoryAndDisk
        )
        let stored = await cache.retrieve(for: english)
        let variant = await cache.retrieve(for: german)
        XCTAssertEqual(stored?.data, Data([1]))
        XCTAssertNil(variant)

        let authorized = NetworkRequest(path: "/feed", headers: english.headers + [.authorization(bearer: "test")])
        await cache.store(
            NetworkResponse(request: authorized, statusCode: 200, data: Data([2]), headers: [:]),
            for: english,
            policy: .memoryAndDisk
        )
        let previousPublicResponse = await cache.retrieve(for: english)
        let privateResponse = await cache.retrieve(for: authorized)
        XCTAssertNil(previousPublicResponse)
        XCTAssertNil(privateResponse)
    }

    func testCacheKeysDoNotCollideAcrossQueryShapes() async throws {
        let cache = NetworkCache(diskDirectory: try makeTemporaryDirectory())
        let combined = NetworkRequest(path: "/feed", queryParameters: ["a": "x&b=y"])
        let separate = NetworkRequest(path: "/feed", queryParameters: ["a": "x", "b": "y"])
        await cache.store(
            NetworkResponse(request: combined, statusCode: 200, data: Data([1]), headers: [:]),
            for: combined
        )
        let match = await cache.retrieve(for: separate)
        XCTAssertNil(match)
    }

    func testDuplicateHeadersAreGroupedAndCredentialsAreRedacted() {
        let headers = NetworkLogSanitizer.headers([
            .init(name: "Accept", value: "application/json"),
            .init(name: "accept", value: "text/plain"),
            .init(name: "Authorization", value: "secret"),
            .init(name: "authorization", value: "other-secret"),
        ])
        XCTAssertEqual(headers["accept"], "application/json, text/plain")
        XCTAssertEqual(headers["authorization"], "<redacted>")

        let url = URL(string: "https://user:password@example.com/feed?token=secret#fragment")!
        XCTAssertEqual(NetworkLogSanitizer.url(url), "https://example.com/feed?%3Credacted%3E")
    }

    func testDownloadPreservesDestinationOnHTTPError() async throws {
        let files = FileManager.default
        let folder = files.temporaryDirectory.appending(path: UUID().uuidString)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: folder) }
        let destination = folder.appending(path: "download")
        let source = folder.appending(path: "response")
        try Data("previous".utf8).write(to: destination)
        try Data("error payload".utf8).write(to: source)

        let mock = MockDownloadSession()
        mock.fileURLToReturn = source
        mock.responseToReturn = HTTPURLResponse(
            url: Self.baseURL,
            statusCode: 404,
            httpVersion: nil,
            headerFields: nil
        )!
        let client = URLSessionNetworkClient(configuration: .init(baseURL: Self.baseURL), session: mock)
        let request = DownloadRequest(url: Self.baseURL, destinationURL: destination)
        do {
            _ = try await client.download(request) { _ in }
            XCTFail("Expected HTTP failure")
        } catch NetworkError.notFound {
            XCTAssertEqual(try Data(contentsOf: destination), Data("previous".utf8))
        }
    }

    func testQueueRejectsDuplicateAndRetainsSlotUntilTransportStops() async throws {
        let session = GatedSession()
        let client = URLSessionNetworkClient(configuration: .init(baseURL: Self.baseURL), session: session)
        let queue = RequestQueue(networkClient: client, maxConcurrentRequests: 1)
        let request = NetworkRequest(path: "/hold")
        let running = Task { try await queue.enqueue(request) }
        await session.started.wait()

        do {
            _ = try await queue.enqueue(request)
            XCTFail("Expected duplicate ID to be rejected")
        } catch NetworkError.invalidRequest {
        }

        await queue.cancelRequest(id: request.id)
        do {
            _ = try await running.value
            XCTFail("Expected cancellation")
        } catch NetworkError.cancelled {
        }

        let active = await queue.activeCount
        XCTAssertEqual(active, 1)
        await session.release.open()
        let next = try await queue.enqueue(NetworkRequest(path: "/next"))
        XCTAssertEqual(next.request.path, "/next")
    }

    func testBatchesRejectInvalidConcurrency() async throws {
        let client = URLSessionNetworkClient(configuration: .init(baseURL: Self.baseURL))
        do {
            _ = try await UploadUseCase(client: client).uploadMultiple([], maxConcurrent: -1)
            XCTFail("Expected invalid concurrency to throw")
        } catch NetworkError.invalidRequest {
        }

        do {
            _ = try await DownloadUseCase(client: client).downloadMultiple([], maxConcurrent: 0)
            XCTFail("Expected invalid concurrency to throw")
        } catch NetworkError.invalidRequest {
        }
    }


    func testMultipartSeparatesHeadersAndBodyWithCRLF() async throws {
        let builder = RequestBuilder()
        let request = NetworkRequest(method: .post, baseURL: Self.baseURL, path: "/upload")
        let form = MultipartFormData(parts: [
            .data(Data("image".utf8), fileName: "photo.jpg", mimeType: "image/jpeg", name: "photo")
        ])
        let built = try await builder.buildMultipart(from: request, multipartData: form)
        let expected = "--\(form.boundary)\r\n"
            + "Content-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\n"
            + "Content-Type: image/jpeg\r\n\r\nimage\r\n"
            + "--\(form.boundary)--\r\n"
        XCTAssertEqual(built.httpBody, Data(expected.utf8))
    }

    func testTooLargeTextPartFailsBeforeEncodingEntireBody() async throws {
        let builder = RequestBuilder()
        let request = NetworkRequest(method: .post, baseURL: Self.baseURL, path: "/upload")
        let form = MultipartFormData(parts: [
            .text(String(repeating: "a", count: 20 * 1_024 * 1_024), name: "field")
        ])
        do {
            _ = try await builder.buildMultipart(from: request, multipartData: form)
            XCTFail("Expected the multipart body limit to include headers")
        } catch NetworkError.payloadTooLarge {
        }
    }

    func testResponseHandlerMapsKnownClientErrorThroughProtocol() throws {
        let handler: any ResponseHandlerProtocol = DefaultResponseHandler()
        let response = NetworkResponse(
            request: NetworkRequest(path: "/"),
            statusCode: 400,
            data: Data(),
            headers: [:]
        )
        XCTAssertThrowsError(try handler.validate(response)) { error in
            guard case NetworkError.badRequest = error else {
                return XCTFail("Expected HTTP 400 to map to badRequest")
            }
        }
    }

    func testCancellationWhileResponseInterceptorIsRunningWinsOverSuccess() async throws {
        let interceptor = PausedResponseInterceptor()
        let client = URLSessionNetworkClient(
            configuration: .init(baseURL: Self.baseURL),
            session: GatedSession(),
            interceptors: [interceptor]
        )
        let task = Task { try await client.send(NetworkRequest(path: "/ready")) }
        await interceptor.started.wait()
        task.cancel()
        await interceptor.release.open()

        do {
            _ = try await task.value
            XCTFail("Expected cancellation after response interception")
        } catch NetworkError.cancelled {
        }
    }

    func testCanceledUploadDoesNotReportCompletionForNoncooperativeSession() async throws {
        let session = GatedSession()
        let client = URLSessionNetworkClient(configuration: .init(baseURL: Self.baseURL), session: session)
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try Data([1, 2, 3]).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let upload = UploadRequest(request: NetworkRequest(method: .post, path: "/hold"), fileURL: file)
        let progress = AsyncStream<Int64>.makeStream()
        let task = Task {
            try await client.upload(upload) { progress.continuation.yield($0.totalBytesSent) }
        }
        await session.started.wait()
        task.cancel()
        await session.release.open()

        do {
            _ = try await task.value
            XCTFail("Expected canceled upload to fail")
        } catch NetworkError.cancelled {
        }
        progress.continuation.finish()
        var updates: [Int64] = []
        for await update in progress.stream { updates.append(update) }
        XCTAssertEqual(updates, [0])
    }

    func testMultipartCancellationIsMappedEvenWhenSessionReturnsSuccess() async throws {
        let session = GatedSession()
        let client = URLSessionNetworkClient(configuration: .init(baseURL: Self.baseURL), session: session)
        let request = NetworkRequest(method: .post, path: "/hold")
        let form = MultipartFormData(parts: [.text("hello", name: "message")])
        let task = Task { try await client.uploadMultipart(request, multipartData: form) }
        await session.started.wait()
        task.cancel()
        await session.release.open()

        do {
            _ = try await task.value
            XCTFail("Expected canceled multipart request to fail")
        } catch NetworkError.cancelled {
        }
    }

    func testFileAndMultipartUploadsUseRequestInterceptors() async throws {
        let session = RecordingUploadSession()
        let tokens = InMemoryTokenProvider(initialToken: "fixture", expirationDate: .distantFuture) {
            XCTFail("The fixture token is already valid")
            return "refreshed"
        }
        let client = URLSessionNetworkClient(
            configuration: .init(baseURL: Self.baseURL, timeoutInterval: 8),
            session: session,
            interceptors: [AuthenticationInterceptor(tokenProvider: tokens)]
        )
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try Data([1, 2, 3]).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let request = NetworkRequest(method: .post, path: "/upload")

        _ = try await client.upload(UploadRequest(request: request, fileURL: file))
        _ = try await client.uploadMultipart(request, multipartData: .init(parts: [.text("sample", name: "note")]))

        let requests = await session.requests
        XCTAssertEqual(requests.count, 2)
        XCTAssertTrue(requests.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer fixture" })
        XCTAssertTrue(requests.allSatisfy { $0.timeoutInterval == 8 })
    }

    func testMemoryOnlyReplacementRemovesAnOlderDiskEntry() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let cache = NetworkCache(diskDirectory: folder)
        let request = NetworkRequest(baseURL: Self.baseURL, path: "/item")
        let initial = NetworkResponse(request: request, statusCode: 200, data: Data([1]), headers: [:])
        let replacement = NetworkResponse(request: request, statusCode: 200, data: Data([2]), headers: [:])
        await cache.store(initial, for: request, policy: .memoryAndDisk)
        let reopened = NetworkCache(diskDirectory: folder)
        let diskEntry = await reopened.retrieve(for: request)
        XCTAssertEqual(diskEntry?.data, Data([1]))

        await cache.store(replacement, for: request, policy: .memoryOnly)
        let current = await cache.retrieve(for: request)
        let freshReader = NetworkCache(diskDirectory: folder)
        let oldDiskEntry = await freshReader.retrieve(for: request)
        XCTAssertEqual(current?.data, Data([2]))
        XCTAssertNil(oldDiskEntry)
    }

    func testRetryLimitCountsRetriesAfterTheInitialAttempt() async throws {
        let session = RetryLimitSession()
        let client = URLSessionNetworkClient(
            configuration: .init(baseURL: Self.baseURL, maxRetries: 2, initialRetryDelay: 0),
            session: session,
            interceptors: [RetryRateLimitInterceptor()]
        )

        do {
            _ = try await client.send(NetworkRequest(path: "/limited"))
            XCTFail("Expected the final rate-limit response to be returned as an error")
        } catch NetworkError.rateLimited(let retryAfter) {
            XCTAssertEqual(retryAfter, 0)
        }

        let attempts = await session.attempts
        XCTAssertEqual(attempts, 3)
    }

    private static let baseURL = URL(string: "https://example.com")!
}

private actor RecordingUploadSession: URLSessionProtocol {
    private(set) var requests: [URLRequest] = []

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        requests.append(request)
        let url = try XCTUnwrap(request.url)
        let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        return (Data(), response)
    }

    func download(for request: URLRequest) async throws -> (URL, URLResponse) {
        throw NetworkError.invalidRequest
    }

    func upload(for request: URLRequest, from data: Data) async throws -> (Data, URLResponse) {
        try await self.data(for: request)
    }
}

private struct GatedSession: URLSessionProtocol {
    let started = Gate()
    let release = Gate()

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        let url = try XCTUnwrap(request.url)
        if url.path == "/hold" {
            await started.open()
            await release.wait()
        }
        let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        return (Data(), response)
    }

    func download(for request: URLRequest) async throws -> (URL, URLResponse) {
        throw NetworkError.invalidRequest
    }

    func upload(for request: URLRequest, from data: Data) async throws -> (Data, URLResponse) {
        try await self.data(for: request)
    }
}

private struct PausedResponseInterceptor: RequestInterceptorProtocol {
    let started = Gate()
    let release = Gate()

    func adapt(_ request: NetworkRequest) async throws -> NetworkRequest { request }

    func handle(response: NetworkResponse, request: NetworkRequest) async throws -> NetworkResponse {
        await started.open()
        await release.wait()
        return response
    }
}

private actor Gate {
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        guard !isOpen else { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func open() {
        isOpen = true
        for waiter in waiters { waiter.resume() }
        waiters.removeAll()
    }
}

private struct RetryRateLimitInterceptor: RequestInterceptorProtocol {
    func shouldRetry(response: NetworkResponse, request: NetworkRequest) async throws -> Bool {
        response.statusCode == 429
    }
}

private actor RetryLimitSession: URLSessionProtocol {
    private(set) var attempts = 0

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        attempts += 1
        let url = try XCTUnwrap(request.url)
        let response = try XCTUnwrap(HTTPURLResponse(
            url: url,
            statusCode: 429,
            httpVersion: nil,
            headerFields: ["Retry-After": "0"]
        ))
        return (Data(), response)
    }

    func download(for request: URLRequest) async throws -> (URL, URLResponse) {
        throw NetworkError.invalidRequest
    }

    func upload(for request: URLRequest, from data: Data) async throws -> (Data, URLResponse) {
        throw NetworkError.invalidRequest
    }
}
