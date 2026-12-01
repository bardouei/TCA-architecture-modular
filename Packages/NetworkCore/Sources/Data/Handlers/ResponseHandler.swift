//
//  ResponseHandler.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

extension HTTPURLResponse {
    var normalizedHeaders: [String: String] {
        var result: [String: String] = [:]
        for (key, value) in allHeaderFields {
            let k = String(describing: key).lowercased()
            result[k] = String(describing: value)
        }
        return result
    }
}

public actor DefaultResponseHandler: ResponseHandlerProtocol {
    public init() {}
    
    public func handle(
        data: Data,
        response: URLResponse,
        request: NetworkRequest
    ) async throws -> NetworkResponse {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        let networkResponse = NetworkResponse(
            request: request,
            statusCode: httpResponse.statusCode,
            data: data,
            headers: httpResponse.normalizedHeaders
        )
        
        try validate(networkResponse)
        return networkResponse
    }
    
    public nonisolated func validate(_ response: NetworkResponse) throws {
        guard !response.isSuccess else { return }
        if response.statusCode == 429 {
            throw NetworkError.rateLimited(retryAfter: response.retryAfter)
        }

        let error = NetworkError.from(statusCode: response.statusCode)
        switch error {
        case .unknown, .serverError:
            throw NetworkError.serverError(
                statusCode: response.statusCode,
                message: String(data: response.data, encoding: .utf8),
                data: response.data
            )
        default:
            throw error
        }
    }
}

extension NetworkResponse {
    var retryAfter: TimeInterval? {
        guard let value = headers.first(where: { $0.key.lowercased() == "retry-after" })?.value
            .trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }

        if let seconds = TimeInterval(value), seconds.isFinite, seconds >= 0 {
            return seconds
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return formatter.date(from: value).map { max(0, $0.timeIntervalSinceNow) }
    }
}
