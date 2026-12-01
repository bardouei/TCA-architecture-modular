//
//  RequestQueue.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

public actor RequestQueue {
    public enum Priority: Int, Comparable, Sendable {
        case low = 0
        case medium = 1
        case high = 2
        case urgent = 3
        
        public static func < (lhs: Priority, rhs: Priority) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }
    
    public struct QueuedRequest: Sendable {
        public let id: UUID
        public let request: NetworkRequest
        public let priority: Priority
        public let createdAt: Date
        
        public init(request: NetworkRequest, priority: Priority = .medium) {
            self.id = request.id
            self.request = request
            self.priority = priority
            self.createdAt = Date()
        }
    }
    
    private struct Submission {
        let token: UUID
        let request: QueuedRequest
        let continuation: CheckedContinuation<NetworkResponse, Error>
    }

    private struct ActiveRequest {
        let token: UUID
        let task: Task<Void, Never>
        var continuation: CheckedContinuation<NetworkResponse, Error>?
    }

    private let networkClient: URLSessionNetworkClient
    private let maxConcurrentRequests: Int
    private var pending: [Submission] = []
    private var active: [UUID: ActiveRequest] = [:]

    public init(
        networkClient: URLSessionNetworkClient,
        maxConcurrentRequests: Int = 3
    ) {
        self.networkClient = networkClient
        self.maxConcurrentRequests = max(1, maxConcurrentRequests)
    }

    public func enqueue(_ request: NetworkRequest, priority: Priority = .medium) async throws -> NetworkResponse {
        let token = UUID()
        let id = request.id
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                guard !Task.isCancelled else {
                    continuation.resume(throwing: NetworkError.cancelled)
                    return
                }
                guard active[id] == nil, !pending.contains(where: { $0.request.id == id }) else {
                    continuation.resume(throwing: NetworkError.invalidRequest)
                    return
                }
                let queued = QueuedRequest(request: request, priority: priority)
                let index = pending.firstIndex { $0.request.priority < priority } ?? pending.endIndex
                pending.insert(Submission(token: token, request: queued, continuation: continuation), at: index)
                processNextIfNeeded()
            }
        } onCancel: {
            Task { await self.cancelRequest(id: id, matching: token) }
        }
    }

    public func enqueueMultiple(
        _ requests: [NetworkRequest],
        priority: Priority = .medium
    ) async throws -> [NetworkResponse] {
        try await withThrowingTaskGroup(of: NetworkResponse.self) { group in
            for request in requests {
                group.addTask { try await self.enqueue(request, priority: priority) }
            }
            var results: [NetworkResponse] = []
            for try await result in group {
                results.append(result)
            }
            return results
        }
    }

    public func cancelRequest(id: UUID) {
        cancelRequest(id: id, matching: nil)
    }

    public func cancelAll() {
        for submission in pending {
            submission.continuation.resume(throwing: NetworkError.cancelled)
        }
        pending.removeAll()
        for id in Array(active.keys) {
            cancelActiveRequest(id: id, matching: nil)
        }
    }

    public var pendingCount: Int { pending.count }
    public var activeCount: Int { active.count }
    public var totalCount: Int { pending.count + active.count }

    private func cancelRequest(id: UUID, matching token: UUID?) {
        if let index = pending.firstIndex(where: {
            $0.request.id == id && (token == nil || $0.token == token)
        }) {
            pending.remove(at: index).continuation.resume(throwing: NetworkError.cancelled)
        } else {
            cancelActiveRequest(id: id, matching: token)
        }
    }

    private func cancelActiveRequest(id: UUID, matching token: UUID?) {
        guard var request = active[id], token == nil || request.token == token else { return }
        let continuation = request.continuation
        request.continuation = nil
        active[id] = request
        request.task.cancel()
        continuation?.resume(throwing: NetworkError.cancelled)
    }

    private func processNextIfNeeded() {
        while active.count < maxConcurrentRequests, !pending.isEmpty {
            let next = pending.removeFirst()
            let id = next.request.id
            let task = Task {
                let result: Result<NetworkResponse, Error>
                do {
                    result = .success(try await networkClient.send(next.request.request))
                } catch {
                    result = .failure(error)
                }
                let completed = active.removeValue(forKey: id)
                completed?.continuation?.resume(with: result)
                processNextIfNeeded()
            }
            active[id] = ActiveRequest(token: next.token, task: task, continuation: next.continuation)
        }
    }
}
