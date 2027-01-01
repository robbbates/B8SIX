# Stage: a BASIC for B8SIX, in ROM bank 1

**For Opus 5.6, at high effort.** On a branch `basic` from `main`, and one pull request into `main`. First read `CLAUDE.md`, and then `docs/instruction-set.md`, `docs/b8script.md`, the top of `tools/asm.py`, and `rom/shared/`. Keep `notes/handoff-basic.md` up to date, so that another session can go on.

Another session may be making CHIP-8 in ROM bank 2 at the same time. See [Side by side](#side-by-side).

## The goal

Move a toggle, press RESET, and there is a BASIC: type a line with a number, `LIST`, `RUN`. It has whole numbers of 16 bits, and games are fun with it.

## What is there already

`rom/b8script/` has solved half of it in the same 8K: a line editor with arrow keys, reading a pasted program at full speed, multiplying, dividing, printing and reading numbers, FOR-like loops, and the error report. Take what fits. What both ROMs use moves to `rom/shared/`, but only if B8Script's `.bin` stays the same to the byte, or its four tests run again.

**The keys stay the same,** because the page types every program in like this: at a `>`, Ctrl-R, the text, Ctrl-Z. At the next `>`, Ctrl-G. So Ctrl-R reads, Ctrl-G is `RUN`, and the prompt ends in `>`.

## First, before any code

Work these out, and show them to Robb as short tables with what each costs and gains. He picks.

1. **Which statements and functions.** Needed: `PRINT` `INPUT` `LET` `IF THEN` `GOTO` `GOSUB` `RETURN` `FOR TO STEP` `NEXT` `END` `REM` `LIST` `RUN` `NEW`, `RND` `ABS`, comparisons, brackets. To choose: arrays with `DIM`, `DATA` and `READ`, `ON GOTO`, `CHR$`, `INKEY`, `TAB`, `AND` `OR`, `MOD`, `PEEK` and `POKE`, string variables. Guess the bytes of each from the code in B8Script's ROM.
2. **How big a program may be.** One pair of columns is 2K, and then the code that fetches a character is short and quick. With a `JMX` on the pair it is 4K or 6K, and every character costs some cycles more. Words packed into one byte make 2K hold about half as much again, and `LIST` has to unpack them.
3. **Errors:** the letters of Microsoft's BASICs (`SN`, `NF`, `/0`) and the line's number.

## Then

- `rom/basic/`, entry 1 in `rom/banks.json`, with `"programs"` and `"most"`. `tools/build_simulator.py` says what these are.
- **Ten programs or so, written for this BASIC,** with Robb's name on none of them that he hasn't seen. No listing out of a book or a magazine, unless its author's own words let it be passed on. Quote them. For a phone they want keys: `simulator/keys.json`.
- A test that types programs in, and compares the output with a reference that was written from the manual and not from the ROM. VMH11's [`tools/ref_basic.py`](https://github.com/robbbates/VMH11/blob/main/tools/ref_basic.py) shows how: it can be cut down for that.
- One run of the ROM on the fuses, as `test/test_rom.py` does with B8Script.
- `docs/basic.md`: how to use it, what there is, what it doesn't do, how long things take, how it is made. One line in `README.md`, in "What is where" and "What it can do".
- Ask Robb before a run of more than a minute.

## Not in this stage

The hardware, the GALs, the board, B8Script's commands, decimals.

## Side by side

Both stages change `rom/banks.json`, `README.md`, `simulator/keys.json`, and the files that are made from them. So keep the changes there to a line or two. Whoever comes second takes `main` into the branch, joins the sources, and builds `rom/flash.bin` and `simulator/index.html` again.

At the end: say plainly that the pull request is ready to be merged, what was not tested, and how many bytes are left.
