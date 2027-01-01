#!/usr/bin/env python3
"""Draw the KiCad schematic and its symbol library.

    python3 tools/build_kicad.py

The drawing code is VMH11's. What is on the sheet is in tools/kicad_design.py, and the GALs' pins come from gal/*.pld.
"""
import json
import os
import re
import sys
import uuid

import kicad_design as design

HERE = os.path.join(design.ROOT, 'kicad')
NAME = 'b8six'
LIBRARIES = os.environ.get('KICAD_SYMBOLS', '/usr/share/kicad/symbols')
FOOTPRINTS = os.environ.get('KICAD_FOOTPRINTS', '/usr/share/kicad/footprints')
G = 2.54


def uid(*key):
    """The same part always gets the same id, so the board keeps matching the schematic."""
    return str(uuid.uuid5(uuid.NAMESPACE_URL, NAME + '/' + '/'.join(map(str, key))))


SHEET = uid('sheet')


def num(v):
    return f'{round(v, 3):g}'


# ---------------------------------------------------------------- symbols

# The sheet is docs/block-diagram.svg with every pin: the same blocks in the same places. Two buses run between the upper row and the lower
# one, the ROM's byte and the data bus, so a chip above them has those pins below, and a chip under them has them above.
# A name is that of the pin. 0 leaves a gap.
def run(name, first, last):
    return [f'{name}{i}' for i in range(first, last + 1)]


ROWS = 13                                       # pins on the left and the right of each of these, so that the rows stand level
SIDES = {
    'U1': dict(top=['~{RST}', 'LD', 'GO', 'CLK', 0, 'VCC'], left=[], right=[*run('PC', 0, 9)], bottom=[*run('I', 4, 7), 0, *run('D', 0, 3), 0, 'GND']),
    'U5': dict(top=['~{WE}', 0, 'VCC'], left=run('A', 0, 9), right=['A10', 'A11', 'A12', 0, *run('A', 13, 16)], bottom=[*run('DQ', 0, 7), 0, 0, '~{CE}', '~{OE}', 'A17', 'A18', 'GND']),
    'U4': dict(top=['CLK', '~{RST}', 'T', 0, 'NC', 0, 'VCC'], left=['B10', 'B11', 'B12'], right=['J', 'LD', 'GO', 0, '~{OE}', '~{WE}', 0, 'A10', 0, 'TX'],
               bottom=[*run('I', 0, 7), 0, 'GND']),
    'U2': dict(top=[*run('I', 4, 7), 0, *run('D', 0, 3), 0, 'VCC'], left=['NC'], right=run('A', 0, 9), bottom=['J', 'CLK', 0, 'GND']),
    'U6': dict(top=[*run('DQ', 0, 3), 0, *run('A', 11, 14), 0, 'VCC'], left=run('A', 0, 10), right=[*run('DQ', 4, 7), 0, '~{OE}', '~{WE}', '~{CE}'], bottom=['GND']),
    'U3': dict(top=[*run('D', 0, 3), 0, *run('Q', 0, 3), 0, *run('I', 4, 7), 0, 'VCC'], left=[*run('C', 0, 3), 'CY', 0, 'NC'], right=['T', 'RX'], bottom=['J', 'CLK', 0, 'GND']),
}


def block_sides(ref):
    """SIDES with the pins' numbers for their names. Every pin of the chip has to be there, once."""
    table, sides = design.CHIPS[ref][3], {}
    left_over = dict(table)
    for side, names in SIDES[ref].items():
        sides[side] = []
        for name in names:
            found = [n for n in left_over if left_over[n][0] == name]
            if name and not found:
                raise SystemExit(f'{ref} has no pin {name}, which SIDES wants on its {side}')
            for n in found if name == 'NC' else found[:1] or [0]:
                sides[side].append(n)
                left_over.pop(n, None)
    if left_over:
        raise SystemExit(f'SIDES says nothing of these pins of {ref}: {left_over}')
    return sides


def layout(ref):
    """Which pins are on the left and on the right of a chip's symbol, top to bottom.
    A 0 leaves a gap."""
    table, sides = design.CHIPS[ref][3], design.CHIPS[ref][4]
    if sides:
        return sides
    left, right = [], []
    signals = {n: v for n, v in table.items() if v[2] != 'power_in'}
    order = lambda n: [int(t) if t.isdigit() else t for t in re.split(r'(\d+)', signals[n][0].strip('~{}'))]
    clock = [n for n in signals if signals[n][0] == 'CLK' and signals[n][2] == 'input']
    data = sorted((n for n in signals if re.fullmatch(r'D\d', signals[n][0])), key=order)
    reset = [n for n in signals if signals[n][0] in ('RESET', '~{RST}') and signals[n][2] == 'input']
    unused = [n for n in signals if signals[n][2] in ('no_connect', 'passive')]
    others = [n for n in signals if signals[n][2] == 'input' and n not in clock + data + reset]
    left = clock + reset + [0] + data + [0] + others + ([0] + unused if unused else [])
    outs = [n for n in signals if signals[n][2] in ('output', 'tri_state')]
    wired = [n for n in outs if signals[n][1]]
    bus = sorted((n for n in wired if re.fullmatch(r'(PC|A|IR|Q)\d+', signals[n][0])), key=order)
    lines = sorted((n for n in wired if n not in bus), key=order)
    inside = sorted((n for n in outs if not signals[n][1]), key=order)
    right = bus + ([0] if bus and lines else []) + lines + ([0] + inside if inside else [])
    return [n for i, n in enumerate(left) if n or (i and left[i - 1])], right


def chip_symbol(ref):
    """Text of the symbol, its pins' ends {number: (x, y, side)}, and its half height and width."""
    part, name, footprint, table, _ = design.CHIPS[ref]
    sides = block_sides(ref) if ref in SIDES else None
    left, right = (sides['left'], sides['right']) if sides else layout(ref)
    rows = ROWS if sides else max(len(left), len(right))
    half = (rows + 5) // 2 * G if sides else (rows + 3) // 2 * G
    longest = max([len(re.sub(r'[~{}]', '', table[n][0])) for n in left if n] or [0]) + \
        max([len(re.sub(r'[~{}]', '', table[n][0])) for n in right if n] or [0])
    width = max(4, -(-(longest * 1.1 + 6) // (2 * G))) * G          # half the width
    if sides:                                                       # the names of the pins above and below must not meet those at the sides
        across = max(len(sides['top']), len(sides['bottom']))
        beside = max(len(re.sub(r'[~{}]', '', table[n][0])) for n in left + right + [next(iter(table))] if n)
        width = -(-(across * G / 2 + beside * 1.1 + 1) // G) * G
    ends, text = {}, []

    def pin(number, x, y, angle):
        label, _, kind = table[number]
        ends[str(number)] = (x, y, {0: 'left', 180: 'right', 270: 'top', 90: 'bottom'}[angle])
        text.append(f'(pin {kind} line (at {num(x)} {num(y)} {angle}) (length {num(G)}) (name "{'~' if kind == 'power_in' and not sides else label}" (effects (font (size 1.27 1.27)))) '
                    f'(number "{number}" (effects (font (size 1.27 1.27)))))')
    for side, x, angle in ((left, -width - G, 0), (right, width + G, 180)):
        for i, number in enumerate(side):
            if number:
                pin(number, x, half - (3 if sides else 2) * G - i * G, angle)
    for side, y, angle in (('top', half + G, 270), ('bottom', -half - G, 90)) if sides else ():
        for i, number in enumerate(sides[side]):
            if number:
                pin(number, (i - len(sides[side]) // 2) * G, y, angle)
    for number, (label, net, kind) in table.items():
        if kind == 'power_in' and not sides:
            pin(number, 0, half + G if net == '+5V' else -half - G, 270 if net == '+5V' else 90)
    assert len(ends) == len(table), (ref, set(map(str, table)) - set(ends))
    symbol = 'GAL_' + name if part.startswith('ATF') else name.replace(' ', '_')
    font = '(effects (font (size 1.27 1.27)))'
    body = (f'(symbol "{{lib}}{symbol}" (pin_names (offset 1.016)) (in_bom yes) (on_board yes)\n'
            f'(property "Reference" "{re.sub(chr(92) + "d", "", ref)}" (at {num(-width)} {num(half + 1.27)} 0) {font})\n'
            f'(property "Value" "{part}" (at {num(-width)} {num(-half - 1.27)} 0) {font})\n'
            f'(property "Footprint" "{footprint}" (at 0 0 0) (effects (font (size 1.27 1.27)) hide))\n'
            f'(property "Datasheet" "" (at 0 0 0) (effects (font (size 1.27 1.27)) hide))\n'
            f'(symbol "{symbol}_0_1" (rectangle (start {num(-width)} {num(half)}) (end {num(width)} {num(-half)}) '
            f'(stroke (width 0.254) (type default)) (fill (type background)))\n'
            f'(text "{name}" (at 0 {num(0 if sides else half - 1.6)} 0) (effects (font (size {"3 3" if sides else "1.8 1.8"}) bold))))\n'
            f'(symbol "{symbol}_1_1" ' + '\n'.join(text) + '))')
    return symbol, body, ends, half, width


def library_block(library, name):
    """A symbol's text from KiCad's own libraries."""
    text = open(os.path.join(LIBRARIES, library + '.kicad_sym')).read()
    start = text.index(f'(symbol "{name}"')
    depth, quoted, i = 0, False, start
    while True:
        c = text[i]
        if c == '"' and text[i - 1] != '\\':
            quoted = not quoted
        if not quoted:
            depth += (c == '(') - (c == ')')
        i += 1
        if depth == 0:
            return text[start:i]


def library_symbol(lib_id):
    library, name = lib_id.split(':')
    block = library_block(library, name)
    ends = {}
    for x, y, angle, number in re.findall(r'\(pin \w+ \w+\s*\(at ([-\d.]+) ([-\d.]+) (\d+)\).*?\(number "([^"]+)"', block, re.S):
        ends[number] = (float(x), float(y), {'0': 'left', '180': 'right', '270': 'top', '90': 'bottom'}[angle])
    return block.replace(f'(symbol "{name}"', f'(symbol "{lib_id}"', 1), ends


# ---------------------------------------------------------------- the drawing

class Drawing:
    def __init__(self):
        self.items, self.library, self.count, self.placed = [], {}, 0, {}

    def add(self, text):
        self.items.append(text)

    def wire(self, x1, y1, x2, y2):
        self.count += 1
        self.add(f'(wire (pts (xy {num(x1)} {num(y1)}) (xy {num(x2)} {num(y2)})) (stroke (width 0) (type default)) (uuid {uid("wire", self.count)}))')

    def text(self, words, x, y, size=1.27, bold=False):
        self.count += 1
        words = words.replace('"', '\\"').replace('\n', '\\n')
        self.add(f'(text "{words}" (at {num(x)} {num(y)} 0) (effects (font (size {size} {size}){" bold" if bold else ""}) (justify left bottom)) (uuid {uid("text", self.count)}))')

    def box(self, x1, y1, x2, y2, title):
        self.count += 1
        self.add(f'(rectangle (start {num(x1)} {num(y1)}) (end {num(x2)} {num(y2)}) (stroke (width 0.2) (type dash)) (fill (type none)) (uuid {uid("box", self.count)}))')
        self.text(title, x1 + 2, y1 + 5, 2.5, True)

    def label(self, net, x, y, side):
        self.count += 1
        angle, justify = {'left': (180, 'right'), 'right': (0, 'left'), 'top': (90, 'left'), 'bottom': (270, 'right')}[side]
        self.add(f'(label "{net}" (at {num(x)} {num(y)} {angle}) (effects (font (size 1.27 1.27)) (justify {justify} bottom)) (uuid {uid("label", self.count)}))')

    def symbol(self, lib_id, ref, value, x, y, rotation=0, footprint='', fields=None, fitted=True, numbers=()):
        if ref.startswith('#'):
            hide_ref, hide_value = True, 'FLG' in ref
        else:
            hide_ref, hide_value = False, False
        (rx, ry, rj), (vx, vy, vj) = fields or ((0, -5, ''), (0, 5, ''))

        def effects(justify, hide):
            return f'(effects (font (size 1.27 1.27)){f" (justify {justify})" if justify else ""}{" hide" if hide else ""})'
        text_angle = 0 if rotation in (0, 180) else 90      # fields turn with the symbol: turn them back
        pins = ' '.join(f'(pin "{n}" (uuid {uid(ref, "pin", n)}))' for n in numbers)
        self.add(f'(symbol (lib_id "{lib_id}") (at {num(x)} {num(y)} {rotation}) (unit 1) (in_bom {"no" if ref[0] in "#H" else "yes"}) (on_board yes) (dnp {"no" if fitted else "yes"})\n'
                 f' (uuid {uid(ref)})\n'
                 f' (property "Reference" "{ref}" (at {num(x + rx)} {num(y + ry)} {text_angle}) {effects(rj, hide_ref)})\n'
                 f' (property "Value" "{value}" (at {num(x + vx)} {num(y + vy)} {text_angle}) {effects(vj, hide_value)})\n'
                 f' (property "Footprint" "{footprint}" (at {num(x)} {num(y)} 0) (effects (font (size 1.27 1.27)) hide))\n'
                 f' (property "Datasheet" "" (at {num(x)} {num(y)} 0) (effects (font (size 1.27 1.27)) hide))\n'
                 f' {pins}\n'
                 f' (instances (project "{NAME}" (path "/{SHEET}" (reference "{ref}") (unit 1)))))')

    def power(self, net, x, y, side):
        """A +5V or GND symbol whose pin is at x, y, pointing away from the part."""
        name = net
        self.use('power:' + name)
        self.count += 1
        turn = {'+5V': {'top': 0, 'left': 90, 'bottom': 180, 'right': 270}, 'GND': {'bottom': 0, 'right': 90, 'top': 180, 'left': 270}}[net][side]
        dx, dy = {'left': (-5, 0), 'right': (5, 0), 'top': (0, -4), 'bottom': (0, 5)}[side]
        self.symbol('power:' + name, f'#PWR{self.count:04d}', name, x, y, turn, fields=((0, 0, ''), (dx, dy, '')), numbers=['1'])

    def use(self, lib_id):
        if lib_id not in self.library:
            self.library[lib_id] = library_symbol(lib_id)
        return self.library[lib_id][1]

    def connect(self, net, x, y, side, reach=G, clear=True):
        """Take a pin's end outwards on a short wire, to a label, a power symbol, or a cross."""
        self.count += 1
        if net is None:
            self.add(f'(no_connect (at {num(x)} {num(y)}) (uuid {uid("nc", self.count)}))')
            return
        dx, dy = {'left': (-1, 0), 'right': (1, 0), 'top': (0, -1), 'bottom': (0, 1)}[side]
        if net in ('+5V', 'GND') and dx and clear:
            reach = 4 * G                               # clear of the labels above and below
        x2, y2 = x + dx * reach, y + dy * reach
        self.wire(x, y, x2, y2)
        if net in ('+5V', 'GND'):
            self.power(net, x2, y2, side)
        else:
            self.label(net, x2, y2, side)

    def chip(self, ref, x, y):
        part, name, footprint, table, _ = design.CHIPS[ref]
        symbol, body, ends, half, width = chip_symbol(ref)
        self.library[f'{NAME}:{symbol}'] = (body.replace('{lib}', NAME + ':'), ends)
        self.symbol(f'{NAME}:{symbol}', ref, part, x, y, 0, footprint, ((-width, -half - 1.27, 'left'), (1.5, half + 1.8, 'left')),
                    ref not in design.NOT_FITTED, sorted(ends, key=int))
        for number, (px, py, side) in ends.items():
            self.connect(table[int(number)][1], x + px, y - py, side)

    def bus(self, *points):
        """A thick line from point to point."""
        for (x1, y1), (x2, y2) in zip(points, points[1:]):
            self.count += 1
            self.add(f'(bus (pts (xy {num(x1)} {num(y1)}) (xy {num(x2)} {num(y2)})) (stroke (width 0.5) (type default)) (uuid {uid("bus", self.count)}))')

    def junction(self, x, y):
        self.count += 1
        self.add(f'(junction (at {num(x)} {num(y)}) (diameter 0) (color 0 0 0 0) (uuid {uid("junction", self.count)}))')

    def onto_bus(self, net, x, y, side, at, turn):
        """From a pin's end to a bus: a wire with the net's name on it, and a slanted piece. at: where the bus is, its y for a pin above or below
        and its x for one at the side. turn: which way the slant goes, along the bus."""
        dx, dy = {'left': (-1, 0), 'right': (1, 0), 'top': (0, -1), 'bottom': (0, 1)}[side]
        self.label(net, x + dx * G / 2, y + dy * G / 2, side)       # (clear of the pin's number)
        self.count += 1
        along = {'left': -1, 'right': 1, 'top': -1, 'bottom': 1}[side] * G
        if side in ('top', 'bottom'):
            self.wire(x, y, x, at - along)
            start, size = (x, at - along), (turn * G, along)
        else:
            self.wire(x, y, at - along, y)
            start, size = (at - along, y), (along, turn * G)
        self.add(f'(bus_entry (at {num(start[0])} {num(start[1])}) (size {num(size[0])} {num(size[1])}) (stroke (width 0) (type default)) (uuid {uid("entry", self.count)}))')

    def block(self, ref, x, y, buses, straight=()):
        """One of the six. buses: {the beginning of a net's name: (where its bus is, which way the slant goes)}. straight: nets whose pins at the sides are left
        open here. They come back as {(net, side): (x, y)}, and a wire goes from one chip to the next."""
        part, name, footprint, table, _ = design.CHIPS[ref]
        symbol, body, ends, half, width = chip_symbol(ref)
        self.library[f'{NAME}:{symbol}'] = (body.replace('{lib}', NAME + ':'), ends)
        self.symbol(f'{NAME}:{symbol}', ref, part, x, y, 0, footprint, ((0, -4.5, ''), (0, 4.5, '')), True, sorted(ends, key=int))
        open_ends, grounds = {}, []
        for number, (px, py, side) in ends.items():
            net, px, py = table[int(number)][1], x + px, y - py
            bus = buses.get(re.sub(r'\d+$', '', net or ''))
            if bus and net[-1].isdigit():
                self.onto_bus(net, px, py, side, *bus)
            elif net in straight and side in ('left', 'right'):
                open_ends[net, side] = (px, py)
            elif net == 'GND' and side == 'bottom':
                grounds.append((px, py))
            else:
                self.connect(net, px, py, side)
        grounds.sort()
        for i, (px, py) in enumerate(grounds):                  # those that stand side by side share one symbol
            self.wire(px, py, px, py + G)
            if i + 1 < len(grounds):
                self.wire(px, py + G, grounds[i + 1][0], py + G)
                if i:
                    self.junction(px, py + G)
            else:
                self.power('GND', px, py + G, 'bottom')
        return open_ends

    def straight(self, net, a, b):
        """One straight wire from chip to chip, with its name on it."""
        assert abs(a[1] - b[1]) < .01, (net, a, b)
        self.wire(*a, *b)
        self.label(net, min(a, b)[0] + G, a[1], 'right')

    def small(self, ref, x, y, rotation=0, fields=None, reach=G, flat=None):
        """A part from KiCad's libraries. Rotation is anticlockwise, in degrees."""
        lib_id, value, footprint, table = design.SMALL[ref]
        ends = self.use(lib_id)
        self.symbol(lib_id, ref, value, x, y, rotation, footprint, fields, True, sorted(ends))
        turned = {0: lambda a, b: (a, b), 90: lambda a, b: (-b, a), 180: lambda a, b: (-a, -b), 270: lambda a, b: (b, -a)}[rotation]
        order = ['left', 'bottom', 'right', 'top']              # anticlockwise from the left
        for number, (px, py, side) in ends.items():
            qx, qy = turned(px, py)
            self.connect(table[int(number)], x + qx, y - qy, order[(order.index(side) + rotation // 90) % 4], reach, ref[0] == 'J')



def draw():
    d = Drawing()
    g = lambda v: round(v / G) * G                              # keep to the 2.54 grid
    upper, byte, data, lower = g(66), g(112), g(140), g(186)    # the upper chips, the ROM's byte, the data bus, the lower chips
    wide = lambda ref: chip_symbol(ref)[4] + G                  # from a chip's middle to the end of its pins at the side
    reach = 6 * G                                               # from there to a bus
    first = g(92)                                               # the bus between PC and ROM, and the one between MAR and RAM
    spot = {'U1': first - reach - wide('U1'), 'U5': first + reach + wide('U5'), 'U2': first - reach - wide('U2'), 'U6': first + reach + wide('U6')}
    spot.update(U4=g(272), U3=g(272))
    right_end = 352
    d.box(12, 24, first - 1.5, byte - 4, 'PC')
    d.box(first + 1.5, 24, g(206), byte - 4, 'ROM')
    d.box(g(206) + 3, 24, right_end, byte - 4, 'CONTROL (CTL)')
    d.box(12, data + 4, first - 1.5, 232, 'MAR')
    d.box(first + 1.5, data + 4, g(206), 232, 'RAM')
    d.box(g(206) + 3, data + 4, right_end, 232, 'ALU')
    d.block('U1', spot['U1'], upper, {'I': (byte, 1), 'D': (data, 1), 'PC': (first, 1)})
    d.block('U5', spot['U5'], upper, {'I': (byte, 1), 'PC': (first, 1)})
    d.block('U4', spot['U4'], upper, {'I': (byte, 1)})
    d.block('U2', spot['U2'], lower, {'D': (data, 1), 'I': (byte, 1), 'A': (first, 1)})
    d.block('U6', spot['U6'], lower, {'D': (data, 1), 'I': (byte, 1), 'A': (first, 1)})
    d.block('U3', spot['U3'], lower, {'D': (data, 1), 'I': (byte, 1)})
    # the buses
    d.bus((14, byte), (right_end, byte))
    d.label('I[0..7]', g(226), byte, 'right')
    d.text("THE ROM'S BYTE", g(300), byte - 0.8, 2, True)
    d.bus((14, data), (right_end, data))
    d.label('D[0..3]', g(226), data, 'right')
    d.text('4-BIT DATA BUS', g(300), data - 0.8, 2, True)
    tall = (ROWS + 5) // 2 * G
    d.bus((first, upper - tall + 3 * G), (first, upper - tall + 14 * G))
    d.label('PC[0..9]', first, upper - tall + 3 * G, 'right')
    d.bus((first, lower - tall + 3 * G), (first, lower - tall + 14 * G))
    d.label('A[0..10]', first, lower - tall + 3 * G, 'right')
    # R2 to R5, from one bus to the other
    for i in range(4):
        x, middle = g(196) + i * 5 * G, (byte + data) / 2
        middle = g(middle)
        ends = d.use('Device:R')
        lib, value, footprint, table = design.SMALL[f'R{i + 2}']
        d.symbol(lib, f'R{i + 2}', value, x, middle, 0, footprint, ((1.8, -1.3, 'left'), (1.8, 1.3, 'left')), True, sorted(ends))
        top, bottom = middle - ends['1'][1], middle - ends['2'][1]
        d.onto_bus(f'I{i}', x, top, 'top', byte, 1)
        d.onto_bus(f'D{i}', x, bottom, 'bottom', data, 1)
    d.text('When neither the RAM nor A talks, these\nput the ROM\'s low nibble on the data bus', g(146), byte + 13, 1.5)
    beside = lambda dx=2.5: ((dx, -1.3, 'left'), (dx, 1.3, 'left'))
    # the parts around it
    d.box(12, 238, 84, 286, 'PULL-UPS OF THE ROW')
    d.small('RN1', g(44), g(264), 0, ((-20, 0, ''), (-20, 3, '')))
    d.small('R7', g(75), g(264), 0, beside())
    d.text('When MAR lets go: row 7FF, the registers', 16, 284, 1.5)
    d.box(87, 238, 172, 286, 'RESET AND CLOCK')
    d.chip('U7', g(100), g(262))
    d.small('SW1', g(125), g(252), 0, ((0, -4, ''), (0, 4, '')))
    d.chip('X1', g(141), g(264))
    d.small('R1', g(160), g(252), 90, ((0, -3, ''), (0, 3, '')))
    d.text('To all four GALs, and to the RAM: a write ends with the edge', 90, 284, 1.5)
    d.box(175, 238, 226, 286, 'SERIAL LINE')
    d.small('J1', g(192), g(262), 180, ((0, -11, ''), (0, 11, '')))
    d.small('R6', g(219), g(258), 0, beside())
    d.text('J1: TTL-232R-5V, black on pin 1', 178, 284, 1.5)
    d.box(229, 238, 300, 286, 'ROM BANK TOGGLES')
    for k in range(4):
        d.small(f'SW{k + 2}', g(246) + k % 2 * 10 * G, g(253) + k // 2 * 6 * G, 180, ((0, -5.2, ''), (0, 5.4, '')))
    d.small('RN2', g(292), g(262), 0, ((0, -11, ''), (0, -8.5, '')))
    d.text('At +5V a toggle counts what it says', 232, 284, 1.5)
    edge = right_end + 4
    d.box(edge, 24, 407, 232, 'POWER')
    d.small('J2', g(374), g(44), 0, ((0, -7, ''), (0, 7.5, '')))
    d.small('F1', g(384), g(62), 90, ((0, -3.5, ''), (0, 3.5, '')))
    d.small('D1', g(366), g(84), 90, beside(8.5))
    d.small('R8', g(386), g(80), 0, beside())
    d.small('D2', g(386), g(100), 90, beside(8.5))
    d.small('JP1', g(390), g(120), 0, ((3, -1.3, 'left'), (3, 1.3, 'left')))
    d.text('Fit CABLE POWER for 5 V from the\nUSB cable, and then nothing on J2', edge + 2, 130, 1.3)
    for i, ref in enumerate(list(design.DECOUPLES) + ['C8']):
        x, y = g(edge + 6) + i % 3 * 6 * G, g(150) + i // 3 * 10 * G
        d.small(ref, x, y, 0, beside())
        if ref in design.DECOUPLES:
            d.text(design.DECOUPLES[ref], x + 2.5, y + 5, 1.2)
    for n, (net, x) in enumerate((('+5V', 368), ('GND', 386))):
        d.use('power:PWR_FLAG')
        x, y = g(x), g(219)
        d.symbol('power:PWR_FLAG', f'#FLG{n + 1}', 'PWR_FLAG', x, y, 0, fields=((0, 0, ''), (0, -4, '')), numbers=['1'])
        d.wire(x, y, x, y + G)
        d.power(net, x, y + G, 'bottom')
    title = (f'(title_block (title "B8SIX") (date "2027-01-01") (rev "2") (company "Robb Bates")\n'
             f'(comment 1 "A 4-bit computer on six chips") (comment 2 "Drawn by tools/build_kicad.py from the GAL sources"))')
    library = '\n'.join(text for text, _ in d.library.values())
    sheet = (f'(kicad_sch (version 20230121) (generator eeschema)\n(uuid {SHEET})\n(paper "A3")\n{title}\n(lib_symbols\n{library}\n)\n'
             + '\n'.join(d.items) + '\n(sheet_instances (path "/" (page "1")))\n)\n')
    write(NAME + '.kicad_sch', sheet)
    mine = '\n'.join(text.replace(NAME + ':', '', 1) for lib_id, (text, _) in d.library.items() if lib_id.startswith(NAME))
    write(NAME + '.kicad_sym', f'(kicad_symbol_lib (version 20220914) (generator kicad_symbol_editor)\n{mine}\n)\n')
    write('sym-lib-table', f'(sym_lib_table\n  (version 7)\n  (lib (name "{NAME}")(type "KiCad")(uri "${{KIPRJMOD}}/{NAME}.kicad_sym")(options "")(descr "Chips of B8SIX"))\n)\n')
    write(NAME + '.kicad_pro', json.dumps({'meta': {'filename': NAME + '.kicad_pro', 'version': 1}, 'sheets': [[SHEET, '']], 'text_variables': {},
                                           'schematic': {'meta': {'version': 1}}}, indent=2) + '\n')


def write(name, text):
    os.makedirs(HERE, exist_ok=True)
    with open(os.path.join(HERE, name), 'w') as f:
        f.write(text)


if __name__ == '__main__':
    design.check()
    draw()
    print('kicad/: schematic, symbols and project written')
