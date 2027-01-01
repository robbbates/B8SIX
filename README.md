# B8SIX

A 4-bit computer on six chips: one GAL each for the program counter, the memory address register, the ALU and the control, one ROM and one RAM.
It has a serial line but no UART, registers but no register chip, and no instruction register at all. It runs
[B8Script](https://github.com/robbbates/B8Script), all of it but the Z80 code, with an editor to write programs in.

It is the small sister of [VMH11](https://github.com/robbbates/VMH11).

**It has not been built.** The GALs' fuses pass their tests in a simulator, and the ROM has run for hours on a model of them. [What only a real board can tell](docs/hardware.md#what-only-a-real-board-can-tell)
says what that leaves open.

![The six chips and the two buses between them](docs/block-diagram.svg)

## ▶ Try it now: [B8SIX in your browser](https://robbbates.github.io/B8SIX/simulator/index.html)

There is nothing to install. It has 43 programs in B8Script, 12 in BASIC, 44 BASIC games from David Ahl's book of 1978 and 9 in Lips, and it types them into the machine as you would. Four toggles choose the language, as on the board: 0 is B8Script, 1 is BASIC, and 2 is Lips. On a phone, each game has its own keys on the screen.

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
| **The registers** | The RAM's last row. For a register, the address chip lets go of its lines, and resistors pull them all up. That is row `7FF`, and the address chip still knows where it was |
| **The other half of a RAM address** | The instruction. Its low nibble goes straight from the ROM to the RAM, and picks one of the 16 nibbles in a row |
| **A buffer from the ROM to the data bus** | Four resistors. Anybody who talks on the bus is stronger than they are. When nobody talks, the bus says what the ROM says, and that is how a constant gets in |
| **An address chip with eleven outputs** | It has ten. The control chip keeps the eleventh bit, and gets it over a line that answers questions at other times. That doubled the memory |
| **A pin to end a write at the right moment** | The oscillator. It is on the RAM's chip select, so a write ends with the clock itself |
| **A register for the page of a jump** | The place of the jump's second byte. It stands in the page that is jumped to, so nobody has to remember the page. The assembler puts it there |
| **The UART** | Counting. A bit is 48 cycles, 38,400 a second. Nothing but the program knows that there is such a thing as a character |

And one that an interpreter lives on. **A jump can take part of its address from RAM.** Four bits of every jump come in by way of the data bus. In one kind of jump the RAM talks there, and not the ROM, so one instruction goes to one of 16 places. In B8Script every command is a character, and a character is two nibbles. So two such jumps find the code for it, and there is no table anywhere.

What it costs is speed. The resistors are slow, and they are why the clock is 1.8432 MHz and not twice that. [How it works](docs/hardware.md) has all of this with its reasons and its nanoseconds.

## What it can do

43 programs of the [B8Script collection](https://github.com/robbbates/B8Script) run unchanged, and print what B8Script's reference interpreter prints, to the character:
Tetris, 2048, Breakout, Snake, a dungeon, Minesweeper, Connect Four, Qubic in three dimensions, Life, the Mandelbrot set, 250 digits of pi.

| | |
|---|---|
| A program | Up to 1,998 characters |
| The heap | 4,095 bytes |
| The stacks | 239 numbers each |
| The ROM | 16 ROM banks of 8K, and four toggles to choose one. B8Script has the first, and [a small BASIC](docs/basic.md) the second: whole numbers, strings, arrays, and games of the 1970s. [Lips](docs/lips.md) has the third: a small Lisp of single characters, with a collector, and functions that remember. **The other 13 are free** |
| When something goes wrong | It says what and where: `Z524` is a division by zero at character 524 |

| | B8SIX | VMH11 | Z80 |
|---|---|---|---|
| Chips | 6 | 11 | |
| Clock | 1.8432 MHz | 7.3728 MHz | 4 MHz |
| The Mandelbrot set, 78 by 22 | 27.7 s | 4.5 s | 16.0 s |
| 100 digits of pi | 53.9 s | 8.7 s | 37.2 s |

All of them run B8Script. VMH11's and the Z80's times are from VMH11's benchmarks. B8SIX's time has the printing in it, and the Z80's has not.

What it can't do: hear a key while it computes, or keep anything when the power is off.

## What is where

| | |
|---|---|
| [`docs/hardware.md`](docs/hardware.md) | How it works, and why six chips are enough |
| [`docs/instruction-set.md`](docs/instruction-set.md) | The instructions, on one page |
| [`docs/b8script.md`](docs/b8script.md) | How to use it: the editor's keys, the errors, and how the interpreter is made |
| [`docs/basic.md`](docs/basic.md) | The BASIC in ROM bank 1: what it has, what it hasn't, and how it is made |
| [`docs/lips.md`](docs/lips.md) | The Lisp in ROM bank 2, for somebody who has never seen one: ten small steps, all 22 characters, and how it is made |
| [`docs/schematic.pdf`](docs/schematic.pdf), [`kicad/`](kicad) | The schematic, and a board of 100 by 100 mm |
| [`gal/`](gal) | The four GALs: `.pld` to read, `.jed` to program |
| [`rom/`](rom) | `flash.bin` to program. The interpreter is in [`rom/b8script/`](rom/b8script), the BASIC in [`rom/basic/`](rom/basic), Lips in [`rom/lips/`](rom/lips), and [`rom/banks.json`](rom/banks.json) says what is in which ROM bank |
| [`simulator/`](simulator) | The model of the machine, and the page |
| [`tools/`](tools), [`test/`](test) | What makes all this, and what checks it |

![The board, with its parts in place and no tracks yet](docs/board.svg)

**The board has no tracks yet.** Its parts are where they belong, and KiCad knows all the connections. [More about it, and the parts list](docs/hardware.md#the-board).

## To make it and check it

```
python3 tools/gal.py gal/*.pld                      the GALs' fuses
python3 tools/asm.py rom/b8script/b8script.asm      the interpreter
python3 tools/asm.py rom/basic/basic.asm            the BASIC
python3 tools/asm.py rom/lips/lips.asm              Lips. After a change: tools/fit.py, for it is nearly full
python3 tools/asm.py rom/empty/empty.asm            what an empty ROM bank says
python3 tools/build_flash.py                        rom/flash.bin
python3 tools/build_simulator.py                    the page
python3 tools/build_kicad.py                        the schematic
python3 tools/build_board.py                        the board. Never after its tracks have been begun: it starts again
python3 tools/block_diagram.py                      the picture above
python3 tools/timing.py                             how fast it can go

python3 test/test_gals.py                           the fuses against the instruction set, half a minute
python3 test/test_rom.py                            the real ROMs on the fuses, a minute
node test/test_editor.js                            the editor, the errors and the events, a few seconds
node test/test_b8script.js                          the 43 programs, two minutes
node test/test_basic.js                             the BASIC against its manual, a few seconds
node test/test_lips.js                              Lips against its model and its manual, a few seconds
python3 tools/check_kicad.py                        the schematic and the board against the design. Needs KiCad
```

## Licence

B8SIX is copyright 2026 Robb Bates ([@robbbates](https://github.com/robbbates)), under the [PolyForm Noncommercial License 1.0.0](LICENSE.md).

- **Build one, change it, share it, learn from it,** for anything that isn't commercial.
- **The licence and the credit go with every copy,** with the `Required Notice:` line at the top of [`LICENSE.md`](LICENSE.md).
- **To sell it, or something made of it,** ask first.

[B8Script](https://github.com/robbbates/B8Script) and its programs are mine too, under the same licence in their own repository.

**The 44 games in [`rom/basic/ahl/`](rom/basic/ahl/README.md) are not mine.** They are from David Ahl's *BASIC Computer Games*, and he put them in the public domain in 2022. [His terms](rom/basic/ahl/LICENSE.txt).

## AI content disclaimer

B8SIX is my project. The idea, the limits it has to keep to, the choices along the way and the direction are mine, and so are VMH11, the machine it grew out of, and B8Script, the language it runs. Most of the detailed work (the circuit, logic equations, the interpreter in ROM, the simulator, code, tests and documentation) was done with AI, to my instructions.

The AI tools were used for drafting code, generating test cases, writing documentation, and exploring design ideas. I see this as part of a long tradition. Scientific calculators replaced slide rules, assemblers replaced hand-coded opcodes, optimizers tightened loops, logic minimizers fitted GAL equations, and simulators replaced breadboarding every idea. Each of those tools let builders spend less time on the mechanical parts and more time on the interesting ones. AI is the latest tool of that kind.

What hasn't changed is responsibility. The AI suggested, and I decided what to build and what to leave out. My instructions to it were specific: I must understand all the code and every circuit, so they are written plainly, and every trick they use is explained, so that I, or anyone else, can wrap their head around them. If you don't understand the design, you don't own it. Everything here has been tested in the simulator, and nothing yet on a real board. If something is wrong, that's on me, not the tool.

I know some people prefer to build without AI, and I respect that. For me, it shortens the distance between an idea and a working machine, which leaves more time for exploring, and exploring is the part I enjoy.

— Robb Bates
