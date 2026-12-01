import BaseCore
import Foundation

final class DownloadTransferDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let request: DownloadRequest
    private let progressHandler: @Sendable (DownloadProgress) -> Void
    private let completion = TransferCompletion<DownloadResponse>()

    init(
        request: DownloadRequest,
        progressHandler: @escaping @Sendable (DownloadProgress) -> Void
    ) {
        self.request = request
        self.progressHandler = progressHandler
    }

    func start(with session: URLSession, request urlRequest: URLRequest) async throws -> DownloadResponse {
        let task = request.resumeData.map(session.downloadTask(withResumeData:))
            ?? session.downloadTask(with: urlRequest)
        return try await completion.run(task, in: session)
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        progressHandler(
            DownloadProgress(
                request: request,
                bytesWritten: bytesWritten,
                totalBytesWritten: totalBytesWritten,
                totalBytesExpectedToWrite: totalBytesExpectedToWrite
            )
        )
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        guard !completion.isComplete else { return }
        do {
            let response = try DownloadedFile.commit(
                from: location,
                response: downloadTask.response,
                request: request
            )
            completion.finish(.success(response))
        } catch {
            completion.finish(.failure(error))
        }
        session.finishTasksAndInvalidate()
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        completion.finish(.failure(error ?? NetworkError.invalidResponse))
        session.finishTasksAndInvalidate()
    }
}

final class UploadTransferDelegate: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let request: UploadRequest
    private let progressHandler: @Sendable (UploadProgress) -> Void
    private let responseData = LockIsolated(Data())
    private let completion = TransferCompletion<(Data, URLResponse)>()

    init(
        request: UploadRequest,
        progressHandler: @escaping @Sendable (UploadProgress) -> Void
    ) {
        self.request = request
        self.progressHandler = progressHandler
    }

    func start(
        with session: URLSession,
        urlRequest: URLRequest,
        fileURL: URL
    ) async throws -> (Data, URLResponse) {
        let task = session.uploadTask(with: urlRequest, fromFile: fileURL)
        return try await completion.run(task, in: session)
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        progressHandler(
            UploadProgress(
                request: request,
                bytesSent: bytesSent,
                totalBytesSent: totalBytesSent,
                totalBytesExpectedToSend: totalBytesExpectedToSend
            )
        )
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive data: Data
    ) {
        responseData.withValue { $0.append(data) }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        if let error {
            completion.finish(.failure(error))
        } else if let response = task.response {
            completion.finish(.success((responseData.snapshot(), response)))
        } else {
            completion.finish(.failure(NetworkError.invalidResponse))
        }
        session.finishTasksAndInvalidate()
    }
}

private final class TransferCompletion<Value: Sendable>: Sendable {
    private struct State {
        var continuation: CheckedContinuation<Value, Error>?
        var result: Result<Value, Error>?
    }

    private let state = LockIsolated(State())

    var isComplete: Bool {
        state.withValue { $0.result != nil }
    }

    func run(_ task: URLSessionTask, in session: URLSession) async throws -> Value {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let result = state.withValue { state in
                    if state.result == nil {
                        state.continuation = continuation
                    }
                    return state.result
                }
                if let result {
                    continuation.resume(with: result)
                } else {
                    task.resume()
                }
            }
        } onCancel: {
            finish(.failure(CancellationError()))
            session.invalidateAndCancel()
        }
    }

    func finish(_ result: Result<Value, Error>) {
        let continuation: CheckedContinuation<Value, Error>? = state.withValue { state in
            guard state.result == nil else { return nil }
            state.result = result
            defer { state.continuation = nil }
            return state.continuation
        }
        continuation?.resume(with: result)
    }
}

enum DownloadedFile {
    static func commit(
        from source: URL,
        response: URLResponse?,
        request: DownloadRequest
    ) throws -> DownloadResponse {
        guard let response = response as? HTTPURLResponse else { throw NetworkError.invalidResponse }
        guard (200...299).contains(response.statusCode) else {
            let error = NetworkError.from(statusCode: response.statusCode)
            if case .unknown = error {
                throw NetworkError.serverError(statusCode: response.statusCode, message: nil, data: nil)
            }
            throw error
        }

        let destination = request.destinationURL
        guard source.isFileURL, destination.isFileURL else { throw NetworkError.invalidURL }
        if source != destination {
            let files = FileManager.default
            let directory = destination.deletingLastPathComponent()
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            let staging = directory.appending(path: UUID().uuidString)
            defer { try? files.removeItem(at: staging) }
            try files.moveItem(at: source, to: staging)
            var isDirectory: ObjCBool = false
            if files.fileExists(atPath: destination.path, isDirectory: &isDirectory) {
                guard !isDirectory.boolValue else { throw NetworkError.invalidRequest }
                _ = try files.replaceItemAt(destination, withItemAt: staging)
            } else {
                try files.moveItem(at: staging, to: destination)
            }
        }

        return DownloadResponse(
            request: request,
            localURL: destination,
            response: response,
            progress: 1
        )
    }
}
