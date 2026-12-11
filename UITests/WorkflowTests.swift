import XCTest

final class WorkflowTests: XCTestCase {
    @MainActor func testFilesEditSaveAndReopen() throws {
        let app = XCUIApplication()
        app.launch()
        try openFixture(in: app)
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8), app.debugDescription)
        editor.tap()
        editor.typeText("Saved here. ")
        XCTAssertTrue((editor.value as? String)?.contains("Saved here.") == true)
        app.buttons["document.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved to Files"].waitForExistence(timeout: 5))
        attach("Duo editor", app: app)
        app.buttons["document.close"].tap()
        try openFixture(in: app)
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertTrue((editor.value as? String)?.contains("Saved here.") == true)
    }

    @MainActor func testGenericTextRoundTripAndFormattedFileRejection() throws {
        let app = XCUIApplication()
        app.launch()
        try openFixture(in: app, filename: "Folik-QA-Text.sampletext, sampletext")
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertTrue((editor.value as? String ?? "").contains("Source text 🌱"))
        editor.tap()
        let token = "Edited here. \(UUID().uuidString.prefix(8)) "
        editor.typeText(token)
        let edited = try XCTUnwrap(editor.value as? String)
        XCTAssertTrue(edited.contains(token))
        app.buttons["document.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved to Files"].waitForExistence(timeout: 6))
        app.buttons["document.close"].tap()
        try openFixture(in: app, filename: "Folik-QA-Text.sampletext, sampletext")
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertEqual(editor.value as? String, edited)

        app.buttons["document.close"].tap()
        try openFixture(in: app, filename: "Folik-QA-Formatted, rtf")
        let alert = app.alerts["Couldn’t Open File"]
        XCTAssertTrue(alert.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertTrue(alert.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "original wasn’t changed")).firstMatch.exists)
        XCTAssertFalse(editor.exists)
    }

    @MainActor func testEditorSaveCloseAndReopen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-open-local-fixture"]
        app.launch()
        let fixture = app.buttons["qa.localFixture"]
        XCTAssertTrue(fixture.waitForExistence(timeout: 8))
        fixture.tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        let token = "Draft token \(Int(Date().timeIntervalSince1970)). "
        editor.tap()
        editor.typeText(token)
        let draft = try XCTUnwrap(editor.value as? String)
        XCTAssertTrue(draft.contains(token))
        let save = app.buttons["document.save"]
        XCTAssertTrue(save.isHittable)
        save.tap()
        XCTAssertTrue(app.staticTexts["Saved to Files"].waitForExistence(timeout: 6))
        attach("Native editor", app: app)
        app.buttons["document.close"].tap()
        XCTAssertTrue(fixture.waitForExistence(timeout: 5))
        fixture.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        XCTAssertEqual(editor.value as? String, draft)
    }

    @MainActor private func openFixture(in app: XCUIApplication, filename: String = "Folik-Provider-QA, md") throws {
        let open = app.buttons["library.open"]
        XCTAssertTrue(open.waitForExistence(timeout: 5), app.debugDescription)
        open.tap()
        let fixture = app.cells[filename]
        func select() -> Bool {
            guard fixture.exists, fixture.isEnabled, fixture.isHittable else { return false }
            fixture.tap()
            return true
        }
        let browseTab = app.buttons.matching(identifier: "Browse").firstMatch
        _ = browseTab.waitForExistence(timeout: 12)
        if select() { return }
        if let browse = app.buttons.matching(identifier: "Browse").allElementsBoundByIndex.first(where: \.isHittable) {
            browse.tap()
        }
        for _ in 0..<4 {
            if select() { return }
            if let local = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR label == %@", "On My iPhone", "On My iPad")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.elementType != .staticText }) {
                local.tap()
                if fixture.wait(for: \.isHittable, toEqual: true, timeout: 5), select() { return }
            } else if let back = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", "DOC.navBarButton.backInHistory", "Back")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.isEnabled }) {
                back.tap()
            } else if let local = app.staticTexts.matching(NSPredicate(format: "label == %@ OR label == %@", "On My iPhone", "On My iPad")).allElementsBoundByIndex.first(where: \.isHittable) {
                local.tap()
            } else { break }
        }
        if !select() {
            attach("Files picker could not locate the fixture", app: app)
            XCTFail("Seed \(filename) in On My iPhone / On My iPad. \(app.debugDescription)")
            throw XCTSkip("Cannot continue without selecting the fixture.")
        }
    }

    @MainActor private func attach(_ name: String, app: XCUIApplication) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
