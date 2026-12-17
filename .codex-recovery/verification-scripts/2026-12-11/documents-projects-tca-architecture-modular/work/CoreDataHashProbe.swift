import Foundation
import CoreData

let model = NSManagedObjectModel(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))!
let entity = model.entities.first!
print("Compiled entity:", entity.name as Any, entity.managedObjectClassName as Any, entity.uniquenessConstraints, model.versionIdentifiers)
for a in entity.attributesByName.values.sorted(by: { $0.name < $1.name }) {
    print(a.name, a.attributeType.rawValue, a.isOptional, a.attributeValueClassName as Any, a.defaultValue as Any)
}
func dumped(_ model: NSManagedObjectModel) -> [String: String] {
    model.entityVersionHashesByName.mapValues { $0.map { String(format: "%02x", $0) }.joined() }
}
print("Compiled hash:", dumped(model))
for className in [NSStringFromClass(NSManagedObject.self), "CDRecord"] {
    let fallback = NSManagedObjectModel()
    let e = NSEntityDescription()
    e.name = "CDRecord"
    e.managedObjectClassName = className
    e.properties = [("id", .stringAttributeType),("payload", .binaryDataAttributeType),("type", .stringAttributeType),("updatedAt", .dateAttributeType)].map { (name, type: NSAttributeType) in
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = type
        a.isOptional = false
        return a
    }
    e.uniquenessConstraints = [["id", "type"]]
    fallback.entities = [e]
    print("Fallback", className, dumped(fallback), "equal:", dumped(fallback) == dumped(model))
}
