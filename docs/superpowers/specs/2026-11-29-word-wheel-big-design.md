# Word Wheel: Big wheel

**Why:** the user's favourite part of Word Wheel is finding lots of words, and they want the
game to stay simple. Approved 2026-11-29.

**Approaches:** Big wheel (picked) — same game, a letter set with more answers; rejected as too
much new rules/UI: Blitz, Target, evolving wheel, head-to-head, set-a-wheel, answer slots,
definitions, stats screens.

**Design:**
- `WordWheel.Size` (`regular`, `big`) in GameLogic. Regular: 20…60 answers, 50…300 points
  (unchanged). Big: 70…150 answers, 250…800 points (word list has ~3,500 such wheels;
  median 88 answers vs 36 for Regular).
- `generate(size:using:dictionary:)`; Regular stays the default so existing callers and
  seeds are unchanged.
- Menu New Game options: "Regular Wheel" and "Big Wheel" (like Solitaire's Draw 1 / Draw 3).
  The end-of-wheel "New Wheel" button and the home screen's fresh start keep the current size.
- The saved wheel remembers its size (old saves load as Regular).
- Stats: Regular keeps the existing key (no variant) so history is kept; Big uses variant "big".
  Best score shown in the game is per size.
- Rules, scoring, ranks (share of the wheel's points), hints, bonus words: unchanged.
- Ships in 1.1 build 3 with a What's New line; How to Play mentions Big wheels in one line.

**Non-goals:** any other mode; a size label on the play screen.
