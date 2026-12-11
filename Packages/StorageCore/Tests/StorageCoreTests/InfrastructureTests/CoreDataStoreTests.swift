import CoreData
import XCTest
@testable import StorageCore

final class CoreDataStoreTests: XCTestCase {
    private struct Record: Codable, Sendable, Equatable {
        let title: String
    }

    private enum Catalog {
        struct Item: Codable, Sendable, Equatable { let price: Int }
    }

    private enum Library {
        struct Item: Codable, Sendable, Equatable { let title: String }
    }

    private struct EarlierDraft: StorageRecord {
        static let storageTypeIdentifier = "example.draft"
        let title: String
    }

    private struct RenamedDraft: StorageRecord, Equatable {
        static let storageTypeIdentifier = "example.draft"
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

    func testQualifiedTypeSeparatesSameNamedRecordsWithTheSameID() async throws {
        let stack = try await CoreDataStack(inMemory: true)
        let store = CoreDataStore(stack: stack)
        let book = Library.Item(title: "Example")
        let listing = Catalog.Item(price: 42)

        try await store.save(book, id: "shared")
        try await store.save(listing, id: "shared")
        let fetchedBook = try await store.fetch(Library.Item.self, id: "shared")
        let fetchedListing = try await store.fetch(Catalog.Item.self, id: "shared")
        XCTAssertEqual(fetchedBook, book)
        XCTAssertEqual(fetchedListing, listing)

        try await store.delete(Library.Item.self, id: "shared")
        let remaining = try await store.fetch(Catalog.Item.self, id: "shared")
        XCTAssertEqual(remaining, listing)
    }

    func testLegacyRecordIsMigratedOnlyAfterThePayloadMatches() async throws {
        let stack = try await CoreDataStack(inMemory: true)
        let context = stack.newBackgroundContext()
        let book = Library.Item(title: "Legacy")
        let payload = try JSONEncoder().encode(book)
        try await context.perform {
            let row = NSEntityDescription.insertNewObject(forEntityName: "CDRecord", into: context)
            row.setValue("shared", forKey: "id")
            row.setValue("Item", forKey: "type")
            row.setValue(payload, forKey: "payload")
            row.setValue(Date(), forKey: "updatedAt")
            try context.save()
        }
        let store = CoreDataStore(stack: stack)

        try await store.save(Catalog.Item(price: 10), id: "shared")
        let restored = try await store.fetch(Library.Item.self, id: "shared")
        XCTAssertEqual(restored, book)
        let legacyCount = try await context.perform {
            let request = NSFetchRequest<NSManagedObject>(entityName: "CDRecord")
            request.predicate = NSPredicate(format: "type == %@", "Item")
            return try context.count(for: request)
        }
        XCTAssertEqual(legacyCount, 0)
    }

    func testDeclaredIdentifierRemainsStableAcrossTypeRenames() async throws {
        let store = CoreDataStore(stack: try await CoreDataStack(inMemory: true))
        try await store.save(EarlierDraft(title: "Saved"), id: "draft")
        let restored = try await store.fetch(RenamedDraft.self, id: "draft")
        XCTAssertEqual(restored, RenamedDraft(title: "Saved"))
    }

    func testProgrammaticModelMatchesPackagedModelVersion() async throws {
        let stack = try await CoreDataStack(inMemory: true)
        let packaged = stack.container.managedObjectModel
        let programmatic = CoreDataStack.makeRecordModel()

        XCTAssertEqual(programmatic.entityVersionHashesByName, packaged.entityVersionHashesByName)
        XCTAssertEqual(programmatic.versionIdentifiers, packaged.versionIdentifiers)
        XCTAssertEqual(programmatic.entitiesByName["CDRecord"]?.uniquenessConstraints.count, 1)
    }
}
