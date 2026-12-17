import CoreFoundation
import Foundation

@main
struct DefaultsProbe {
    static func main() async throws {
        let name = "DefaultsProbe.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer {
            UserDefaults(suiteName: name)?.removePersistentDomain(forName: name)
        }
        let store = UserDefaultsStore(defaults: defaults)
        let key = StorageKey("value")
        try await store.set(1, for: key)
        print("After setting Int(1):", try await store.get(Int.self, for: key))
        do {
            print("Reading Int as Bool:", try await store.get(Bool.self, for: key))
        } catch {
            print("Reading Int as Bool:", error)
        }
        try await store.set(true, for: key)
        do {
            print("Read Bool after replacing Int(1):", try await store.get(Bool.self, for: key))
        } catch {
            print("Read Bool after replacing Int(1):", error)
        }
        print("Stored type after replacement:", String(describing: UserDefaults(suiteName: name)?.object(forKey: key.rawValue).map { type(of: $0) }))
    }
}
