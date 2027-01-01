#!/usr/bin/env python3
"""The four GALs, from their fuses, on programs of random bytes, against the instruction set in plain Python.

    python3 test/test_gals.py            60,000 instructions, and 60 power-ups (half a minute)
    python3 test/test_gals.py 300000 7   so many, from another seed

After every instruction PC, the segment, A, the carry, MAR, TX and the RAM must be what one() and model() say. And then
simulator/machine.js, the fast model, runs the same programs, and must end up the same. That needs node.
"""
import json
import os
import random
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'tools'))
from board import Board


def one(i, ram, q):
    """An instruction of one byte. Gives the nibble that was on the data bus."""
    code, n = i >> 4, i & 15
    at = n << 11 | (2047 if code & 1 else q['mar'])         # a register, or a column of MAR's row
    a, cy, d = q['a'], q['cy'], ram[at] if code in (0, 1, 3, 7, 8, 9, 11, 12, 13) else n
    if code in (0, 1, 2):                                   # LDA
        q['a'] = d
    elif code == 3:                                         # AND
        q['a'] = a & d
    elif code in (4, 5):                                    # STA
        d = ram[at] = a
    elif code == 7:                                         # LDM
        q['mar'] = ((d & 4) << 8 if n & 3 == 2 else q['mar'] & 1024) | (q['mar'] << 4 | d) & 1023
    elif code in (8, 9, 10):                                # ADC
        q['a'], q['cy'] = a + d + cy & 15, a + d + cy >> 4
    elif code == 11:                                        # XOR
        q['a'], q['cy'] = a ^ d, 0
    elif code in (12, 13):                                  # SBC
        q['a'], q['cy'] = a - d - cy & 15, int(a - d - cy < 0)
    elif code == 6:
        what = n >> 1
        if n & 1:                                           # INM
            q['mar'] = q['mar'] & 1024 | q['mar'] + 1 & 1023
        if what & 4:                                        # SEG
            q['segment'] = what & 3 | (n & 1) << 2
        elif what == 2:                                     # CLC
            q['cy'] = 0
        elif what in (1, 3):                                # ROR, and OUT, which sends the old carry as well
            if what == 3:
                q['tx'] = cy
            q['a'], q['cy'] = a >> 1 | cy << 3, a & 1
    return d


def model(rom, ram, q, rx):
    """One instruction. Gives how many cycles it takes."""
    def fetch():
        byte = rom[q['segment'] << 10 | q['pc']]
        q['pc'] = q['pc'] + 1 & 1023
        return byte
    i = fetch()
    if i >> 5 != 7:
        one(i, ram, q)
        return 1
    which, a, cy = i >> 2 & 7, q['a'], q['cy']
    go = [True, a == 0, a != 0, True, cy, not cy, rx, not rx][which]        # JMP JZ JNZ JMX JC JNC JRH JRL
    if go and which < 6:                                    # the page changes at once: the second byte comes from there
        q['pc'] = (i & 3) << 8 | q['pc'] & 255
    page = q['pc'] & 768
    j = fetch()
    if which == 3:
        q['pc'] = page | one(j, ram, q) << 4 | j >> 4
    elif go:
        q['pc'] = page | (j & 15) << 4 | j >> 4
    return 2


def main():
    wanted, seed = (list(map(int, sys.argv[1:])) + [60000, 1][len(sys.argv) - 1:])[:2]
    random.seed(seed)
    done, seen, programs = 0, set(), []
    while done < wanted:
        rom = bytearray(random.randrange(256) for _ in range(8192))
        rom[0] = rom[1] = 0x60                              # the first two have to be NOPs: see docs/hardware.md, "Reset"
        line = [1]
        board = Board(rom, lambda cycle: line[0])
        while board.net['J'] or board.state()['pc'] == 0:   # what comes out of the reset first, CTL or PC, is open
            board.cycle()
        q, ram = board.state(), list(board.ram)
        assert q['pc'] in (1, 2) and q['segment'] == 0 and q['tx'] == 1, q
        start, levels, before = dict(q), [], list(ram)
        for _ in range(1000):
            i = rom[q['segment'] << 10 | q['pc']]
            after = rom[q['segment'] << 10 | (i & 3) << 8 | q['pc'] + 1 & 255]
            if i >> 2 == 0x3B and after >= 0xE0 or i >= 0xE0 and q['pc'] & 255 == 255:     # a jump as the second byte of a JMX, or one on the last
                # byte of a page, whose second byte would be in the page after: the assembler doesn't write that
                break
            line[0] = random.randrange(2)
            levels.append(line[0])
            for _ in range(model(rom, ram, q, line[0])):
                board.cycle()
            if board.state() != q or board.ram[board.address] != ram[board.address]:
                raise SystemExit(f'after {i:02X} {after:02X}: the fuses say {board.state()}, and it should be {q}')
            done += 1
            seen.add(i)
        assert board.ram == ram
        programs.append(dict(rom=list(rom), ram=before, start=start, rx=levels, end=dict(q), after=ram))
    print(f'{done} instructions after {len(programs)} power-ups, {len(seen)} of the 256 bytes as an instruction: the fuses and the model agree')
    script = '''const { Machine } = require(process.argv[1]); const all = JSON.parse(require('fs').readFileSync(0, 'utf8')); let n = 0;
for (const p of all) { const m = new Machine(Uint8Array.from(p.rom)); m.ram.set(p.ram);
  let level = 1; Object.defineProperty(m, 'rx', { get: () => level });
  m.pc = p.start.pc; m.segment = p.start.segment; m.a = p.start.a; m.cy = p.start.cy; m.mar = p.start.mar; m.tx = p.start.tx;
  for (level of p.rx) { m.step(); n++; }
  for (const k of ['pc', 'segment', 'a', 'cy', 'mar', 'tx']) if (Number(m[k]) !== p.end[k]) { console.log('BAD', k, m[k], p.end[k]); process.exit(1); }
  for (let i = 0; i < 32768; i++) if (m.ram[i] !== p.after[i]) { console.log('BAD RAM', i); process.exit(1); } }
console.log(n + ' instructions: simulator/machine.js agrees too');'''
    sys.exit(subprocess.run(['node', '-e', script, os.path.join(HERE, '..', 'simulator', 'machine.js')], input=json.dumps(programs).encode()).returncode)


if __name__ == '__main__':
    main()
