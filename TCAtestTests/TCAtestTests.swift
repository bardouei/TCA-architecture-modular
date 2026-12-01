import XCTest
@testable import TCAtest

final class TCAtestTests: XCTestCase {
    @MainActor
    func testAppCatalogRegistersThePrimaryScreens() {
        let keys = Set(AppLocalizationKeys.all.map(\.key))
        XCTAssertTrue(["Home", "Explore", "Modules", "Module Showcase"].allSatisfy(keys.contains))
    }
}
