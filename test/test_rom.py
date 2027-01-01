#!/usr/bin/env python3
"""The real ROM on the fuses: switch on, type a program on the serial line, and run it. About a minute.

    python3 test/test_rom.py

The fast model has run the same ROM for hours (test/test_b8script.js). This shows that the four GALs do the same with it.
"""
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'tools'))
from board import Board

BIT = 48
random.seed(6)
rom = open(os.path.join(HERE, '..', 'rom', 'b8script', 'b8script.bin'), 'rb').read()
coming, text, state = [], '', dict(at=None, byte=0, n=0)            # coming: (cycle, level) for each change of the line


def line(cycle):
    while len(coming) > 1 and coming[1][0] <= cycle:
        coming.pop(0)
    return coming[0][1] if coming and coming[0][0] <= cycle else 1


board = Board(rom, line)


def run(until, limit):
    global text
    start = len(text)
    for _ in range(limit):
        board.cycle()
        t, s = board.cycles, state
        if s['at'] is None:
            if not board.net['TX']:
                s.update(at=t, byte=0, n=0)
        elif t - s['at'] >= BIT // 2 + s['n'] * BIT:
            if 0 < s['n'] < 9:
                s['byte'] |= board.net['TX'] << s['n'] - 1
            s['n'] += 1
            if s['n'] == 10:
                assert board.net['TX'], 'a character without its last bit'
                text += chr(s['byte'])
                s['at'] = None
                if text[start:].endswith(until):
                    return text[start:]
    raise SystemExit(f'waited for {until!r}, and saw {text[start:]!r}')


def type_in(words):
    t = board.cycles + 4000              # (nobody is as quick as the prompt)
    for c in words:
        for bit in [0] + [ord(c) >> i & 1 for i in range(8)] + [1]:
            coming.append((t, bit))
            t += BIT


run('\r\n>', 50000)
type_in('\x12')
for _ in range(9000):
    board.cycle()
program = '[F:1>(:1-F*0)]7F#" "$100~7/#"/;"$#'
type_in(program + '\x1a')
run('\r\n>', 90000)
type_in('\x07')
got = run('\r\n>', 200000)
assert got == '\r\n5040 -2\r\n-14\r\n>', got
print(f'on the fuses, {board.cycles} cycles: {program}  gives {got[2:-3]!r}')
