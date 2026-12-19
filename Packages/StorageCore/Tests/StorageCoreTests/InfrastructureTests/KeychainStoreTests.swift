import XCTest
@testable import StorageCore

@MainActor
final class KeychainStoreTests: XCTestCase {
    func testUpdatingOneServiceCannotReplaceOrDeleteAnotherServicesSession() async throws {
        let scope = "TestStorageCore." + UUID().uuidString
        let first = KeychainStore(service: scope + ".first")
        let second = KeychainStore(service: scope + ".second")
        let key = StorageKey("session")
        addTeardownBlock {
            try await first.delete(for: key)
            try await second.delete(for: key)
        }

        try await first.save(Data([1]), for: key)
        let visibleInSecond = await second.exists(key)
        XCTAssertFalse(visibleInSecond)
        try await second.save(Data([2]), for: key)
        try await first.save(Data([3]), for: key)
        let updated = try await first.load(for: key)
        XCTAssertEqual(updated, Data([3]))
        try await first.delete(for: key)
        try await first.delete(for: key)
        do {
            _ = try await first.load(for: key)
            XCTFail("Deleted session should be absent")
        } catch let error as StorageError {
            XCTAssertEqual(error, .notFound)
        }
        let untouched = try await second.load(for: key)
        XCTAssertEqual(untouched, Data([2]))
    }
}
