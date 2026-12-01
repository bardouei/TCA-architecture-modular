//
//  UserDefaultsStore.swift
//  Storage
//
//  Created by baner on 12/12/25.
//

import CoreFoundation
import Foundation

public actor UserDefaultsStore: KeyValueStore {

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func set<T: Codable & Sendable>(
        _ value: T,
        for key: StorageKey
    ) async throws {

        switch value {
        case let string as String: defaults.set(string, forKey: key.rawValue)
        case let boolean as Bool: defaults.set(boolean, forKey: key.rawValue)
        case let integer as Int: defaults.set(integer, forKey: key.rawValue)
        case let double as Double: defaults.set(double, forKey: key.rawValue)
        default:
            do {
                defaults.set(try encoder.encode(value), forKey: key.rawValue)
            } catch {
                throw StorageError.encoding
            }
        }
    }

    public func get<T: Codable & Sendable>(
        _ type: T.Type,
        for key: StorageKey
    ) async throws -> T {
        guard let storedValue = defaults.object(forKey: key.rawValue) else {
            throw StorageError.notFound
        }

        if T.self == String.self, let string = storedValue as? T {
            return string
        }

        if T.self == Bool.self || T.self == Int.self || T.self == Double.self,
           let number = storedValue as? NSNumber {
            let isBoolean = CFGetTypeID(number) == CFBooleanGetTypeID()
            guard isBoolean == (T.self == Bool.self), let value = number as? T else {
                throw StorageError.decoding
            }
            return value
        }

        guard let data = storedValue as? Data else {
            throw StorageError.decoding
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw StorageError.decoding
        }
    }

    public func remove(_ key: StorageKey) async {
        defaults.removeObject(forKey: key.rawValue)
    }

    public func exists(_ key: StorageKey) async -> Bool {
        defaults.object(forKey: key.rawValue) != nil
    }
}
