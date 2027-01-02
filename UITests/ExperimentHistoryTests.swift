import XCTest

final class ExperimentHistoryTests: XCTestCase {
    func testEditCancelSaveAndConfirmedDeleteAcrossRelaunch() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-hasSeenTutorial", "YES"]
        app.launchEnvironment["FUTTO_UI_HISTORY_FIXTURE"] = UUID().uuidString
        let older = "10000000-0000-0000-0000-000000000001"
        let newer = "10000000-0000-0000-0000-000000000002"
        app.launch()
        openHistory(app)
        let edit = app.buttons["history.edit." + newer]
        tapVisible(edit, in: app)
        let editor = app.textViews["history.note"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertEqual(editor.value as? String, "Fixture newer")
        editor.tap()
        editor.typeText(" revised")
        attachScreenshot("history-edit")
        app.buttons["history.note.cancel"].tap()
        tapVisible(edit, in: app)
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertEqual(editor.value as? String, "Fixture newer")
        editor.tap()
        editor.typeText(" revised")
        let edited = try XCTUnwrap(editor.value as? String)
        // TextEditor may insert at the start, middle or end depending on tap position.
        // Keep the exact content check, accounting only for the documented trim on save.
        XCTAssertEqual(edited.replacingOccurrences(of: " revised", with: ""), "Fixture newer")
        let expectedSavedNote = edited.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse(expectedSavedNote.isEmpty)
        app.buttons["history.note.save"].tap()

        app.terminate()
        app.launch()
        openHistory(app)
        tapVisible(edit, in: app)
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertEqual(editor.value as? String, expectedSavedNote)
        app.buttons["history.note.cancel"].tap()

        let delete = app.buttons["history.delete." + newer]
        tapVisible(delete, in: app)
        let alert = app.alerts["この記録を削除しますか？"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        attachScreenshot("history-delete-confirmation")
        alert.buttons["キャンセル"].tap()
        tapVisible(delete, in: app)
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons["削除"].tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: delete)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 10), .completed)

        app.terminate()
        app.launch()
        openHistory(app)
        XCTAssertFalse(delete.exists)
        tapVisible(app.buttons["history.edit." + older], in: app)
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertEqual(editor.value as? String, "Fixture older")
        app.buttons["history.note.cancel"].tap()
        attachScreenshot("history-after-delete")
    }

    func testHistoryFiltersAndClearDoNotDeleteRecords() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-hasSeenTutorial", "YES"]
        app.launchEnvironment["FUTTO_UI_HISTORY_FIXTURE"] = UUID().uuidString
        app.launch()
        openHistory(app)
        assertCount("2 / 2件", in: app)
        tapVisible(app.buttons["history.filter.temperature"], in: app)
        XCTAssertTrue(app.navigationBars["終了設定温度"].waitForExistence(timeout: 10))
        attachScreenshot("history-temperature-picker")
        tapVisible(app.buttons["history.filter.cancel"], in: app)
        assertCount("2 / 2件", in: app)
        tapVisible(app.buttons["history.filter.temperature"], in: app)
        tapVisible(app.buttons["history.filter.temperature.from300"], in: app)
        assertCount("1 / 2件", in: app)
        attachScreenshot("history-temperature-filter")
        tapVisible(app.buttons["history.export"], in: app)
        let exportCount = app.staticTexts["history.export.count"]
        XCTAssertTrue(exportCount.waitForExistence(timeout: 10))
        XCTAssertTrue(exportCount.label.contains("1 件"))
        XCTAssertTrue(app.buttons["history.export.csv"].exists)
        XCTAssertTrue(app.buttons["history.export.json"].exists)
        attachScreenshot("history-export-filtered-preview")
        tapVisible(app.buttons["history.export.cancel"], in: app)
        assertCount("1 / 2件", in: app)
        tapVisible(app.buttons["history.filter.date"], in: app)
        XCTAssertTrue(app.navigationBars["日時"].waitForExistence(timeout: 10))
        tapVisible(app.buttons["history.filter.date.last7"], in: app)
        assertCount("0 / 2件", in: app)
        attachScreenshot("history-empty-filter")
        XCTAssertFalse(app.buttons["history.export"].isEnabled)
        tapVisible(app.buttons["history.filter.clear"], in: app)
        assertCount("2 / 2件", in: app)
        app.terminate()
        app.launch()
        openHistory(app)
        assertCount("2 / 2件", in: app)
    }

    func testNormalResultContinuesToNextUnlockedStageAndSavesOnce() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-hasSeenTutorial", "YES"]
        app.launchEnvironment["FUTTO_UI_HISTORY_FIXTURE"] = UUID().uuidString
        app.launch()
        tapVisible(app.buttons["map.stage.2"], in: app)
        let title = app.staticTexts["simulation.stageTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 15))
        XCTAssertTrue(title.label.contains("ステージ 3"))
        tapVisible(app.buttons["simulation.finish"], in: app)
        XCTAssertTrue(app.staticTexts["result.saved"].waitForExistence(timeout: 15))
        let next = app.buttons["result.nextStage"]
        for _ in 0..<4 {
            if next.exists && next.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(next.isHittable)
        attachScreenshot("normal-result-next-stage")
        next.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 15))
        XCTAssertTrue(title.label.contains("ステージ 4"))
        attachScreenshot("normal-next-stage")
        tapVisible(app.buttons["simulation.finish"], in: app)
        XCTAssertTrue(app.staticTexts["result.saved"].waitForExistence(timeout: 15))
        tapVisible(app.buttons["result.back"], in: app)
        openHistory(app)
        assertCount("4 / 4件", in: app)
        app.terminate()
        app.launch()
        openHistory(app)
        assertCount("4 / 4件", in: app)
    }

    func testTutorialPreviewStartsUnscoredClassroomPractice() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-hasSeenTutorial", "YES"]
        app.launchEnvironment["FUTTO_UI_HISTORY_FIXTURE"] = UUID().uuidString
        app.launch()
        tapVisible(app.buttons["map.settings"], in: app)
        tapVisible(app.buttons["settings.tutorial"], in: app)
        let title = app.staticTexts["tutorial.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 15))
        XCTAssertEqual(title.label, "温度を操作する")
        tapVisible(app.buttons["tutorial.next"], in: app)
        XCTAssertEqual(title.label, "変化を比べて考える")
        tapVisible(app.buttons["tutorial.back"], in: app)
        XCTAssertEqual(title.label, "温度を操作する")
        tapVisible(app.buttons["tutorial.next"], in: app)
        tapVisible(app.buttons["tutorial.next"], in: app)
        XCTAssertEqual(title.label, "模型と実物を区別する")
        XCTAssertTrue(app.buttons["tutorial.map"].exists)
        attachScreenshot("tutorial-sample-choice")
        tapVisible(app.buttons["tutorial.sample"], in: app)
        XCTAssertTrue(app.staticTexts["simulation.practiceBanner"].waitForExistence(timeout: 20))
        tapVisible(app.buttons["simulation.guide"], in: app)
        XCTAssertTrue(app.staticTexts["guide.speed"].waitForExistence(timeout: 15))
        attachScreenshot("tutorial-speed-guide")
        tapVisible(app.buttons["guide.close"], in: app)
        tapVisible(app.buttons["simulation.finish"], in: app)
        XCTAssertTrue(app.staticTexts["result.practiceBanner"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["result.saved"].exists)
        XCTAssertFalse(app.buttons["result.nextStage"].exists)
        tapVisible(app.buttons["result.back"], in: app)
        openHistory(app)
        assertCount("2 / 2件", in: app)
    }

    private func assertCount(_ expected: String, in app: XCUIApplication) {
        let count = app.staticTexts["history.filter.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", expected), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 10), .completed)
    }

    private func openHistory(_ app: XCUIApplication) {
        let entry = app.buttons["map.records"]
        XCTAssertTrue(entry.waitForExistence(timeout: 20))
        entry.tap()
        XCTAssertTrue(app.navigationBars["実験記録"].waitForExistence(timeout: 10))
    }

    private func tapVisible(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 10))
        for _ in 0..<3 {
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
