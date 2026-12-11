import XCTest

final class CreationTests: XCTestCase {
    @MainActor func testNewMarkdownBecomesSameEditableFile() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-qa-draft-namespace", UUID().uuidString]
        app.launch()
        let create = app.buttons["library.new"]
        guard create.waitForExistence(timeout: 5) else { return XCTFail("New File action is missing") }
        create.tap()
        app.buttons["library.newMarkdown"].tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        editor.typeText("# First save\n")
        let save = app.buttons["document.save"]
        save.tap()
        let export = app.buttons["DOCPicker.actionButton"]
        XCTAssertTrue(export.waitForExistence(timeout: 12), app.debugDescription)
        let field = app.textFields["DOCPicker.filenameTextField"]
        let initial = try XCTUnwrap(field.value as? String)
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: initial.count))
        let name = "Folik-New-QA-" + UUID().uuidString.prefix(8)
        field.typeText(name)
        export.tap()
        XCTAssertTrue(app.staticTexts["Saved to Files"].waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertTrue(editor.exists)
        editor.tap()
        editor.typeText("Second in-place save. ")
        let edited = try XCTUnwrap(editor.value as? String)
        XCTAssertTrue(edited.contains("Second in-place save."))
        save.tap()
        XCTAssertTrue(app.staticTexts["Saved to Files"].waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertFalse(export.exists)
        app.buttons["document.close"].tap()
        app.buttons["library.open"].tap()
        let cell = app.cells["\(name), md"]
        XCTAssertTrue(cell.wait(for: \.isHittable, toEqual: true, timeout: 14), app.debugDescription)
        cell.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(editor.value as? String, edited)
    }

    @MainActor func testCancelFirstSaveRetainsPlainTextDraft() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-qa-draft-namespace", UUID().uuidString]
        app.launch()
        let create = app.buttons["library.new"]
        guard create.waitForExistence(timeout: 5) else { return XCTFail("New File action is missing") }
        create.tap()
        app.buttons["library.newText"].tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        editor.typeText("Keep this plain text. ")
        let draft = try XCTUnwrap(editor.value as? String)
        app.buttons["document.save"].tap()
        XCTAssertTrue(app.buttons["DOCPicker.actionButton"].waitForExistence(timeout: 12))
        let cancel = app.buttons.matching(identifier: "Cancel").allElementsBoundByIndex.first(where: \.isHittable)
        try XCTUnwrap(cancel).tap()
        XCTAssertTrue(app.buttons["document.save"].wait(for: \.isEnabled, toEqual: true, timeout: 8))
        XCTAssertEqual(editor.value as? String, draft)
        app.terminate()
        app.launch()
        let recovery = app.buttons.matching(identifier: "library.recover").firstMatch
        XCTAssertTrue(recovery.waitForExistence(timeout: 8))
        recovery.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertEqual(editor.value as? String, draft)
        let save = app.buttons["document.save"]
        XCTAssertTrue(save.exists)
        save.tap()
        let export = app.buttons["DOCPicker.actionButton"]
        XCTAssertTrue(export.waitForExistence(timeout: 12))
        let field = app.textFields["DOCPicker.filenameTextField"]
        let initial = try XCTUnwrap(field.value as? String)
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: initial.count))
        let name = "Folik-Plain-QA-" + UUID().uuidString.prefix(8)
        field.typeText(name)
        export.tap()
        XCTAssertTrue(app.staticTexts["Saved to Files"].waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertEqual(editor.value as? String, draft)
    }
}
