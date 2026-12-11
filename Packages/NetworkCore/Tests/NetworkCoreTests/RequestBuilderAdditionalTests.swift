//
//  RequestBuilderAdditionalTests.swift
//  NetworkCore
//
//  Created by baner on 12/11/25.
//

import XCTest
@testable import NetworkCore

final class RequestBuilderAdditionalTests: XCTestCase {

    func test_build_setsTimeoutAndCachePolicy() async throws {
        let builder = RequestBuilder()

        let req = NetworkRequest(
            method: .put,
            baseURL: URL(string: "https://example.com")!,
            path: "/update",
            timeoutInterval: 12,
            cachePolicy: .reloadIgnoringLocalCacheData
        )

        let urlReq = try await builder.build(from: req)

        XCTAssertEqual(urlReq.httpMethod, "PUT")
        XCTAssertEqual(urlReq.timeoutInterval, 12)
        XCTAssertEqual(urlReq.cachePolicy, .reloadIgnoringLocalCacheData)
    }

    func test_build_withQueryItems() async throws {
        let builder = RequestBuilder()

        let req = NetworkRequest(
            baseURL: URL(string: "https://example.com")!,
            path: "/items",
            queryParameters: ["a": "1", "b": "2"]
        )

        let urlReq = try await builder.build(from: req)

        let url = try XCTUnwrap(urlReq.url)
        let comp = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))

        XCTAssertEqual(comp.queryItems?.count, 2)
        XCTAssertTrue(comp.queryItems!.contains(URLQueryItem(name:"a", value:"1")))
    }

    func test_configurationDefaultsAndExplicitRequestOverrides() async throws {
        let base = try XCTUnwrap(URL(string: "https://example.com"))
        let builder = RequestBuilder(configuration: .init(
            baseURL: base,
            timeoutInterval: 9,
            cachePolicy: .returnCacheDataElseLoad
        ))
        let inherited = try await builder.build(from: NetworkRequest(path: "/items"))
        XCTAssertEqual(inherited.timeoutInterval, 9)
        XCTAssertEqual(inherited.cachePolicy, .returnCacheDataElseLoad)

        let overridden = try await builder.build(from: NetworkRequest(
            path: "/items", timeoutInterval: 30, cachePolicy: .useProtocolCachePolicy
        ))
        XCTAssertEqual(overridden.timeoutInterval, 30)
        XCTAssertEqual(overridden.cachePolicy, .useProtocolCachePolicy)
    }

    func test_queryPreservesLiteralPlusAndSeparators() async throws {
        let base = try XCTUnwrap(URL(string: "https://example.com"))
        let built = try await RequestBuilder().build(from: NetworkRequest(
            baseURL: base, path: "/search", queryParameters: ["q": "A+B & λ"]
        ))
        let url = try XCTUnwrap(built.url)
        XCTAssertTrue(url.absoluteString.contains("A%2BB%20%26%20%CE%BB"))
        XCTAssertEqual(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems, [
            URLQueryItem(name: "q", value: "A+B & λ")
        ])
    }
}
