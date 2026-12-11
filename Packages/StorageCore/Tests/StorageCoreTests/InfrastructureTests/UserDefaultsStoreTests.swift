import XCTest
@testable import StorageCore

final class UserDefaultsStoreTests: XCTestCase {
    private struct Value: Codable, Sendable, Equatable {
        let name: String
    }

    func test_missingPrimitiveThrowsNotFound() async {
        let suiteName = "UserDefaultsStoreTests.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }
        let defaults = UserDefaults(suiteName: suiteName)!
        let store = UserDefaultsStore(defaults: defaults)

        do {
            let _: Bool = try await store.get(Bool.self, for: StorageKey("missing"))
            XCTFail("Expected notFound")
        } catch let error as StorageError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_typeMismatchDoesNotCrash() async {
        let suiteName = "UserDefaultsStoreTests.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.set("not-an-int", forKey: "value")
        let store = UserDefaultsStore(defaults: defaults)

        do {
            let _: Int = try await store.get(Int.self, for: StorageKey("value"))
            XCTFail("Expected decoding error")
        } catch let error as StorageError {
            XCTAssertEqual(error, .decoding)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testBooleanAndNumericValuesRemainDistinct() async throws {
        let suiteName = "UserDefaultsStoreTests.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }
        let defaults = UserDefaults(suiteName: suiteName)!
        let store = UserDefaultsStore(defaults: defaults)
        let key = StorageKey("primitive")

        try await store.set(1, for: key)
        let integer = try await store.get(Int.self, for: key)
        XCTAssertEqual(integer, 1)
        do {
            _ = try await store.get(Bool.self, for: key)
            XCTFail("Expected numeric data to reject a Boolean read")
        } catch StorageError.decoding {
        }

        try await store.set(true, for: key)
        let boolean = try await store.get(Bool.self, for: key)
        XCTAssertTrue(boolean)
        do {
            _ = try await store.get(Int.self, for: key)
            XCTFail("Expected Boolean data to reject a numeric read")
        } catch StorageError.decoding {
        }

        try await store.set(1, for: key)
        let restoredInteger = try await store.get(Int.self, for: key)
        XCTAssertEqual(restoredInteger, 1)
    }

    func testLegacyRawBooleanAndJSONPreferencesRemainReadable() async throws {
        let suiteName = "UserDefaultsStoreTests.\(UUID().uuidString)"
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        let data = try JSONEncoder().encode(Value(name: "Legacy"))
        defaults.set(true, forKey: "boolean")
        defaults.set(data, forKey: "json")
        let store = UserDefaultsStore(defaults: defaults)

        let boolean = try await store.get(Bool.self, for: StorageKey("boolean"))
        let value = try await store.get(Value.self, for: StorageKey("json"))
        XCTAssertTrue(boolean)
        XCTAssertEqual(value, Value(name: "Legacy"))
    }
}
