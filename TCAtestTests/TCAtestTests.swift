import XCTest
@testable import TCAtest

final class TCAtestTests: XCTestCase {
    @MainActor
    func testAppCatalogRegistersThePrimaryScreens() {
        let keys = Set(AppLocalizationKeys.all.map(\.key))
        XCTAssertTrue(["Home", "Explore", "Modules", "Module Showcase"].allSatisfy(keys.contains))
    }
}

extension TCAtestTests {
    @MainActor
    func testDemoMessagesKeepValuesAfterLocalization() {
        let messages: [(LocalizedStringResource, String)] = [
            (AppLocalizationKeys.singleRequest(statusCode: 202, title: "Test post"), "Test post"),
            (AppLocalizationKeys.concurrentRequests(count: 4), "4"),
            (AppLocalizationKeys.sequentialRequests(statusCodes: "201, 202"), "201, 202"),
            (AppLocalizationKeys.priorityQueue(count: 5), "5"),
            (AppLocalizationKeys.networkCache(byteCount: 123), "123"),
            (AppLocalizationKeys.singleDownload(fileName: "receipt.txt"), "receipt.txt"),
            (AppLocalizationKeys.multipleDownloads(count: 12), "12"),
            (AppLocalizationKeys.upload(statusCode: 413), "413")
        ]
        for (resource, expected) in messages {
            XCTAssertTrue(String(localized: resource).contains(expected), resource.key)
        }
    }
}
