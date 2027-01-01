# B8SIX

A 4-bit computer on six chips: one GAL each for the program counter, the memory address register, the ALU and the control, one ROM and one RAM.
It has a serial line but no UART, registers but no register chip, and no instruction register at all. It runs
[B8S Lite](https://github.com/robbbates/B8Script), which it takes from a terminal and keeps in RAM.

It is the small sister of [VMH11](https://github.com/robbbates/VMH11).

**It has not been built.** The GALs' fuses pass their tests in a simulator, and the ROM has run for hours on a model of them. [What only a real board can tell](docs/hardware.md#what-only-a-real-board-can-tell)
says what that leaves open.

![The six chips and the two buses between them](docs/block-diagram.svg)

## Try it

Open [`simulator/index.html`](simulator/index.html) in a browser: download it, or clone this repository. It is one file. It has 30 programs, and it types them into the machine as you would.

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
