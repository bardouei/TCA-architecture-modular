//
//  URLSessionNetworkClient.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

public actor URLSessionNetworkClient {
    public let session: any URLSessionProtocol
    public let configuration: NetworkConfiguration
    public let interceptors: [RequestInterceptorProtocol]
    public let responseHandler: ResponseHandlerProtocol
    public let requestBuilder: RequestBuilderProtocol
    public let logger: NetworkLoggerProtocol?
    
    public struct NetworkConfiguration: Sendable {
        public let baseURL: URL
        public let timeoutInterval: TimeInterval
        public let cachePolicy: URLRequest.CachePolicy
        public let maximumConnectionsPerHost: Int
        public let maxRetries: Int
        public let initialRetryDelay: TimeInterval
        
        public init(
            baseURL: URL,
            timeoutInterval: TimeInterval = 30,
            cachePolicy: URLRequest.CachePolicy = .useProtocolCachePolicy,
            maximumConnectionsPerHost: Int = 6,
            maxRetries: Int = 3,
            initialRetryDelay: TimeInterval = 0.25
        ) {
            self.baseURL = baseURL
            self.timeoutInterval = timeoutInterval
            self.cachePolicy = cachePolicy
            self.maximumConnectionsPerHost = maximumConnectionsPerHost
            self.maxRetries = maxRetries
            self.initialRetryDelay = max(0, initialRetryDelay)
        }
    }
    
    public init(
        configuration: NetworkConfiguration,
        session: URLSessionProtocol? = nil,
        interceptors: [RequestInterceptorProtocol] = [],
        responseHandler: ResponseHandlerProtocol = DefaultResponseHandler(),
        requestBuilder: RequestBuilderProtocol? = nil,
        logger: NetworkLoggerProtocol? = nil
    ) {
        self.configuration = configuration
        if let session {
            self.session = session
        } else {
            let settings = URLSessionConfiguration.default
            settings.timeoutIntervalForRequest = configuration.timeoutInterval
            settings.requestCachePolicy = configuration.cachePolicy
            settings.httpMaximumConnectionsPerHost = max(1, configuration.maximumConnectionsPerHost)
            self.session = URLSession(configuration: settings)
        }
        self.interceptors = interceptors
        self.responseHandler = responseHandler
        self.requestBuilder = requestBuilder ?? RequestBuilder(configuration: configuration)
        self.logger = logger
    }
    
    // MARK: - Single Request
    
    public func send(_ request: NetworkRequest) async throws -> NetworkResponse {
        let requestId = request.id
        
        logger?.logRequestStarted(request)
        
        do {
            var retryCount = 0

            while true {
                try Task.checkCancellation()
                let adaptedRequest = try await adapt(request)

                let urlRequest = try await requestBuilder.build(from: adaptedRequest)
                try Task.checkCancellation()
                logger?.logRequestDetails(urlRequest)

                let (data, response) = try await session.data(for: urlRequest)
                try Task.checkCancellation()

                do {
                    let networkResponse = try await responseHandler.handle(
                        data: data,
                        response: response,
                        request: adaptedRequest
                    )

                    logger?.logResponseReceived(networkResponse)

                    let finalResponse = try await intercept(networkResponse, request: adaptedRequest)

                    try Task.checkCancellation()
                    logger?.logRequestCompleted(requestId, with: nil)
                    return finalResponse
                } catch {
                    try Task.checkCancellation()
                    guard retryCount < configuration.maxRetries,
                          let retryResponse = makeNetworkResponse(
                            data: data,
                            response: response,
                            request: adaptedRequest
                          ) else {
                        throw error
                    }

                    var shouldRetry = false
                    for interceptor in interceptors {
                        if try await interceptor.shouldRetry(
                            response: retryResponse,
                            request: adaptedRequest
                        ) {
                            shouldRetry = true
                        }
                    }

                    guard shouldRetry else { throw error }
                    let retryAfter = retryResponse.retryAfter
                    let exponentialDelay = configuration.initialRetryDelay * pow(2, Double(retryCount))
                    let delay = min(retryAfter ?? exponentialDelay, 30)
                    if delay > 0 {
                        try await Task.sleep(for: .seconds(delay))
                    }
                    retryCount += 1
                }
            }
            
        } catch {
            logger?.logRequestFailed(requestId, with: error)
            throw mapError(error)
        }
    }
    
    // MARK: - Multiple Concurrent Requests
    
    public func sendMultiple(
        _ requests: [NetworkRequest],
        maxConcurrent: Int = 3
    ) async throws -> [NetworkResponse] {
        try await performBounded(requests, maxConcurrent: maxConcurrent) { try await self.send($0) }
            .sorted { $0.index < $1.index }
            .map(\.value)
    }
    
    // MARK: - Download
    
    public func download(_ request: DownloadRequest) async throws -> DownloadResponse {
        try await performDownload(request, progressHandler: nil)
    }

    public func download(
        _ request: DownloadRequest,
        progressHandler: @escaping @Sendable (DownloadProgress) -> Void
    ) async throws -> DownloadResponse {
        try await performDownload(request, progressHandler: progressHandler)
    }

    private func performDownload(
        _ request: DownloadRequest,
        progressHandler: (@Sendable (DownloadProgress) -> Void)?
    ) async throws -> DownloadResponse {
        logger?.logDownloadStarted(request)
        do {
            try Task.checkCancellation()
            var urlRequest = URLRequest(url: request.url)
            urlRequest.timeoutInterval = configuration.timeoutInterval
            request.headers.forEach { urlRequest.addValue($0.value, forHTTPHeaderField: $0.name) }

            let result: DownloadResponse
            if let session = session as? URLSession, progressHandler != nil || request.resumeData != nil {
                let delegate = DownloadTransferDelegate(
                    request: request,
                    progressHandler: progressHandler ?? { _ in }
                )
                let transferSession = URLSession(
                    configuration: session.configuration,
                    delegate: delegate,
                    delegateQueue: nil
                )
                result = try await delegate.start(with: transferSession, request: urlRequest)
            } else {
                guard request.resumeData == nil else { throw NetworkError.invalidRequest }
                let (source, response) = try await session.download(for: urlRequest)
                try Task.checkCancellation()
                result = try DownloadedFile.commit(from: source, response: response, request: request)
                if let progressHandler {
                    let size = try? result.localURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
                    let bytes = Int64(size ?? 0)
                    progressHandler(DownloadProgress(
                        request: request,
                        bytesWritten: bytes,
                        totalBytesWritten: bytes,
                        totalBytesExpectedToWrite: bytes
                    ))
                }
            }

            logger?.logDownloadCompleted(request)
            return result
        } catch {
            logger?.logDownloadFailed(request, with: error)
            throw mapError(error)
        }
    }

    // MARK: - Upload
    
    public func upload(_ request: UploadRequest) async throws -> NetworkResponse {
        try await performUpload(request, progressHandler: nil)
    }

    public func upload(
        _ request: UploadRequest,
        progressHandler: @escaping @Sendable (UploadProgress) -> Void
    ) async throws -> NetworkResponse {
        try await performUpload(request, progressHandler: progressHandler)
    }

    private func performUpload(
        _ request: UploadRequest,
        progressHandler: (@Sendable (UploadProgress) -> Void)?
    ) async throws -> NetworkResponse {
        logger?.logUploadStarted(request)
        do {
            try Task.checkCancellation()
            let adaptedRequest = try await adapt(request.request)
            var urlRequest = try await requestBuilder.build(from: adaptedRequest)
            if urlRequest.value(forHTTPHeaderField: "Content-Type") == nil {
                urlRequest.setValue(request.mimeType, forHTTPHeaderField: "Content-Type")
            }
            try Task.checkCancellation()

            var stagedProgress: Int64?
            let data: Data
            let response: URLResponse
            if let progressHandler, let realSession = session as? URLSession {
                let delegate = UploadTransferDelegate(request: request, progressHandler: progressHandler)
                let transferSession = URLSession(
                    configuration: realSession.configuration,
                    delegate: delegate,
                    delegateQueue: nil
                )
                (data, response) = try await delegate.start(
                    with: transferSession,
                    urlRequest: urlRequest,
                    fileURL: request.fileURL
                )
            } else {
                if let progressHandler {
                    let bytes = Int64(try request.fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
                    stagedProgress = bytes
                    progressHandler(UploadProgress(
                        request: request,
                        bytesSent: 0,
                        totalBytesSent: 0,
                        totalBytesExpectedToSend: bytes
                    ))
                }
                (data, response) = try await session.upload(for: urlRequest, fromFile: request.fileURL)
            }

            try Task.checkCancellation()
            let parsed = try await responseHandler.handle(data: data, response: response, request: adaptedRequest)
            let result = try await intercept(parsed, request: adaptedRequest)
            try Task.checkCancellation()
            if let progressHandler, let bytes = stagedProgress {
                progressHandler(UploadProgress(
                    request: request,
                    bytesSent: bytes,
                    totalBytesSent: bytes,
                    totalBytesExpectedToSend: bytes
                ))
            }
            logger?.logUploadCompleted(request)
            return result
        } catch {
            logger?.logUploadFailed(request, with: error)
            throw mapError(error)
        }
    }

    // MARK: - Multipart Upload
    
    public func uploadMultipart(
        _ request: NetworkRequest,
        multipartData: MultipartFormData
    ) async throws -> NetworkResponse {
        do {
            try Task.checkCancellation()
            let adaptedRequest = try await adapt(request)
            let urlRequest = try await requestBuilder.buildMultipart(from: adaptedRequest, multipartData: multipartData)
            try Task.checkCancellation()
            let (data, response) = try await session.data(for: urlRequest)
            try Task.checkCancellation()
            let parsed = try await responseHandler.handle(data: data, response: response, request: adaptedRequest)
            let result = try await intercept(parsed, request: adaptedRequest)
            try Task.checkCancellation()
            return result
        } catch {
            throw mapError(error)
        }
    }
    
    // MARK: - Error Mapping

    private func adapt(_ request: NetworkRequest) async throws -> NetworkRequest {
        var adapted = request
        for interceptor in interceptors {
            adapted = try await interceptor.adapt(adapted)
        }
        return adapted
    }

    private func intercept(_ response: NetworkResponse, request: NetworkRequest) async throws -> NetworkResponse {
        var result = response
        for interceptor in interceptors {
            result = try await interceptor.handle(response: result, request: request)
        }
        return result
    }
    
    private func mapError(_ error: Error) -> NetworkError {
        if Task.isCancelled || error is CancellationError { return .cancelled }
        if let networkError = error as? NetworkError { return networkError }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet: return .noInternetConnection
            case .networkConnectionLost:  return .connectionLost
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed: return .dnsLookupFailed
            case .timedOut: return .timeout
            case .cancelled: return .cancelled
            case .secureConnectionFailed, .serverCertificateUntrusted,
                 .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot:
                return .sslError(urlError)
            default:
                return .networkError(urlError)
            }
        }
        if error is DecodingError { return .decodingError(error) }
        if error is EncodingError { return .encodingError(error) }
        return .unknown
    }

    private func makeNetworkResponse(
        data: Data,
        response: URLResponse,
        request: NetworkRequest
    ) -> NetworkResponse? {
        guard let httpResponse = response as? HTTPURLResponse else { return nil }
        return NetworkResponse(
            request: request,
            statusCode: httpResponse.statusCode,
            data: data,
            headers: httpResponse.normalizedHeaders
        )
    }
}

// NetworkCore

public extension URLSessionNetworkClient.NetworkConfiguration {
    static let live = Self(
        baseURL: URL(string: "https://jsonplaceholder.typicode.com")!,
        timeoutInterval: 30,
        cachePolicy: .useProtocolCachePolicy,
        maximumConnectionsPerHost: 6,
        maxRetries: 3
    )
}

extension URLSessionNetworkClient: NetworkClientProtocol {}
