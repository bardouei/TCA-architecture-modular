# Using NetworkCore

[Overview](README.md) · [Coverage](COVERAGE.md)

NetworkCore exposes HTTP requests, transfers, bounded concurrency and opt-in response caching. Applications can use `URLSessionNetworkClient` directly or inject `AnyNetworkClient` across a boundary.

## Requests and JSON

```swift
import Foundation
import NetworkCore

struct Post: Decodable, Sendable {
    let id: Int
    let title: String
}

let baseURL = URL(string: "https://jsonplaceholder.typicode.com")!
let client = URLSessionNetworkClient(configuration: .init(baseURL: baseURL))
let request = NetworkRequest(path: "/posts/1")
let post = try await client.send(request).decode(Post.self)
```

Pass a base URL in `NetworkConfiguration` or on an individual request. Paths are relative to the selected HTTP(S) base URL. A leading slash resolves from the origin. Pass structured query values through `queryParameters` to encode search text, including literal plus signs. Use `NetworkRequest.jsonRequest` for JSON bodies. A request can override its timeout and URLSession cache policy. When either override is omitted, the builder uses the client configuration. Use `NetworkUseCase` for a typed decode wrapper or `executeRaw` for status and headers.

The default response handler accepts 2xx. It maps common client statuses to `NetworkError` and exposes retry timing from `Retry-After`. The client maps URLSession errors and task cancellation. HTTP 503 and 504 map to `.serviceUnavailable` and `.gatewayTimeout`. Interceptors may adapt requests, process responses and opt into bounded retries. The authentication interceptor replaces the bearer header and coordinates refreshes with its token provider. URLSession-level cache policy and the application-managed response cache are separate controls.

## Choose a concurrency API

| API | Scheduling | Result order |
|---|---|---|
| `URLSessionNetworkClient.sendMultiple` | Bounded task group | Input order |
| Protocol default `sendMultiple` | Bounded task group | Completion order |
| `DownloadUseCase.downloadMultiple`, `UploadUseCase.uploadMultiple` | Bounded task group | Completion order |
| `RequestQueue.enqueue`, `enqueueMultiple` | Configurable active limit, priority followed by FIFO for waiting requests | `enqueueMultiple` returns completion order |
| An awaited `for` loop | One operation at a time | Input order |

```swift
let requests = (1...4).map { NetworkRequest(path: "/posts/\($0)") }
let responses = try await client.sendMultiple(requests, maxConcurrent: 2)

let queue = RequestQueue(networkClient: client, maxConcurrentRequests: 2)
let urgentRequest = NetworkRequest(path: "/posts/1")
let response = try await queue.enqueue(urgentRequest, priority: .urgent)
```

Batch limits must be positive. The queue clamps its capacity to at least one, uses `NetworkRequest.id` for cancellation and rejects concurrent submissions using the same ID. Canceling an active request resumes the caller promptly. Its capacity slot becomes available when the transport finishes. Priority applies to waiting work.

## Transfer files

```swift
func transfer(
    client: URLSessionNetworkClient,
    remoteURL: URL,
    destination: URL,
    localFile: URL
) async throws {
    let download = DownloadRequest(url: remoteURL, destinationURL: destination)
    let downloaded = try await client.download(download)
    print(downloaded.localURL.lastPathComponent)

    let upload = UploadRequest(
        request: NetworkRequest(method: .post, path: "/posts"),
        fileURL: localFile,
        mimeType: "text/plain"
    )
    _ = try await client.upload(upload)
}
```

Downloads validate the HTTP status before publishing a file. Existing destinations survive HTTP failures. Supply a distinct destination per simultaneous download. Progress and resume data are available with a real URLSession. The file upload sends a raw body and uses `mimeType` when the request lacks a content type. For form fields and a named file part, pass `MultipartFormData` to `uploadMultipart`. The encoded body has a 20 MiB limit.

File and multipart uploads use the same request and successful-response interceptors as `send`. To prevent server-side changes from being repeated, they return a failed upload to the caller after one attempt. Choose a replay policy at the caller if your endpoint provides idempotency. Downloads take a complete URL and explicit headers in `DownloadRequest`.

## Cache public responses

```swift
let cache = NetworkCache(defaultExpiration: 120)
let publicRequest = NetworkRequest(baseURL: baseURL, path: "/posts/1")
if let cached = await cache.retrieve(for: publicRequest) {
    print(cached.response.statusCode)
} else {
    let fetched = try await client.send(publicRequest)
    await cache.store(fetched, for: publicRequest, policy: .memoryOnly)
}
```

Use a dedicated cache for each configured origin or include the base URL in requests. Identity includes method, base URL, path, headers, query and a body digest. The cache skips unsuccessful responses, credential-bearing requests and responses with private or no-store directives. `.memoryAndDisk` opts into protected cache files. `clear()` removes files owned by this cache format. Default expiration is 300 seconds. Select a retention policy appropriate to the endpoint and keep credentials in explicit authentication infrastructure.

Inject a `URLSessionProtocol` fixture for requests and file paths. Test app-level effects with an injected client.

```sh
swift test --package-path Packages/NetworkCore
```

## Diagnose a failed transfer

Check the configured base URL, response status and expected body format independently. Preserve cancellation when leaving a screen. Retry a write only if the service guarantees safe replay. In tests, verify the number of requests and the resulting file contents. Remove the test directory after all transfers have finished.
