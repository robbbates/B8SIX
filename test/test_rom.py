#!/usr/bin/env python3
"""The real ROMs on the fuses: switch on, type a program on the serial line, and run it. Under a minute.

    python3 test/test_rom.py [0, 1 or 2]         one ROM bank, or all that have a program here

The fast model has run the same ROMs for hours (test/test_b8script.js, test/test_basic.js, test/test_lips.js). This shows that the four GALs do the same with them.
"""
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'tools'))
from board import Board

BIT = 48
# ROM bank: (the program, what it prints)
RUNS = {
    '0': ('[F:1>(:1-F*0)]7F#" "$100~7/#"/;"$#', '\r\n5040 -2\r\n-14\r\n>'),
    # numbers, a string, an array, FOR, GOSUB, IF, * and /, and a fraction: some of everything
    '1': ('10 FOR I=1 TO 3:GOSUB 40:NEXT I\r20 A$="B"+CHR$(54):PRINT A$;LEN(A$);-100/7;10*.5\r30 END\r40 A(I)=I*I*I+A(I-1)\r50 IF A(I)>8 THEN PRINT A(I);\r60 RETURN',
          '\r\n 9  36 B6 2 -14  5 \r\n>'),
    # a function that calls itself, a question, * and /, a list that is read and printed, a text, and the collector, which comes with the first pair
    '2': ('(! f (\\ (n) (? (= n 0) 1 (* n (f (- n 1))))))\r(. (f 7) " " (/ -100 7) \'(a (b) "c") ^_\'(1 2))',
          '\r\n5040 -14(a (b) "c")2\r\n>'),
}


class Terminal:
    """A board with a ROM, and somebody at the other end of the serial line."""

    def __init__(self, rom):
        random.seed(6)                                  # (what the RAM has when the power comes on)
        self.coming, self.text = [], ''                 # coming: (cycle, level) for each change of the line
        self.at, self.byte, self.n = None, 0, 0         # the character that the board is sending
        self.board = Board(rom, self.line)

    def line(self, cycle):
        coming = self.coming
        while len(coming) > 1 and coming[1][0] <= cycle:
            coming.pop(0)
        return coming[0][1] if coming and coming[0][0] <= cycle else 1

    def run(self, until, limit):
        start, board = len(self.text), self.board
        for _ in range(limit):
            board.cycle()
            t = board.cycles
            if self.at is None:
                if not board.net['TX']:
                    self.at, self.byte, self.n = t, 0, 0
            elif t - self.at >= BIT // 2 + self.n * BIT:
                if 0 < self.n < 9:
                    self.byte |= board.net['TX'] << self.n - 1
                self.n += 1
                if self.n == 10:
                    assert board.net['TX'], 'a character without its last bit'
                    self.text += chr(self.byte)
                    self.at = None
                    if self.text[start:].endswith(until):
                        return self.text[start:]
        raise SystemExit(f'waited for {until!r}, and saw {self.text[start:]!r}')

    def type_in(self, words):
        t = self.board.cycles + 4000                    # (nobody is as quick as the prompt)
        for c in words:
            for bit in [0] + [ord(c) >> i & 1 for i in range(8)] + [1]:
                self.coming.append((t, bit))
                t += BIT


# An empty ROM bank says so, and stops. It sends its characters without serial.asm
EMPTY = '\r\nEmpty ROM bank. Move the toggles, then RESET'

entries = json.load(open(os.path.join(HERE, '..', 'rom', 'banks.json')))
for bank in sys.argv[1:] or RUNS:
    program, want = RUNS[bank]
    t = Terminal(open(os.path.join(HERE, '..', 'rom', entries[bank]['file']), 'rb').read())
    t.run('\r\n>', 50000)
    t.type_in('\x12')
    for _ in range(9000):
        t.board.cycle()
    t.type_in(program + '\x1a')
    t.run('>', 300000)
    t.type_in('\x07')
    got = t.run('\r\n>', 300000)
    assert got == want, got
    print(f'{entries[bank]["name"]} on the fuses, {t.board.cycles} cycles: {got[2:-3]!r}')
if not sys.argv[1:]:
    t = Terminal(open(os.path.join(HERE, '..', 'rom', 'empty', 'empty.bin'), 'rb').read())
    assert t.run('RESET', 50000) == EMPTY, t.text
    for _ in range(5000):
        t.board.cycle()
        assert t.board.net['TX'], 'it should have stopped'
    print('an empty ROM bank: right')
