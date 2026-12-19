# NetworkCore test report

2026-12-19 UTC · macOS 27.3 · arm64 · Debug

**94.43% line coverage** · 1627 of 1723 executable lines covered · 96 uncovered.

**110 tests passed**, 0 failed, 0 skipped in `NetworkCoreTests`.

## Suite results

| Suite | Passed |
|---|---:|
| DefaultResponseHandlerTests | 8 |
| DownloadTests | 2 |
| InterceptorTests | 1 |
| MultipartBuilderTests | 1 |
| MultipartFormDataTests | 5 |
| NetworkCacheAdvancedTests | 5 |
| NetworkCacheTests | 4 |
| NetworkClientDownloadTests | 2 |
| NetworkClientUploadTests | 2 |
| NetworkErrorTests | 2 |
| NetworkLoggerProtocolTests | 9 |
| NetworkRegressionTests | 15 |
| NetworkRequestEquatableTests | 4 |
| NetworkRequestTests | 1 |
| NetworkResponseTests | 2 |
| NetworkUseCaseTests | 6 |
| RequestBuilderAdditionalTests | 4 |
| RequestBuilderTests | 3 |
| RequestInterceptorProtocolTests | 2 |
| RequestQueueTests | 4 |
| ResponseHandlerValidateTests | 5 |
| ResponsePolicyTests | 5 |
| SessionTransferTests | 6 |
| URLRequestExtensionsTests | 3 |
| URLSessionNetworkClientSendTests | 7 |
| UploadTests | 2 |

## Source files

| File | Covered | Executable | Missed | Coverage |
|---|---:|---:|---:|---:|
| [MultipartFormData.swift](Sources/Domain/Models/MultipartFormData.swift) | 7 | 15 | 8 | 46.67% |
| [RequestInterceptorProtocol.swift](Sources/Domain/Protocols/RequestInterceptorProtocol.swift) | 6 | 9 | 3 | 66.67% |
| [URLSessionProtocol.swift](Sources/Data/Clients/URLSessionProtocol.swift) | 9 | 12 | 3 | 75.00% |
| [NetworkLogger.swift](Sources/Data/Logging/NetworkLogger.swift) | 91 | 118 | 27 | 77.12% |
| [UploadUseCase.swift](Sources/Domain/UseCases/UploadUseCase.swift) | 15 | 18 | 3 | 83.33% |
| [HTTPHeader.swift](Sources/Domain/Models/HTTPHeader.swift) | 16 | 19 | 3 | 84.21% |
| [LoggingInterceptor.swift](Sources/Data/Interceptors/LoggingInterceptor.swift) | 36 | 40 | 4 | 90.00% |
| [URLSessionNetworkClient.swift](Sources/Data/Clients/URLSessionNetworkClient.swift) | 265 | 285 | 20 | 92.98% |
| [URLRequest+Extensions.swift](Sources/Data/Extensions/URLRequest+Extensions.swift) | 17 | 18 | 1 | 94.44% |
| [NetworkCache.swift](Sources/Data/Cache/NetworkCache.swift) | 179 | 188 | 9 | 95.21% |
| [RequestBuilder.swift](Sources/Data/Builders/RequestBuilder.swift) | 122 | 127 | 5 | 96.06% |
| [NetworkError.swift](Sources/Domain/Models/NetworkError.swift) | 116 | 119 | 3 | 97.48% |
| [RequestQueue.swift](Sources/Data/Queue/RequestQueue.swift) | 161 | 164 | 3 | 98.17% |
| [URLSessionTransferDelegates.swift](Sources/Data/Clients/URLSessionTransferDelegates.swift) | 185 | 188 | 3 | 98.40% |
| [AuthenticationInterceptor.swift](Sources/Data/Interceptors/AuthenticationInterceptor.swift) | 69 | 70 | 1 | 98.57% |
| [AnyNetworkClient.swift](Sources/Data/Clients/AnyNetworkClient.swift) | 38 | 38 | 0 | 100.00% |
| [ResponseHandler.swift](Sources/Data/Handlers/ResponseHandler.swift) | 58 | 58 | 0 | 100.00% |
| [RequestInterceptor.swift](Sources/Data/Interceptors/RequestInterceptor.swift) | 17 | 17 | 0 | 100.00% |
| [TokenProvider.swift](Sources/Data/Interceptors/TokenProvider.swift) | 21 | 21 | 0 | 100.00% |
| [DownloadModels.swift](Sources/Domain/Models/DownloadModels.swift) | 20 | 20 | 0 | 100.00% |
| [HTTPMethod.swift](Sources/Domain/Models/HTTPMethod.swift) | 3 | 3 | 0 | 100.00% |
| [NetworkRequest.swift](Sources/Domain/Models/NetworkRequest.swift) | 65 | 65 | 0 | 100.00% |
| [NetworkResponse.swift](Sources/Domain/Models/NetworkResponse.swift) | 13 | 13 | 0 | 100.00% |
| [UploadModels.swift](Sources/Domain/Models/UploadModels.swift) | 14 | 14 | 0 | 100.00% |
| [NetworkClientProtocol.swift](Sources/Domain/Protocols/NetworkClientProtocol.swift) | 49 | 49 | 0 | 100.00% |
| [DownloadUseCase.swift](Sources/Domain/UseCases/DownloadUseCase.swift) | 12 | 12 | 0 | 100.00% |
| [NetworkUseCase.swift](Sources/Domain/UseCases/NetworkUseCase.swift) | 23 | 23 | 0 | 100.00% |

### Sources without executable lines in this report

These files were absent from the coverage map or had zero instrumented lines. Platform guards and declaration-only files can cause this.

- [NetworkClient+Live.swift](Sources/Data/Clients/NetworkClient+Live.swift)
- [NetworkLoggerProtocol.swift](Sources/Domain/Protocols/NetworkLoggerProtocol.swift)
- [RequestBuilderProtocol.swift](Sources/Domain/Protocols/RequestBuilderProtocol.swift)
- [ResponseHandlerProtocol.swift](Sources/Domain/Protocols/ResponseHandlerProtocol.swift)

## Follow-up

Largest gaps by uncovered line count. Inspect the highlighted branches in Xcode before adding tests.

- `NetworkLogger.swift` has 27 uncovered lines.
- `URLSessionNetworkClient.swift` has 20 uncovered lines.
- `NetworkCache.swift` has 9 uncovered lines.

See the [usage guide](USAGE.md) for scenarios and the [coverage methodology](../../COVERAGE.md) for scope and reproduction.
