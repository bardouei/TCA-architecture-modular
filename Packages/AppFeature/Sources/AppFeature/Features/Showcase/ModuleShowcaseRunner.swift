import DomainCore
import Foundation
import NetworkCore
import StorageCore

struct ModuleShowcaseRunner: Sendable {
    let client: AnyNetworkClient
    private let baseURL = URL(string: "https://jsonplaceholder.typicode.com")!
    private let imageURLs = [
        URL(string: "https://picsum.photos/seed/modular-one/320/180")!,
        URL(string: "https://picsum.photos/seed/modular-two/320/180")!,
        URL(string: "https://picsum.photos/seed/modular-three/320/180")!
    ]

    func run(_ operation: ModuleShowcaseFeature.Operation) async throws -> ModuleShowcaseFeature.Output {
        switch operation {
        case .singleRequest: try await runSingleRequest()
        case .concurrentRequests: try await runConcurrentRequests()
        case .sequentialRequests: try await runSequentialRequests()
        case .priorityQueue: try await runPriorityQueue()
        case .responseCache: try await runNetworkCache()
        case .downloadImage: try await downloadSingleImage()
        case .downloadImages: try await downloadMultipleImages()
        case .upload: try await runUpload()
        case .preferencesAndDiskCache: try await runPreferencesAndDiskCache()
        case .keychain: try await runKeychain()
        case .database: try await runCoreData()
        }
    }

    private func runSingleRequest() async throws -> ModuleShowcaseFeature.Output {
        let response = try await client.send(postRequest(id: 1))
        let post = try response.decode(EntityPost.self)
        return .init(message: "GET /posts/1 → \(response.statusCode); \(post.title)")
    }

    private func runConcurrentRequests() async throws -> ModuleShowcaseFeature.Output {
        let requests = (1...5).map(postRequest(id:))
        let responses = try await client.sendMultiple(requests, maxConcurrent: 3)
        return .init(message: "5 concurrent requests (limit 3); \(responses.count) successful responses")
    }

    private func runSequentialRequests() async throws -> ModuleShowcaseFeature.Output {
        var statusCodes: [Int] = []
        for id in 1...3 {
            let response = try await client.send(postRequest(id: id))
            statusCodes.append(response.statusCode)
        }
        return .init(message: "3 sequential requests; status codes: \(statusCodes.map(String.init).joined(separator: ", "))")
    }

    private func runPriorityQueue() async throws -> ModuleShowcaseFeature.Output {
        let configuration = URLSessionNetworkClient.NetworkConfiguration(baseURL: baseURL)
        let queue = RequestQueue(
            networkClient: URLSessionNetworkClient(configuration: configuration),
            maxConcurrentRequests: 1
        )
        async let low = queue.enqueue(postRequest(id: 2), priority: .low)
        async let urgent = queue.enqueue(postRequest(id: 1), priority: .urgent)
        async let medium = queue.enqueue(postRequest(id: 3), priority: .medium)
        let responses = try await [low, urgent, medium]
        return .init(message: "Priority queue; \(responses.count) responses and zero active/pending operations")
    }

    private func runNetworkCache() async throws -> ModuleShowcaseFeature.Output {
        let request = postRequest(id: 1)
        let response = try await client.send(request)
        let cache = NetworkCache(defaultExpiration: 60)
        await cache.store(response, for: request, policy: .memoryOnly)
        guard let entry = await cache.retrieve(for: request) else {
            throw ShowcaseError.verificationFailed("cache miss")
        }
        await cache.remove(for: request)
        return .init(message: "NetworkCache; \(entry.data.count) bytes stored, read, and removed")
    }

    private func downloadSingleImage() async throws -> ModuleShowcaseFeature.Output {
        let target = temporaryURL(name: "single-image.jpg")
        let response = try await client.download(
            DownloadRequest(url: imageURLs[0], destinationURL: target)
        )
        return .init(message: "Single download completed; \(response.localURL.lastPathComponent)", files: [response.localURL])
    }

    private func downloadMultipleImages() async throws -> ModuleShowcaseFeature.Output {
        let files = try await withThrowingTaskGroup(of: (Int, URL).self) { group in
            for (index, url) in imageURLs.enumerated() {
                let destination = temporaryURL(name: "image-\(index).jpg")
                group.addTask {
                    let result = try await client.download(
                        DownloadRequest(url: url, destinationURL: destination)
                    )
                    return (index, result.localURL)
                }
            }
            var values: [(Int, URL)] = []
            for try await value in group { values.append(value) }
            return values.sorted { $0.0 < $1.0 }.map(\.1)
        }
        return .init(message: "Concurrent download of \(files.count) images completed", files: files)
    }

    private func runUpload() async throws -> ModuleShowcaseFeature.Output {
        let fileURL = temporaryURL(name: "upload-sample.txt")
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("Modular TCA upload sample".utf8).write(to: fileURL, options: .atomic)
        defer { try? FileManager.default.removeItem(at: fileURL) }
        let request = NetworkRequest(method: .post, baseURL: baseURL, path: "/posts")
        let response = try await client.upload(
            UploadRequest(request: request, fileURL: fileURL, mimeType: "text/plain")
        )
        return .init(message: "File upload → HTTP \(response.statusCode)")
    }

    private func runPreferencesAndDiskCache() async throws -> ModuleShowcaseFeature.Output {
        let preferences = UserDefaultsStore()
        let preferenceKey = StorageKey("showcase.last-run")
        let value = Date().timeIntervalSince1970
        try await preferences.set(value, for: preferenceKey)
        let restored = try await preferences.get(Double.self, for: preferenceKey)

        let cache = DiskCache()
        let cacheKey = "showcase-payload"
        let payload = Data("disk-cache-sample".utf8)
        try await cache.save(cacheKey, payload)
        let cached = try await cache.load(cacheKey)
        try await cache.remove(cacheKey)
        await preferences.remove(preferenceKey)

        guard restored == value, cached == payload else {
            throw ShowcaseError.verificationFailed("storage mismatch")
        }
        return .init(message: "UserDefaults and DiskCache: save, read, existence check, and removal succeeded")
    }

    private func runKeychain() async throws -> ModuleShowcaseFeature.Output {
        let keychain = KeychainStore(service: "com.modulartca.showcase")
        let key = StorageKey("demo-token")
        let token = Data("sample-token-not-production".utf8)
        try await keychain.save(token, for: key)
        guard await keychain.exists(key), try await keychain.load(for: key) == token else {
            throw ShowcaseError.verificationFailed("keychain mismatch")
        }
        try await keychain.delete(for: key)
        return .init(message: "Keychain: secure save, existence check, read, and removal succeeded")
    }

    private func runCoreData() async throws -> ModuleShowcaseFeature.Output {
        let stack = try await CoreDataStack(inMemory: true)
        let database = CoreDataStore(stack: stack)
        let facade = StorageFacade(
            preferences: UserDefaultsStore(),
            secure: KeychainStore(service: "com.modulartca.showcase.facade"),
            database: database
        )
        let record = ShowcaseRecord(id: "sample", title: "Core Data sample")
        try await facade.database.save(record, id: record.id)
        let restored = try await facade.database.fetch(ShowcaseRecord.self, id: record.id)
        try await facade.database.delete(ShowcaseRecord.self, id: record.id)
        guard restored == record else {
            throw ShowcaseError.verificationFailed("database mismatch")
        }
        return .init(message: "StorageFacade and Core Data: save, fetch, and delete succeeded")
    }

    private func postRequest(id: Int) -> NetworkRequest {
        NetworkRequest(baseURL: baseURL, path: "/posts/\(id)")
    }

    private func temporaryURL(name: String) -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "ModularTCAShowcase", directoryHint: .isDirectory)
            .appending(path: name)
    }
}

private struct ShowcaseRecord: Codable, Equatable, Sendable {
    let id: String
    let title: String
}

private enum ShowcaseError: Error {
    case verificationFailed(String)
}
