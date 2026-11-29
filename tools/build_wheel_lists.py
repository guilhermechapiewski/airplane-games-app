#!/usr/bin/env python3
"""Builds Word Wheel's wheelAnswers.txt / wheelGuesses.txt (see
Packages/GameLogic/Sources/GameLogic/Resources/WORDLISTS.md).
Usage: build_wheel_lists.py SRC_DIR BLOCKLIST OUT_DIR MAX_DISTINCT
SRC_DIR holds enable1.txt and the unzipped 12dicts-6.0.2 (as SRC_DIR/12dicts/...)."""
import re, sys
from pathlib import Path
src, blockfile, out, maxd = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), int(sys.argv[4])
word = re.compile(r"^[a-z]+$")
EXTRA_BLOCK = set("""abortion barf boob bondage cocaine crotch cripple diarrhea dope fecal floozy genital genitalia
goddamn gonorrhea grope harlot heroin idiot imbecile junkie lewd lynch midget naked nipple nude pee pimp poop puke
rectal rectum tampon teat thong urine vomit wanton""".split())
enable = [w for w in (src / "enable1.txt").read_text().split() if word.match(w)]
def eligible(w): return len(w) >= 4 and "s" not in w and len(set(w)) <= maxd
game = set()
for line in (src / "12dicts/International/3of6game.txt").read_text(encoding="latin-1").splitlines():
    line = line.strip()
    if not line or any(c in line for c in "$^&"): continue
    line = line.replace("+", "").replace("!", "")
    if word.match(line): game.add(line)
esl = {l.strip() for l in (src / "12dicts/American/3esl.txt").read_text(encoding="latin-1").splitlines() if word.match(l.strip())}
block = {l.strip() for l in blockfile.read_text().splitlines() if l.strip()} | EXTRA_BLOCK
def undouble(stem):
    return [stem[:-1]] if len(stem) >= 2 and stem[-1] == stem[-2] and stem[-1] not in "aeiou" else []
def bases(w):
    out = {w}
    for suf in ("ies", "ied", "ier", "iest", "ily"):
        if w.endswith(suf) and len(w) - len(suf) >= 2: out.add(w[: -len(suf)] + "y")
    for suf in ("es", "s", "ed", "d", "ing", "er", "r", "est", "st", "ly", "y"):
        if w.endswith(suf) and len(w) - len(suf) >= 2:
            stem = w[: -len(suf)]
            out.add(stem)
            out.update(undouble(stem))
            if suf in ("ed", "ing", "er", "est"):
                out.add(stem + "e")
    return out
el = [w for w in enable if eligible(w)]
answers = sorted(w for w in el if w in game and bases(w) & esl and not bases(w) & block)
aset = set(answers)
guesses = sorted(w for w in el if w not in aset)
out.mkdir(parents=True, exist_ok=True)
(out / "wheelAnswers.txt").write_text("\n".join(answers) + "\n")
(out / "wheelGuesses.txt").write_text("\n".join(guesses) + "\n")
print(len(answers), len(guesses))
