//
//  LogDestination.swift
//  BaseCore
//
//  Created by baner on 12/12/25.
//

import Foundation
import os

public struct LogRecord: Sendable {
    public let level: LogLevel
    public let message: String
    public let file: String
    public let function: String
    public let line: Int

    public init(
        level: LogLevel,
        message: String,
        file: String,
        function: String,
        line: Int
    ) {
        self.level = level
        self.message = message
        self.file = file
        self.function = function
        self.line = line
    }
}

public protocol LogDestination: Sendable {
    func write(_ record: LogRecord)
}

public struct OSLogDestination: LogDestination {
    private let logger: os.Logger

    public init(subsystem: String, category: String) {
        self.logger = os.Logger(subsystem: subsystem, category: category)
    }

    public func write(_ record: LogRecord) {
        let location = "[\(record.file):\(record.line)] \(record.function)"

        switch record.level {
        case .trace, .debug:
            logger.debug("\(location, privacy: .public) → \(record.message, privacy: .private)")
        case .info:
            logger.info("\(location, privacy: .public) → \(record.message, privacy: .private)")
        case .notice:
            logger.notice("\(location, privacy: .public) → \(record.message, privacy: .private)")
        case .warning:
            logger.warning("\(location, privacy: .public) → \(record.message, privacy: .private)")
        case .error:
            logger.error("\(location, privacy: .public) → \(record.message, privacy: .private)")
        case .critical:
            logger.critical("\(location, privacy: .public) → \(record.message, privacy: .private)")
        }
    }
}
