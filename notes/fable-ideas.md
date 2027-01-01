# Ideas for more memory, and what else is worth having

**Ideas 1, 2 and 7 have been built since, in the second hardware. This is the note as it was written, about the first one.**

Thinking only: nothing is built, simulated or tested. The equations of idea 1 assemble with `tools/gal.py` on a scratch copy. The rest is counted on paper.

## The best one: the oscillator ends the write, and the pin that frees becomes an eleventh row bit

**Why.** Every way to more memory needs a register output, and there is none. But one of CTL's ten only passes the clock along (`CLKD`), so that `/WE` ends together with the registers. The RAM can do that by itself: a write also ends when `/CE` rises. So a wire from the oscillator does it, and CTL gets an output and an input back. The 62256 already has the pin for them, A14. Memory doubles, and the program doubles **without touching `NEXT`**.

**Step 1: the wires.** Oscillator to pin 1 of all four GALs, and to the RAM's `/CE`. CTL's pins 2 and 22 are free. `WE = /J * /I7 * I6 * /I5 * /RST`, with no clock in it.
- *How.* The oscillator is high in the first half of a cycle, so the RAM is off then. In the second half it reads, or writes if `/WE` is low. The write ends at the oscillator's edge itself. The registers change after it, by what a GAL takes from clock to pin: 8 ns at most, and no least is promised. Today it hangs on the same number.
- *Timing.* A read starts at mid-cycle: 298 ns (a 55% clock) + 55 + three carries 55 = 408 of 543. The 513 path gets shorter: the RAM lets go 20 ns after the edge without being told, so the resistors start as soon as the ROM's byte is out: about 478. And A and the RAM can no longer talk at once while that byte changes.

**Step 2: row bit 10.** CTL's pin 22 goes to A14, with one more 2.2k pull-up. It is a register that lets go when I4 is 1, like MAR's ten. So the registers stay one row: the last, now `7FF`.
- *Where the bit comes from.* `ROW a,b,c` throws away two bits of `a`. Bit 2 is the new one. CTL can't see the data bus, so the ALU passes it: during an `LDM`, T is D2.
- *The trick.* It has to be the **first** `LDM` of the three, and CTL has no output left to remember that. But PC looks at N9 only while LD is on. So every `LDM` turns N9 on, and then it means "the byte before was an `LDM`". It is the same kind of sign as N8 without LD.

```
T     = /I7 * /I4 * CY  +  /I7 * I6 * I5 * I4 * D2  +  (the jumps, as now)   ; ALU pin 18: 13 of 16
N9.R  = (as now)  +  /RST * /J * /I7 * I6 * I5 * I4                          ; CTL pin 14: 2 of 8
A14.R = /RST * /J * /I7 * I6 * I5 * I4 * /N9 * T                             ; the first LDM: take the bit
      + J*A14 + I7*A14 + /I6*A14 + /I5*A14 + /I4*A14 + N9*A14                ; hold. CTL pin 22: 7 of 10
A14.E = /I4
```

- *Gains.* 2,048 rows: 32K nibbles, all that a 4-bit bus reaches in this chip. Columns 10,11 hold **2,032 characters**, for `HERE` is `ROW IH,IM,IL` and IH's bit 2 goes in by itself. `ROW Z,Z,SP` gives 0, so the stacks stay. Three pairs of columns: **6,143 bytes**, not 3,071. Registers 10 to 13 become usable.
- *What else changes.* `PART`: the pair is bit 3 of T2 and up, so an address has 13 bits. `ATEDGE`: `INM` does not carry into A14, so at row `3FF` do a new `ROW`. The table of rows. Two `ROW`s must not follow each other directly.
- *Not checked.* The RAM's numbers for a write that `/CE` ends, which I have from memory. The logic of N9 and A14: it wants a case in `test_gals.py`.

## The ideas, best first

| | Idea | Gains | Costs | What else changes | How sure |
|---|---|---|---|---|---|
| 1a | `/CE` on the oscillator | An output and an input on CTL. Worst path 513 to about 478 ns | 3 wires. Reads only in the second half: 408 ns | Nothing in the ROM | Fairly. Datasheet not read |
| 1b | Row bit 10 on that pin | RAM 16K to 32K nibbles. Program 2,032. Memory 6,143 bytes | CTL 38 to 45 products, ALU 102 to 103, a resistor | `PART`, `ATEDGE`, the rows | It fits. The logic is on paper |
| 2 | Deeper stacks, in software | 15 to 255 each: SP and RP get a second nibble. Columns 0-7 are empty above row `00F` | About 3 cycles a push, tens of bytes (guess) | `PUSH`, `UNDER`. The mark in row `030` moves | Sure of the idea |
| 3 | A program over all three pairs, in software | 1,008 to 3,056 characters. With 1b: 6,128 | About 4 cycles a character, 200 bytes of ROM (guess) | Below | Medium |
| 4 | A RAM that keeps its content: AS6C1008 and a coin cell | The program is there after power off. That is the storage | 32-pin socket, two Schottky diodes, a CR2032. No pins, no products | The board. The ROM already looks for its mark | Medium. Datasheets not read |
| 5 | An SD card on signals that are there: clock from ROM bank bit B11, data in from TX, data out into the ALU's free pin | Many programs, and they can go to a PC. A block of 512 bytes in under a tenth of a second | No GAL output. T in the ALU + 1 product. A socket, about six resistors, a 3.3 V regulator with three legs. 300 to 450 bytes of ROM (guess) | `EMIT`'s bit loop stays in one ROM bank. No files: program n is block n | Medium to low. No card tried |
| 6 | CTS# that works by itself | No key is lost. A paste at full speed | An output: this or 1b, unless 7. 2 products, a wire to J1 | Only the loop that waits for a start bit may use `JRH` | The cable has to be tried |
| 7 | A jump's page goes straight into PC: CTL says "taken" in the first byte, and PC loads bits 8, 9 from D0, D1 | A second free output: N9's pin | A far jump's second byte stands in the page it jumps to. Condition path + 15 ns | The assembler. `JRH`, `JRL` stay in their own 256 bytes | Low to medium |
| 8 | Bit 7 of a character is free: B8Script has 7 | A byte with it on can be a token. `GETKEY` can stop a bit earlier: 48 cycles more a character | ROM bytes | `DISP` slots 8-15 | Free, yes. Gain not counted |

**More memory needs no new hardware** for the stacks (2), and for a program up to 3,056 characters (3). Idea 1 is for going beyond, and for keeping `NEXT` as fast as it is.

## Enough to build 3 to 6

**3.** The column is in the code, so there is a fetch per pair: `NEXT0` to `NEXT2`. Each does `HERE`, `LDA [Ak]`, `STA X`, the step, `JMX DISP,[Bk]`. Handlers read `X` where they read `[A0]`: same size, same speed. `NEXT` is a `JMX` on a register that says which pair IP is in. That changes only where IH does: `NXPAGE`, a call, a return, a skip. What runs along the program (numbers, strings, skipping) needs the same.

**4.** An AS6C1008-55PCN has a second chip select, CE2, that wants a 1. Wire it to `/RST`: the DS1813 pulls that low before 5 V is gone, so the RAM is shut before the GALs go mad. `/CE1` as `/CE` above. Its VCC comes from 5 V through one Schottky and from the cell through the other, so it runs at 4.7 V. A 62256 can't do it without a transistor: it has one chip select.

**5.** A card in SPI mode has no slowest speed, looks at its data input only when its clock rises, and ignores 1s between commands. So only the clock has to be a line that moves on purpose and never else.
- *Clock:* B11, through two resistors down to 3.3 V. A pulse is `BNK 3`, one instruction there, `BNK 1`. So the bit loop stands in ROM banks 1 and 3, at the same addresses.
- *Data in:* TX, through two resistors. `OUT` shifts A out, the lowest bit first, so a command's bytes are kept turned round. TX rests high, so a stray `BNK` clocks in a 1, and the card ignores it.
- *Data out:* the ALU's pin 13, with a pull-up, here SD. `JRH` gets `* SD`, and `JRL` a second product with `/SD`: both lines rest high, so they can share the two jumps. T: 13 of 16, or 14 with idea 1b.
- *Select:* to ground. A regulator gives the 3.3 V: the card takes from almost nothing to 100 mA and more, which diodes can't follow.
- *The rule:* no `BNK` while TX is low, or the card takes in a 0 and starts a command of junk. TX is low only inside `EMIT`'s bit loop.
- *Not checked:* that a card works with select tied low. Stray clocks before start-up: they can come at about 600 kHz, and the standard asks for 400 or less then. What a terminal shows while TX carries a command or a save (a load is quiet: TX stays high). The ROM bytes.

**6.** `RDY.R = /J * I7 * I6 * I5 * I4 * I3 * /I2 + J * RDY`: on in a `JRH`, held through its second byte, off with anything else. `GK0: JRH GK0` keeps it on, and it drops two cycles after a start bit. The samples use `JRL` already. Not known: whether the FTDI cable stops after the character it is in, or sends up to three more.

## Looked good, and failed

- **A14 from ROM bank bit B11**, a wire and nothing else: the code in ROM banks 2 and 3 would see other stacks and registers.
- **A14 from I4**, a row for the registers alone: works, gains 4 registers. Idea 1b has it inside.
- **The row bit from the carry** at an `LDM`: an `LDM` inside a long sum would change halves.
- **The row bit as a part of `LDM`'s shift**: MAR would read a line that is let go during an `LDM`, and that reads 1.
- **A diode from I4 to A14** in place of letting go: 2.1 V on paper where the RAM wants 2.2.
- **A capacitor across R2-R5**: helps only when the ROM's bit changes. When the RAM held the line away from a bit that stays, the resistor moves the capacitor too: 334 ns for 114.
- **The clock straight to the GALs, `/WE` still from CTL**: the write ends 15 ns after the address moves.
- **`/OE` from one bit of the code**, a diode for J: five codes must keep the RAM quiet, and no one bit says so.
- **DQ4-DQ7**: in a read both halves of a byte talk at once. That needs a second bus or a switch: a chip.
- **An SD card on outputs of its own**: it wants three, there is none, and no code is free to move them. Idea 5 does it with signals that are there.
- **Writing the flash in place**: the machine runs from it.
- **Packing 7-bit characters**, 8 in 7 bytes: 144 more, for a shifter in every fetch.
- **ATF750C in the sockets**, ten more flip-flops a chip: not checked at all, nor that a T48 does it.
