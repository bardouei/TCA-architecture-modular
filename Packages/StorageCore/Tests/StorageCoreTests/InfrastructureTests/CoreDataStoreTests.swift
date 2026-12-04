import CoreData
import XCTest
@testable import StorageCore

final class CoreDataStoreTests: XCTestCase {
    private struct Record: Codable, Sendable, Equatable {
        let title: String
    }

    func test_saveFetchAndDeleteUsingPackagedModel() async throws {
        let stack = try await CoreDataStack(inMemory: true)
        XCTAssertEqual(stack.container.persistentStoreDescriptions.map(\.type), [NSInMemoryStoreType])
        let store = CoreDataStore(stack: stack)
        let record = Record(title: "Persisted")

        try await store.save(record, id: "record-1")
        let fetched = try await store.fetch(Record.self, id: "record-1")
        XCTAssertEqual(fetched, record)

        try await store.delete(Record.self, id: "record-1")
        do {
            let _: Record = try await store.fetch(Record.self, id: "record-1")
            XCTFail("Expected deleted record to be missing")
        } catch let error as StorageError {
            XCTAssertEqual(error, .notFound)
        }
    }

    func testConcurrentWritesUpsertOneRecordAndKeepTypesSeparate() async throws {
        let store = CoreDataStore(stack: try await CoreDataStack(inMemory: true))
        let id = "shared-id"
        async let first: Void = store.save(Record(title: "First"), id: id)
        async let second: Void = store.save(Record(title: "Second"), id: id)
        _ = try await (first, second)

        try await store.save("Other type", id: id)
        let record = try await store.fetch(Record.self, id: id)
        XCTAssertTrue(["First", "Second"].contains(record.title))
        try await store.delete(Record.self, id: id)
        let otherType = try await store.fetch(String.self, id: id)
        XCTAssertEqual(otherType, "Other type")
    }

    func testSQLiteStorePersistsRecordsAcrossContainerInstances() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appending(path: "records.sqlite")
        let record = Record(title: "Durable")
        do {
            let store = try await CoreDataStore(stack: CoreDataStack(storeURL: url))
            try await store.save(record, id: "persistent")
        }

        let reopened = try await CoreDataStore(stack: CoreDataStack(storeURL: url))
        let restored = try await reopened.fetch(Record.self, id: "persistent")
        XCTAssertEqual(restored, record)
    }
}
