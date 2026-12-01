import CryptoKit
import Foundation

public actor NetworkCache {
    public enum CachePolicy: Sendable, Equatable {
        case noCache
        case memoryOnly
        case memoryAndDisk
    }

    public struct CacheEntry: Sendable {
        public let data: Data
        public let response: NetworkResponse
        public let timestamp: Date

        public init(data: Data, response: NetworkResponse, timestamp: Date = Date()) {
            self.data = data
            self.response = response
            self.timestamp = timestamp
        }
    }

    private struct StoredEntry: Codable, Sendable {
        let data: Data
        let statusCode: Int
        let headers: [String: String]
        let timestamp: Date
    }

    private struct RequestIdentity: Encodable {
        let method: String
        let baseURL: URL?
        let path: String
        let headers: [String: [String]]
        let query: [String: String]?
        let bodyHash: String?
    }

    private static let diskEntryPrefix = "response-v2-"
    private let memoryCache = NSCache<NSString, NSData>()
    private let defaultExpiration: TimeInterval?
    private let diskDirectory: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        memoryCapacity: Int = 10 * 1024 * 1024,
        defaultExpiration: TimeInterval? = 300,
        diskDirectory: URL? = nil
    ) {
        memoryCache.totalCostLimit = max(1, memoryCapacity)
        encoder.outputFormatting = .sortedKeys
        self.defaultExpiration = defaultExpiration
        self.diskDirectory = diskDirectory
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
                .appending(path: "NetworkCore", directoryHint: .isDirectory)
            ?? FileManager.default.temporaryDirectory
                .appending(path: "NetworkCore", directoryHint: .isDirectory)
    }

    public func store(
        _ response: NetworkResponse,
        for request: NetworkRequest,
        policy: CachePolicy = .memoryOnly
    ) async {
        guard policy != .noCache,
              let key = cacheKey(for: request) else { return }
        guard response.isSuccess,
              cacheKey(for: response.request) == key,
              !response.headers.keys.contains(where: {
                  NetworkLogSanitizer.sensitiveHeaders.contains($0.lowercased())
              }),
              !Self.preventsCaching(response.headers),
              !response.headers.contains(where: {
                  $0.key.lowercased() == "vary" && $0.value.trimmingCharacters(in: .whitespaces) == "*"
              }) else {
            removeEntry(key)
            return
        }

        let storedEntry = StoredEntry(
            data: response.data,
            statusCode: response.statusCode,
            headers: response.headers,
            timestamp: Date()
        )

        guard let encoded = try? encoder.encode(storedEntry) else { return }
        memoryCache.setObject(encoded as NSData, forKey: key as NSString, cost: encoded.count)

        let fileURL = diskURL(for: key)
        guard policy == .memoryAndDisk else {
            try? FileManager.default.removeItem(at: fileURL)
            return
        }

        do {
            try FileManager.default.createDirectory(at: diskDirectory, withIntermediateDirectories: true)
            try encoded.write(
                to: fileURL,
                options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
            )
        } catch {
            // A failed replacement must not leave an older entry available on disk.
            try? FileManager.default.removeItem(at: fileURL)
        }
    }

    public func retrieve(for request: NetworkRequest) async -> CacheEntry? {
        guard let key = cacheKey(for: request) else { return nil }

        if let data = memoryCache.object(forKey: key as NSString) as Data?,
           let entry = decodeValidEntry(data, key: key) {
            return makeCacheEntry(entry, request: request)
        }

        guard let data = try? Data(contentsOf: diskURL(for: key)),
              let entry = decodeValidEntry(data, key: key) else { return nil }

        memoryCache.setObject(data as NSData, forKey: key as NSString, cost: data.count)
        return makeCacheEntry(entry, request: request)
    }

    public func remove(for request: NetworkRequest) async {
        guard let key = cacheKey(for: request) else { return }
        removeEntry(key)
    }

    public func clear() {
        memoryCache.removeAllObjects()
        let files = (try? FileManager.default.contentsOfDirectory(
            at: diskDirectory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        for file in files where file.lastPathComponent.hasPrefix(Self.diskEntryPrefix) {
            guard (try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func removeEntry(_ key: String) {
        memoryCache.removeObject(forKey: key as NSString)
        try? FileManager.default.removeItem(at: diskURL(for: key))
    }

    private func decodeValidEntry(_ data: Data, key: String) -> StoredEntry? {
        guard let entry = try? decoder.decode(StoredEntry.self, from: data) else {
            removeEntry(key)
            return nil
        }

        if let defaultExpiration,
           Date().timeIntervalSince(entry.timestamp) > defaultExpiration {
            removeEntry(key)
            return nil
        }
        return entry
    }

    private func makeCacheEntry(_ entry: StoredEntry, request: NetworkRequest) -> CacheEntry {
        CacheEntry(
            data: entry.data,
            response: NetworkResponse(
                request: request,
                statusCode: entry.statusCode,
                data: entry.data,
                headers: entry.headers
            ),
            timestamp: entry.timestamp
        )
    }

    private func cacheKey(for request: NetworkRequest) -> String? {
        let headers = Dictionary(grouping: request.headers, by: { $0.name.lowercased() })
            .mapValues { $0.map(\.value) }
        guard NetworkLogSanitizer.sensitiveHeaders.isDisjoint(with: headers.keys),
              request.baseURL?.user == nil, request.baseURL?.password == nil,
              !Self.preventsCaching(headers.mapValues { $0.joined(separator: ",") }) else { return nil }
        let identity = RequestIdentity(
            method: request.method.rawValue,
            baseURL: request.baseURL,
            path: request.path,
            headers: headers,
            query: request.queryParameters,
            bodyHash: request.body.map { SHA256.hash(data: $0).hexString }
        )
        guard let encoded = try? encoder.encode(identity) else { return nil }
        return SHA256.hash(data: encoded).hexString
    }

    private static func preventsCaching(_ headers: [String: String]) -> Bool {
        headers.contains { name, value in
            guard name.lowercased() == "cache-control" else { return false }
            return value.lowercased().split(separator: ",").contains { directive in
                let name = directive.split(separator: "=", maxSplits: 1).first?
                    .trimmingCharacters(in: .whitespaces)
                return name == "no-store" || name == "no-cache" || name == "private"
            }
        }
    }

    private func diskURL(for key: String) -> URL {
        diskDirectory.appending(path: Self.diskEntryPrefix + key, directoryHint: .notDirectory)
    }
}

private extension SHA256.Digest {
    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}
