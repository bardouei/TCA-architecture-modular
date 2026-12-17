import StorageCore

enum Catalog {
    struct Item: Codable, Sendable {
        let price: Int
    }
}

enum Library {
    struct Item: Codable, Sendable {
        let title: String
    }
}

let store = CoreDataStore(stack: try await CoreDataStack(inMemory: true))
let id = "shared"
try await store.save(Catalog.Item(price: 20), id: id)
print("Before:", try await store.fetch(Catalog.Item.self, id: id))
try await store.save(Library.Item(title: "book"), id: id)
print("Second type:", try await store.fetch(Library.Item.self, id: id))
do {
    print("First type:", try await store.fetch(Catalog.Item.self, id: id))
} catch {
    print("First type error:", error)
}
