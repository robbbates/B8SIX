#!/usr/bin/env python3
"""Place the parts on a board of 100 by 100 mm, without tracks.

    python3 tools/build_board.py            write kicad/b8six.kicad_pcb, and run KiCad's checks on it. It overwrites the board: see below
    python3 tools/build_board.py --pins     choose the GALs' pins so that the connections are short, and write them into gal/*.pld.
                                            Run tools/gal.py and tools/build_kicad.py after that, and then this again

The six chips stand as they do in the schematic: PC, ROM and CTL above, MAR, RAM and ALU below. So both address buses go from one chip
straight to the next, and the two others run between the rows.
ONCE THERE ARE TRACKS ON THE BOARD, DON'T RUN THIS ANY MORE. Use "Update PCB from Schematic" in KiCad.
"""
import functools
import math
import os
import random
import re
import sys

import pcbnew

import gal
import kicad_design as design

FOOTPRINTS = os.environ.get('KICAD_FOOTPRINTS', '/usr/share/kicad/footprints')
BOARD = os.path.join(design.ROOT, 'kicad', 'b8six.kicad_pcb')
RIGHT = pcbnew.GR_TEXT_H_ALIGN_RIGHT
SIZE = 100                                      # mm, like everything here
CORNER = 50                                     # where the board's corner is on KiCad's sheet

# Each part: where KiCad puts its first pin (x, y from the board's corner), and how far it is turned, in degrees anticlockwise
SPOT = {
    'U1': (10, 11, 0), 'U5': (27, 11, 0), 'U4': (52, 11, 0),
    'U2': (10, 60, 0), 'U6': (27, 60, 0), 'U3': (52, 60, 0),
    'R2': (8.7, 43, 0), 'R3': (8.7, 46, 0), 'R4': (8.7, 49, 0), 'R5': (8.7, 52, 0),     # from the ROM's byte to the data bus
    'RN1': (22.2, 60.5, 270), 'R7': (8.7, 92.5, 0),                                     # the eleven pull-ups of the row
    'X1': (68, 51.5, 0), 'R1': (70, 57.5, 0),                                           # the clock, beside CTL and the RAM
    'U7': (52.5, 47, 0), 'SW1': (66.3, 69.5, 0),
    'J2': (86, 13, 180), 'F1': (68, 19, 0), 'D1': (68, 26, 0), 'C8': (84, 25, 0), 'R8': (68, 31, 0), 'D2': (84.5, 31, 0),
    'J1': (94, 64, 0), 'JP1': (86, 66.5, 0), 'R6': (68, 63, 0),
    **{f'SW{i}': (88 - 7.62 * (i - 2), 92, 180) for i in (2, 3, 4, 5)}, 'RN2': (71, 82, 0),       # +8 +4 +2 +1, as one writes a number
}
HOLES = [(4, 4), (SIZE - 4, 4), (4, SIZE - 4), (SIZE - 4, SIZE - 4)]


def load(footprint):
    library, name = footprint.split(':')
    return pcbnew.FootprintLoad(os.path.join(FOOTPRINTS, library + '.pretty'), name)


@functools.lru_cache(None)
def pads(footprint, angle):
    """{pin: (x, y)} of a turned part, from its first pin."""
    out = {}
    for pad in load(footprint).Pads():
        x, y = (pcbnew.ToMM(v) for v in pad.GetPos0())
        out[pad.GetNumber()] = {0: (x, y), 90: (y, -x), 180: (-x, -y), 270: (-y, x)}[angle]
    return out


def parts():
    """{reference: (footprint, value, {pin: net})}"""
    out = {ref: (footprint, part, {str(n): net for n, (_, net, _) in table.items()}) for ref, (part, _, footprint, table, _) in design.CHIPS.items()}
    out.update({ref: (footprint, value, {str(n): net for n, net in table.items()}) for ref, (_, value, footprint, table) in design.SMALL.items()})
    return out


def spots():
    """SPOT, and a capacitor above the power pin of each chip."""
    spot = dict(SPOT)
    for cap, chip in design.DECOUPLES.items():
        x, y, angle = SPOT[chip]
        pin = next(str(n) for n, (_, net, kind) in design.CHIPS[chip][3].items() if net == '+5V' and kind == 'power_in')
        dx, dy = pads(design.CHIPS[chip][2], angle)[pin]
        spot[cap] = (x + dx, y + dy - (4.6 if chip[0] == 'U' else 4), 180)
    return spot


# ---- the GALs' pins -----------------------------------------------------------------------------------------------------------------

def choose_pins():
    """Any input of a 22V10 can be on any input pin but the clock's, and any output on any output pin that has enough product terms. So they are
    swapped, one pair at a time, as long as that makes the connections shorter, and at first now and then also if it doesn't."""
    random.seed(1)
    have, spot = parts(), spots()
    at = {(ref, n): (spot[ref][0] + dx, spot[ref][1] + dy) for ref in have for n, (dx, dy) in pads(have[ref][0], spot[ref][2]).items()}
    chips, needs = {}, {}
    for name, ref in design.GAL_REFS.items():
        _, pins, equations = gal.parse(open(os.path.join(design.ROOT, 'gal', name + '.pld')).read())
        chips[ref] = pins
        needs[ref] = {e[1]: len(e[3]) for e in equations if e[2] != 'E' and e[1] not in ('AR', 'SP')}
    others = {}
    for ref, (_, _, table) in have.items():
        if ref not in chips:
            for n, net in table.items():
                if net and net not in ('GND', '+5V') and (ref, n) in at:
                    others.setdefault(net, []).append(at[ref, n])
    name_of = {ref: name for name, ref in design.GAL_REFS.items()}

    def net_of(ref, pin):
        label, low = chips[ref][pin - 1]
        return None if label in ('NC', 'GND', 'VCC') or label in design.INSIDE else design.bar(design.WIRES.get(name_of[ref], {}).get(label, label), low)

    def length(nets):
        total = 0
        for net in nets:
            ends = others.get(net, []) + [at[ref, str(pin)] for ref in chips for pin in range(1, 25) if net_of(ref, pin) == net]
            total += max(x for x, _ in ends) - min(x for x, _ in ends) + max(y for _, y in ends) - min(y for _, y in ends)
        return total
    every = {net_of(ref, pin) for ref in chips for pin in range(1, 25)} - {None}
    before = length(every)
    for turn in range(60000):
        heat = 12 * (1 - turn / 50000) if turn < 50000 else 0
        ref = random.choice(list(chips))
        side = random.choice([[2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13], list(range(14, 24))])
        a, b = random.sample(side, 2)
        pins = chips[ref]
        if a > 13 and any(needs[ref].get(pins[p - 1][0], 0) > gal.TERMS[q] for p, q in ((a, b), (b, a))):
            continue
        nets = {net_of(ref, a), net_of(ref, b)} - {None}
        old = length(nets)
        pins[a - 1], pins[b - 1] = pins[b - 1], pins[a - 1]
        worse = length(nets) - old
        if worse > 0 and (heat <= 0 or random.random() > math.exp(-worse / heat)):
            pins[a - 1], pins[b - 1] = pins[b - 1], pins[a - 1]
    print(f'the GALs\' connections: {before:.0f} mm before, {length(every):.0f} mm now')
    for name, ref in design.GAL_REFS.items():
        path = os.path.join(design.ROOT, 'gal', name + '.pld')
        lines = open(path).read().split('\n')
        words = [('/' if low else '') + label for label, low in chips[ref]]
        row = next(i for i, l in enumerate(lines) if l.startswith('CLK '))
        for k in (0, 1):
            lines[row + k] = ''.join(f'{w:<9}' for w in words[12 * k:12 * k + 12]).rstrip()
        open(path, 'w').write('\n'.join(lines))


# ---- the board ------------------------------------------------------------------------------------------------------------------------

def build():
    import build_kicad
    board = pcbnew.NewBoard(BOARD)
    mm = pcbnew.FromMM
    point = lambda x, y: pcbnew.VECTOR2I(mm(CORNER + x), mm(CORNER + y))
    netinfo = {}
    for net in sorted(design.nets()):
        netinfo[net] = pcbnew.NETINFO_ITEM(board, net if net in ('+5V', 'GND') else '/' + net)      # KiCad puts the sheet's path before a label's name
        board.Add(netinfo[net])
    spot = spots()
    for ref, (footprint, value, table) in parts().items():
        part = load(footprint)
        part.SetFPID(pcbnew.LIB_ID(*footprint.split(':')))
        part.SetReference(ref)
        part.SetValue(value)
        part.SetPath(pcbnew.KIID_PATH('/' + build_kicad.uid(ref)))
        board.Add(part)
        x, y, angle = spot[ref]
        part.SetPosition(point(x, y))
        part.SetOrientationDegrees(angle)
        for pad in part.Pads():
            if table.get(pad.GetNumber()):
                pad.SetNet(netinfo[table[pad.GetNumber()]])
        place_reference(part, ref, x, y, point, mm)
    for i, (x, y) in enumerate(HOLES):
        hole = load('MountingHole:MountingHole_3.2mm_M3')
        hole.SetFPID(pcbnew.LIB_ID('MountingHole', 'MountingHole_3.2mm_M3'))
        hole.SetReference(f'H{i + 1}')
        hole.SetValue('M3')
        hole.SetAttributes(hole.GetAttributes() | pcbnew.FP_BOARD_ONLY | pcbnew.FP_EXCLUDE_FROM_BOM | pcbnew.FP_EXCLUDE_FROM_POS_FILES)
        hole.Reference().SetVisible(False)
        board.Add(hole)
        hole.SetPosition(point(x, y))
    edge = [(0, 0), (SIZE, 0), (SIZE, SIZE), (0, SIZE), (0, 0)]
    for a, b in zip(edge, edge[1:]):
        line = pcbnew.PCB_SHAPE(board, pcbnew.SHAPE_T_SEGMENT)
        line.SetLayer(pcbnew.Edge_Cuts)
        line.SetWidth(mm(0.1))
        line.SetStart(point(*a))
        line.SetEnd(point(*b))
        board.Add(line)

    def silk(words, x, y, size=1, justify=None):
        text = pcbnew.PCB_TEXT(board)
        text.SetText(words)
        text.SetLayer(pcbnew.F_SilkS)
        text.SetPosition(point(x, y))
        text.SetTextSize(pcbnew.VECTOR2I(mm(size), mm(size)))
        text.SetTextThickness(mm(size * 0.15))
        if justify:
            text.SetHorizJustify(justify)
        board.Add(text)
    for words in WORDS:
        silk(*words)
    board.GetTitleBlock().SetTitle('B8SIX')
    board.GetTitleBlock().SetRevision('2')
    board.GetTitleBlock().SetComment(0, 'Parts placed by tools/build_board.py. Not routed')
    pcbnew.SaveBoard(BOARD, board, True)        # True: the project's settings are build_kicad.py's
    report(board)


WORDS = [('B8SIX', 86.5, 37.2, 3), ('5V DC, CENTRE +', 89, 20.2), ('CABLE', 84, 66.5, 1, RIGHT), ('POWER', 84, 69, 1, RIGHT), ('RESET', 69.6, 77),
         *((name, 92, 64 + 2.54 * i, 1, RIGHT) for i, name in enumerate(('GND', '', '', 'RX', 'TX')) if name),
         ('ROM BANK', 76.5, 79), *((f'+{1 << i}', 88 - 7.62 * i, 84.8 if i < 2 else 84.8) for i in range(4)),
         *((name, x, y, 1.5) for name, x, y in (('PC', 11, 6.4), ('ROM', 29.5, 6.4), ('CTL', 53.7, 6.4), ('MAR', 11, 55.6), ('RAM', 29.5, 55.6), ('ALU', 53.7, 55.6)))]


def place_reference(part, ref, x, y, point, mm):
    if ref[0] == 'U' and ref != 'U7':                       # in the socket: one sees it when the chip isn't there
        part.Reference().SetPosition(part.GetBoundingBox(False, False).Centre())
    if ref in ('R2', 'R3', 'R4', 'R5'):                     # they stand close together, so beside them
        part.Reference().SetPosition(point(x + 13, y))
    if ref in ('D2', 'RN2', 'C8'):
        part.Reference().SetPosition(point(x + {'D2': 7, 'RN2': 13.5, 'C8': 7.5}[ref], y))
    if ref in design.DECOUPLES:
        part.Reference().SetPosition(point(x + 3.3, y))
    if ref[:2] == 'SW' and ref != 'SW1':
        part.Reference().SetPosition(point(x, y + 2.8))


def report(board):
    """What KiCad's design rules check says. Without tracks, everything is unconnected, so that is not counted as a fault."""
    path = '/tmp/b8six-drc.txt'
    pcbnew.WriteDRCReport(board, path, pcbnew.EDA_UNITS_MILLIMETRES, False)
    text = open(path).read()
    kinds = re.findall(r'^\[(\w+)\]: (.*)$', text, re.M)
    open_ends = sum(k == 'unconnected_items' for k, _ in kinds)
    print(f'kicad/b8six.kicad_pcb: {SIZE} x {SIZE} mm, not routed. {open_ends} connections to make')
    seen = set()
    for kind, what, rest in re.findall(r'^\[(\w+)\]: (.*)\n((?:    .*\n)*)', text, re.M):
        if kind in ('unconnected_items', 'lib_footprint_issues'):       # (the second only says that this program has no library table)
            continue
        refs = re.findall(r"(?:of|Footprint|Reference) '?(\w+)", rest)
        line = f'  {kind}: {what}, ' + (' and '.join(sorted(set(refs))) or ' '.join(re.findall(r"Text '([^']*)'", rest)))
        if line not in seen:
            print(line)
        seen.add(line)


if __name__ == '__main__':
    choose_pins() if '--pins' in sys.argv else build()
