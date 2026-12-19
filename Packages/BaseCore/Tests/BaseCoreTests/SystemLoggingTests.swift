import BaseCore
import Foundation
import Testing

struct SystemLoggingTests {
    @Test(arguments: LogLevel.allCases)
    func systemLoggerOnlyEvaluatesAcceptedMessagesOnce(threshold: LogLevel) {
        let logger = Logger(category: "LoggingTests", minimumLevel: threshold)
        var evaluated = [LogLevel]()
        func message(_ level: LogLevel) -> String {
            evaluated.append(level)
            return "Synthetic log record"
        }
        for level in LogLevel.allCases {
            logger.log(level, message(level))
        }
        #expect(evaluated == LogLevel.allCases.filter { $0 >= threshold })
    }

    @Test func compatibilityLoggerEvaluatesMessageOnce() {
        var count = 0
        func message() -> String {
            count += 1
            return "Compatibility record"
        }
        Logger.log(message())
        #expect(count == 1)
    }

    @Test func foundationBridgesDistinctCoreErrorDescriptions() throws {
        let errors: [CoreError] = [.unknown, .invalidURL, .decodingFailed]
        for error in errors {
            let description = try #require(error.errorDescription)
            #expect(!description.isEmpty)
            #expect((error as NSError).localizedDescription == description)
        }
        #expect(Set(errors.map(\.localizedDescription)).count == errors.count)
    }
}
