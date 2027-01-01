# For Fable: would one more chip be worth it?

Thinking only. The answer is a note, `notes/seventh-chip.md`, and a pull request with nothing else in it.

## The question

B8SIX has six chips, and that is its point. It works in the simulator, no board has been made, and the board has no tracks yet. So now is the time to ask: **if there were a seventh chip, what should it be, and would it help a lot?** "No, leave it at six" is a good answer too, if that is how it comes out.

What Robb would like, in his words, more or less:

1. To get data out of the ROM into RAM. Now it costs 4 to 5 bytes of code for each byte
2. To work with 8 bits
3. An SD card
4. An end to the cramped code. See below
5. Or something else that is a big step, and that nobody has thought of

**His hunch is that a UART alone would help vastly.** Test that as you would any other idea. Don't be polite about it.

## What you may change

Everything. Any chip for the seventh, and another one in the place of any of the six. The buses, the instruction set, the clock, the pins and equations of the GALs, the toggles, the board. That every ROM would have to be written again is no reason against an idea. It should still be a machine that one can solder by hand, with chips that one can buy.

One thing may be worth a thought: whether it could be an empty socket on a board that also works with six. Nobody insists on it.

## What writing three ROMs has shown

These are the pains that are real. They were measured, or someone has run into them.

- **The code.** PC has 10 bits, so there are 8 segments of 1K, and a jump from one to another needs a `SEG` and a second jump over there. The second byte of a jump stands in the page that is jumped to, so the assembler has to find a place for each. BASIC got to 7,279 of 8,192 bytes, and B8Script to 7,094. After that there are only gaps left that nothing fits into.
- **A program can't change its ROM bank.** Only the toggles can.
- **The serial line.** A character takes 480 cycles to go out, and the program does nothing else meanwhile. A key is lost if nobody looks just then. Games have to be written around that. 38,400 baud is as fast as it goes.
- **Data in two columns.** A byte is two nibbles, and its columns are in the instruction. So 2K can be reached with one piece of code, and for more the code is there several times.
- **Speed.** 1.8432 MHz, one cycle for an instruction. The longest path is 478 of 543 ns, and what makes it long are the four resistors that bring a constant to the data bus.
- **Nothing is free.** The four GALs have no output left, and all 16 codes are taken.
- **No clock** that a program could ask for the time.

## How to go about it

- Read `docs/hardware.md`, `docs/instruction-set.md` and your own [`fable-ideas.md`](fable-ideas.md). What you called idea 1, 2 and 7 is built. [`sd-card.md`](sd-card.md) goes on from your idea 5. Open a file in `gal/` only if an idea hangs on it.
- **Keep the usage small.** No builds, no simulator, no long tests, no other agents. `tools/gal.py` on a copy outside the repository is fine, to see if an equation fits. Look up a datasheet only if the answer depends on it.
- Don't touch anything but your note. Another session is writing a ROM.

## The note

At most two pages, and the answer first:

1. **Is it worth it, yes or no, and which chip.** In three sentences.
2. **A table of the chips you took seriously:** what each does for the five wishes and for the pains above, in numbers where you can, what it costs, and how sure you are. The UART is one of them.
3. **The best one, in enough detail to build:** what it is wired to, which outputs, codes or products it needs and where they come from, the timing, and what changes in the instruction set. And what you have not checked.
4. **What looked good and failed,** a line each.
5. **How far is that from [VMH11](https://github.com/robbbates/VMH11)?** It has 11 chips, 8 bits, a UART (a TL16C550C) and an SD card, which hangs on spare pins of the UART. If the seventh chip only leads to a worse VMH11, say so.

Write for Robb: he designed circuit boards for a living, and he wants to understand why, and not only what.
