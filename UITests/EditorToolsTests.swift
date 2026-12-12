import XCTest

final class EditorToolsTests: XCTestCase {
    @MainActor func testFindAndReplace() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-qa-draft-namespace", UUID().uuidString]
        app.launch()
        app.buttons["library.new"].tap()
        app.buttons["library.newText"].tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        editor.typeText("apple pear apple")
        let find = app.buttons.matching(identifier: "document.find").firstMatch
        guard find.waitForExistence(timeout: 5) else { return XCTFail("Find & Replace is missing: \(app.debugDescription)") }
        find.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8), app.debugDescription)
        search.tap()
        search.typeText("apple")
        let replacement = app.textFields["find.replaceField"]
        XCTAssertTrue(replacement.isHittable)
        replacement.tap()
        replacement.typeText("orange")
        let replace = app.buttons["find.replaceButton"]
        XCTAssertTrue(replace.isEnabled)
        replace.tap()
        let updated = NSPredicate(format: "value CONTAINS %@", "orange")
        let expectation = XCTNSPredicateExpectation(predicate: updated, object: editor)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 5), .completed)
        app.terminate()
        app.launch()
        let recover = app.buttons.matching(identifier: "library.recover").firstMatch
        XCTAssertTrue(recover.waitForExistence(timeout: 8))
        recover.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertTrue((editor.value as? String ?? "").contains("orange"))
    }

    @MainActor func testDocumentInfoJumpsToLineAndKeepsTyping() {
        let app = XCUIApplication()
        app.launchArguments = ["-qa-draft-namespace", UUID().uuidString]
        app.launch()
        app.buttons["library.new"].tap()
        app.buttons["library.newText"].tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        editor.typeText("First line\nSecond line\nThird line")
        let info = app.buttons["document.info"]
        guard info.waitForExistence(timeout: 5) else { return XCTFail("Document Info is missing") }
        info.tap()
        XCTAssertTrue(app.staticTexts["Document Info"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.descendants(matching: .any)["document.info.words"].exists)
        let line = app.textFields["document.info.line"]
        line.tap()
        line.typeText("3")
        let go = app.buttons["document.info.go"]
        XCTAssertTrue(go.isEnabled)
        go.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 6))
        editor.typeText("At target: ")
        XCTAssertEqual(editor.value as? String, "First line\nSecond line\nAt target: Third line")
    }

    @MainActor func testMarkdownOutlineJumpsPastFencedCode() {
        let app = XCUIApplication()
        app.launchArguments = ["-qa-draft-namespace", UUID().uuidString]
        app.launch()
        app.buttons["library.new"].tap()
        app.buttons["library.newMarkdown"].tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        editor.tap()
        let draft = "# Notes\n```\n# Invisible\n```\n## Target"
        editor.typeText(draft)
        app.buttons["document.info"].tap()
        let target = app.buttons["document.outline.5"]
        guard target.waitForExistence(timeout: 6) else { return XCTFail("Markdown heading missing from Document Info") }
        XCTAssertFalse(app.buttons["document.outline.3"].exists)
        target.tap()
        XCTAssertTrue(target.waitForNonExistence(timeout: 6))
        editor.typeText("Here: ")
        XCTAssertEqual(editor.value as? String, "# Notes\n```\n# Invisible\n```\nHere: ## Target")
    }

    @MainActor func testSettingsLinksAndHelp() {
        let app = XCUIApplication()
        app.launch()
        let settings = app.buttons["library.settings"]
        guard settings.waitForExistence(timeout: 5) else { return XCTFail("Settings is missing") }
        settings.tap()
        continueAfterFailure = false
        app.buttons["settings.help"].tap()
        XCTAssertTrue(app.staticTexts["Files & Drafts"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.staticTexts["Keyboard Shortcuts"].exists)
        app.navigationBars["Using FolikText"].buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["settings.help"].waitForExistence(timeout: 6), app.debugDescription)
        let eula = app.descendants(matching: .any)["settings.eula"].firstMatch
        for _ in 0..<5 where !eula.isHittable { app.swipeUp() }
        XCTAssertTrue(eula.isHittable, app.debugDescription)
        XCTAssertTrue(app.descendants(matching: .any)["settings.folikPDF"].firstMatch.exists)
        let review = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        review.name = "More from X3N and Legal"
        review.lifetime = .keepAlways
        add(review)
    }
}
