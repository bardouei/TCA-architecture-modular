//
//  RequestBuilder.swift
//  Networking
//
//  Created by baner on 12/10/25.
//

import Foundation

public actor RequestBuilder: RequestBuilderProtocol {
    
    private let configuration: URLSessionNetworkClient.NetworkConfiguration?
    
    public init(
        configuration: URLSessionNetworkClient.NetworkConfiguration? = nil
    ) {
        self.configuration = configuration
    }
    
    public func build(from request: NetworkRequest) async throws -> URLRequest {

        let baseURL = request.baseURL ?? configuration?.baseURL

        guard let baseURL else {
            throw NetworkError.invalidURL
        }

        if let pathComponents = URLComponents(string: request.path),
           pathComponents.scheme != nil || pathComponents.host != nil {
            throw NetworkError.invalidURL
        }

        guard let absoluteURL = URL(string: request.path, relativeTo: baseURL)?.absoluteURL,
              var components = URLComponents(url: absoluteURL, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = components.host, !host.isEmpty else {
            throw NetworkError.invalidURL
        }

        if let queryParameters = request.queryParameters, !queryParameters.isEmpty {
            components.queryItems = queryParameters
                .sorted { $0.key < $1.key }
                .map { URLQueryItem(name: $0.key, value: $0.value) }
            components.percentEncodedQuery = components.percentEncodedQuery?
                .replacingOccurrences(of: "+", with: "%2B")
        }

        guard let url = components.url else {
            throw NetworkError.invalidURL
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.timeoutInterval = request.timeoutOverride ?? configuration?.timeoutInterval ?? request.timeoutInterval
        urlRequest.cachePolicy = request.cachePolicyOverride ?? configuration?.cachePolicy ?? request.cachePolicy

        request.headers.forEach {
            urlRequest.addValue($0.value, forHTTPHeaderField: $0.name)
        }

        urlRequest.httpBody = request.body

        return urlRequest
    }
    
    public func buildMultipart(from request: NetworkRequest, multipartData: MultipartFormData) async throws -> URLRequest {
        var urlRequest = try await build(from: request)
        
        // Set multipart content type
        urlRequest.setValue(multipartData.contentType, forHTTPHeaderField: "Content-Type")
        
        // Build multipart body
        let bodyData = try await buildMultipartBody(multipartData)
        urlRequest.httpBody = bodyData
        
        return urlRequest
    }
    
    private func buildMultipartBody(_ form: MultipartFormData) async throws -> Data {
        var body = Data()
        let limit = 20 * 1_024 * 1_024

        for part in form.parts {
            try Task.checkCancellation()
            try body.appendMultipart("--\(form.boundary)\r\n", limit: limit)
            switch part {
            case let .text(value, name):
                let name = try sanitizedHeaderValue(name)
                try body.appendMultipart("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n", limit: limit)
                try body.appendMultipart(value, limit: limit)

            case let .data(data, fileName, mimeType, name):
                let header = try attachmentHeader(name: name, fileName: fileName, mimeType: mimeType)
                try body.appendMultipart(header, limit: limit)
                guard data.count <= limit - body.count else { throw NetworkError.payloadTooLarge }
                body.append(data)

            case let .file(url, fileName, mimeType, name):
                guard url.isFileURL else { throw NetworkError.invalidRequestBody }
                let header = try attachmentHeader(name: name, fileName: fileName, mimeType: mimeType)
                try body.appendMultipart(header, limit: limit)
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= limit - body.count else { throw NetworkError.payloadTooLarge }
                let data = try Data(contentsOf: url, options: .mappedIfSafe)
                guard data.count <= limit - body.count else { throw NetworkError.payloadTooLarge }
                body.append(data)
            }
            try body.appendMultipart("\r\n", limit: limit)
        }
        try body.appendMultipart("--\(form.boundary)--\r\n", limit: limit)
        return body
    }

    private func attachmentHeader(name: String, fileName: String, mimeType: String) throws -> String {
        let name = try sanitizedHeaderValue(name)
        let fileName = try sanitizedHeaderValue(fileName)
        let mimeType = try sanitizedHeaderValue(mimeType)
        return "Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(fileName)\"\r\n"
            + "Content-Type: \(mimeType)\r\n\r\n"
    }

    private func sanitizedHeaderValue(_ value: String) throws -> String {
        guard !value.contains("\""), !value.contains("\\"),
              !value.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
            throw NetworkError.invalidRequestBody
        }
        return value
    }
}

private extension Data {
    mutating func appendMultipart(_ string: String, limit: Int) throws {
        let bytes = string.utf8
        guard bytes.count <= limit - count else { throw NetworkError.payloadTooLarge }
        append(contentsOf: bytes)
    }
}
