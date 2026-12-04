import Foundation
@testable import NetworkCore
import XCTest

final class RequestQueueTests: XCTestCase {
    func testWaitingRequestsAreServedByPriorityAndThenFIFO() async throws {
        let session = ControlledQueueSession(blockedPaths: ["/active"])
        let queue = makeQueue(session)
        let active = submit("/active", to: queue)
        let started = try await waitFor { await session.startedPaths == ["/active"] }
        XCTAssertTrue(started)

        let low = submit("/low", to: queue, priority: .low)
        let lowQueued = try await waitFor { await queue.pendingCount == 1 }
        XCTAssertTrue(lowQueued)
        let highFirst = submit("/high-first", to: queue, priority: .high)
        let firstQueued = try await waitFor { await queue.pendingCount == 2 }
        XCTAssertTrue(firstQueued)
        let highSecond = submit("/high-second", to: queue, priority: .high)
        let secondQueued = try await waitFor { await queue.pendingCount == 3 }
        XCTAssertTrue(secondQueued)

        await session.releaseAll()
        for task in [active, low, highFirst, highSecond] { _ = try await task.value }
        let paths = await session.startedPaths
        XCTAssertEqual(paths, ["/active", "/high-first", "/high-second", "/low"])
    }

    func testBatchExecutesEveryRequestWithinTheActiveLimit() async throws {
        let requests = (1...6).map { NetworkRequest(path: "/\($0)") }
        let session = ControlledQueueSession(blockedPaths: Set(requests.map(\.path)))
        let queue = makeQueue(session, maxConcurrent: 2)
        let batch = Task { try await queue.enqueueMultiple(requests) }

        let filled = try await waitFor { await queue.pendingCount == 4 }
        XCTAssertTrue(filled)
        let started = try await waitFor { await session.startedPaths.count >= 2 }
        XCTAssertTrue(started)
        let active = await queue.activeCount
        XCTAssertEqual(active, 2)

        await session.releaseAll()
        let responses = try await batch.value
        XCTAssertEqual(responses.count, requests.count)
        XCTAssertEqual(Set(responses.map(\.request.path)), Set(requests.map(\.path)))
        let peak = await session.peakActive
        let remaining = await queue.totalCount
        XCTAssertEqual(peak, 2)
        XCTAssertEqual(remaining, 0)
    }

    func testCancelingWaitingCallerKeepsItsRequestOffTheTransport() async throws {
        let session = ControlledQueueSession(blockedPaths: ["/active"])
        let queue = makeQueue(session)
        let active = submit("/active", to: queue)
        let activeStarted = try await waitFor { await session.startedPaths == ["/active"] }
        XCTAssertTrue(activeStarted)
        let queued = submit("/queued", to: queue)
        let waiting = try await waitFor { await queue.pendingCount == 1 }
        XCTAssertTrue(waiting)

        queued.cancel()
        await assertCancelled(queued)
        await session.releaseAll()
        _ = try await active.value
        let paths = await session.startedPaths
        XCTAssertEqual(paths, ["/active"])
    }

    func testCancelAllResumesBothActiveAndWaitingCallers() async throws {
        let session = ControlledQueueSession(blockedPaths: ["/active"])
        let queue = makeQueue(session)
        let active = submit("/active", to: queue)
        let started = try await waitFor { await session.startedPaths == ["/active"] }
        XCTAssertTrue(started)
        let first = submit("/first", to: queue)
        let second = submit("/second", to: queue)
        let waiting = try await waitFor { await queue.pendingCount == 2 }
        XCTAssertTrue(waiting)

        await queue.cancelAll()
        for task in [active, first, second] { await assertCancelled(task) }
        await session.releaseAll()
        let drained = try await waitFor { await queue.totalCount == 0 }
        XCTAssertTrue(drained)
        let paths = await session.startedPaths
        XCTAssertEqual(paths, ["/active"])
    }

    private func makeQueue(_ session: ControlledQueueSession, maxConcurrent: Int = 1) -> RequestQueue {
        let baseURL = URL(string: "https://example.com")!
        let client = URLSessionNetworkClient(configuration: .init(baseURL: baseURL), session: session)
        return RequestQueue(networkClient: client, maxConcurrentRequests: maxConcurrent)
    }

    private func submit(
        _ path: String,
        to queue: RequestQueue,
        priority: RequestQueue.Priority = .medium
    ) -> Task<NetworkResponse, Error> {
        Task { try await queue.enqueue(NetworkRequest(path: path), priority: priority) }
    }

    private func assertCancelled(_ task: Task<NetworkResponse, Error>, line: UInt = #line) async {
        switch await task.result {
        case .failure(NetworkError.cancelled): break
        default: XCTFail("Expected queue cancellation", line: line)
        }
    }

    private func waitFor(_ condition: () async -> Bool) async throws -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(2))
        while clock.now < deadline {
            if await condition() { return true }
            try await clock.sleep(for: .milliseconds(1))
        }
        return await condition()
    }
}

private actor ControlledQueueSession: URLSessionProtocol {
    private var blockedPaths: Set<String>
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var active = 0
    private(set) var peakActive = 0
    private(set) var startedPaths: [String] = []

    init(blockedPaths: Set<String>) {
        self.blockedPaths = blockedPaths
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        let url = try XCTUnwrap(request.url)
        startedPaths.append(url.path)
        active += 1
        peakActive = Swift.max(peakActive, active)
        defer { active -= 1 }
        if blockedPaths.contains(url.path) {
            await withCheckedContinuation { waiters.append($0) }
        }
        let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        return (Data(), response)
    }

    func releaseAll() {
        blockedPaths.removeAll()
        for waiter in waiters { waiter.resume() }
        waiters.removeAll()
    }

    func download(for request: URLRequest) async throws -> (URL, URLResponse) {
        throw NetworkError.invalidRequest
    }

    func upload(for request: URLRequest, from data: Data) async throws -> (Data, URLResponse) {
        throw NetworkError.invalidRequest
    }
}
