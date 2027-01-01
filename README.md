# B8SIX

A 4-bit computer on six chips: one GAL each for the program counter, the memory address register, the ALU and the control, one ROM and one RAM.
It has a serial line but no UART, registers but no register chip, and no instruction register at all. It runs
[B8S Lite](https://github.com/robbbates/B8Script), which it takes from a terminal and keeps in RAM.

It is the small sister of [VMH11](https://github.com/robbbates/VMH11).

**It has not been built.** The GALs' fuses pass their tests in a simulator, and the ROM has run for hours on a model of them. [What only a real board can tell](docs/hardware.md#what-only-a-real-board-can-tell)
says what that leaves open.

![The six chips and the two buses between them](docs/block-diagram.svg)

## ▶ Try it now: [B8SIX in your browser](https://robbbates.github.io/B8SIX/simulator/index.html)

There is nothing to install. It has 30 programs, and it types them into the machine as you would.

Or download [`simulator/index.html`](simulator/index.html) and open it. It is one file, and it needs no network.

## Where it came from

[VMH11](https://github.com/robbbates/VMH11) has 11 chips, and it never gets a twelfth. So the only way to go was down. On the last day of 2026 I asked what would be left of it with one chip for the program counter in place of two, one for the memory address, and one for the ALU. Could the sequencer and the control share a chip? Could a program do the UART's work? A 4-bit bus would do, if that is what it takes.

It is what it takes, and the answer was six. One last choice was between a seventh chip and four resistors. I took the resistors.

## The tricks that make it work

Every chip that isn't here had a job, and something else has to do it.

| What is missing | What does its job |
|---|---|
| **The instruction register** | The ROM. Program and data have a bus each, so the ROM has nothing else to do and can hold up its byte for the whole cycle |
| **The sequencer** | Nothing. An instruction takes one cycle, so there is no sequence. A jump takes two, and one flip-flop remembers that |
| **The registers** | The RAM's last row. For a register, the address chip lets go of its ten lines, and resistors pull them all up. That is row `3FF`, and the address chip still knows where it was |
| **The other half of a RAM address** | The instruction. Its low nibble goes straight from the ROM to the RAM, and picks one of the 16 nibbles in a row |
| **A buffer from the ROM to the data bus** | Four resistors. Anybody who talks on the bus is stronger than they are. When nobody talks, the bus says what the ROM says, and that is how a constant gets in |
| **A pin to reset the program counter** | A combination that never means anything else: "the page of a jump" without "jump" |
| **The UART** | Counting. A bit is 48 cycles, 38,400 a second. Nothing but the program knows that there is such a thing as a character |

And one that an interpreter lives on. **A jump can take part of its address from RAM.** Four bits of every jump come in by way of the data bus. In one kind of jump the RAM talks there, and not the ROM, so one instruction goes to one of 16 places. In B8S Lite every command is a character, and a character is two nibbles. So two such jumps find the code for it, and there is no table anywhere.

What it costs is speed. The resistors are slow, and they are why the clock is 1.8432 MHz and not twice that. [How it works](docs/hardware.md) has all of this with its reasons and its nanoseconds.

## What it can do

30 programs of the [B8S Lite collection](https://github.com/robbbates/B8Script/tree/main/lite) run unchanged, and print what B8Script's reference interpreter prints, to the character:
Snake, Breakout, Life, Connect Four, Mastermind, a perfect Nim, the Mandelbrot set, 250 digits of pi.

| | B8SIX | VMH11 | Z80 |
|---|---|---|---|
| Chips | 6 | 11 | |
| Clock | 1.8432 MHz | 7.3728 MHz | 4 MHz |
| The Mandelbrot set, 78 by 22 | 29.6 s | 4.5 s | 16.0 s |
| 100 digits of pi | 50.3 s | 8.7 s | 37.2 s |

B8SIX runs the Lite versions of the two, and the others the originals, on B8Script. VMH11's and the Z80's times are from VMH11's benchmarks. B8SIX's time has the printing in it, and the Z80's has not.

What it can't do: hold a program of more than 1,008 characters, nest anything more than 15 deep, hear a key while it is busy, or keep anything when the power is off.

## What is where

| | |
|---|---|
| [`docs/hardware.md`](docs/hardware.md) | How it works, and why six chips are enough |
| [`docs/instruction-set.md`](docs/instruction-set.md) | The instructions, on one page |
| [`docs/lite.md`](docs/lite.md) | How to use it, and how the interpreter is made |
| [`docs/schematic.pdf`](docs/schematic.pdf), [`kicad/`](kicad) | The schematic |
| [`gal/`](gal) | The four GALs: `.pld` to read, `.jed` to program |
| [`rom/`](rom) | The interpreter: `lite.asm` to read, `lite.bin` to program, `lite.lst` with every address |
| [`simulator/`](simulator) | The model of the machine, and the page |
| [`tools/`](tools), [`test/`](test) | What makes all this, and what checks it |

## To make it and check it

```
python3 tools/gal.py gal/*.pld          the GALs' fuses
python3 tools/asm.py rom/lite.asm       the ROM
python3 tools/build_simulator.py        the page
python3 tools/build_kicad.py            the schematic
python3 tools/block_diagram.py          the picture above
python3 tools/timing.py                 how fast it can go

python3 test/test_gals.py               the fuses against the instruction set, half a minute
python3 test/test_rom.py                the real ROM on the fuses, a few seconds
node test/test_editor.js                the commands and the keys, a few seconds
node test/test_lite.js                  the 30 programs, a minute
python3 tools/check_kicad.py            the schematic against the design. Needs KiCad
```

## Licence

B8SIX is copyright 2026 Robb Bates ([@robbbates](https://github.com/robbbates)), under the [PolyForm Noncommercial License 1.0.0](LICENSE.md).

- **Build one, change it, share it, learn from it,** for anything that isn't commercial.
- **The licence and the credit go with every copy,** with the `Required Notice:` line at the top of [`LICENSE.md`](LICENSE.md).
- **To sell it, or something made of it,** ask first.

[B8Script](https://github.com/robbbates/B8Script) and the B8S Lite programs are mine too, under the same licence in their own repository.

## AI content disclaimer

The questions, the choices and the direction of B8SIX are mine, and so are VMH11 and B8Script, which it is made from. Much of the work here was done with the help of AI: the logic equations, the interpreter, the simulator, the tests and the documentation.

I have one rule for that. I must understand all the code and every circuit, so they are written plainly, and every trick is explained. If you don't understand the design, you don't own it. If something here is wrong, that's on me, not the tool.

I know some people prefer to build without AI, and I respect that. For me, it shortens the distance between an idea and a working machine, which leaves more time for exploring, and exploring is the part I enjoy.

— Robb Bates
