import Foundation
import StorageCore
import Testing

struct PreferenceAndAuthUseCaseTests {
    @Test func preferencesRoundTripThroughPublicUseCaseProtocols() async throws {
        struct Preference: Codable, Equatable, Sendable {
            let category: String
        }

        let suite = "StorageCore.Preferences.\(UUID())"
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }
        let defaults = try #require(UserDefaults(suiteName: suite))
        let store = UserDefaultsStore(defaults: defaults)
        let save: any SavePreferenceUseCase = DefaultSavePreferenceUseCase(store: store)
        let load: any LoadPreferenceUseCase = DefaultLoadPreferenceUseCase(store: store)
        let key = StorageKey("preferred-category")
        let preference = Preference(category: "books")

        await #expect(throws: StorageError.notFound) {
            _ = try await load.execute(Preference.self, key: key)
        }
        try await save.execute(preference, key: key)
        #expect(try await load.execute(Preference.self, key: key) == preference)
    }

    @Test func authUseCasesReplaceAndClearTheSharedTokenKey() async throws {
        let store = MemorySecureStore()
        let save = DefaultSaveAuthTokenUseCase(secureStore: store)
        let load = DefaultLoadAuthTokenUseCase(secureStore: store)
        let clear = DefaultClearAuthTokenUseCase(secureStore: store)

        try await save.execute(token: "first")
        try await save.execute(token: "second-✓")
        #expect(try await load.execute() == "second-✓")
        #expect(try await store.load(for: StorageKeys.Auth.token) == Data("second-✓".utf8))
        try await clear.execute()
        await #expect(throws: StorageError.notFound) { _ = try await load.execute() }
    }

    @Test func malformedTokenBytesThrowADecodingError() async throws {
        let store = MemorySecureStore()
        try await store.save(Data([0xFF]), for: StorageKeys.Auth.token)
        let load = DefaultLoadAuthTokenUseCase(secureStore: store)
        await #expect(throws: StorageError.decoding) { _ = try await load.execute() }
    }
}

private actor MemorySecureStore: SecureStore {
    private var values: [StorageKey: Data] = [:]

    func save(_ data: Data, for key: StorageKey) async throws { values[key] = data }

    func load(for key: StorageKey) async throws -> Data {
        guard let data = values[key] else { throw StorageError.notFound }
        return data
    }

    func delete(for key: StorageKey) async throws { values[key] = nil }
    func exists(_ key: StorageKey) async -> Bool { values[key] != nil }
}
