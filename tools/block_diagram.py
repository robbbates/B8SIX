#!/usr/bin/env python3
"""Draws docs/block-diagram.svg: the machine as six blocks and two buses.        python3 tools/block_diagram.py

Change a block, a line or a word in the tables below, and run it again. x and y are in the picture's own units."""
import os
from html import escape

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'docs', 'block-diagram.svg')
WIDTH, HEIGHT = 1180, 700
TALKS, LISTENS = ('#e9defa', '#7a4fc0'), ('#d9f2e0', '#2f8f55')
INK, CODE, DATA, FAINT = '#1b2030', '#b5541c', '#2456a6', '#5b6172'
W, H = 240, 116
LEFT, MIDDLE, RIGHT, UPPER, LOWER = 30, 420, 870, 90, 440
BYTE, BUS = 276, 356                                        # where the two buses are

BLOCKS = [
    ('PC', LEFT, UPPER, LISTENS, ['22V10, 10 bits', 'Counts in every cycle', 'Loads in a jump']),
    ('ROM', MIDDLE, UPPER, TALKS, ['Flash, 16 ROM banks of 8K', 'It always talks, so it is', 'the instruction register too']),
    ('CTL', RIGHT, UPPER, LISTENS, ['22V10', 'Jumps, when the RAM talks,', 'the segment, A10, and TX']),
    ('MAR', LEFT, LOWER, LISTENS, ['22V10, 10 bits: a row', 'Takes a nibble at a time', 'Counts up']),
    ('RAM', MIDDLE, LOWER, TALKS, ['62256, a nibble of each byte', '2,048 rows of 16 nibbles', 'Row 7FF: the registers']),
    ('ALU', RIGHT, LOWER, TALKS, ['22V10', 'Holds A, 4 bits, and the carry', 'Answers a jump\'s question: T']),
]


def text(x, y, words, size=14, anchor='middle', bold=False, fill=INK):
    return f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" fill="{fill}"{" font-weight=" + chr(34) + "700" + chr(34) if bold else ""}>{escape(words)}</text>'


def line(x1, y1, x2, y2, colour=INK, width=2.5, both=False, head=True):
    marker = f' marker-end="url(#h{colour[1:]})"' if head else ''
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{colour}" stroke-width="{width}"{marker}{f" marker-start={chr(34)}url(#h{colour[1:]}){chr(34)}" if both else ""}/>'


def main():
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {HEIGHT}" font-family="Segoe UI, Helvetica, Arial, sans-serif">',
           '<title>B8SIX: its six chips and the two buses between them</title><defs>']
    for c in (INK, CODE, DATA):
        out.append(f'<marker id="h{c[1:]}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="10" markerHeight="10" markerUnits="userSpaceOnUse" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="{c}"/></marker>')
    out.append(f'</defs><rect width="{WIDTH}" height="{HEIGHT}" fill="#ffffff"/>')
    for y, words, colour in ((BYTE, "The ROM's byte, 8 bits: code and column", CODE), (BUS, 'Data bus, 4 bits', DATA)):
        out.append(f'<rect x="{LEFT}" y="{y}" width="{WIDTH - 2 * LEFT}" height="26" fill="#ffffff" stroke="{colour}" stroke-width="2"/>')
        out.append(text(735, y + 18, words, 14, bold=True, fill=colour))
    for name, x, y, (fill, edge), lines in BLOCKS:
        out.append(f'<rect x="{x}" y="{y}" width="{W}" height="{H}" rx="10" fill="{fill}" stroke="{edge}" stroke-width="1.5"/>')
        out.append(text(x + W / 2, y + 28, name, 18, bold=True))
        out += [text(x + W / 2, y + 52 + 20 * i, words) for i, words in enumerate(lines)]
    low, top = UPPER + H, LOWER
    a = [line(LEFT + W, UPPER + 58, MIDDLE, UPPER + 58), text((LEFT + W + MIDDLE) / 2, UPPER + 48, 'address, 10 bits', 13),
         line(LEFT + W, LOWER + 58, MIDDLE, LOWER + 58), text((LEFT + W + MIDDLE) / 2, LOWER + 48, 'row, 10 bits', 13),
         # the eleventh bit of the row, from CTL. And the clock, which puts the RAM to sleep in the first half of a cycle
         line(RIGHT + 24, low, RIGHT + 24, 406, head=False), line(RIGHT + 24, 406, MIDDLE + 215, 406, head=False), line(MIDDLE + 215, 406, MIDDLE + 215, top), text(MIDDLE + 226, 424, 'A10, the eleventh', 12, 'start'),
         line(MIDDLE + W - 60, UPPER - 30, MIDDLE + W - 60, UPPER, INK, 1.5), text(MIDDLE + W - 60, 52, '4 toggles: which ROM bank', 12),
         line(RIGHT, UPPER + 58, MIDDLE + W, UPPER + 58), text((RIGHT + MIDDLE + W) / 2, UPPER + 48, 'segment, 3 bits', 13),
         # the ROM's byte
         line(MIDDLE + 90, low, MIDDLE + 90, BYTE, CODE), line(LEFT + 70, BYTE, LEFT + 70, low, CODE), line(RIGHT + 120, BYTE, RIGHT + 120, low, CODE),
         line(LEFT + 70, BYTE + 26, LEFT + 70, top, CODE), line(MIDDLE + 60, BYTE + 26, MIDDLE + 60, top, CODE), line(RIGHT + 60, BYTE + 26, RIGHT + 60, top, CODE),
         text(LEFT + 78, 246, 'high nibble', 12, 'start', fill=CODE), text(LEFT + 62, 420, 'code', 12, 'end', fill=CODE),
         text(MIDDLE + 52, 420, 'column', 12, 'end', fill=CODE), text(RIGHT + 52, 420, 'code', 12, 'end', fill=CODE),
         # the data bus
         line(LEFT + 180, BUS, LEFT + 180, low, DATA), line(LEFT + 180, BUS + 26, LEFT + 180, top, DATA), line(MIDDLE + 180, BUS + 26, MIDDLE + 180, top, DATA, both=True),
         line(RIGHT + 180, BUS + 26, RIGHT + 180, top, DATA, both=True)]
    out += a
    # the four resistors, drawn as one
    x = 636
    out += [line(x, BYTE + 26, x, BYTE + 34, INK, 2, head=False), f'<rect x="{x - 7}" y="{BYTE + 34}" width="14" height="32" fill="#ffffff" stroke="{INK}" stroke-width="2"/>',
            line(x, BYTE + 66, x, BUS, INK, 2, head=False), text(x + 16, BYTE + 48, '4 × 2.2k: when nobody talks on the data', 12, 'start', fill=FAINT),
            text(x + 16, BYTE + 64, "bus, it has the ROM's low nibble", 12, 'start', fill=FAINT)]
    out += [line(x0, UPPER - 30, x0, UPPER, INK, 1.5) for x0 in (LEFT + 60, LEFT + 170, RIGHT + 60, RIGHT + 110)] + [line(RIGHT + 180, UPPER, RIGHT + 180, UPPER - 30, INK, 1.5)]
    out += [text(LEFT + 60, 52, 'LD', 12), text(LEFT + 170, 52, 'GO', 12), text(RIGHT + 60, 52, 'T', 12), text(RIGHT + 110, 52, 'CLK', 12), text(RIGHT + 180, 52, 'TX, LD, GO, J', 12)]
    y = LOWER + H
    out += [line(MIDDLE + 60, y + 30, MIDDLE + 60, y, INK, 1.5), line(MIDDLE + 120, y + 30, MIDDLE + 120, y, INK, 1.5), line(MIDDLE + 185, y + 30, MIDDLE + 185, y, INK, 1.5), line(LEFT + 60, y + 30, LEFT + 60, y, INK, 1.5),
            line(RIGHT + 60, y + 30, RIGHT + 60, y, INK, 1.5), line(RIGHT + 120, y + 30, RIGHT + 120, y, INK, 1.5), line(RIGHT + 180, y, RIGHT + 180, y + 30, INK, 1.5)]
    out += [text(MIDDLE + 60, y + 46, '/OE', 12), text(MIDDLE + 120, y + 46, '/WE', 12), text(MIDDLE + 185, y + 46, '/CE: the clock', 12), text(LEFT + 60, y + 46, 'J', 12), text(RIGHT + 60, y + 46, 'J', 12),
            text(RIGHT + 120, y + 46, 'RX', 12), text(RIGHT + 180, y + 46, 'T', 12)]
    for x, (fill, edge), words in ((30, TALKS, 'Can talk on a bus'), (230, LISTENS, 'Only listens')):
        out.append(f'<rect x="{x}" y="650" width="22" height="22" rx="4" fill="{fill}" stroke="{edge}" stroke-width="1.5"/>')
        out.append(text(x + 32, 666, words, 14, 'start'))
    out.append(text(1150, 666, 'J: this byte is the second of a jump. T: the condition holds. Clock, power and pull-ups are not drawn', 13, 'end', fill=FAINT))
    with open(OUT, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out + ['</svg>']) + '\n')
    print('docs/block-diagram.svg')


if __name__ == '__main__':
    main()
