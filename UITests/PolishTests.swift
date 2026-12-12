import XCTest

@MainActor final class PolishTests: XCTestCase {
    func testRecentFileAndInfo() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-open-local-fixture", "-qa-draft-namespace", UUID().uuidString]
        app.launch()
        app.buttons["qa.localFixture"].tap()
        XCTAssertTrue(app.buttons["document.info"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["document.info"].label.contains("Markdown"))
        app.buttons["document.close"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["library.recent"].waitForExistence(timeout: 5))
        app.buttons["library.recent"].tap()
        XCTAssertTrue(app.textViews["document.editor"].waitForExistence(timeout: 5))
        XCTAssertTrue((app.textViews["document.editor"].value as? String)?.contains("Field Notes") == true)
        app.buttons["document.close"].tap()
        app.buttons["library.clearRecent"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["library.open"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["library.recent"].exists)
    }
}
