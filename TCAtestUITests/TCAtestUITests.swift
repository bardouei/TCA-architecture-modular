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

    @MainActor
    func testInvocationShowsRequestedPostAndCanClose() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--ui-testing", "-app.language", "en"]
        app.launchEnvironment["TCATEST_INVOCATION_URL"] = "https://example.com/clip?postId=12"
        app.launch()

        let title = app.staticTexts["invoked-post-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "Demo post 12")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 10))
        XCTAssertFalse(title.exists)
    }
}
