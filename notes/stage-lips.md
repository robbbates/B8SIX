# Stage: Lips for B8SIX, in ROM bank 2

**For Opus 5.6, at high effort.** On a branch `lips-rom` from `main`, and one pull request into `main`. First read `CLAUDE.md`, and then [`lips.md`](lips.md), `docs/instruction-set.md`, the top of `tools/asm.py`, `rom/shared/`, and [`handoff-basic.md`](handoff-basic.md), for BASIC was the last ROM that had to fit. Keep `notes/handoff-lips.md` up to date, so that another session can go on.

## The goal

Move a toggle, press RESET, and there is a `>`. Type `(+ 1 2)`, and it says `3`. All nine programs in `rom/lips/programs/` run, and print what the model prints.

**Robb doesn't know Lisp,** and has left the choices of the design to us. So decide, say what was decided and why, and ask him only what he can answer without knowing Lisp.

## What is there already

- **`rom/lips/model.js` is the plan and the reference.** It is made as the ROM would be: the values, the pairs, the rows that wait, and when something is thrown away. Follow it step by step. Where the ROM has to be different, change the model first, and run the programs in it again.
- But three things are easy in JavaScript and not here: `read`, `show` and `collect` call themselves, or keep a list of their own. The ROM has only the waiting rows for that.
- `rom/basic/` has reading and printing numbers, multiplying, dividing, the random numbers, a simple line editor, strings on the serial line, and Ctrl-C while a program computes. `rom/shared/serial.asm` has the serial line.

## The room there is

**About 6,500 bytes of source, and not 8,192.** Above that BASIC found no place for its code. So first write the smallest thing that works: pairs, reading, writing, and working out. Then count, and go on with the rest in this order, until it is full:

1. All 22 characters, and the collector
2. Ctrl-C, and errors: one letter is enough, and with it the thing that was wrong, for `show` is there
3. `Ctrl-R`, `Ctrl-G`: see below
4. `Ctrl-L`: writes out all that was made with `!`, as `(! name value)`. So a program can be saved by the terminal, and read again. There is a list of all names already
5. Ctrl-E, as in BASIC: the last line comes back

If something has to go, ask Robb with a table, what it costs and what it gains.

## Thoughts that may save time

They are thoughts, and nobody has tried them. Check them.

- **How the page loads a program is fixed:** at a `>`, Ctrl-R, the text, Ctrl-Z. At the next `>`, Ctrl-G. The text comes at full speed, 480 cycles for a character, and finding a name takes longer than that. So the text has to be kept first. While it comes, nothing waits, and **the 512 rows are free: 4,096 characters.** At the Ctrl-Z it is read into pairs, and Ctrl-G works them out. Leave out what is behind a `;`, and the spaces at the start of a line.
- Keep that list of pairs for the next Ctrl-G. Its functions are the same pairs as the ones in use, so it costs little.
- **The collector needs a place for the branches that it has not been down yet.** The rows that are free are one, but what if nearly none is free? Turning the pairs' own addresses round while it goes down is the other way, and needs no place. Say which, and why it can't go wrong.
- A line that is typed goes on until its brackets are closed.
- A pair's address is twelve bits: eleven for the row, and one for which half of it. So nearly everything that touches a pair is there twice, or has a `JMX`.
- One `JMX` on the top nibble of a value says what it is. 8 of its 16 ways are "a number".
- RESET should keep what was made, if it costs little. B8Script does, and BASIC doesn't.

## Then

- `rom/lips/`, entry 2 in `rom/banks.json`, with the nine programs and `"most"`. `simulator/keys.json`: a keypad for the phone for `animal` and `tictactoe`, and one with the 22 characters, brackets and letters for the rest.
- `simulator/page.html` shows the keys of each ROM bank under "At the > prompt". Add Lips.
- **`test/test_lips.js`:** the nine programs, each of the 22 characters, each error, and expressions that come from a random choice, on the ROM and in the model. And these: a collection at every possible moment of a small program, memory that is full, rows that are full, a list of 400, and a loop that runs 20,000 times.
- One run on the fuses, as `test/test_rom.py` does with the other two ROMs.
- **Measure.** `lips.md` guesses 10 seconds for eight queens and 120 for the longest thought of tic-tac-toe. Put the real numbers there, and into `seconds()` in the model. If it is much slower, say where the time goes before doing something about it.
- **`docs/lips.md` is the most important page of this stage.** It teaches Lips from nothing to someone who knows B8Script and BASIC and has never seen a Lisp: ten small steps, with what to type and what comes back, each run on the ROM. Then one of the programs, line by line. Then all 22 characters, and how it is made.
- One line in `README.md`, in "What is where" and "What it can do". `rom/lips/try.html` and its two sources go, for then the real thing is on the page.
- Ask Robb before a run of more than a minute.

## Not in this stage

The hardware, the GALs, the board, B8Script, BASIC, decimals, and new characters for the language: if one seems to be missing, write it down.

## At the end

Say plainly that the pull request is ready to be merged, what was not tested, how quick it is, and how many bytes are left.
