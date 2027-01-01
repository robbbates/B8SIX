# Handoff: BASIC in ROM bank 1

The stage is [`stage-basic.md`](stage-basic.md). Branch `basic`. **The stage is done,** 1 January 2027, and the pull request waits for Robb.

[`docs/basic.md`](../docs/basic.md) has what there is, how it is made, and how it was tested. This page has only what isn't there.

## What Robb chose

Three tables with choices were shown (they are in this file's history). The answer: "I'm not expecting a full featured BASIC here. Just something that functions on the B8SIX that we can call BASIC. Get the fundamentals in first and then with whatever is left over to run as many programs as you can. I'll let you decide. This project is mainly an experiment and curiosity."

So whenever there was room, the question was which word lets most of Ahl's 98 games run. That gave strings, two dimensions, `DATA`, `ON` and `ELSE`. It took out `AT`, `MOD`, `PEEK`, `POKE` and `RANDOMIZE`, and errors with more than two letters.

**Fractions** are not in the stage, and decimals are ruled out there. `RND(1)` has to be a fraction, or else `INT(6*RND(1)+1)` can't work, and all the games have that. Constants like `.5` came with it for a few bytes. They can't be kept or printed.

## What changed outside `rom/basic/`

- `tools/asm.py`: `.words`, for the list of words. It writes a text with fewer bytes. And it follows every way through a program, and says so if an instruction needs MAR where a jump from another segment has spoiled it. That was the most frequent mistake here. B8Script's `.bin` is the same as before, to the byte.
- `tools/fit.py` is new: it finds a place for everything in a ROM that is nearly full.
- `tools/build_simulator.py`: a program can be in a file of its own. `simulator/page.html`: it waits for a `>` after the Ctrl-Z, where it waited for a new line and a `>`.
- `test/test_rom.py` runs both ROMs on the fuses.

## What is left

- 913 bytes of 8,192 are empty, but hardly any of them can be used: with more than about 6,520 bytes of source, `tools/fit.py` finds no place. It is 6,499 now. To put something in, take something out.
- Known, and left as it is: `LIST` shows one space too many behind `REM`. `/`, a `-` in front and the functions don't look whether they get a number. `RESET` forgets the program; to keep it would take about 20 bytes.
- Ideas, if something goes out: `NEXT` without a name, `RIGHT$`, an answer in small letters for a number.

## Ahl's 44 games, later on the same day

They are in `rom/basic/ahl/`, and its `README.md` lists each line that was changed. "Ran without an error on random answers" had not been enough: 9 of the 44 did not play right in whole numbers, and two more had a fault of 1978. What found them: a small program for each game that gives sensible answers, and the same answers and dice for VMH11's `tools/ref_basic.py` with the original listing. (Its `RND` has to be B8SIX's for that: `x = x * 25173 + 13849`.) To add another game, do the same. `answers.json` has two rounds of each for `test/test_basic.js`.
