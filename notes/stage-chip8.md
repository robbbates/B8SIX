# Stage: CHIP-8 for B8SIX, in ROM bank 2

**For Opus 5.6, at medium effort.** On a branch `chip8` from `main`, and one pull request into `main`. First read `CLAUDE.md`, and then `docs/instruction-set.md`, `docs/hardware.md`, the top of `tools/asm.py`, and `rom/shared/`. Keep `notes/handoff-chip8.md` up to date, so that another session can go on.

Another session may be making a BASIC in ROM bank 1 at the same time. See [Side by side](#side-by-side).

## The goal

Move a toggle, press RESET, load a CHIP-8 game, and play it on the terminal, and on a phone with the simulator.

## What is there already

VMH11 has one, and it plays: [`docs/chip8.md`](https://github.com/robbbates/VMH11/blob/main/docs/chip8.md) and [`banks/games/chip8/`](https://github.com/robbbates/VMH11/tree/main/banks/games/chip8) there. `CLAUDE.md` says how to get a copy. Everything that had to be found out about CHIP-8 is in that page: the quirks, the keys on a terminal, the dots as half characters, sending only what has changed. VMH11's `tools/ref_chip8.py` is a reference to test against. VMH11 is four times as fast, its serial line three times, and it has a UART, a card, and 16K of ROM. So take the ideas, and not the code.

## What has to be worked out first

Show Robb each of these as a short table with cost and gain, one at a time, and with a recommendation. They are estimates: check them.

1. **Is there time?** 1,843,200 cycles a second and 500 to 900 instructions of CHIP-8 a second leave 2,000 to 3,700 cycles for each. That looks like plenty.
2. **Is the line quick enough?** 38,400 baud is 64 characters in a 60th of a second, and VMH11 has 192. Moving something by one dot takes up to nine characters for each character cell that changes. So which games play well, and which crawl? Count it with `ref_chip8.py` for the 50 games **before writing the ROM.** If too many crawl, say so to Robb: it may be that the idea isn't good.
3. **The 4K of memory.** One thought: take the pair of columns from the address's top two bits, and the row from the other ten. Then only rows 000 to 3FF are used, so no byte falls on the registers, and no instruction is at an edge. The screen and everything else have the other rows, and columns 0 to 7.
4. **The time.** There is no clock. The program has to count its own cycles, so that the two timers go down 60 times a second, whether much is drawn or little.
5. **The keys.** A key is only heard while somebody looks. `EMIT` looks while it sends. Between two instructions there is time to wait, and so to look as well. How many keys get lost?

## Loading a game

A ROM can't be read, so games come over the line. A game is binary, and a terminal sends text: so send hex digits, and let a line at the top say the speed, the quirks and the keys, as `CHIP8.TXT` does. The page types every program in like this: at a `>`, Ctrl-R, the text, Ctrl-Z. At the next `>`, Ctrl-G. So the ROM has a `>` and these keys. The biggest game is 3,581 bytes, or 7,200 digits, which takes two seconds.

## Then

- `rom/chip8/`, entry 2 in `rom/banks.json`, with `"programs"` and `"most"`. `tools/build_simulator.py` says what these are.
- **The games from the CHIP-8 Archive are CC0.** VMH11's `banks/games/chip8/software/README.md` and `TERMS.txt` have the authors and the words. They come along, and so does each author's name. Only the games that play well.
- The page's terminal shows only ASCII. It needs the three half blocks, `$DF` `$DC` `$DB`, without gaps, and a pad of keys for a phone: `simulator/keys.json`. For a real terminal without them, a second set of characters.
- A test that runs games on the ROM and compares the 64 by 32 dots with the reference's. One run on the fuses, as `test/test_rom.py` does with B8Script.
- `docs/chip8.md`, and one line in `README.md`, in "What is where" and "What it can do".
- Ask Robb before a run of more than a minute.

## Not in this stage

The hardware, the GALs, the board, SUPER-CHIP, sound.

## Side by side

Both stages change `rom/banks.json`, `README.md`, `simulator/keys.json`, and the files that are made from them. So keep the changes there to a line or two. Whoever comes second takes `main` into the branch, joins the sources, and builds `rom/flash.bin` and `simulator/index.html` again.

At the end: say plainly that the pull request is ready to be merged, what was not tested, and which games were left out and why.
