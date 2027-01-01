# Hardware

## Why six chips are enough

Start with what one chip can hold, and the rest follows.

**A 22V10 has ten outputs.** So with one chip for the program counter, a program can have 1,024 places, and no more. The same goes for the memory address register.

**With one ALU chip, the machine is a 4-bit one.** A has to be on the chip's outputs. Eight bits and a carry would take nine of them, and leave one for passing carries along. VMH11 uses seven for that. Four bits leave room for everything.

**If data and program have a bus each, nobody has to remember the instruction.** The ROM has nothing else to do than to hold up the byte that is being done. So it can do that for the whole cycle, and there is no instruction
register. Then there is no fetch either, and an instruction is one cycle. And then there is no sequencer, for there is no sequence. In VMH11 that was a chip of its own.

Three things are left over, and each of them would be a chip on most machines:

| What | How it is done here |
|---|---|
| **Reaching 16K nibbles of RAM with a register of 10 bits** | MAR only says which **row**. The instruction itself says which of the 16 **columns**: its low nibble goes straight from the ROM to the RAM |
| **Registers** | For a register's instruction MAR lets go of its lines. Ten resistors pull them up, and that is row `3FF`. So the last row is 16 registers, and MAR keeps its place meanwhile |
| **Getting a constant from the ROM to the data bus** | Four resistors between the two. Whoever talks on the data bus is much stronger than they are. When nobody does, the bus has what the ROM's low nibble says |

## The six

| | Chip | Does |
|---|---|---|
| **PC** | 22V10 | 10 bits. Counts in every cycle, and loads in a jump |
| **MAR** | 22V10 | 10 bits, a row of the RAM. Takes four bits at a time, and can count up |
| **ALU** | 22V10 | Holds A, 4 bits, and the carry. Adds, subtracts, AND, XOR, shifts right, and says if a jump's condition holds |
| **CTL** | 22V10 | Remembers a jump's first byte. Says when the RAM talks and when it is written. Holds two bits for the ROM bank, and the bit that is on the serial line |
| **ROM** | 29F040 or 29F010 | 4K of it are used: 4 ROM banks of 1K |
| **RAM** | 62256 | 16K nibbles of it are used: 1,024 rows of 16 |

With them go an oscillator, a reset chip with three legs, 14 resistors of 2.2k, two others, and the capacitors. [The schematic](schematic.pdf) has all of it.

There are hardly any control lines. PC, MAR and the ALU look at the ROM's byte themselves, and each knows which codes are its own.

## One cycle

1. The clock rises. PC goes on, and some 90 ns later the ROM has the next byte out.
2. The column is at the RAM already, for it is in that byte. MAR drives the row, or lets go of it.
3. The RAM talks, or A does, or nobody. The ALU works out what it would make of it.
4. In the second half of the cycle the RAM is written, if the instruction is a store.
5. The clock rises: A, the carry, MAR, PC and CTL take what is ready for them.

**The clock goes through CTL,** as on VMH11, and comes back to CTL's own pin 1 by a wire. So every register changes a little late, and by just as much as `/WE`, which is made from the clock in the same chip. A write ends when the registers change, never after.

## Jumps

A jump is two bytes and two cycles. CTL reads the first one, and the ALU answers on the line T if the condition holds. The ALU has to look at A and the carry for that, and gets to know which condition from the data bus: nobody talks, so the nibble is there.
At the end of the cycle CTL takes down four things: **J**, "the next byte is no instruction", which keeps the ALU and MAR still, **LD**, "jump", and **N8** and **N9**, the top of the address.

In the second cycle PC loads itself from two sides:

| Bits of PC | Come from |
|---|---|
| 0 to 3 | The byte's **high** nibble, from the ROM |
| 4 to 7 | The **data bus**. Nobody talks, so that is the byte's low nibble |
| 8 and 9 | N8 and N9 |

**Why by way of the data bus?** Because then somebody can talk there. In `JMX` the second byte is an instruction after all: an `LDA` from RAM. CTL leaves J off for it, and LD on. So the RAM puts a nibble on the bus, and PC takes it as four bits of the address. It is a jump to one of 16 places, 16 bytes apart. An
interpreter lives on that, and here it costs no chip and no line.

**From one ROM bank to another** there is no jump. `BNK` changes the two bits at once, so the next byte comes from the next address, but of the other ROM bank. There has to be a jump there. The assembler sees to that, and it costs the same three bytes as a long jump on VMH11.

## The serial line

`OUT` puts the carry on the line TX, and it stays there until the next `OUT`. `JRH` and `JRL` jump if the line RX is high or low. Everything else about a UART is counting cycles: a bit is 48 of them, which makes 38,400 bits a second. [`rom/lite.asm`](../rom/lite.asm) does it in `EMIT` and `GETKEY`.
On the model it understands a sender that is up to 3% too slow or 6% too fast.

**`JRH` and `JRL` have to land in the first 256 bytes of a ROM bank.** RX changes whenever it likes, and it may do so just as the clock rises. Then one register of CTL may have seen the old level, and another one the new. For a jump to the first 256 bytes N8 and N9 stay off in any case, and only LD depends on RX. One register can't disagree with
itself. The assembler puts such code there, and stops if it can't.

## Reset

PC has no pin left for a reset. But N8 means nothing to it while LD is off, and so that is the sign: **N8 without LD sets PC to 0.** CTL does that for as long as `/RST` is low, and turns J on, so that nobody does anything.

`/RST` ends at any moment, and CTL's registers may not all see it at the same edge. Then the first byte of the ROM is either done twice, or not at all. So it has to be a `NOP`. `test/test_gals.py` ends each of its resets like that, at random.

## Timing

`python3 tools/timing.py` adds it up, from datasheets:

| Path | ns |
|---|---|
| **A constant is added: the RAM lets go of the bus, the resistors turn it over, three carries** | **513** |
| A condition that has to come over the resistors | 483 |
| A register is added: MAR lets go, the row is pulled up, RAM, three carries | 254 |
| A column of MAR's row is added | 218 |

A cycle at 1.8432 MHz is 543 ns. That is 29 to spare, and the sum is a harsh one: it has the GALs' pins holding on to the old level until the very end, which is 4 x 40 uA against the resistors. **The resistors are what makes it slow.** A buffer in their place would be a seventh chip, the next longest path is 254 ns, and the clock could be twice as fast.

**Why 2.2k?** Smaller would be faster, and is not allowed:

| When | Who has to give | How much | What it promises |
|---|---|---|---|
| The RAM says 0, and the ROM's nibble 1 | The ROM, and it has to stay above 2.4 V, for that bit is the RAM's column too | 0.9 mA | 2.5 mA ([Am29F040B](https://nonprod.docs.rs-online.com/28ec/0900766b800ccfa7.pdf) and the like) |
| The RAM says 1, and the ROM's nibble 0 | The RAM | 0.9 mA | 1.0 mA ([AS6C62256](https://www.mouser.com/datasheet/2/12/AS6C62256%2023%20March%202016%20rev1.2-1288423.pdf)) |

**An SST39SF040 promises only 0.4 mA.** It may well do better. To find out: program one with `FF` at some address, put 2.2k from a data pin to ground, and measure. It wants 2.4 V or more, and better 3.

## How full the GALs are

| | Outputs, of 10 | Inputs, of 12 | Products, of 120 | The fullest line |
|---|---|---|---|---|
| PC | 10 | 12 | 65 | `PC9`: 11 of 16 |
| MAR | 10 | 10 | 115 | Eight of the ten have none to spare, or one |
| ALU | 10 | 11 | 102 | `Q0`, `Q1`: 12 of 12, and `C1`: 8 of 8 |
| CTL | 10 | 12 | 38 | `TX`: 10 of 16 |

**No output is free anywhere.** So there can be no line for an SD card, a second ROM bank bit more, or a buffer's enable, without giving something up. Two inputs of MAR are free, and one of the ALU. All 16 codes are taken.

## Parts

| | | |
|---|---|---|
| U1 to U4 | ATF22V10C-15PU | 4 |
| U5 | 29F040 or 29F010, 70 ns or faster, DIP: Am29F040B, MBM29F040C | 1 |
| U6 | AS6C62256-55PCN | 1 |
| U7 | DS1813-5+ | 1 |
| X1 | Oscillator, 1.8432 MHz, 5 V | 1 |
| RN1 | 10 x 2.2k with a common pin, SIP-11 | 1 |
| R2 to R5 | 2.2k | 4 |
| R1, R6 | 33 and 10k | 2 |
| C1 to C7, C8 | 100 nF, and 47 uF | 8 |
| SW1, J1, J2, JP1 | Button, a header for a TTL-232R-5V cable, one for 5 V, a jumper | 4 |

Four ATF22V10C-15 may take more than the 500 mA that a USB port has to give. The CQ version takes about half. With others, use J2.

## What only a real board can tell

- **The resistors.** Their speed and the currents are sums on datasheets, and the capacitance is a guess: 52 pF on a data line. If it is not good enough, a slower oscillator and a longer count in the ROM are the way out.
- **The currents for some nanoseconds.** When the ROM's byte changes, its outputs pass through codes that nobody meant, and A and the RAM may talk at once for a moment. Nothing is written then, for that waits for the second half of the cycle.
- **The RAM's numbers** for letting go of the bus, and for how long a write has to be, are from memory of its datasheet.
- **The fuse files** come from VMH11's `tools/gal.py`, and have not been through another assembler.
