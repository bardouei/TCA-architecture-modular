//
//  NetworkClientProtocol.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

// NetworkCore

public protocol NetworkClientProtocol: Actor, Sendable {
    func send(_ request: NetworkRequest) async throws -> NetworkResponse
    func download(_ request: DownloadRequest) async throws -> DownloadResponse
    func upload(_ request: UploadRequest) async throws -> NetworkResponse
    func sendMultiple(
        _ requests: [NetworkRequest],
        maxConcurrent: Int
    ) async throws -> [NetworkResponse]
}

public extension NetworkClientProtocol {
    func sendMultiple(
        _ requests: [NetworkRequest],
        maxConcurrent: Int = 3
    ) async throws -> [NetworkResponse] {
        try await performBounded(requests, maxConcurrent: maxConcurrent) { try await self.send($0) }
            .map(\.value)
    }
}

/// Runs a bounded group and records the input index for callers that preserve input order.
func performBounded<Input: Sendable, Output: Sendable>(
    _ inputs: [Input],
    maxConcurrent: Int,
    operation: @escaping @Sendable (Input) async throws -> Output
) async throws -> [(index: Int, value: Output)] {
    guard maxConcurrent > 0 else { throw NetworkError.invalidRequest }
    return try await withThrowingTaskGroup(of: (Int, Output).self) { group in
        let initialCount = min(maxConcurrent, inputs.count)
        for index in 0..<initialCount {
            group.addTask { (index, try await operation(inputs[index])) }
        }

        var results: [(Int, Output)] = []
        results.reserveCapacity(inputs.count)
        var next = initialCount
        for try await result in group {
            results.append(result)
            if next < inputs.count {
                let index = next
                group.addTask { (index, try await operation(inputs[index])) }
                next += 1
            }
        }
        return results
    }
}
