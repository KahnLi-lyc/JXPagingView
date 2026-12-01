import XCTest

@MainActor
final class TabBarUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }

    func testTapSwipeAndReturnAcrossThreeLists() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Requires the iOS 26 tab bar") }
        let app = XCUIApplication()
        app.launchArguments = ["--manual"]
        app.launch()
        app.buttons["demo.page.1"].firstMatch.tap()
        showLastRow(1, in: app)
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.84, dy: 0.52))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.14, dy: 0.52))
        start.press(forDuration: 0.05, thenDragTo: end)
        showLastRow(2, in: app, checkRowAccessibility: false)
        let swipeScreenshot = XCTAttachment(screenshot: app.screenshot())
        swipeScreenshot.name = "Page 3 ends above the native tab bar after swiping"
        swipeScreenshot.lifetime = .keepAlways
        add(swipeScreenshot)
        app.buttons["demo.page.1"].firstMatch.tap()
        showLastRow(1, in: app)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Page 2 ends above the native tab bar"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testRefreshScrollContainerShowsLastRowAfterTabBarReturns() throws {
        guard #available(iOS 26.0, *) else { throw XCTSkip("Requires the iOS 26 tab bar") }
        let app = XCUIApplication()
        app.launchArguments = ["--scroll", "--refresh"]
        app.launch()
        app.buttons["demo.page.2"].firstMatch.tap()
        showLastRow(2, in: app)
        app.navigationBars.buttons["demo.bar"].tap()
        XCTAssertTrue(app.tabBars.firstMatch.waitForNonExistence(timeout: 5))
        app.navigationBars.buttons["demo.bar"].tap()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 5))
        showLastRow(2, in: app)
    }

    private func showLastRow(_ index: Int, in app: XCUIApplication, checkRowAccessibility: Bool = true) {
        let bottom = app.navigationBars.buttons["Bottom"]
        bottom.tap()
        let expected = "Page \(index + 1), last row fully visible above tab bar"
        let actual = bottom.value as? String
        if actual != expected {
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        XCTAssertEqual(actual, expected)
        // UIKit's AX snapshot can retain the offscreen controller page after a swipe.
        guard checkRowAccessibility else { return }
        let row = app.cells["demo.row.\(index).31"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.isHittable)
        XCTAssertLessThanOrEqual(row.frame.maxY, app.tabBars.firstMatch.frame.minY + 1)
    }
}
