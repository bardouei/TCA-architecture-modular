//
//  StorageError.swift.swift
//  Storage
//
//  Created by baner on 12/12/25.
//

public enum StorageError: Error, Equatable, Sendable {

    case notFound
    case invalidKey
    case encoding
    case decoding
    case underlying(String)
}
