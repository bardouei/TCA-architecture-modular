import AppDependencies
@testable import AppFeature
import ComposableArchitecture
import DomainCore
import Foundation
import NetworkCore
import Testing

// Exercise the real request builders and decoders, replacing only the transport.
private actor FixtureTransport: NetworkClientProtocol {
    private let data: Data
    private(set) var requests: [NetworkRequest] = []

    init(json: String) {
        data = Data(json.utf8)
    }

    func send(_ request: NetworkRequest) async throws -> NetworkResponse {
        requests.append(request)
        return NetworkResponse(request: request, statusCode: 200, data: data, headers: [:])
    }

    func download(_ request: DownloadRequest) async throws -> DownloadResponse {
        DownloadResponse(request: request, localURL: request.destinationURL, response: nil, progress: 1)
    }

    func upload(_ request: UploadRequest) async throws -> NetworkResponse {
        throw NetworkError.invalidRequest
    }
}

struct ClientIntegrationTests {
    @Test func postsUseTheConfiguredServerAndDecodeTheResponse() async throws {
        let transport = FixtureTransport(json: #"[{"id":7,"title":"Title","body":"Body"}]"#)
        let posts = try await withDependencies {
            $0.context = .live
            $0.networkClient = AnyNetworkClient(transport)
        } operation: {
            @Dependency(\.postsClient) var client
            return try await client.fetchPosts()
        }
        #expect(posts == [EntityPost(id: 7, title: "Title", body: "Body")])
        #expect(await transport.requests == [NetworkRequest(path: "/posts")])
    }

    @Test func catalogNormalizesQueriesAndDecodesTheProductsEnvelope() async throws {
        let transport = FixtureTransport(json: """
        {"products":[{"id":42,"title":"Travel lens","description":"Wide angle","price":49.5,
        "category":"camera","rating":4.5,"stock":3,"thumbnail":"https://example.com/lens","images":[]}]}
        """)
        try await withDependencies {
            $0.context = .live
            $0.networkClient = AnyNetworkClient(transport)
        } operation: {
            @Dependency(\.catalogClient) var client
            for query in [nil, " \n ", "  travel lens\n"] {
                let products = try await client.fetchProducts(query)
                #expect(products.map(\.id) == [42])
                #expect(products.first?.price == 49.5)
            }
        }
        let base = try #require(URL(string: "https://dummyjson.com"))
        let list = NetworkRequest(baseURL: base, path: "/products", queryParameters: ["limit": "30"])
        let search = NetworkRequest(baseURL: base, path: "/products/search", queryParameters: ["q": "travel lens"])
        #expect(await transport.requests == [list, list, search])
    }

    @Test func malformedResponsesAreNotTreatedAsEmptyResults() async {
        await withDependencies {
            $0.context = .live
            $0.networkClient = AnyNetworkClient(FixtureTransport(json: "{}"))
        } operation: {
            @Dependency(\.postsClient) var posts
            @Dependency(\.catalogClient) var catalog
            await #expect(throws: DecodingError.self) { try await posts.fetchPosts() }
            await #expect(throws: DecodingError.self) { try await catalog.fetchProducts(nil) }
        }
    }

    @Test func sequentialRequestsPreserveOrderAndConcurrentRequestsVisitEveryPost() async throws {
        let transport = FixtureTransport(json: "{}")
        let runner = ModuleShowcaseRunner(client: AnyNetworkClient(transport))
        _ = try await runner.run(.sequentialRequests)
        let first = await transport.requests.map(\.path)
        #expect(first == ["/posts/1", "/posts/2", "/posts/3"])
        _ = try await runner.run(.concurrentRequests)
        let next = await transport.requests.dropFirst(first.count).map(\.path)
        #expect(next.sorted() == (1...5).map { "/posts/\($0)" })
    }

    @Test func showcaseReturnsDownloadDestinationsInDisplayOrder() async throws {
        let runner = ModuleShowcaseRunner(client: AnyNetworkClient(FixtureTransport(json: "{}")))
        let single = try await runner.run(.downloadImage)
        #expect(single.files?.map(\.lastPathComponent) == ["single-image.jpg"])
        let multiple = try await runner.run(.downloadImages)
        #expect(multiple.files?.map(\.lastPathComponent) == ["image-0.jpg", "image-1.jpg", "image-2.jpg"])
    }
}
