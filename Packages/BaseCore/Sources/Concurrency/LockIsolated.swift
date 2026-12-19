//
//  LockIsolated.swift
//  BaseCore
//
//  Created by baner on 12/12/25.
//

import Synchronization

public final class LockIsolated<Value: Sendable>: Sendable {
    private let value: Mutex<Value>

    public init(_ value: consuming Value) {
        self.value = Mutex(value)
    }

    @discardableResult
    public func withValue<Result, Failure: Error>(
        _ operation: (inout Value) throws(Failure) -> Result
    ) throws(Failure) -> Result {
        try value.withLock { (value: inout Value) throws(Failure) in try operation(&value) }
    }

    public func snapshot() -> Value {
        withValue { $0 }
    }
}
