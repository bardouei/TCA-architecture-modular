import XCTest
@testable import NetworkCore

final class NetworkUseCaseTests: XCTestCase {
    private struct Scan: Decodable, Equatable {
        let floorId: Int
    }

    private actor Client: NetworkClientProtocol {
        func send(_ request: NetworkRequest) async throws -> NetworkResponse {
            if request.path == "/offline" { throw URLError(.notConnectedToInternet) }
            let data = request.body ?? Data()
            return NetworkResponse(request: request, statusCode: 200, data: data, headers: ["ETag": "revision-2"])
        }

        func download(_ request: DownloadRequest) throws -> DownloadResponse { throw NetworkError.invalidRequest }
        func upload(_ request: UploadRequest) throws -> NetworkResponse { throw NetworkError.invalidRequest }
    }

    private func request(_ text: String) -> NetworkRequest {
        NetworkRequest(method: .post, path: "/scans", headers: [.contentType("application/json")], body: Data(text.utf8))
    }

    func testConfiguredDecoderAppliesToSingleAndBatchRequests() async throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let useCase = NetworkUseCase(client: Client(), decoder: decoder)
        let first = request(#"{"floor_id":42}"#)
        let second = request(#"{"floor_id":91}"#)
        let single = try await useCase.execute(first, expecting: Scan.self)
        XCTAssertEqual(single.floorId, 42)
        let batch = try await useCase.executeMultiple([first, second], expecting: Scan.self, maxConcurrent: 1)
        XCTAssertEqual(batch.map { $0.floorId }, [42, 91])
    }

    func testBatchDoesNotSilentlyDropAMalformedScan() async throws {
        let useCase = NetworkUseCase(client: Client())
        do {
            _ = try await useCase.executeMultiple([request(#"{"floorId":1}"#), request("{}")], expecting: Scan.self)
            XCTFail("A missing floor must fail the batch")
        } catch DecodingError.keyNotFound(let key, _) {
            XCTAssertEqual(key.stringValue, "floorId")
        }
    }

    func testInvalidConcurrencyIsRejectedAndOfflineErrorIsPropagated() async throws {
        let useCase = NetworkUseCase(client: Client())
        do {
            _ = try await useCase.executeMultiple([request("{}")], expecting: Scan.self, maxConcurrent: 0)
            XCTFail("Zero workers cannot make progress")
        } catch NetworkError.invalidRequest {}
        do {
            _ = try await useCase.execute(NetworkRequest(path: "/offline"), expecting: Scan.self)
            XCTFail("Offline transport failures must reach the caller")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .notConnectedToInternet)
        }
    }

    func testRawTransportPreservesBinaryDataAndRevisionHeader() async throws {
        let bytes = Data([0, 0xff, 0xfe, 0x80])
        let input = NetworkRequest(method: .post, path: "/mesh", body: bytes)
        let response = try await NetworkUseCase(client: Client()).executeRaw(input)
        XCTAssertEqual(response.request.id, input.id)
        XCTAssertEqual(response.headers["ETag"], "revision-2")
        XCTAssertEqual(response.data, bytes)
    }

    func testStatusValidationPreservesErrorDetailsEvenForNonTextResponses() async throws {
        let interceptor = BaseRequestInterceptor()
        let input = request("{}")
        let adapted = try await interceptor.adapt(input)
        XCTAssertEqual(adapted.id, input.id)
        for status in [199, 200, 299, 300, 503] {
            let bytes = status == 503 ? Data([0xff]) : Data("Server error".utf8)
            let response = NetworkResponse(request: input, statusCode: status, data: bytes, headers: [:])
            do {
                let output = try await interceptor.handle(response: response, request: input)
                XCTAssertTrue([200, 299].contains(status))
                XCTAssertEqual(output.statusCode, status)
                XCTAssertEqual(output.data, bytes)
            } catch NetworkError.serverError(let code, let message, let data) {
                XCTAssertTrue([199, 300, 503].contains(status))
                XCTAssertEqual(code, status)
                XCTAssertEqual(message, status == 503 ? nil : "Server error")
                XCTAssertEqual(data, bytes)
            }
        }
    }

    func testLoggingNeverMutatesAnUploadOrRetriesItOnItsOwn() async throws {
        let input = NetworkRequest(method: .post, path: "/maps", headers: [.authorization(bearer: "fixture")],
                                   body: Data([0xff, 0, 1]))
        let response = NetworkResponse(request: input, statusCode: 503, data: Data("retry".utf8),
                                       headers: ["Retry-After": "30"])
        for level in [LoggingInterceptor.LogLevel.none, .basic, .headers, .body, .verbose] {
            let logger = LoggingInterceptor(logLevel: level)
            let adapted = try await logger.adapt(input)
            let output = try await logger.handle(response: response, request: adapted)
            let retry = try await logger.shouldRetry(response: response, request: adapted)
            XCTAssertEqual(adapted.id, input.id)
            XCTAssertEqual(adapted.body, input.body)
            XCTAssertEqual(adapted.headers, input.headers)
            XCTAssertEqual(output.statusCode, 503)
            XCTAssertEqual(output.headers, response.headers)
            XCTAssertEqual(output.data, response.data)
            XCTAssertFalse(retry)
        }
    }
}
