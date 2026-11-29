# Dots and Boxes: 7×7 board

**Why:** the user wants one more, larger board size. Approved 2026-11-29.

**Approaches:** 7×7 (picked) vs 8×8. 7×7 has 112 lines, which fits the existing 128-line
bit set; its 49 boxes mean no ties; dot spacing stays about 43 pt on the smallest iPhone.
8×8 needs 144 lines (widening the analysis bit set and solver) and its taps get cramped
(about 38 pt).

**Design:**
- `DotsSetup.sizes` becomes `[3, 4, 6, 7]`; the 7×7 card is labelled "Marathon".
- Hard AI: time the search on 7×7 and re-tune `searchSafeLimit` so a move stays within a
  few hundred milliseconds.
- Setup sheet: the four cards fit the smallest iPhone and large text, or switch to a 2×2 grid.
- Board: check tap accuracy and line rendering on a small iPhone and on iPad.
- Tests: a logic test playing full 7×7 games at every level within a time limit; a UI test
  that starts a 7×7 game.
- Ships in 1.1 build 3 (not uploaded yet); add it to What's New in `appstore/PUBLISHING.md`.

**Non-goals:** non-square boards, 8×8.
