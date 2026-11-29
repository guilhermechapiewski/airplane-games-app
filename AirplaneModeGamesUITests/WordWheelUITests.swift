import XCTest

@MainActor
final class WordWheelUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// `-wordWheelScenario fixed`: center A, ring E I N P R T.
    private func launch(_ extra: [String] = ["-wordWheelScenario", "fixed"]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-openGame", "wordWheel"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["letter.center"].waitForExistence(timeout: 10))
        return app
    }

    private func spell(_ word: String, in app: XCUIApplication) {
        for ch in word {
            let id = ch == "a" ? "letter.center" : "letter.\(ch)"
            app.buttons[id].tap()
        }
    }

    func testEnteringWordsShufflingAndFoundList() {
        let app = launch()
        XCTAssertEqual(app.buttons["letter.center"].label, "A, center letter")

        // Missing the center letter: rejected.
        spell("tern", in: app)
        XCTAssertEqual(app.descendants(matching: .any)["currentWord"].value as? String, "T E R N")
        app.buttons["enterWord"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["entryMessage"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.buttons["foundCount"].label, "No words yet")

        // A valid answer.
        spell("paint", in: app)
        app.buttons["enterWord"].tap()
        let found = app.buttons["foundCount"]
        XCTAssertTrue(found.waitForLabel("1 word found", timeout: 3))

        // Delete edits the current word.
        spell("pe", in: app)
        app.buttons["deleteLetter"].tap()
        XCTAssertEqual(app.descendants(matching: .any)["currentWord"].value as? String, "P")
        app.buttons["deleteLetter"].tap()

        // A bonus pangram.
        spell("repaint", in: app)
        app.buttons["enterWord"].tap()
        XCTAssertTrue(found.waitForLabel("2 words found", timeout: 3))

        // Shuffle moves the ring letters.
        let ringIDs = ["e", "i", "n", "p", "r", "t"].map { "letter.\($0)" }
        let before = ringIDs.map { app.buttons[$0].frame.origin }
        app.buttons["shuffle"].tap()
        let moved = NSPredicate { _, _ in ringIDs.map { app.buttons[$0].frame.origin } != before }
        expectation(for: moved, evaluatedWith: nil)
        waitForExpectations(timeout: 3)

        // The expanded list shows both words.
        found.tap()
        XCTAssertTrue(app.descendants(matching: .any)["found.paint"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.descendants(matching: .any)["found.repaint"].value as? String, "pangram, bonus word")
    }

    func testHintGivesProgressiveClues() {
        let app = launch()
        let hint = app.buttons["wordWheelHint"]
        hint.tap()
        let panel = app.descendants(matching: .any)["cluePanel"]
        XCTAssertTrue(panel.waitForExistence(timeout: 3))
        let title = app.staticTexts["clueTitle"]
        XCTAssertTrue(title.label.range(of: #"^An? \d+-letter word starting with [A-Z]$"#, options: .regularExpression) != nil,
                      title.label)
        let pattern = app.descendants(matching: .any)["cluePattern"]
        let blanks = { (pattern.value as? String ?? "").components(separatedBy: "blank").count - 1 }
        let firstBlanks = blanks()
        XCTAssertGreaterThanOrEqual(firstBlanks, 3)
        XCTAssertTrue(app.descendants(matching: .any)["wordsLeftByLength"].label.hasPrefix("Words left by length: "))
        XCTAssertEqual(hint.value as? String, "1 used")

        // Again: the first two letters.
        app.buttons["clueMore"].tap()
        XCTAssertTrue(title.label.range(of: #"starting with [A-Z]{2}$"#, options: .regularExpression) != nil, title.label)
        XCTAssertEqual(blanks(), firstBlanks - 1)
        XCTAssertEqual(hint.value as? String, "2 used")

        // Closing and reopening shows the same clue without counting another hint.
        let shown = title.label
        app.buttons["clueClose"].tap()
        XCTAssertFalse(panel.waitForExistence(timeout: 1))
        hint.tap()
        XCTAssertTrue(panel.waitForExistence(timeout: 3))
        XCTAssertEqual(title.label, shown)
        XCTAssertEqual(hint.value as? String, "2 used")

        // Then the last letter too.
        hint.tap()
        XCTAssertTrue(title.label.contains("and ending in"), title.label)
        XCTAssertEqual(app.buttons["clueMore"].label, "Another Word")
    }

    func testFinishRevealsMissedAnswers() {
        let app = launch()
        spell("paint", in: app)
        app.buttons["enterWord"].tap()
        XCTAssertTrue(app.buttons["foundCount"].waitForLabel("1 word found", timeout: 3))
        app.buttons["finishWheel"].tap()
        app.buttons["Finish and Reveal Answers"].firstMatch.tap()
        XCTAssertTrue(app.buttons["seeAnswers"].waitForExistence(timeout: 3))
        app.buttons["seeAnswers"].tap()
        let missed = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'missed.'"))
        XCTAssertTrue(missed.firstMatch.waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["missed.paint"].exists)
        XCTAssertTrue(app.buttons["newWheel"].exists)
    }

    /// With hints used the result shows four stats; they used to run off the sides of the card.
    func testResultStatsStayOnScreenWithHints() {
        let app = launch(["-wordWheelScenario", "demo"])
        let hint = app.buttons["wordWheelHint"]
        for _ in 0..<3 { hint.tap() }
        app.buttons["finishWheel"].tap()
        app.buttons["Finish and Reveal Answers"].firstMatch.tap()
        XCTAssertTrue(app.buttons["seeAnswers"].waitForExistence(timeout: 3))
        let window = app.windows.firstMatch.frame
        for title in ["POINTS", "WORDS", "BEST", "HINTS"] {
            let stat = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH[c] %@", title)).firstMatch
            XCTAssertTrue(stat.exists, "\(title) is shown")
            XCTAssertTrue(window.contains(stat.frame), "\(title) runs off the screen: \(stat.frame) in \(window)")
        }
        let shot = XCTAttachment(screenshot: app.screenshot()); shot.name = "result"; shot.lifetime = .keepAlways; add(shot)
    }

    /// The wheel's answer count, read from the progress card ("… N of M words found").
    private func answerCount(_ app: XCUIApplication) -> Int {
        let value = app.buttons["wordWheelProgress"].value as? String ?? ""
        guard let tail = value.components(separatedBy: " of ").last, tail.hasSuffix(" words found") else { return 0 }
        return Int(tail.dropLast(" words found".count)) ?? 0
    }

    /// Tells wheels apart: the center letter plus the answer count.
    private func wheelID(_ app: XCUIApplication) -> String {
        let center = app.buttons["letter.center"]
        return "\(center.exists ? center.label : "?") \(answerCount(app))"
    }

    /// Letters on the ring (the center not included).
    private func ringCount(_ app: XCUIApplication) -> Int {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'letter.' AND identifier != 'letter.center'")).count
    }

    /// Waits until a different Big wheel is showing: seven ring letters and at least 80 answers.
    private func waitForNewBigWheel(_ app: XCUIApplication, after before: String) {
        let big = NSPredicate { _, _ in
            self.wheelID(app) != before && self.answerCount(app) >= 80 && self.ringCount(app) == 7
        }
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: big, object: nil)], timeout: 10),
                       .completed, "expected a new Big wheel, have \(wheelID(app))")
    }

    private func startBigWheel(_ app: XCUIApplication) {
        let before = wheelID(app)
        app.buttons["gameMenu"].tap()
        app.buttons["New Game"].tap()
        app.buttons["Big Wheel"].tap()
        waitForNewBigWheel(app, after: before)
    }

    func testBigWheelFromMenuKeepsItsSize() {
        var app = launch()
        startBigWheel(app)
        let count = answerCount(app)
        XCTAssertLessThanOrEqual(count, 150)

        // A clue counts as progress, so the wheel is saved; it comes back Big after a relaunch.
        app.buttons["wordWheelHint"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["cluePanel"].waitForExistence(timeout: 3))
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-openGame", "wordWheel"]
        app.launch()
        XCTAssertTrue(app.buttons["letter.center"].waitForExistence(timeout: 10))
        XCTAssertEqual(answerCount(app), count)

        // Finishing and starting a new wheel from the result keeps the Big size.
        app.buttons["finishWheel"].tap()
        app.buttons["Finish and Reveal Answers"].firstMatch.tap()
        XCTAssertTrue(app.buttons["seeAnswers"].waitForExistence(timeout: 3))
        app.buttons["seeAnswers"].tap()
        XCTAssertTrue(app.buttons["newWheel"].waitForExistence(timeout: 3))
        let finished = wheelID(app)
        app.buttons["newWheel"].tap()
        waitForNewBigWheel(app, after: finished)

        // With no progress there's no save, but the next launch still deals a Big wheel.
        let unplayed = wheelID(app)
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-openGame", "wordWheel"]
        app.launch()
        XCTAssertTrue(app.buttons["letter.center"].waitForExistence(timeout: 10))
        waitForNewBigWheel(app, after: unplayed)
    }

    func testResumesWhereItLeftOff() {
        var app = launch()
        spell("train", in: app)
        app.buttons["enterWord"].tap()
        XCTAssertTrue(app.buttons["foundCount"].waitForLabel("1 word found", timeout: 3))
        app.terminate()
        // Relaunch without -uiTesting so the save is kept.
        app = XCUIApplication()
        app.launchArguments = ["-openGame", "wordWheel"]
        app.launch()
        XCTAssertTrue(app.buttons["foundCount"].waitForLabel("1 word found", timeout: 10))
    }

    /// The shared audit test predates this game; audit its screen here too.
    func testAccessibilityAudit() throws {
        let app = launch(["-wordWheelScenario", "demo"])
        sleep(1)
        try app.performAccessibilityAudit { issue in
            let reviewedByHand: XCUIAccessibilityAuditType = [.contrast, .dynamicType, .textClipped, .hitRegion]
            return reviewedByHand.contains(issue.auditType)
        }
    }
}

private extension XCUIElement {
    func waitForLabel(_ label: String, timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
