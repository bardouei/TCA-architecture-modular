//
//  ResponseHandlerValidateTests.swift
//  NetworkCore
//
//  Created by baner on 12/12/25.
//

import XCTest
@testable import NetworkCore

final class ResponseHandlerValidateTests: XCTestCase {

    func test_validate_allows2xx() async throws {
        let handler = DefaultResponseHandler()
        let req = NetworkRequest(path: "/")
        let res = NetworkResponse(request: req, statusCode: 204, data: Data(), headers: [:])

        await XCTAssertNoThrowAsync {
            try handler.validate(res)
        }
    }

    func test_validate_throwsClientError() async {
        let handler = DefaultResponseHandler()
        let req = NetworkRequest(path:"/")
        let res = NetworkResponse(request: req, statusCode: 404, data: Data(), headers: [:])

        await XCTAssertThrowsErrorAsync {
            try handler.validate(res)
        } onError: { error in
            guard case NetworkError.notFound = error else {
                return XCTFail("Expected .notFound")
            }
        }
    }

    func test_validate_throwsServerError() async {
        let handler = DefaultResponseHandler()
        let req = NetworkRequest(path:"/")
        let res = NetworkResponse(request: req, statusCode: 500, data: Data("err".utf8), headers: [:])

        await XCTAssertThrowsErrorAsync {
            try handler.validate(res)
        } onError: { error in
            guard case NetworkError.serverError(let code, _, _) = error else {
                return XCTFail("Expected serverError")
            }
            XCTAssertEqual(code, 500)
        }
    }
    func testRetryAfterAcceptsAnHTTPDateAndRejectsAnInvalidDelay() {
        let request = NetworkRequest(path: "/")
        let past = NetworkResponse(
            request: request,
            statusCode: 429,
            data: Data(),
            headers: ["Retry-After": "Sun, 06 Nov 1994 08:49:37 GMT"]
        )
        let invalid = NetworkResponse(
            request: request,
            statusCode: 429,
            data: Data(),
            headers: ["retry-after": "-1"]
        )

        XCTAssertEqual(past.retryAfter, 0)
        XCTAssertNil(invalid.retryAfter)
    }

    func testTemporaryServerStatusesHaveDedicatedErrors() {
        let handler = DefaultResponseHandler()
        let request = NetworkRequest(path: "/")
        for status in [503, 504] {
            let response = NetworkResponse(request: request, statusCode: status, data: Data(), headers: [:])
            XCTAssertThrowsError(try handler.validate(response)) { error in
                switch (status, error as? NetworkError) {
                case (503, .serviceUnavailable), (504, .gatewayTimeout):
                    break
                default:
                    XCTFail("Unexpected mapping for \(status): \(error)")
                }
            }
        }
    }
}

extension XCTestCase {
    func XCTAssertNoThrowAsync(
        _ expression: @escaping () async throws -> Void,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            try await expression()
        } catch {
            XCTFail("Expected no error, but threw: \(error)", file: file, line: line)
        }
    }
}
