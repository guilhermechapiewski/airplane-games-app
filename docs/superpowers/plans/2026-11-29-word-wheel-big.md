# Word Wheel Big Wheel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** A "Big Wheel" option with 70–150 answers; everything else unchanged.
**Architecture:** Size enum + ranges in GameLogic; model carries the size through generate/save/stats; menu offers both.
**Tech Stack:** Swift, SwiftUI, Swift Testing, XCTest UI tests.
**Spec:** `docs/superpowers/specs/2026-11-29-word-wheel-big-design.md`

## Global Constraints
- Regular ranges unchanged (20…60 answers, 50…300 points); Big 70…150 answers, 250…800 points.
- Regular stats key unchanged (variant nil); Big variant "big".
- Old saves (no size) load as Regular. Zero warnings. Logic tests run with `tools/test.sh unit`.

## Review Focus
1. Resuming a saved Big wheel after relaunch stays Big and records stats under "big" — Task 2 UI test.
2. Old save without a size field still loads — Task 2: `Saved.size` optional, decode defaults to regular.
3. Big wheel generation time stays well under 0.1 s per wheel in release — Task 1 test.
4. A long found-words list (100+) still scrolls in the panel — Task 2 manual check with a screenshot.
5. "New Wheel" after finishing a Big wheel starts another Big wheel — Task 2 UI test.

---

### Task 1: `WordWheel.Size` and sized generation
**Files:** `Packages/GameLogic/Sources/GameLogic/WordWheel/WordWheelGenerator.swift`; test `Packages/GameLogic/Tests/GameLogicTests/WordWheelTests.swift`
**Produces:** `public enum WordWheel.Size: String, Codable, CaseIterable, Sendable { case regular, big }` with `answerRange`, `maxPointsRange`, `title` ("Regular Wheel"/"Big Wheel"); `generate(size: Size = .regular, using:dictionary:)`. Keep `WordWheel.answerRange`/`maxPointsRange` as Regular's values.
- [ ] Tests: `generatedWheelsAreGood` parameterised over `Size.allCases` (checkGenerated uses the size's ranges; >180 distinct of 200 for regular, >150 for big); `generationIsFast(size:)`; `bigWheelsHaveMoreAnswers`: mean answers over 50 seeds big ≥ 2× regular; determinism unchanged for default size.
- [ ] Run RED (`swift test -c release --package-path Packages/GameLogic --filter WordWheel`), implement, GREEN, commit.

### Task 2: Model, menu, saves, stats
**Files:** `AirplaneModeGames/Games/WordWheel/WordWheelModel.swift`, `WordWheelView.swift`, How to Play text in `WordWheelView.swift`; test `AirplaneModeGamesUITests/WordWheelUITests.swift`
**Consumes:** Task 1.
- Model: `private(set) var size: Logic.Size = .regular`; `newGame(_ size: Logic.Size? = nil)` (nil keeps current); `Saved.size: Logic.Size?`; stats `record(game, variant: size.statsVariant, …)` where regular → nil, big → "big"; `bestScore` per variant. DEBUG launch arg `-wordWheelSize big` makes the first generated wheel Big (UI tests).
- View: `newGame:` options from `Size.allCases` (icons `circle` / `circle.circle`... use `"circle.dashed"`/`"plus.circle"` — pick SF Symbols that exist), stats variants "Regular wheels" (key nil) and "Big wheels" (key "big").
- [ ] UI test `testBigWheelFromMenu`: open the menu, choose "Big Wheel", expect the "Words: 0 / N" label with N ≥ 70; relaunch (resume) keeps N.
- [ ] RED, implement, GREEN (all WordWheel UI tests, 1 simulator), screenshot a Big wheel with the found list open, commit.

### Task 3: Release notes
- [ ] What's New: "• Word Wheel has a Big Wheel option, with many more words to find." `python3 tools/check_listing.py`; README Word Wheel row mentions Big wheels. Commit, push main.
