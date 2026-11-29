import XCTest

@MainActor
final class HangmanUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-openGame", "hangman"]
        app.launch()
        return app
    }

    func testGuessLetterDisablesKey() {
        let app = launch()
        XCTAssertTrue(app.descendants(matching: .any)["phrase"].waitForExistence(timeout: 5))
        let key = app.buttons["key.e"]
        XCTAssertTrue(key.isEnabled)
        key.tap()
        XCTAssertFalse(key.isEnabled)
        XCTAssertFalse((key.value as? String ?? "").isEmpty, "a guessed key reports whether it was a hit")
    }

    func testHintSuggestsALetterWithoutCostingABalloon() {
        let app = launch()
        let hint = app.buttons["hangmanHint"]
        XCTAssertTrue(hint.waitForExistence(timeout: 5))
        hint.tap()
        let card = app.descendants(matching: .any)["hintCard"]
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        let text = app.staticTexts["hintExplanation"].label
        XCTAssertTrue(text.contains("still fit") || text.contains("Only one word"), text)
        let guessButton = app.buttons["hintShowAnswer"]
        XCTAssertTrue(guessButton.label.hasPrefix("Guess "), guessButton.label)
        let letter = guessButton.label.dropFirst(6).lowercased()
        XCTAssertEqual(app.descendants(matching: .any)["lives"].label, "6 of 6 balloons left")
        XCTAssertEqual(hint.value as? String, "1 used")
        guessButton.tap()
        XCTAssertFalse(card.exists)
        XCTAssertFalse(app.buttons["key.\(letter)"].isEnabled, "the suggested letter was guessed")
    }

    private func score(_ app: XCUIApplication, _ player: String) -> String {
        app.descendants(matching: .any)["score.\(player)"].value as? String ?? ""
    }

    private func startPassAndPlay(_ app: XCUIApplication) {
        app.buttons["gameMenu"].tap()
        app.buttons["New Game"].tap()
        app.buttons["Pass & Play"].tap()
    }

    private func setAndSolve(_ app: XCUIApplication, _ phrase: String) {
        let field = app.secureTextFields["secretField"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText(phrase)
        app.buttons["lockSecret"].tap()
        XCTAssertTrue(app.buttons["startGuessing"].waitForExistence(timeout: 3))
        app.buttons["startGuessing"].tap()
        for ch in Set(phrase.filter(\.isLetter)) { app.buttons["key.\(ch)"].tap() }
        XCTAssertTrue(app.buttons["playAgain"].waitForExistence(timeout: 5))
    }

    func testPassAndPlayKeepsAMatchScore() {
        var app = launch()
        XCTAssertTrue(app.buttons["gameMenu"].waitForExistence(timeout: 5))
        startPassAndPlay(app)
        XCTAssertTrue(app.staticTexts["secretTitle"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["secretTitle"].label, "Player 1, choose a secret")
        // Whoever holds the phone is the active card: the setter while choosing the word...
        XCTAssertEqual(score(app, "one"), "0 points, choosing a word, active")
        XCTAssertEqual(score(app, "two"), "0 points, waiting")
        let field = app.secureTextFields["secretField"]
        field.tap()
        field.typeText("ice-cream")
        app.buttons["lockSecret"].tap()
        // ...then the guesser, once the phone is passed.
        XCTAssertTrue(app.buttons["startGuessing"].waitForExistence(timeout: 3))
        XCTAssertEqual(score(app, "one"), "0 points, word chosen")
        XCTAssertEqual(score(app, "two"), "0 points, your turn, active")
        app.buttons["startGuessing"].tap()
        XCTAssertEqual(score(app, "one"), "0 points, watching")
        XCTAssertEqual(score(app, "two"), "0 points, guessing, active")
        for ch in Set("icecream") { app.buttons["key.\(ch)"].tap() }
        XCTAssertTrue(app.buttons["playAgain"].waitForExistence(timeout: 5))

        // Player 2 solved Player 1's word: a point for Player 2, once.
        XCTAssertEqual(score(app, "two"), "1 point, sets next")
        XCTAssertEqual(score(app, "one"), "0 points, guesses next")
        app.buttons["View Board"].tap()
        XCTAssertTrue(app.buttons["playAgain"].waitForNonExistence(timeout: 3))
        let results = app.buttons["Results"]
        XCTAssertTrue(results.waitForExistence(timeout: 3) && results.isHittable)
        results.tap()
        XCTAssertTrue(app.buttons["playAgain"].waitForExistence(timeout: 3))
        app.buttons["playAgain"].tap()
        XCTAssertTrue(app.staticTexts["secretTitle"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["secretTitle"].label, "Player 2, choose a secret")
        XCTAssertEqual(score(app, "one"), "0 points, waiting")
        XCTAssertEqual(score(app, "two"), "1 point, choosing a word, active")

        // Player 1 solves Player 2's word: 1–1. Quitting on the result card keeps the match: it
        // comes back on the finished round, and New Word is Player 1's turn to set.
        setAndSolve(app, "kite")
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-openGame", "hangman"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["score.one"].waitForExistence(timeout: 5))
        XCTAssertEqual(score(app, "one"), "1 point, sets next")
        XCTAssertEqual(score(app, "two"), "1 point, guesses next")
        app.buttons["New Word"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["secretTitle"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["secretTitle"].label, "Player 1, choose a secret")

        // Pass & Play from the menu starts a new match.
        startPassAndPlay(app)
        XCTAssertTrue(app.staticTexts["secretTitle"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["secretTitle"].label, "Player 1, choose a secret")
        XCTAssertEqual(score(app, "two"), "0 points, waiting")
    }

    /// A match between rounds is a game in progress: the home screen lists it, and discarding it
    /// erases the score too.
    func testDiscardingAMatchErasesTheScore() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
        let card = app.buttons["game.hangman"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.tap()
        XCTAssertTrue(app.buttons["gameMenu"].waitForExistence(timeout: 5))
        startPassAndPlay(app)
        setAndSolve(app, "ice-cream")
        app.buttons["View Board"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let chip = app.buttons["Resume Hangman"]
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "a match between rounds is in progress")
        chip.press(forDuration: 1.2)
        app.buttons["Discard Game"].firstMatch.tap()
        app.buttons["confirmDiscard"].firstMatch.tap()
        XCTAssertTrue(chip.waitForNonExistence(timeout: 3))

        card.tap()
        XCTAssertTrue(app.buttons["gameMenu"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["key.a"].waitForExistence(timeout: 5), "a fresh game vs. the computer")
        XCTAssertFalse(app.descendants(matching: .any)["score.one"].exists, "no match score left behind")
    }

    func testPassAndPlaySolve() {
        let app = launch()
        XCTAssertTrue(app.buttons["gameMenu"].waitForExistence(timeout: 5))
        app.buttons["gameMenu"].tap()
        app.buttons["New Game"].tap()
        app.buttons["Pass & Play"].tap()
        let field = app.secureTextFields["secretField"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("ice-cream")
        app.buttons["lockSecret"].tap()
        XCTAssertTrue(app.buttons["startGuessing"].waitForExistence(timeout: 3))
        app.buttons["startGuessing"].tap()
        // The guesser can ask for a hint: it can't see the phrase, so it uses English letter frequency.
        app.buttons["hangmanHint"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["hintCard"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["hintExplanation"].label.contains("most common letter in English"))
        XCTAssertEqual(app.buttons["hintShowAnswer"].label, "Guess E")
        app.buttons["hintClose"].tap()
        for ch in "icream" { app.buttons["key.\(ch)"].tap() }
        XCTAssertTrue(app.buttons["playAgain"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.descendants(matching: .any)["lives"].label, "6 of 6 balloons left")
    }
}
