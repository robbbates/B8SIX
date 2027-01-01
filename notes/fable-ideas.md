# Ideas for more memory, and what else is worth having

Thinking only. Nothing here is built, simulated or tested. Checked: the equations of idea 1 assemble with `tools/gal.py` on a scratch copy. Everything else is counted on paper from `docs/` and the `.pld` files.

## The best one: give the RAM's chip select to the oscillator, and the pin that frees becomes an eleventh row bit

**Why it is the best.** Every idea for more memory needs a register output, and there is none. But one of CTL's ten is spent on passing the clock along (`CLKD`), only so that `/WE` ends together with the registers. The RAM can end a write by itself: a write also ends when `/CE` rises. So the oscillator can do it with a wire, and CTL gets an output and an input back. The 62256 that is already there has the pin for it, A14. Memory doubles, and the program doubles **without touching `NEXT`**.

**Step 1: the wires.** Oscillator to pin 1 of all four GALs, and to the RAM's `/CE`. CTL's pin 2 and pin 22 are free. `WE = /J * /I7 * I6 * /I5 * /RST`, with no clock in it.
- *How it works.* The oscillator is high in the first half of a cycle, so the RAM is off then. In the second half it reads, or writes if `/WE` is low. The write ends at the oscillator's edge itself, and the registers change after it, by however long a GAL takes from clock to pin (8 ns at most, and no least is promised). Today it hangs on the same number.
- *Timing.* A read starts at mid-cycle: 298 ns (a 55% clock) + 55 + three carries 55 = 408 of 543. The 513 path gets shorter: the RAM lets go 20 ns after the edge without being told, so the resistors start when the ROM's byte is out: about 478. And A and the RAM can no longer talk at once while the ROM's byte changes.

**Step 2: row bit 10.** CTL's pin 22 goes to the RAM's A14, with one more 2.2k pull-up. It is a register that lets go when I4 is 1, exactly like MAR's ten. So the registers stay one row: the last, now `7FF`.
- *Where the bit comes from.* `ROW a,b,c` throws away two bits of `a`. Bit 2 is the new one. CTL can't see the data bus, so the ALU passes it: during `LDM`, T is D2.
- *The trick.* It has to be the **first** `LDM` of the three, and CTL has no output left to remember that. But PC looks at N9 only while LD is on. So N9 is turned on by every `LDM`, and then means "the byte before was an `LDM`". It is the same kind of sign as N8 without LD.

```
T     = /I7 * /I4 * CY  +  /I7 * I6 * I5 * I4 * D2  +  (the jumps, as now)     ; ALU: 13 of 16
N9.R  = (as now)  +  /RST * /J * /I7 * I6 * I5 * I4                            ; CTL: 2 of 8
A14.R = /RST * /J * /I7 * I6 * I5 * I4 * /N9 * T                               ; first LDM: take the bit
      + J*A14 + I7*A14 + /I6*A14 + /I5*A14 + /I4*A14 + N9*A14                  ; hold: 7 of 10
A14.E = /I4
```

- *What it gives.* 2,048 rows: 32K nibbles, all that a 4-bit bus can reach in this chip. Columns 10,11 hold a program of 1,008 + 1,024 = **2,032 characters**, for `HERE` is `ROW IH,IM,IL` and IH's bit 2 goes in by itself. The stacks' `ROW Z,Z,SP` gives 0. Three pairs of columns: **6,143 bytes** instead of 3,071. Registers 10 to 13 become usable.
- *What else changes.* `PART` (the pair is now bit 3 of T2 and up, so an address has 13 bits), `ATEDGE` (`INM` does not carry into A14: at row `3FF` do a new `ROW`), the table of rows. Two `ROW`s must not follow each other directly.
- *Not checked.* The RAM's numbers for a write that `/CE` ends (address and data may move 0 ns after), from memory of the datasheet. The logic of N9 and A14, on paper only: `test_gals.py` should get a case.

## The ideas, best first

| | Idea | Gains | Costs | What else changes | How sure |
|---|---|---|---|---|---|
| 1a | `/CE` on the oscillator | 1 output and 1 input on CTL. Worst path 513 to about 478 ns | 3 wires. No products, no parts. Reads only in the second half: 408 ns | Nothing in the ROM | Fairly. RAM datasheet not read |
| 1b | Row bit 10 on that pin | RAM 16K to 32K nibbles. Program 2,032. Memory 6,143 bytes | CTL 38 to 45 products, ALU 102 to 103, one resistor | `PART`, `ATEDGE`, the rows | It fits. The logic is on paper |
| 2 | Deeper stacks, in software | 15 to 255 each: SP and RP get a second nibble. Rows `010`-`0FF` of columns 0-7 are empty, but for the mark in `030`, which has to move | About 3 cycles a push, some tens of bytes (guess) | `PUSH`, `UNDER`, the return stack | Sure of the idea, not of the bytes |
| 3 | A program over all three pairs, in software | 1,008 to 3,056 characters. With 1b: 6,128 | About 4 cycles a character, 200 bytes of ROM (guess) | See below | Medium |
| 4 | A RAM that keeps its content: AS6C1008 and a coin cell | The program is still there after power off. That is the storage | A 32-pin socket, two Schottky diodes, a CR2032. No pins, no products | The board. The ROM already looks for its mark in row `030` | Medium. Datasheets not read |
| 5 | CTS# that works by itself | No key is lost. A paste at full speed | 1 output, so it is this or 1b, unless 6. 2 products, a wire to J1 | Only the loop that waits for a start bit may use `JRH` | The FTDI cable has to be tried |
| 6 | A jump's page goes straight into PC | A second free output (N9's pin), an input on PC | A far jump's second byte stands in the page it jumps to. Condition path + 15 ns | The assembler. `JRH`/`JRL` must stay in their own 256 bytes | Low to medium |
| 7 | Bit 7 of a character is free (B8Script has 7 bits) | A byte with it on can be a token: two characters, or a `[` that knows its `]`. `GETKEY` can stop a bit earlier: 48 cycles more a character | ROM bytes only | `DISP` slots 8-15 | Sure it is free. The gain is not counted |
| 8 | ATF750C in the same sockets | Ten more flip-flops a chip, none on a pin | Another fuse tool | Everything | **Not checked at all**, nor that a T48 does it |

**More memory needs no new hardware** for the stacks (2) and for a program up to 3,056 characters (3). It needs idea 1 to go beyond, or to keep `NEXT` as fast as it is.

## Enough to build 3, 4 and 5

**3. A program over three pairs.** The column is in the code, so there is one fetch per pair: `NEXT0`, `NEXT1`, `NEXT2`. Each does `HERE`, `LDA [Ak]`, `STA X`, the step, `JMX DISP,[Bk]`. Every handler reads `X` instead of `[A0]`: same size, same speed. `NEXT` becomes `JMX` on a register that says which pair IP is in. It changes only where IH does: `NXPAGE`, a call, a return, a skip. The pieces that run along the program (numbers, strings, skipping) need the same.

**4. The RAM on a battery.** An AS6C1008-55PCN has a second chip select, CE2, that wants a 1. Wire it to `/RST`: the DS1813 pulls that low before 5 V is gone, so the RAM is shut before the GALs go mad. `/CE1` as `/CE` above. RAM's VCC from 5 V through one Schottky and from the cell through another: it runs at 4.7 V. A15 and A16 to ground, or to a second row bit one day. A 62256 can't do it without a transistor: it has one chip select, and with idea 1a the dead oscillator would hold it low.

**5. CTS#.** `RDY.R = /J * I7 * I6 * I5 * I4 * I3 * /I2 + J * RDY`: on in a `JRH`, held through its second byte, off with anything else. `GK0: JRH GK0` keeps it on, and it drops two cycles after a start bit. The samples use `JRL` already. The pin is low for "send". Not known: whether the cable stops after the character it is in, or sends up to three more.

**6, in outline.** CTL sends `X = RST + /J * I7 * I6 * I5 * T`, not registered, where N8 was. PC loads bits 8 and 9 from D0 and D1 in the first byte when X is on. LD and X together are reset.

## Looked good, and failed

- **A14 from ROM bank bit B11** (a wire, nothing else): the code in ROM banks 2 and 3 would see other stacks and registers.
- **A14 from I4**, so the registers get a row of their own: works, gains 4 registers. Idea 1b has it inside.
- **The new row bit from the carry** at an `LDM`, with no change to the ALU: an `LDM` inside a long sum would change halves.
- **The row bit as a part of `LDM`'s shift**: MAR would have to read a line that is let go during an `LDM`, and it reads 1.
- **A diode from I4 to A14** in place of letting go: 2.1 V on paper where the RAM wants 2.2, and 1.9 mA from the ROM.
- **A capacitor across R2-R5**: helps only when the ROM's bit changes. When the RAM held the line away from a bit that stays, the resistor has to move the capacitor too: 334 ns for 114.
- **The clock straight to the GALs, `/WE` still from CTL**: the write ends 15 ns after the address moves.
- **`/OE` from one bit of the code** and a diode for J: five codes must keep the RAM quiet, and no single bit says so.
- **DQ4-DQ7**: in a read both halves of the byte talk at once. It needs a second bus or a switch, which is a chip.
- **PC of 8 bits, the page in CTL**: frees two outputs and takes one back for the carry. Idea 6 gives the same for less.
- **TX as A14; N9 as CTS# through an RC**: short pulses that the other side may see.
- **An SD card**: three outputs, an input, 3.3 V. **Writing the flash in place**: the machine runs from it.
- **Packing 7-bit characters**, 8 in 7 bytes: 144 characters more, for a shifter in every fetch.
