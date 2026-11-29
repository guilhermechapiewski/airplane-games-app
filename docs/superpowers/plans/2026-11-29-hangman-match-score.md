# Hangman Match Score Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Running Player 1 / Player 2 score in Hangman Pass & Play.
**Architecture:** `Hangman.Match` value type in GameLogic; HangmanModel owns an optional match saved under its own key; a scoreboard view in the Hangman screen.
**Tech Stack:** Swift, SwiftUI, Swift Testing, XCTest UI tests.
**Spec:** `docs/superpowers/specs/2026-11-29-hangman-match-score-design.md`

## Global Constraints
- Rule (a): guesser +1 on solve, setter +1 on loss; roles swap after each finished round; Player 1 sets first.
- New match (0–0) on menu Pass & Play or any vs. computer game; "New Word" continues.
- Zero warnings; logic tests via `tools/test.sh unit`.

## Review Focus
1. A round finished, app quit before "New Word", relaunch: the score and whose turn to set survive — Task 2 UI test.
2. A round can't score twice (finish() runs once per round; reopening results doesn't rescore) — Task 1 test of idempotence via round id.
3. Abandoning a round mid-guess (menu Pass & Play) scores nothing and resets to 0–0 — Task 2.
4. VoiceOver reads each card ("Player 1, 2 points, guessing") — Task 2 audit.
5. Small iPhone, largest text: scoreboard doesn't push the keyboard off screen — Task 2 visual check.

---

### Task 1: `Hangman.Match`
**Files:** create `Packages/GameLogic/Sources/GameLogic/Hangman/HangmanMatch.swift`; test `Packages/GameLogic/Tests/GameLogicTests/HangmanTests.swift`
**Produces:** `public struct Hangman.Match: Codable, Equatable, Sendable { public enum Player: Int, Codable, CaseIterable { case one = 1, two }; public private(set) var points: [Int] /* index 0 = one */; public private(set) var setter: Player; public var guesser: Player; public private(set) var rounds: Int; public init(); public func points(_ p: Player) -> Int; public mutating func finishRound(guesserWon: Bool) }`.
- [ ] Tests: new match 0–0, setter .one, guesser .two; solve → guesser +1 and roles swap; loss → setter +1 and roles swap; three rounds alternate setters; Codable round trip.
- [ ] RED → implement → GREEN → commit.

### Task 2: Model, scoreboard, copy, result
**Files:** `AirplaneModeGames/Games/Hangman/HangmanModel.swift`, `HangmanView.swift`, `HangmanPanels.swift` (secret card title), new `AirplaneModeGames/Games/Hangman/HangmanScoreboard.swift`; test `AirplaneModeGamesUITests/HangmanUITests.swift`
- Model: `private(set) var match: Logic.Match?`; saved under key `"\(game.saveKey).match"` via GameStore; `newFriendGame()` gains `continuing: Bool = false` — menu path starts `Logic.Match()`, `playAgain()` continues; computer games clear it; `finish()` calls `match?.finishRound(guesserWon:)` once and saves it.
- Scoreboard: two cards like Dots (`score.one`/`score.two` ids, value "N points, guessing|setting"); shown when `mode == .friend` above the secret/handoff/playing content.
- Copy: secret card title "Player N, choose a secret"; handoff "Pass the phone to Player M — they tap Start when ready."; result details add ("Player 1", n), ("Player 2", m) in friend mode.
- How to Play: one line on match scoring.
- [ ] UI test `testPassAndPlayKeepsAMatchScore`: round 1 P1 sets "ice-cream", P2 solves → score.two "1 point"; New Word → secret title says Player 2; relaunch keeps the score; menu Pass & Play resets to 0–0.
- [ ] RED → implement → GREEN (all Hangman UI tests) → screenshots (small iPhone, largest text) → commit.

### Task 3: Release notes
- [ ] What's New "• Hangman's Pass & Play keeps a running score between two players."; check_listing; README Hangman row; commit; push main.
