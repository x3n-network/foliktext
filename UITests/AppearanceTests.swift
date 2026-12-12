import XCTest

final class AppearanceTests: XCTestCase {
    @MainActor func testAppearanceChangesAndPersistsAcrossLaunches() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        func openSettings() {
            let settings = app.buttons["library.settings"]
            XCTAssertTrue(settings.waitForExistence(timeout: 6))
            settings.tap()
            XCTAssertTrue(app.segmentedControls["settings.appearance"].waitForExistence(timeout: 6))
        }
        func capture(_ name: String) {
            let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            image.name = name
            image.lifetime = .keepAlways
            add(image)
        }
        func backgroundIsDark() -> Bool {
            let image = XCUIScreen.main.screenshot().image.cgImage!
            let sample = image.cropping(to: CGRect(x: image.width / 2, y: image.height * 14 / 100, width: 1, height: 1))!
            var pixel: [UInt8] = [0, 0, 0, 0]
            pixel.withUnsafeMutableBytes { bytes in
                let context = CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                                        bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            }
            return pixel[0] < 100
        }
        func waitForTheme(dark: Bool) {
            let predicate = NSPredicate { _, _ in backgroundIsDark() == dark }
            wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 6)
        }
        let options = app.segmentedControls["settings.appearance"]
        openSettings()
        options.buttons["System"].tap()
        XCTAssertTrue(options.buttons["System"].isSelected)
        app.terminate()
        app.launch()
        openSettings()
        let systemIsDark = backgroundIsDark()
        options.buttons["Light"].tap()
        XCTAssertTrue(options.buttons["Light"].isSelected)
        waitForTheme(dark: false)
        capture("appearance-light")
        options.buttons["Dark"].tap()
        XCTAssertTrue(options.buttons["Dark"].isSelected)
        waitForTheme(dark: true)
        capture("appearance-dark")

        app.terminate()
        app.launch()
        capture("appearance-dark-relaunch-files")
        openSettings()
        XCTAssertTrue(options.buttons["Dark"].isSelected)
        options.buttons["System"].tap()
        XCTAssertTrue(options.buttons["System"].isSelected)
        waitForTheme(dark: systemIsDark)
        capture("appearance-system")
    }
}
