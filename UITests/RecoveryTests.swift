import XCTest

final class RecoveryTests: XCTestCase {
    @MainActor func testRelaunchRecoversDraft() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-open-local-fixture", "-qa-draft-namespace", UUID().uuidString]
        app.launch()
        let open = app.buttons["qa.localFixture"]
        XCTAssertTrue(open.waitForExistence(timeout: 8))
        open.tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        editor.typeText("Unsaved through relaunch. ")
        let draft = try XCTUnwrap(editor.value as? String)
        XCTAssertTrue(draft.contains("Unsaved through relaunch."))
        app.terminate()
        app.launch()
        let recover = app.buttons.matching(identifier: "library.recover").firstMatch
        XCTAssertTrue(recover.waitForExistence(timeout: 8))
        recover.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertEqual(editor.value as? String, draft)
        let copy = app.buttons["document.saveCopy"]
        XCTAssertTrue(copy.exists)
        copy.tap()
        let save = app.buttons["DOCPicker.actionButton"]
        XCTAssertTrue(save.waitForExistence(timeout: 12), app.debugDescription)
        let filename = app.textFields["DOCPicker.filenameTextField"]
        let proposed = try XCTUnwrap(filename.value as? String)
        XCTAssertTrue(proposed.contains("Copy"))
        filename.tap()
        filename.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: proposed.count))
        filename.typeText("Folik-Recovery-QA-" + UUID().uuidString.prefix(8))
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Save a Copy picker"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        save.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertFalse(recover.exists)
        open.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertFalse((editor.value as? String ?? "").contains("Unsaved through relaunch."))
    }
}
