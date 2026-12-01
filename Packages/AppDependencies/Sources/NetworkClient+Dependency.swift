//
//  NetworkClient+Dependency.swift
//  AppDependencies
//
//  Created by baner on 1/3/26.
//

import ComposableArchitecture
import NetworkCore

// MARK: - DependencyKey
private enum NetworkClientKey: DependencyKey {

    static let liveValue: AnyNetworkClient = .live
    static let testValue = AnyNetworkClient(UnconfiguredNetworkClient())
}

// MARK: - DependencyValues
public extension DependencyValues {

    var networkClient: AnyNetworkClient {
        get { self[NetworkClientKey.self] }
        set { self[NetworkClientKey.self] = newValue }
    }
}

private actor UnconfiguredNetworkClient: NetworkClientProtocol {
    func send(_ request: NetworkRequest) async throws -> NetworkResponse {
        throw NetworkError.invalidRequest
    }

    func download(_ request: DownloadRequest) async throws -> DownloadResponse {
        throw NetworkError.invalidRequest
    }

    func upload(_ request: UploadRequest) async throws -> NetworkResponse {
        throw NetworkError.invalidRequest
    }
}
