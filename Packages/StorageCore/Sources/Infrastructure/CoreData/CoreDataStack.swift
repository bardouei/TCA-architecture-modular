//
//  CoreDataStack.swift
//  Storage
//
//  Created by baner on 12/12/25.
//

import Foundation
import CoreData

public final class CoreDataStack: @unchecked Sendable {

    public let container: NSPersistentContainer

    public init(
        modelName: String = "CoreDataModel",
        inMemory: Bool = false,
        storeURL: URL? = nil
    ) async throws {
        let model = try Self.loadModel(named: modelName)
        container = NSPersistentContainer(name: modelName, managedObjectModel: model)

        if let storeURL {
            guard !inMemory, storeURL.isFileURL, !storeURL.hasDirectoryPath else {
                throw StorageError.underlying("Core Data requires a file URL for a disk store")
            }
            container.persistentStoreDescriptions = [NSPersistentStoreDescription(url: storeURL)]
        } else if inMemory {
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            container.persistentStoreDescriptions = [description]
        }

        guard !container.persistentStoreDescriptions.isEmpty else {
            throw StorageError.underlying("Core Data could not create a persistent store description")
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            container.loadPersistentStores { _, error in
                if let error {
                    continuation.resume(throwing: StorageError.underlying("CoreData load failed: \(error)"))
                } else {
                    continuation.resume()
                }
            }
        }

        let viewContext = container.viewContext
        await viewContext.perform {
            viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
            viewContext.automaticallyMergesChangesFromParent = true
        }
    }

    public func newBackgroundContext() -> NSManagedObjectContext {
        let ctx = container.newBackgroundContext()
        ctx.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        return ctx
    }

    private static func loadModel(named name: String) throws -> NSManagedObjectModel {
        if let url = Bundle.module.url(forResource: name, withExtension: "momd") {
            guard let model = NSManagedObjectModel(contentsOf: url) else {
                throw StorageError.underlying("Could not load the compiled Core Data model '\(name)'")
            }
            return model
        }
        if name == "CoreDataModel",
           Bundle.module.url(forResource: name, withExtension: "xcdatamodeld") != nil {
            return makeRecordModel()
        }
        throw StorageError.underlying("CoreData model '\(name)' was not found in StorageCore resources")
    }

    // The native SwiftPM build can copy the source model without running momc.
    // Keep this schema compatible with CoreDataModel.xcdatamodeld.
    static func makeRecordModel() -> NSManagedObjectModel {
        let entity = NSEntityDescription()
        entity.name = "CDRecord"
        entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)

        let attributes: [(String, NSAttributeType)] = [
            ("id", .stringAttributeType),
            ("payload", .binaryDataAttributeType),
            ("type", .stringAttributeType),
            ("updatedAt", .dateAttributeType)
        ]
        entity.properties = attributes.map { name, type in
            let attribute = NSAttributeDescription()
            attribute.name = name
            attribute.attributeType = type
            attribute.isOptional = false
            return attribute
        }
        entity.uniquenessConstraints = [["id", "type"]]

        let model = NSManagedObjectModel()
        model.versionIdentifiers = [""]
        model.entities = [entity]
        return model
    }
}
