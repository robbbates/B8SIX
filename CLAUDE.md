# For a Claude session on B8SIX

B8SIX is Robb Bates's 4-bit computer on six chips, and B8Script is in its ROM bank 0, a small BASIC in ROM bank 1 (`docs/basic.md`), and Lips in ROM bank 2 (`docs/lips.md`). 13 more ROM banks are free, and have `rom/empty/`, which says so: a toggle switch for each of the flash's top address lines chooses one. `README.md` says what is where, and how to make and check everything.

- **Six chips is the design.** PC, MAR, ALU, CTL, ROM, RAM. The oscillator and the reset chip don't count.
- **Everything about B8SIX is in this repository,** and it is public. What a reader or a builder needs is in `README.md` and `docs/`. Stage prompts, handoffs and idea notes are in `notes/`.
- **It needs no other repository but public ones.** Its big sister is [VMH11](https://github.com/robbbates/VMH11), and its language is [B8Script](https://github.com/robbbates/B8Script). To read in one of them: `git clone --depth 1 https://github.com/robbbates/VMH11 ../VMH11`. Never change anything there from here.
- **Lips is a small Lisp of single characters.** `rom/lips/model.js` does in JavaScript what the ROM does, and `test/test_lips.js` holds the two together. Change both. `notes/handoff-lips.md` has what was decided, and what is left.
- **No CHIP-8** (Robb, 1 January 2027). The serial line is most likely too slow for the games, and there is no good way to get them into the machine.
- Do not leave a result only in a chat or on claude.ai.
- `simulator/index.html`, `rom/flash.bin`, each ROM's `.bin`, `.lst` and `.fit`, `gal/*.jed`, `kicad/` and the pictures in `docs/` are made by programs. Change the source, and build again. Never merge them by hand: merge the sources, and build.
- **Don't run `tools/build_board.py` once Robb has begun to route the board.** He will say so, and then this line has to say it too. As of 1 January 2027 he has not begun.
- `test/cases.json` is made from a clone of robbbates/B8Script by `test/make_cases.py`.
- The drawing code in `tools/build_kicad.py`, and `tools/gal.py`, are VMH11's.

How Robb works:

- He wants to understand everything. Write code plainly, comment the why, and explain a trick where it is used. "If you don't understand the code, you don't own it."
- Start from what is fundamentally needed, then show the choices with what each costs and gains. Say which you recommend, and leave the choice to him.
- A question is a question. Answer it. Do not build anything because of it.
- One thing at a time on hardware, and short replies.
- Be right before being nice. Say what was not tested.
- Say "ROM bank", not "bank" alone. Write "B8S", never "B8" alone.
- Run only the tests that prove the change.
- He merges pull requests himself. Say plainly when one is ready to be merged.

What a new ROM has to know (all of it is in `docs/instruction-set.md`, `docs/hardware.md`, and at the top of `tools/asm.py` and `rom/shared/names.asm`; these are the traps):

- **A program can't read the ROM.** A byte of data costs code that writes it into RAM: `.text` does that, with 4 or 5 bytes of ROM for each.
- **A byte of RAM is in two columns, and the two columns are in the instruction.** One pair of columns is 2K of bytes. To reach more, there has to be a `JMX` on the pair, and the code once for each.
- **Row 7FF is the registers.** So the last byte of each pair, and registers 12 and 13 (or whichever pair a ROM uses there), can't be used.
- **A row's top nibble is in register 2, 6, 10 or 14,** and the other two in none of these.
- **`INM` stops at 3FF and goes round.**
- A key is only heard by whoever looks at RX at that moment: `GETKEY` while it waits, and `EMIT` while it sends.
- The assembler places the code. If it says that something has no place, `SHOW=1` shows how near it came. B8Script has 7,094 of 8,192 bytes, and that took many tries. BASIC has 7,279, and Lips 6,743, and only `tools/fit.py` finds a place for them.
- `tools/run.js` runs a ROM and types into it. Its labels come from the `.lst`.

