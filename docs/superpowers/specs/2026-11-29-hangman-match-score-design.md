# Hangman: match score in Pass & Play

**Why:** two people playing Pass & Play want a running score, kept simply, like Dots and
Boxes. Approved 2026-11-29 (scoring rule (a)).

**Approaches:** (a) picked — the guesser scores 1 for solving, the setter scores 1 if the
balloon pops, so every round scores; (b) only solving scores — rejected by the user.

**Design:**
- `Hangman.Match` (GameLogic): Player 1 / Player 2 points and who sets the next secret.
  Player 1 sets first; roles swap after every finished round.
- A Dots-and-Boxes-style scoreboard (two cards, the guesser highlighted) shows in Pass &
  Play on the secret, handoff and playing screens.
- Copy names the roles: "Player 1, choose a secret", "Pass the phone to Player 2".
- The match is saved on its own (it outlives each round's save) and survives relaunch.
- Choosing Pass & Play from the menu (or a vs. computer game) starts a new match at 0–0;
  "New Word" continues the match. An abandoned round scores nothing.
- The result card shows the match score.
- Stats unchanged (Pass & Play records the guesser's win/loss as today).

**Non-goals:** player names, match length/target, scoring in vs. computer.
