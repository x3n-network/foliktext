import XCTest

final class LineNumberTests: XCTestCase {
    @MainActor func testSettingsTogglePersistsAndEditorStillEdits() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa-draft-namespace", UUID().uuidString]
        app.launch()
        func settings() -> XCUIElement {
            app.buttons["library.settings"].tap()
            return app.switches["settings.lineNumbers"]
        }
        let toggle = settings()
        XCTAssertTrue(toggle.waitForExistence(timeout: 8))
        func flip(_ toggle: XCUIElement, to value: String) {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            let check = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: toggle)
            XCTAssertEqual(XCTWaiter.wait(for: [check], timeout: 5), .completed)
        }
        if toggle.value as? String == "1" { flip(toggle, to: "0") }
        XCTAssertEqual(toggle.value as? String, "0")
        flip(toggle, to: "1")
        XCTAssertEqual(toggle.value as? String, "1")
        app.terminate()
        app.launch()
        XCTAssertEqual(settings().value as? String, "1")
        let done = app.buttons.matching(NSPredicate(format: "label IN %@", ["Done", "Close"])).firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), app.debugDescription)
        done.tap()
        app.buttons["library.new"].tap()
        app.buttons["library.newText"].tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        let input = "First line\nA long second line with enough text to wrap on a compact phone without producing another logical line. Another sentence makes the wrap easy to see.\n\nFourth line\n"
        editor.typeText(input)
        XCTAssertEqual(editor.value as? String, input)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Logical line numbers"
        shot.lifetime = .keepAlways
        add(shot)
        app.terminate()
        app.launch()
        let disable = settings()
        XCTAssertTrue(disable.waitForExistence(timeout: 8))
        flip(disable, to: "0")
        XCTAssertEqual(disable.value as? String, "0")
    }
}
