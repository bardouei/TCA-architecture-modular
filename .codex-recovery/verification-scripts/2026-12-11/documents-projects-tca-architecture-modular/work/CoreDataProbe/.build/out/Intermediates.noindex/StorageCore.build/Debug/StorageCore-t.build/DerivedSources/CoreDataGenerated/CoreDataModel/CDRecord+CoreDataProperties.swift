//
//  CDRecord+CoreDataProperties.swift
//  
//
//  Created by sadeq on 12/11/26.
//
//  This file was automatically generated and should not be edited.
//

public import Foundation
public import CoreData


public typealias CDRecordCoreDataPropertiesSet = NSSet

extension CDRecord {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<CDRecord> {
        return NSFetchRequest<CDRecord>(entityName: "CDRecord")
    }

    @NSManaged nonisolated public var id: String?
    @NSManaged nonisolated public var payload: Data?
    @NSManaged nonisolated public var type: String?
    @NSManaged nonisolated public var updatedAt: Date?

}

extension CDRecord : Identifiable {

}
