import XCTest

final class FileInteroperabilityTests: XCTestCase {
    @MainActor func testFilesOpenWithFolikTextPreservesAnOpenDraft() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let files = XCUIApplication(bundleIdentifier: "com.apple.DocumentsApp")
        app.terminate()
        files.launch()
        try openInFolikText("Folik-Interop-QA, txt", from: files)
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertEqual(editor.value as? String, "Plain inbound source 🌱\n")
        editor.tap()
        editor.typeText("Keep this draft. ")
        let draft = try XCTUnwrap(editor.value as? String)
        XCTAssertTrue(draft.contains("Keep this draft."))

        files.activate()
        try openInFolikText("Folik-Interop-QA, md", from: files)
        let confirm = app.alerts["Open Another File?"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), app.debugDescription)
        confirm.buttons["Keep Editing"].tap()
        XCTAssertEqual(editor.value as? String, draft)

        files.activate()
        try openInFolikText("Folik-Interop-QA, md", from: files)
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), app.debugDescription)
        confirm.buttons["Keep Draft and Open"].tap()
        let opened = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "# Markdown inbound source 🌱\n"), object: editor)
        XCTAssertEqual(XCTWaiter.wait(for: [opened], timeout: 10), .completed, app.debugDescription)
        app.buttons["document.close"].tap()
        let recovered = app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", "library.recover", "Folik-Interop-QA.txt")).firstMatch
        XCTAssertTrue(recovered.waitForExistence(timeout: 8), app.debugDescription)
        recovered.tap()
        XCTAssertEqual(editor.value as? String, draft)
        app.buttons["document.close"].tap()
        app.buttons["Discard Draft"].tap()
    }

    @MainActor private func openInFolikText(_ filename: String, from files: XCUIApplication) throws {
        let cell = files.cells[filename]
        if !cell.isHittable {
            if let browse = files.buttons.matching(identifier: "Browse").allElementsBoundByIndex.first(where: \.isHittable) {
                browse.tap()
            }
            if !cell.isHittable {
                let locations = files.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", ["On My iPad", "On My iPhone"]))
                func local() -> XCUIElement? { locations.allElementsBoundByIndex.first(where: \.isHittable) }
                if local() == nil, files.buttons["ToggleSideBar"].isHittable { files.buttons["ToggleSideBar"].tap() }
                try XCTUnwrap(local(), files.debugDescription).tap()
            }
        }
        XCTAssertTrue(cell.wait(for: \.isHittable, toEqual: true, timeout: 8), files.debugDescription)
        cell.press(forDuration: 1)
        let openWith = files.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Open With")).firstMatch
        XCTAssertTrue(openWith.waitForExistence(timeout: 6), files.debugDescription)
        openWith.tap()
        let folik = files.buttons.matching(NSPredicate(format: "label IN %@", ["FolikText", "Open in FolikText"])).firstMatch
        XCTAssertTrue(folik.wait(for: \.isHittable, toEqual: true, timeout: 6), files.debugDescription)
        folik.tap()
    }

    @MainActor func testShareFilePresentsNativeActivitiesWithoutSavingDraft() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-open-local-fixture", "-qa-draft-namespace", UUID().uuidString]
        app.launch()
        let fixture = app.buttons["qa.localFixture"]
        XCTAssertTrue(fixture.waitForExistence(timeout: 8))
        fixture.tap()
        let editor = app.textViews["document.editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 8))
        let share = app.buttons["document.share"]
        guard share.waitForExistence(timeout: 4) else { return XCTFail("Share File is missing") }
        let container = try appContainer()
        let originalURL = container.appending(path: "Documents/RoundTrip-Folik.md")
        let original = try Data(contentsOf: originalURL)
        share.tap()
        try verifyAndDismissShare(in: app) { XCTAssertEqual(try self.stagedBytes(in: container), original) }
        editor.tap()
        editor.typeText("Share this draft. ")
        let draft = try XCTUnwrap(editor.value as? String)
        XCTAssertTrue(draft.contains("Share this draft."))
        share.tap()
        try verifyAndDismissShare(in: app) {
            XCTAssertEqual(try self.stagedBytes(in: container), Data(draft.replacingOccurrences(of: "\n", with: "\r\n").utf8))
        }
        XCTAssertEqual(editor.value as? String, draft)
        XCTAssertTrue(app.staticTexts["Unsaved changes"].exists)
        XCTAssertEqual(try Data(contentsOf: originalURL), original)
    }

    private func appContainer() throws -> URL {
        #if targetEnvironment(simulator)
        let siblings = URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent()
        let folders = try FileManager.default.contentsOfDirectory(at: siblings, includingPropertiesForKeys: nil)
        return try XCTUnwrap(folders.first { folder in
            let metadata = folder.appending(component: ".com.apple.mobile_container_manager.metadata.plist")
            guard let bytes = try? Data(contentsOf: metadata),
                  let plist = try? PropertyListSerialization.propertyList(from: bytes, format: nil) as? [String: Any]
            else { return false }
            return plist["MCMMetadataIdentifier"] as? String == "com.x3nllc.FolikText"
        })
        #else
        throw XCTSkip("Reading the staged bytes requires a disposable simulator.")
        #endif
    }

    private func stagedBytes(in container: URL) throws -> Data {
        let folders = try FileManager.default.contentsOfDirectory(at: container.appending(component: "tmp"), includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("FolikText-Share-") }
        XCTAssertEqual(folders.count, 1, "Expected one private snapshot while sharing")
        return try Data(contentsOf: XCTUnwrap(folders.first).appending(component: "RoundTrip-Folik.md"))
    }

    @MainActor private func verifyAndDismissShare(in app: XCUIApplication, verify: () throws -> Void) throws {
        let saveToFiles = app.descendants(matching: .any).matching(identifier: "Save to Files").firstMatch
        XCTAssertTrue(saveToFiles.waitForExistence(timeout: 10), app.debugDescription)
        try verify()
        let close = app.buttons.matching(NSPredicate(format: "label == %@ OR label == %@", "Close", "Cancel"))
            .allElementsBoundByIndex.first(where: \.isHittable)
        try XCTUnwrap(close, app.debugDescription).tap()
        XCTAssertTrue(saveToFiles.waitForNonExistence(timeout: 5))
    }
}
