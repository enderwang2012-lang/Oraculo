import XCTest

final class ScreenshotShareUITests: XCTestCase {
    func testSingleFingerDownSwipeKeepsTheMainPageAndLocationControlUsable() {
        let app = XCUIApplication()
        app.launch()
        let phrase = app.staticTexts.matching(identifier: "current-oracle-phrase").firstMatch
        XCTAssertTrue(phrase.waitForExistence(timeout: 5))
        app.swipeDown()
        XCTAssertFalse(app.images["screenshot-share-card"].exists)
        XCTAssertTrue(app.buttons["换一句"].exists)
        XCTAssertTrue(app.buttons["开启位置情境"].isHittable || app.buttons["关闭位置情境"].isHittable)
    }

    func testCloseReturnsToOriginalPageAndSaveButtonHasNoVisibleLabel() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--preview-screenshot-share"]
        app.launch()

        let card = app.images["screenshot-share-card"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        let save = app.buttons["save-screenshot-share-card"]
        let close = app.buttons["close-screenshot-share-card"]
        XCTAssertTrue(save.exists)
        XCTAssertTrue(close.exists)
        XCTAssertLessThan(card.frame.maxY, save.frame.minY)
        XCTAssertLessThan(save.frame.maxY, close.frame.minY)
        XCTAssertEqual(card.frame.width / card.frame.height, 0.75, accuracy: 0.01)
        XCTAssertFalse(app.staticTexts["保存图片"].exists)

        let originalPhrase = card.label.components(separatedBy: "，").first ?? ""
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "screenshot-share-refined-preview"
        attachment.lifetime = .keepAlways
        add(attachment)

        close.tap()
        let phrase = app.staticTexts.matching(identifier: "current-oracle-phrase").firstMatch
        XCTAssertTrue(phrase.waitForExistence(timeout: 3))
        XCTAssertTrue(phrase.label.contains(originalPhrase), phrase.label)
        XCTAssertFalse(card.exists)
        XCTAssertFalse(save.exists)
        XCTAssertTrue(app.buttons["换一句"].exists)
    }

    func testSaveButtonShowsSavedState() {
        let app = XCUIApplication()
        app.launchArguments = ["--preview-screenshot-share"]
        app.launch()
        let save = app.buttons["save-screenshot-share-card"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))

        addUIInterruptionMonitor(withDescription: "Photo library add permission") { alert in
            let allow = alert.buttons.matching(NSPredicate(
                format: "(label CONTAINS[c] 'allow' OR label CONTAINS '允许') AND NOT (label CONTAINS[c] 'don' OR label CONTAINS '不允许')"
            )).firstMatch
            guard allow.exists else { return false }
            allow.tap()
            return true
        }
        save.tap()
        // A system-owned permission alert also needs an interaction to invoke the monitor.
        app.tap()
        let saved = NSPredicate(format: "label == %@", "已保存")
        expectation(for: saved, evaluatedWith: save)
        waitForExpectations(timeout: 5)
        XCTAssertFalse(save.isEnabled)
        XCTAssertTrue(app.buttons["close-screenshot-share-card"].isEnabled)
    }

    func testSunburstPreviewAliasUsesTheNormalSaveAndCloseFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["--preview-sunburst-share"]
        app.launch()

        let card = app.images["screenshot-share-card"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        let save = app.buttons["save-screenshot-share-card"]
        let close = app.buttons["close-screenshot-share-card"]
        XCTAssertTrue(save.exists)
        XCTAssertTrue(close.exists)
        XCTAssertLessThan(card.frame.maxY, save.frame.minY)
        XCTAssertEqual(card.frame.width / card.frame.height, 0.75, accuracy: 0.01)

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "screenshot-share-sunburst-preview-iphone"
        attachment.lifetime = .keepAlways
        add(attachment)
        close.tap()
        XCTAssertTrue(app.buttons["换一句"].waitForExistence(timeout: 3))
        XCTAssertFalse(card.exists)
    }
}
