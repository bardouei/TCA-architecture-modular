//
//  AuthenticationInterceptor.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

public actor AuthenticationInterceptor: RequestInterceptorProtocol {
    private let tokenProvider: TokenProviderProtocol
    private var refreshTask: Task<String, Error>?
    
    public init(tokenProvider: TokenProviderProtocol) {
        self.tokenProvider = tokenProvider
    }
    
    public func adapt(_ request: NetworkRequest) async throws -> NetworkRequest {
        let token = try await getValidToken()
        
        var headers = request.headers.filter {
            $0.name.caseInsensitiveCompare("Authorization") != .orderedSame
        }
        headers.append(.authorization(bearer: token))
        
        return NetworkRequest(
            method: request.method,
            baseURL: request.baseURL,
            path: request.path,
            headers: headers,
            queryParameters: request.queryParameters,
            body: request.body,
            timeoutInterval: request.timeoutOverride,
            cachePolicy: request.cachePolicyOverride,
            id: request.id
        )
    }
    
    public func handle(response: NetworkResponse, request: NetworkRequest) async throws -> NetworkResponse {
        return response
    }

    public func shouldRetry(response: NetworkResponse, request: NetworkRequest) async throws -> Bool {
        guard response.statusCode == 401 else { return false }
        if let token = await tokenProvider.currentToken,
           let previous = request.headers.first(where: { $0.name.lowercased() == "authorization" }),
           previous.value != HTTPHeader.authorization(bearer: token).value,
           !(await tokenProvider.isTokenExpired(token)) {
            return true
        }
        _ = try await refreshToken()
        return true
    }
    
    private func getValidToken() async throws -> String {
        if let token = await tokenProvider.currentToken,
           !(await tokenProvider.isTokenExpired(token)) {
            return token
        }
        
        return try await refreshToken()
    }
    
    private func refreshToken() async throws -> String {
        if let refreshTask = refreshTask {
            return try await refreshTask.value
        }
        
        let task = Task<String, Error> {
            defer { self.refreshTask = nil }
            let newToken = try await tokenProvider.refreshToken()
            await tokenProvider.updateToken(newToken)
            return newToken
        }
        
        self.refreshTask = task
        return try await task.value
    }
}
