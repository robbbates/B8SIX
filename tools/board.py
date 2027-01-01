#!/usr/bin/env python3
"""The board, from the fuses of its four 22V10s, wired together as docs/hardware.md says.

Nothing here knows what an instruction means. Each chip is worked out from its .jed file alone, so a test on this tests the
equations, the pin numbers and the wiring together. It checks what the logic does, not how long it takes: there are no delays
here, and tools/timing.py counts those. The class Chip is VMH11's, from its tools/sim.py.
"""
import os
import random
import re

import gal

HERE = os.path.dirname(os.path.abspath(__file__))
CHIPS = ['PC', 'MAR', 'ALU', 'CTL']
WIRES = {'ALU': {f'Q{i}': f'D{i}' for i in range(4)}}           # pins whose name differs from the wire they are on


def read_jedec(path):
    fuses = [0] * 5892
    for address, bits in re.findall(r'\*L(\d+) ([01]+)', open(path).read()):
        for i, bit in enumerate(bits):
            fuses[int(address) + i] = int(bit)
    return fuses


class Chip:
    """A 22V10, turned from fuses into two Python functions: settle and clock."""

    def __init__(self, name):
        base = os.path.join(HERE, '..', 'gal', name)
        fuses = read_jedec(base + '.jed')
        _, pins, _ = gal.parse(open(base + '.pld').read())
        self.wire = {i + 1: WIRES.get(name, {}).get(pin, pin) for i, (pin, _) in enumerate(pins)}
        self.reg = {pin: random.randint(0, 1) for pin in range(14, 24)}
        s0 = {pin: fuses[5808 + 2 * (23 - pin)] for pin in range(14, 24)}       # is the output the right way up?
        s1 = {pin: fuses[5809 + 2 * (23 - pin)] for pin in range(14, 24)}       # no register behind it?
        self.registered = {pin for pin in range(14, 24) if s1[pin] == 0 and any(fuses[gal.FIRST_ROW[pin] * 44:][:44])}
        signal = {}                             # column -> what it carries
        for pin, column in gal.COLUMN.items():
            if pin >= 14 and s1[pin] == 0:
                signal[column] = f'(not reg[{pin}])'        # a register feeds back its complement
            else:
                signal[column] = f'net[{self.wire[pin]!r}]'

        def term(row):
            f = fuses[row * 44:row * 44 + 44]
            if not any(f):
                return None                     # every fuse connected: never true
            parts = [signal[c - c % 2] if c % 2 == 0 else f'(not {signal[c - 1]})' for c in range(44) if f[c] == 0]
            return ' and '.join(parts) or 'True'

        settle, clock = [], []
        for pin in range(14, 24):
            first = gal.FIRST_ROW[pin]
            terms = [t for t in (term(r) for r in range(first + 1, first + 1 + gal.TERMS[pin])) if t]
            total = ' or '.join(f'({t})' for t in terms) or 'False'
            enable = term(first)
            if enable is None:
                continue                        # never drives its pin: an input, or not used
            if s1[pin]:
                line = f'net[{self.wire[pin]!r}] = {"" if s0[pin] else "not "}({total})'
                settle.append(line if enable == 'True' else f'if {enable}: {line}')
            else:
                clock.append((pin, total))
                line = f'net[{self.wire[pin]!r}] = ' + (f'reg[{pin}]' if s0[pin] else f'(not reg[{pin}])')
                settle.insert(0, line if enable == 'True' else f'if {enable}: {line}')
        reset = term(0)                         # None: this chip doesn't use its asynchronous reset
        code = 'def settle(net, reg):\n ' + '\n '.join(settle) + '\ndef clock(net, reg):\n return {' + ', '.join(f'{p}: bool({t})' for p, t in clock) + '}'
        code += f'\ndef reset(net, reg):\n return bool({reset})'
        space = {}
        exec(code, space)
        self.settle, self.clock, self.reset = space['settle'], space['clock'], space['reset']


class Board:
    """rom: 8192 bytes. rx: a function that gives the level of the serial line in a cycle."""

    def __init__(self, rom, rx=lambda cycle: 1):
        self.rom = bytes(rom)
        self.ram = [random.randrange(16) for _ in range(32768)]
        self.chips = {name: Chip(name) for name in CHIPS}
        net = self.net = {w: False for c in self.chips.values() for w in c.wire.values()}
        net.update({f'I{i}': False for i in range(8)}, RX=True, OE=True, WE=True, RST=False)
        self.rx, self.cycles, self.address = rx, 0, 0
        for _ in range(random.randrange(2, 6)):             # reset is held for some cycles, and for two at the least
            self.cycle()
            assert net['WE'] and net['TX'], 'something happens in a reset'
        net['RST'] = True                                   # /RST ends, and it may end just as the clock rises:
        before = {name: dict(c.reg) for name, c in self.chips.items()}
        self.settle()
        self.cycle()
        for name in ('CTL', 'PC'):
            for pin, old in before[name].items():           # each register has seen it in time, or not
                if random.random() < .5 and pin in self.chips[name].registered:
                    self.chips[name].reg[pin] = old
        self.settle()
        self.cycles = 0

    def number(self, name, count):
        return sum(self.net[f'{name}{i}'] << i for i in range(count))

    def segment(self):
        return self.net['B10'] | self.net['B11'] << 1 | self.net['B12'] << 2

    def settle(self):
        """Let every signal ripple through until nothing changes."""
        net = self.net
        for _ in range(40):
            before = dict(net)
            if net['I4']:                                   # MAR and CTL have let go: RN1 pulls the lines up
                for i in range(11):
                    net[f'A{i}'] = True
            byte = self.rom[self.number('PC', 10) | self.segment() << 10]
            for i in range(8):
                net[f'I{i}'] = bool(byte >> i & 1)
            for chip in self.chips.values():
                if chip.reset(net, chip.reg):
                    chip.reg = dict.fromkeys(chip.reg, False)
                chip.settle(net, chip.reg)
            a_talks = not net['J'] and byte >> 5 == 2       # (the only thing here that knows a code: to see that not two talk)
            talks = not net['CLK'] and not net['OE']        # the oscillator is on /CE: the RAM sleeps in the first half
            assert not (a_talks and talks), 'A and the RAM both talk'
            self.address = self.number('A', 11) | (byte & 15) << 11
            if talks:
                for i in range(4):
                    net[f'D{i}'] = bool(self.ram[self.address] >> i & 1)
            elif not a_talks:                               # nobody: the four resistors, R2 to R5
                for i in range(4):
                    net[f'D{i}'] = net[f'I{i}']
            if net == before:
                return
        raise SystemExit('the signals never settled')

    def cycle(self):
        net = self.net
        net['RX'] = bool(self.rx(self.cycles))
        net['CLK'] = True
        self.settle()
        net['CLK'] = False
        self.settle()
        if not net['WE']:
            self.ram[self.address] = self.number('D', 4)
        new = {name: chip.clock(net, chip.reg) for name, chip in self.chips.items()}
        for name, chip in self.chips.items():               # the rising edge: every register at once
            chip.reg.update(new[name])
        self.settle()
        self.cycles += 1

    def state(self):
        def register(chip, name, count):
            c = self.chips[chip]
            pins = {c.wire[p]: p for p in c.registered}
            return sum(int(c.reg[pins[f'{name}{i}']]) << i for i in range(count))
        return dict(pc=self.number('PC', 10), segment=self.segment(), a=register('ALU', 'D', 4),
                    cy=int(self.net['CY']), mar=register('MAR', 'A', 10) | register('CTL', 'A1', 1) << 10, tx=int(self.net['TX']))
