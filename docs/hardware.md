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
| **Reaching 32K nibbles of RAM with a register of 10 bits** | MAR only says which **row**, and CTL has the eleventh bit of it. The instruction itself says which of the 16 **columns**: its low nibble goes straight from the ROM to the RAM |
| **Registers** | For a register's instruction MAR and CTL let go of the row's lines. Eleven resistors pull them up, and that is row `7FF`. So the last row is 16 registers, and MAR keeps its place meanwhile |
| **Getting a constant from the ROM to the data bus** | Four resistors between the two. Whoever talks on the data bus is much stronger than they are. When nobody does, the bus has what the ROM's low nibble says |

## The six

| | Chip | Does |
|---|---|---|
| **PC** | 22V10 | 10 bits. Counts in every cycle, and loads in a jump |
| **MAR** | 22V10 | 10 bits, a row of the RAM. Takes four bits at a time, and can count up |
| **ALU** | 22V10 | Holds A, 4 bits, and the carry. Adds, subtracts, AND, XOR, shifts right, and says if a jump's condition holds |
| **CTL** | 22V10 | Remembers a jump's first byte. Says when the RAM talks and when it is written. Holds three bits for the segment, the row's eleventh bit, and the bit that is on the serial line |
| **ROM** | 29F040 or 29F010 | 128K of it can be used: 16 ROM banks of 8K, and four toggles say which. A ROM bank has 8 **segments** of 1K |
| **RAM** | 62256 | All 32K addresses, a nibble at each: 2,048 rows of 16 |

With them go an oscillator, a reset chip with three legs, 15 resistors of 2.2k, the toggles, what the power needs, and the capacitors. [The schematic](schematic.pdf) has all of it.

There are hardly any control lines. PC, MAR and the ALU look at the ROM's byte themselves, and each knows which codes are its own.

## One cycle

1. The clock rises. PC goes on, and 78 ns later the ROM has the next byte out.
2. The column is at the RAM already, for it is in that byte. MAR drives the row, or lets go of it.
3. The clock falls, and the RAM wakes up. It talks, or A does, or nobody. The ALU works out what it would make of it.
4. The clock rises. If the instruction was a store, this is what ends the write. And A, the carry, MAR, PC and CTL take what is ready for them.

**The oscillator is on the RAM's `/CE`.** That does three things, and none of them costs an output:

- **A write ends with the clock's own edge.** The registers, which change the address and the data, change after it, by 2 ns at the least. The RAM wants both to stay for 0 ns. (`/WE` alone could not promise that: it comes out of a chip, as late as the registers.)
- **The RAM and A never talk at once.** While the ROM's byte changes, and its outputs pass through codes that nobody meant, the RAM is asleep.
- **The resistors can begin at once.** The RAM lets go of the bus 20 ns after the edge, before the new byte is even there.

Before that the clock went through CTL, and that took one of its ten outputs. It is the one that is the row's eleventh bit now. So the wire doubled the memory.

**The row's eleventh bit, A10.** A row comes in by three `LDM`s, the highest nibble first. MAR is full after ten bits. So CTL takes the eleventh, which is bit 2 of the first nibble. Two questions are in that:

| | |
|---|---|
| How does the bit get there? CTL can't see the data bus | By way of T. That line answers a jump's question, and in an `LDM` there is none. So the ALU puts bit 2 of the bus on it |
| How does CTL know that it is the first of the three? | By the register's number. It takes the bit if the number ends in binary 10: 2, 6, 10 or 14. So a row's top nibble has to be in one of those, and the other two never are. The assembler checks it |

## Jumps

A jump is two bytes and two cycles. CTL reads the first one, and the ALU answers on the line T if the condition holds. The ALU has to look at A and the carry for that, and gets to know which condition from the data bus: nobody talks, so the nibble is there.

**The page changes at once.** If the condition holds, CTL says so on the line **GO** while the first byte is still there, and PC takes the page, its bits 8 and 9, straight from the bus. So nobody has to remember them. But it also means that **the second byte comes from the page that is jumped to**, at the address after the first one's. If the condition doesn't hold, PC just counts, and what it finds there is passed over. It sounds
mad, and the assembler does the work. What it gains is two outputs of CTL, and they are two bits of the segment.

At the end of the cycle CTL takes down two things: **J**, "the next byte is no instruction", which keeps the ALU and MAR still, and **LD**, "jump". In the second cycle PC loads the rest of itself from two sides:

| Bits of PC | Come from |
|---|---|
| 0 to 3 | The byte's **high** nibble, from the ROM |
| 4 to 7 | The **data bus**. Nobody talks, so that is the byte's low nibble |

**Why by way of the data bus?** Because then somebody can talk there. In `JMX` the second byte is an instruction after all: an `LDA` from RAM. CTL leaves J off for it, and LD on. So the RAM puts a nibble on the bus, and PC takes it as four bits of the address. It is a jump to one of 16 places, 16 bytes apart. An
interpreter lives on that, and here it costs no chip and no line.

**From one segment to another** there is no jump. `SEG` changes the three bits at once, so the next byte comes from the next address, but of the other segment. There has to be a jump there. The assembler sees to that. If two segments want to go to the same place, one such jump can do for both.

## The serial line

`OUT` puts the carry on the line TX, and it stays there until the next `OUT`. `JRH` and `JRL` jump if the line RX is high or low. Everything else about a UART is counting cycles: a bit is 48 of them, which makes 38,400 bits a second. [`rom/shared/serial.asm`](../rom/shared/serial.asm) does it. While a character goes out, the same loop looks for one that comes in.
On the model it understands a sender that is up to 3% too slow or 6% too fast.

**`JRH` and `JRL` have to stay in their page of 256 bytes.** RX changes whenever it likes, and it may do so just as the clock rises. Then one register may have seen the old level, and another one the new. So these two don't say GO. The page stays, and only LD depends on RX. One register can't disagree with itself. The assembler keeps such code together.

## Reset

`/RST` sets PC to 0, by the one line in a 22V10 that does that to all its registers at once. In CTL it turns J on, so that nobody does anything, and it chooses segment 0.

`/RST` ends at any moment, and the chips may not all see it at the same edge. Then the first bytes of the ROM are done twice, or not at all. So **the first two have to be `NOP`s.** `test/test_gals.py` ends each of its resets like that, at random.

## Timing

`python3 tools/timing.py` adds it up, from datasheets:

| Path | ns |
|---|---|
| **A constant is added: A lets go of the bus, the resistors turn it over, three carries** | **478** |
| A condition that has to come over the resistors, and then the page | 463 |
| A register or a column is added: the RAM wakes up in the middle of the cycle, three carries | 408 |
| `JMX`: the RAM wakes up, and PC | 363 |

A cycle at 1.8432 MHz is 543 ns. That is 64 to spare, and the sum is a harsh one: it has the GALs' pins holding on to the old level until the very end, which is 4 x 40 uA against the resistors. **The resistors are what makes it slow.** With a buffer in their place, which would be a seventh chip, the next longest path would set the pace.

**Why 2.2k?** Smaller would be faster, and is not allowed:

| When | Who has to give | How much | What it promises |
|---|---|---|---|
| The RAM says 0, and the ROM's nibble 1 | The ROM, and it has to stay above 2.4 V, for that bit is the RAM's column too | 0.9 mA | 2.5 mA ([Am29F040B](https://nonprod.docs.rs-online.com/28ec/0900766b800ccfa7.pdf) and the like) |
| The RAM says 1, and the ROM's nibble 0 | The RAM | 0.9 mA | 1.0 mA ([AS6C62256](https://www.mouser.com/datasheet/2/12/AS6C62256%2023%20March%202016%20rev1.2-1288423.pdf)) |

**An SST39SF040 promises only 0.4 mA.** It may well do better. To find out: program one with `FF` at some address, put 2.2k from a data pin to ground, and measure. It wants 2.4 V or more, and better 3.

## How full the GALs are

| | Outputs, of 10 | Products, of 120 | The fullest line | Free |
|---|---|---|---|---|
| PC | 10 | 67 | `PC9`: 12 | Nothing |
| MAR | 10 | 115 | Eight of the ten have none to spare, or one | Two inputs |
| ALU | 10 | 103 | `T`: 13. The pins of `C1`, `C3`, `Q2` and `Q3` are full | One input |
| CTL | 10 | 51 | `A10`: 8 | One input |

**No output is free anywhere.** All 16 codes are taken, too.

## The toggles

Four toggles are the flash's address lines A13 to A16. So each of the 16 ROM banks is a machine of its own, and **RAM keeps what is in it** when you go from one to the next. Move them, and press RESET: the program counter doesn't know that the ROM has changed under it.

At +5V a toggle counts what it says: 8, 4, 2 and 1. RN2 holds the line low when it is open. `rom/banks.json` says what is in which ROM bank, and `tools/build_flash.py` makes `rom/flash.bin` out of it. A ROM bank that nobody has filled says that it is empty: [`rom/empty/empty.asm`](../rom/empty/empty.asm). That is the shortest program here, and a good one to read first.

## The board

[`kicad/b8six.kicad_pcb`](../kicad) is 100 by 100 mm, with every part in its place, and **no tracks yet**. The chips stand as in the picture at the top of the [README](../README.md): PC, ROM and CTL, and below them MAR, RAM and ALU. So both address buses go straight from one chip to the next.

Any input of a GAL can be on any pin, and nearly any output. `tools/build_board.py --pins` has swapped them until the connections were short, and has written the result into `gal/*.pld`. So chip, schematic and board can't disagree. KiCad's own checks find nothing wrong with where the parts are. That says nothing about how easy it is to route on two layers: nobody has tried.

## Parts

| | | |
|---|---|---|
| U1 to U4 | ATF22V10C-15PU | 4 |
| U5 | 29F040 or 29F010, 70 ns or faster, DIP: Am29F040B, MBM29F040C | 1 |
| U6 | AS6C62256-55PCN | 1 |
| U7 | DS1813-5+ | 1 |
| X1 | Oscillator, 1.8432 MHz, 5 V, DIP-14 size | 1 |
| RN1, R7 | 10 x 2.2k with a common pin, SIP-11, and one more 2.2k | 2 |
| R2 to R5 | 2.2k | 4 |
| RN2 | 4 x 10k with a common pin, SIP-5 | 1 |
| R1, R6, R8 | 33, 10k and 1k | 3 |
| C1 to C7, C8 | 100 nF, and 47 uF | 8 |
| F1, D1, D2 | Polyfuse MF-RHT200, P6KE6.8A, and an LED | 3 |
| SW1 | Button | 1 |
| SW2 to SW5 | Small toggles or slide switches with three pins at 2.54 mm | 4 |
| J1, J2, JP1 | A header for a TTL-232R-5V cable, a barrel jack for 5 V, a jumper | 3 |

Four ATF22V10C-15 may take more than the 500 mA that a USB port has to give. The CQ version takes about half. With others, use J2. F1 and D1 are VMH11's: if the supply is the wrong one, or the wrong way round, the diode takes the current and the fuse opens.

## What only a real board can tell

- **The resistors.** Their speed and the currents are sums on datasheets, and the capacitance is a guess: 52 pF on a data line. If it is not good enough, a slower oscillator and a longer count in the ROM are the way out.
- **The clock's edge at the RAM.** A write ends with it, and the address may change 2 ns later. All the GALs' clock pins and the RAM's `/CE` are on one wire, so the board has to keep that wire short and clean. R1 is there for that.
- **The fuse files** come from VMH11's `tools/gal.py`, and have not been through another assembler.
