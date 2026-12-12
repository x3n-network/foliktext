import XCTest
#if targetEnvironment(simulator)
import StoreKitTest
#endif

final class TipJarTests: XCTestCase {
    @MainActor func testOptionalTipCompletesWithLocalStoreKit() throws {
        #if targetEnvironment(simulator)
        continueAfterFailure = false
        let config = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "FolikText", withExtension: "storekit"))
        let store = try SKTestSession(contentsOf: config)
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        defer { store.clearTransactions(); store.resetToDefaultState() }
        let app = XCUIApplication()
        app.launch()
        app.buttons["library.settings"].tap()
        let small = app.buttons["com.x3nllc.FolikText.tip.small"]
        for _ in 0..<3 where !small.isHittable { app.swipeUp() }
        XCTAssertTrue(small.wait(for: \.isHittable, toEqual: true, timeout: 12), app.debugDescription)
        XCTAssertTrue(app.buttons["com.x3nllc.FolikText.tip.medium"].exists)
        XCTAssertTrue(app.buttons["com.x3nllc.FolikText.tip.large"].exists)
        let review = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        review.name = "Support FolikText StoreKit catalog"
        review.lifetime = .keepAlways
        add(review)
        small.tap()
        let notice = app.staticTexts["tips.notice"]
        XCTAssertTrue(notice.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertEqual(notice.label, "Thank you for supporting FolikText!")
        let celebration = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        celebration.name = "Support FolikText celebration"
        celebration.lifetime = .keepAlways
        add(celebration)
        XCTAssertEqual(store.allTransactions().map(\.productIdentifier), ["com.x3nllc.FolikText.tip.small"])
        app.buttons["tips.done"].tap()
        XCTAssertTrue(small.waitForExistence(timeout: 6))
        for size in ["medium", "large"] {
            let id = "com.x3nllc.FolikText.tip." + size
            let button = app.buttons[id]
            XCTAssertTrue(button.wait(for: \.isHittable, toEqual: true, timeout: 6))
            button.tap()
            XCTAssertTrue(notice.waitForExistence(timeout: 12))
            XCTAssertTrue(store.allTransactions().contains { $0.productIdentifier == id })
            app.buttons["tips.done"].tap()
            XCTAssertTrue(notice.waitForNonExistence(timeout: 6))
        }
        XCTAssertEqual(store.allTransactions().count, 3)
        #else
        throw XCTSkip("This test uses a local simulator StoreKit configuration, not the live store.")
        #endif
    }
}
