//
//  DownloadUseCase.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

public protocol DownloadUseCaseProtocol: Sendable {
    func downloadFile(_ request: DownloadRequest) async throws -> DownloadResponse
    func downloadMultiple(
        _ requests: [DownloadRequest],
        maxConcurrent: Int
    ) async throws -> [DownloadResponse]
}

public actor DownloadUseCase: DownloadUseCaseProtocol {
    private let client: URLSessionNetworkClient
    
    public init(client: URLSessionNetworkClient) {
        self.client = client
    }
    
    public func downloadFile(_ request: DownloadRequest) async throws -> DownloadResponse {
        try await client.download(request)
    }
    
    public func downloadMultiple(
        _ requests: [DownloadRequest],
        maxConcurrent: Int = 3
    ) async throws -> [DownloadResponse] {
        try await performBounded(requests, maxConcurrent: maxConcurrent) { try await self.downloadFile($0) }
            .map(\.value)
    }
}
