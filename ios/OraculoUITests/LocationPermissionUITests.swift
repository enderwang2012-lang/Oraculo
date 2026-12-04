import XCTest

final class LocationPermissionUITests: XCTestCase {
    func testDecliningSystemPermissionReturnsToMainPageAndSettingsRequiresAnotherTap() {
        let app = launchWithUndeterminedLocationPermission()
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCTAssertFalse(system.alerts.firstMatch.exists)

        app.buttons["开启位置情境"].tap()
        let permission = system.alerts.firstMatch
        guard permission.waitForExistence(timeout: 5) else {
            XCTFail("Tapping the location control must open the system permission request directly.")
            return
        }
        XCTAssertFalse(app.alerts["开启位置情境？"].exists)
        let deny = permission.buttons.matching(NSPredicate(
            format: "label CONTAINS[c] 'don' OR label == '不允许'"
        )).firstMatch
        XCTAssertTrue(deny.exists)
        deny.tap()

        XCTAssertTrue(app.buttons["开启位置情境"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.alerts["位置权限已关闭"].waitForExistence(timeout: 1))
        XCTAssertTrue(app.buttons["换一句"].isHittable)

        app.buttons["开启位置情境"].tap()
        let settings = app.alerts["位置权限已关闭"]
        XCTAssertTrue(settings.waitForExistence(timeout: 3))
        XCTAssertTrue(settings.buttons["前往设置"].exists)
        settings.buttons["暂不"].tap()
        XCTAssertTrue(app.buttons["换一句"].isHittable)
        XCTAssertFalse(system.alerts.firstMatch.exists)
    }

    func testAllowingSystemPermissionEnablesLocationAndCanBeTurnedOff() {
        let app = launchWithUndeterminedLocationPermission()
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.buttons["开启位置情境"].tap()
        let permission = system.alerts.firstMatch
        guard permission.waitForExistence(timeout: 5) else {
            XCTFail("Tapping the location control must open the system permission request directly.")
            return
        }
        let allow = permission.buttons.matching(NSPredicate(
            format: "label CONTAINS[c] 'while using' OR label CONTAINS '使用App时' OR label CONTAINS '使用 App 时'"
        )).firstMatch
        XCTAssertTrue(allow.exists)
        allow.tap()

        let disable = app.buttons["关闭位置情境"]
        XCTAssertTrue(disable.waitForExistence(timeout: 5))
        disable.tap()
        XCTAssertTrue(app.buttons["开启位置情境"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["换一句"].isHittable)
    }

    private func launchWithUndeterminedLocationPermission() -> XCUIApplication {
        let app = XCUIApplication()
        app.terminate()
        app.resetAuthorizationStatus(for: .location)
        app.launch()
        XCTAssertTrue(app.buttons["开启位置情境"].waitForExistence(timeout: 5))
        return app
    }
}
