import XCTest

final class TCAtestUITests: XCTestCase {
    @MainActor
    func testLaunchAndNavigateToModuleShowcase() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en"]
        app.launch()

        let tabs = app.tabBars
        XCTAssertTrue(tabs.buttons["Home"].waitForExistence(timeout: 10))
        XCTAssertTrue(tabs.buttons["Explore"].exists)
        let modules = tabs.buttons["Modules"]
        XCTAssertTrue(modules.exists)

        modules.tap()
        XCTAssertTrue(app.navigationBars["Module Showcase"].waitForExistence(timeout: 5))
    }
}
