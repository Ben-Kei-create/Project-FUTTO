import XCTest

final class PracticeNavigationTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSpeedGuideOpensAndReturnsWithoutStageUnlock() {
        verifyPractice("speed")
    }

    func testPhaseGuideOpensAndReturnsWithoutStageUnlock() {
        verifyPractice("phase")
    }

    func testDistributionGuideOpensAndReturnsWithoutStageUnlock() {
        verifyPractice("distribution")
    }

    private func verifyPractice(_ scenario: String) {
        let app = XCUIApplication()
        // Skip only onboarding in the test app's argument-domain defaults.
        app.launchArguments += ["-hasSeenTutorial", "YES"]
        app.launch()

        let entry = app.buttons["map.practice"]
        XCTAssertTrue(entry.waitForExistence(timeout: 20))
        entry.tap()

        let start = app.buttons["practice.start." + scenario]
        // The third practice may initially be outside the visible list.
        for _ in 0..<4 {
            if start.exists && start.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        XCTAssertTrue(start.isHittable)
        start.tap()

        XCTAssertTrue(app.staticTexts["simulation.practiceBanner"].waitForExistence(timeout: 20))
        let guide = app.buttons["simulation.guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: 10))
        guide.tap()
        XCTAssertTrue(app.staticTexts["guide." + scenario].waitForExistence(timeout: 15))
        let close = app.buttons["guide.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        close.tap()

        let finish = app.buttons["simulation.finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 15))
        finish.tap()
        XCTAssertTrue(app.staticTexts["result.practiceBanner"].waitForExistence(timeout: 15))

        let back = app.buttons["result.back"]
        for _ in 0..<4 {
            if back.exists && back.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(back.waitForExistence(timeout: 10))
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(entry.waitForExistence(timeout: 15))
    }
}
