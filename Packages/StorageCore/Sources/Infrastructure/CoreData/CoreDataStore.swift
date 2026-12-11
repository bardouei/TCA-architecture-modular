import CoreData
import Foundation

/// Opt in to a persisted identifier that remains stable across module and type renames.
public protocol StorageRecord: Codable, Sendable {
    static var storageTypeIdentifier: String { get }
}

public actor CoreDataStore: DatabaseStore {
    private let context: NSManagedObjectContext
    private let encoder = JSONEncoder()

    public init(stack: CoreDataStack) {
        self.context = stack.newBackgroundContext()
    }

    public func save<T: Codable & Sendable>(_ object: T, id: String) async throws {
        let keys = TypeKeys(T.self)
        let data: Data
        do {
            data = try encoder.encode(object)
        } catch {
            throw StorageError.encoding
        }

        try await perform("save") { context in
            let current = try Self.record(keys.current, id: id, in: context)
            let legacy = try current == nil
                ? Self.compatibleLegacyRecord(for: T.self, keys: keys, id: id, in: context)
                : nil
            let record = current ?? legacy ?? NSEntityDescription.insertNewObject(
                forEntityName: "CDRecord", into: context
            )
            record.setValue(id, forKey: "id")
            record.setValue(keys.current, forKey: "type")
            record.setValue(data, forKey: "payload")
            record.setValue(Date(), forKey: "updatedAt")
        }
    }

    public func fetch<T: Codable & Sendable>(_ type: T.Type, id: String) async throws -> T {
        let keys = TypeKeys(type)
        return try await perform("fetch") { context in
            if let current = try Self.record(keys.current, id: id, in: context) {
                guard let payload = current.value(forKey: "payload") as? Data,
                      let value = try? JSONDecoder().decode(type, from: payload) else {
                    throw StorageError.decoding
                }
                return value
            }

            guard let legacy = try Self.record(keys.legacy, id: id, in: context),
                  let payload = legacy.value(forKey: "payload") as? Data,
                  let value = try? JSONDecoder().decode(type, from: payload) else {
                throw StorageError.notFound
            }
            legacy.setValue(keys.current, forKey: "type")
            return value
        }
    }

    public func delete<T: Sendable>(_ type: T.Type, id: String) async throws {
        let keys = TypeKeys(type)
        try await perform("delete") { context in
            if let current = try Self.record(keys.current, id: id, in: context) {
                context.delete(current)
            }
            if let decodable = type as? any Decodable.Type,
               let legacy = try Self.compatibleLegacyRecord(for: decodable, keys: keys, id: id, in: context) {
                context.delete(legacy)
            }
        }
    }

    private func perform<Result: Sendable>(
        _ operation: String,
        _ work: @escaping @Sendable (NSManagedObjectContext) throws -> Result
    ) async throws -> Result {
        let context = self.context
        do {
            return try await context.perform {
                do {
                    let result = try work(context)
                    if context.hasChanges {
                        try context.save()
                    }
                    return result
                } catch {
                    context.rollback()
                    throw error
                }
            }
        } catch let error as StorageError {
            throw error
        } catch {
            throw StorageError.underlying("Core Data \(operation) failed: \(error)")
        }
    }

    private static func compatibleLegacyRecord(
        for type: any Decodable.Type,
        keys: TypeKeys,
        id: String,
        in context: NSManagedObjectContext
    ) throws -> NSManagedObject? {
        guard let legacy = try record(keys.legacy, id: id, in: context),
              let payload = legacy.value(forKey: "payload") as? Data,
              (try? JSONDecoder().decode(type, from: payload)) != nil else {
            return nil
        }
        return legacy
    }

    private static func record(
        _ typeName: String,
        id: String,
        in context: NSManagedObjectContext
    ) throws -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: "CDRecord")
        request.predicate = NSPredicate(format: "id == %@ AND type == %@", id, typeName)
        request.fetchLimit = 1
        return try context.fetch(request).first
    }

    private struct TypeKeys: Sendable {
        let current: String
        let legacy: String

        init<T>(_ type: T.Type) {
            legacy = String(describing: type)
            if let identified = type as? any StorageRecord.Type {
                current = "record:" + identified.storageTypeIdentifier
            } else {
                // Swift's display name for a private context can contain a process address.
                let qualifiedName = String(reflecting: type).replacingOccurrences(
                    of: #"\(unknown context at \$[0-9A-Fa-f]+\)\."#,
                    with: "",
                    options: .regularExpression
                )
                current = "swift:" + qualifiedName
            }
        }
    }
}
