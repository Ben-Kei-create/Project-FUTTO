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
        attachScreenshot("map-" + scenario)
        XCTAssertTrue(entry.isHittable)
        entry.tap()

        let start = app.buttons["practice.start." + scenario]
        // The third practice may initially be outside the visible list.
        for _ in 0..<4 {
            if start.exists && start.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        XCTAssertTrue(start.isHittable)
        attachScreenshot("selection-" + scenario)
        start.tap()

        XCTAssertTrue(app.staticTexts["simulation.practiceBanner"].waitForExistence(timeout: 20))
        if scenario == "distribution" {
            let display = app.buttons["simulation.display"]
            XCTAssertTrue(display.waitForExistence(timeout: 10))
            display.tap()
            XCTAssertTrue(app.staticTexts["display.fixedCount"].waitForExistence(timeout: 10))
            let grid = app.buttons["display.grid"]
            XCTAssertTrue(grid.waitForExistence(timeout: 10))
            XCTAssertEqual(grid.value as? String, "OFF")
            tapVisible(grid, in: app)
            assertGridValue("ON", element: grid)
            attachScreenshot("observation-display-settings-on")
            app.buttons["display.done"].tap()
            let status = app.staticTexts["simulation.gridStatus"]
            XCTAssertTrue(status.waitForExistence(timeout: 10))
            attachScreenshot("simulation-grid-on")
            // Reopen the real settings to verify the state persisted in this experiment.
            tapVisible(display, in: app)
            assertGridValue("ON", element: grid)
            tapVisible(grid, in: app)
            assertGridValue("OFF", element: grid)
            app.buttons["display.done"].tap()
            let hidden = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: status)
            XCTAssertEqual(XCTWaiter.wait(for: [hidden], timeout: 10), .completed)
        }
        if scenario == "phase" { verifyPlasmaSchematic(app) }
        attachScreenshot("simulation-" + scenario)
        let guide = app.buttons["simulation.guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: 10))
        XCTAssertTrue(guide.isHittable)
        guide.tap()
        XCTAssertTrue(app.staticTexts["guide." + scenario].waitForExistence(timeout: 15))
        attachScreenshot("guide-" + scenario)
        if scenario == "speed" { verifySpeedObservationSequence(app) }
        let close = app.buttons["guide.close"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        close.tap()

        let finish = app.buttons["simulation.finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 15))
        finish.tap()
        XCTAssertTrue(app.staticTexts["result.practiceBanner"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["result.nextStage"].exists)
        XCTAssertFalse(app.staticTexts["result.saved"].exists)

        attachScreenshot("result-" + scenario)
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

    private func verifyPlasmaSchematic(_ app: XCUIApplication) {
        tapVisible(app.buttons["simulation.phaseLesson"], in: app)
        let heading = app.staticTexts["phase.plasma.heading"]
        XCTAssertTrue(heading.waitForExistence(timeout: 15))
        for _ in 0..<3 {
            if heading.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(heading.isHittable)
        attachScreenshot("plasma-schematic-heading")
        let balance = app.staticTexts["phase.plasma.balance"]
        for _ in 0..<4 {
            if balance.exists && balance.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(balance.waitForExistence(timeout: 10))
        XCTAssertTrue(balance.isHittable)
        XCTAssertTrue(balance.label.contains("+4 − 4 = 0"))
        attachScreenshot("plasma-charge-schematic")
        let wrong = app.buttons["phase.quiz.choice.0.0"]
        tapVisible(wrong, in: app)
        let feedback = app.staticTexts["phase.quiz.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 10))
        XCTAssertTrue(feedback.label.contains("静止とは限りません"))
        attachScreenshot("phase-answer-feedback")
        tapVisible(app.buttons["phase.quiz.next"], in: app)
        XCTAssertTrue(app.buttons["phase.quiz.choice.1.0"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["phase.quiz.progress"].label, "問題 2 / 8")
        tapVisible(app.buttons["phase.lesson.close"], in: app)
    }

    private func verifySpeedObservationSequence(_ app: XCUIApplication) {
        let prediction = app.buttons["speed.predict.quadruple"]
        tapVisible(prediction, in: app)
        let lowCapture = app.buttons["speed.capture.low"]
        XCTAssertTrue(lowCapture.waitForExistence(timeout: 10))
        XCTAssertFalse(lowCapture.isEnabled)
        tapVisible(app.buttons["speed.prepare.low"], in: app)

        let guide = app.buttons["simulation.guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: 15))
        tapVisible(guide, in: app)
        XCTAssertTrue(lowCapture.waitForExistence(timeout: 15))
        XCTAssertTrue(lowCapture.isEnabled)
        tapVisible(lowCapture, in: app)
        let highCapture = app.buttons["speed.capture.high"]
        XCTAssertTrue(highCapture.waitForExistence(timeout: 10))
        XCTAssertFalse(highCapture.isEnabled)
        tapVisible(app.buttons["speed.prepare.high"], in: app)

        XCTAssertTrue(guide.waitForExistence(timeout: 15))
        tapVisible(guide, in: app)
        XCTAssertTrue(highCapture.waitForExistence(timeout: 15))
        XCTAssertTrue(highCapture.isEnabled)
        tapVisible(highCapture, in: app)
        XCTAssertTrue(app.staticTexts["speed.comparison"].waitForExistence(timeout: 15))
        attachScreenshot("speed-comparison")
    }

    private func assertGridValue(_ expected: String, element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10))
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 10), .completed,
                       "Expected grid value \(expected), got \(String(describing: element.value))")
    }

    private func tapVisible(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 15))
        for _ in 0..<4 {
            if element.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
        element.tap()
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
