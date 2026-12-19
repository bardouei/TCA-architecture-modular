import Foundation
import Synchronization
import XCTest
@testable import NetworkCore

final class ResponsePolicyTests: XCTestCase {
    private let map = NetworkRequest(path: "/maps/ground")

    private func response(headers: [String: String] = [:]) -> NetworkResponse {
        NetworkResponse(request: map, statusCode: 200, data: Data("map".utf8), headers: headers)
    }

    func testNonReusableResponseEvictsExistingMapFromMemoryAndDisk() async throws {
        let directory = try makeTemporaryDirectory()
        let cache = NetworkCache(diskDirectory: directory)
        for headers in [
            ["Cache-Control": "max-age=300, PRIVATE"],
            ["cache-control": "No-Store"],
            ["CACHE-CONTROL": "no-cache=\"ETag\""],
            ["Vary": " * "],
            ["sEt-CoOkIe": "session=fixture"]
        ] {
            await cache.store(response(headers: ["Cache-Control": "public, max-age=60"]),
                              for: map, policy: .memoryAndDisk)
            let saved = await NetworkCache(diskDirectory: directory).retrieve(for: map)
            XCTAssertNotNil(saved)
            await cache.store(response(headers: headers), for: map, policy: .memoryAndDisk)
            let memory = await cache.retrieve(for: map)
            let disk = await NetworkCache(diskDirectory: directory).retrieve(for: map)
            XCTAssertNil(memory, "\(headers)")
            XCTAssertNil(disk, "\(headers)")
        }
    }

    func testDamagedAndExpiredEntriesAreRemovedOnFirstRead() async throws {
        let directory = try makeTemporaryDirectory()
        let writer = NetworkCache(diskDirectory: directory)
        for corrupt in [true, false] {
            await writer.store(response(), for: map, policy: .memoryAndDisk)
            let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            let file = try XCTUnwrap(files.first)
            if corrupt { try Data("truncated".utf8).write(to: file) }
            let reader = NetworkCache(defaultExpiration: corrupt ? nil : -1, diskDirectory: directory)
            let missed = await reader.retrieve(for: map)
            XCTAssertNil(missed)
            XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        }
    }

    func testClearRemovesPersistedMapsButPreservesUnrelatedFiles() async throws {
        let directory = try makeTemporaryDirectory()
        let cache = NetworkCache(diskDirectory: directory)
        let other = directory.appending(path: "notes.txt")
        try Data("notes".utf8).write(to: other)
        await cache.store(response(), for: map, policy: .memoryAndDisk)
        await cache.clear()
        let cached = await cache.retrieve(for: map)
        XCTAssertNil(cached)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), ["notes.txt"])
    }

    func testDelayedUnauthorizedResponseReusesAnAlreadyRenewedToken() async throws {
        let refreshes = Mutex(0)
        let provider = InMemoryTokenProvider(initialToken: "old", expirationDate: .distantPast) {
            refreshes.withLock { $0 += 1 }
            return "renewed"
        }
        let auth = AuthenticationInterceptor(tokenProvider: provider)
        let stale = NetworkRequest(path: "/maps", headers: [
            .init(name: "authorization", value: "Bearer old"), .contentType("application/json")
        ])
        let adapted = try await auth.adapt(stale)
        XCTAssertEqual(adapted.headers, [.contentType("application/json"), .authorization(bearer: "renewed")])
        XCTAssertEqual(adapted.id, stale.id)
        let rejected = NetworkResponse(request: stale, statusCode: 401, data: Data(), headers: [:])
        let retry = try await auth.shouldRetry(response: rejected, request: stale)
        XCTAssertTrue(retry)
        XCTAssertEqual(refreshes.withLock { $0 }, 1)
        let expired = await provider.isTokenExpired("renewed")
        XCTAssertFalse(expired)
    }

    func testDiagnosticsIncludeRetryIntervalOrStatusButOmitResponsePayload() {
        let limited = NetworkError.rateLimited(retryAfter: 12)
        XCTAssertTrue(limited.shouldRetry)
        XCTAssertTrue(limited.localizedDescription.contains("12"))
        XCTAssertFalse(NetworkError.rateLimited(retryAfter: nil).shouldRetry)
        let server = NetworkError.serverError(statusCode: 502, message: "Gateway", data: Data("private".utf8))
        XCTAssertTrue(server.localizedDescription.contains("502"))
        XCTAssertTrue(server.localizedDescription.contains("Gateway"))
        XCTAssertFalse(server.localizedDescription.contains("private"))
    }
}
