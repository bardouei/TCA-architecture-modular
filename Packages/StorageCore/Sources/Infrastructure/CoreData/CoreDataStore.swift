import CoreData
import Foundation

public actor CoreDataStore: DatabaseStore {
    private let context: NSManagedObjectContext
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(stack: CoreDataStack) {
        self.context = stack.newBackgroundContext()
    }

    public func save<T: Codable>(_ object: T, id: String) async throws {
        let typeName = String(describing: T.self)
        let data: Data
        do {
            data = try encoder.encode(object)
        } catch {
            throw StorageError.encoding
        }

        let context = self.context
        do {
            try await context.perform {
                do {
                    let request = Self.records(typeName: typeName, id: id)
                    request.fetchLimit = 1
                    let record: NSManagedObject
                    if let existing = try context.fetch(request).first {
                        record = existing
                    } else {
                        guard let entity = NSEntityDescription.entity(
                            forEntityName: "CDRecord",
                            in: context
                        ) else {
                            throw StorageError.underlying("Core Data entity 'CDRecord' is missing")
                        }
                        record = NSManagedObject(entity: entity, insertInto: context)
                    }
                    record.setValue(id, forKey: "id")
                    record.setValue(typeName, forKey: "type")
                    record.setValue(data, forKey: "payload")
                    record.setValue(Date(), forKey: "updatedAt")
                    try context.save()
                } catch {
                    context.rollback()
                    throw error
                }
            }
        } catch let error as StorageError {
            throw error
        } catch {
            throw StorageError.underlying("Core Data save failed: \(error)")
        }
    }

    public func fetch<T: Codable & Sendable>(_ type: T.Type, id: String) async throws -> T {
        let typeName = String(describing: type)
        let context = self.context
        let data: Data
        do {
            data = try await context.perform {
                let request = Self.records(typeName: typeName, id: id)
                request.fetchLimit = 1
                guard let record = try context.fetch(request).first,
                      let payload = record.value(forKey: "payload") as? Data else {
                    throw StorageError.notFound
                }
                return payload
            }
        } catch let error as StorageError {
            throw error
        } catch {
            throw StorageError.underlying("Core Data fetch failed: \(error)")
        }

        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw StorageError.decoding
        }
    }

    public func delete<T>(_ type: T.Type, id: String) async throws {
        let typeName = String(describing: type)
        let context = self.context
        do {
            try await context.perform {
                do {
                    let request = Self.records(typeName: typeName, id: id)
                    for record in try context.fetch(request) {
                        context.delete(record)
                    }
                    if context.hasChanges {
                        try context.save()
                    }
                } catch {
                    context.rollback()
                    throw error
                }
            }
        } catch {
            throw StorageError.underlying("Core Data delete failed: \(error)")
        }
    }

    private static func records(typeName: String, id: String) -> NSFetchRequest<NSManagedObject> {
        let request = NSFetchRequest<NSManagedObject>(entityName: "CDRecord")
        request.predicate = NSPredicate(format: "id == %@ AND type == %@", id, typeName)
        return request
    }
}
