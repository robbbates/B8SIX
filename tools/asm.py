#!/usr/bin/env python3
"""The six-chip machine's assembler.

    python3 tools/asm.py rom/lite.asm          writes rom/lite.bin and rom/lite.lst

An instruction is one byte: the high four bits say what, and the low four bits say with which column or number.
A jump is two bytes. What can stand after LDA, ADC and so on:

    LDA r       a register: one of 16 nibbles that need no row     LDA [c]     column c of the row that MAR points at
    LDA #n      the number n itself

    .rombank n          the code from here on goes into ROM bank n
    .slot page,n,LDA [c]    this piece starts where JMX page,[c] lands when the nibble is n   (LDA r: where JMX page,r lands)
    .at a               this piece starts at address a of the ROM bank
    .whole              this piece may not be cut. For code that counts cycles
    .macro NAME a b / .endm     a name for a row of lines. a and b are replaced where they stand as words
    .each n 0 1 2 3 / .end      the lines between, once for each number. {n} is replaced
    NAME = 5            a name for a number

A PIECE is the code from a place that is jumped to, up to an unconditional jump. Nothing says where it has to stand but .slot and
.at, so the assembler finds it a place, and it may cut a long one in two with a JMP (2 bytes, 2 cycles).

A jump to another ROM bank is one byte here and two there: BNK n at offset k changes the ROM bank, so the next byte comes from
offset k + 1 of the other one. There the assembler puts the JMP. So it has to find a k where both are free.

A jump that looks at the serial line, JRH or JRL, has to land in the first 256 bytes of a ROM bank. hardware.md says why.
"""
import re
import sys

MEMORY = {'LDA': (0, 1, 2), 'STA': (4, 5, None), 'ADC': (8, 9, 10), 'SBC': (12, 13, None), 'AND': (None, 3, None), 'XOR': (None, 11, None), 'LDM': (None, 7, None)}
PLAIN = {'NOP': 0x60, 'INM': 0x61, 'ROR': 0x62, 'CLC': 0x64, 'OUT': 0x66}
JUMPS = {'JMP': 0xE0, 'JZ': 0xE4, 'JNZ': 0xE8, 'JC': 0xF0, 'JNC': 0xF4, 'JRH': 0xF8, 'JRL': 0xFC}


class Error(SystemExit):
    pass


def expand(lines, macros, names, depth=0):
    """Macros and .each written out. Gives (line number, label, operation, operand) for each line."""
    i = 0
    while i < len(lines):
        number, raw = lines[i]
        text = raw.split(';')[0].rstrip()
        i += 1
        if not text.strip():
            continue
        m = re.match(r'([\w.]+):\s+(\.each .*)$', text)     # a label in front of an .each
        if m:
            yield number, m[1], None, ''
            text = m[2]
        words = text.split()
        if words[0] == '.macro':
            body = []
            while lines[i][1].split(';')[0].strip() != '.endm':
                body.append(lines[i])
                i += 1
            i += 1
            macros[words[1]] = (words[2:], body)
            continue
        if words[0] == '.each':
            body, deep = [], 1                          # (one can stand inside another)
            while True:
                first = (lines[i][1].split(';')[0].split() or [''])[0]
                deep += (first == '.each') - (first == '.end')
                i += 1
                if not deep:
                    break
                body.append(lines[i - 1])
            for value in words[2:]:
                yield from expand([(n, t.replace('{' + words[1] + '}', value)) for n, t in body], macros, names, depth)
            continue
        m = re.match(r'(\w+)\s*=\s*(\S+)\s*$', text)
        if m:
            names[m[1]] = value_of(m[2], names, number)
            continue
        m = re.match(r'(?:([\w.]+):)?\s*(\S+)?\s*(.*)$', text)
        label, operation, operand = m[1], m[2], m[3].strip()
        if operation in macros:
            if label:
                yield number, label, None, ''
            formal, body = macros[operation]
            actual = operand.split(',') if operand else []
            if len(actual) != len(formal):
                raise Error(f'line {number}: {operation} wants {len(formal)} words after it')
            swap = dict(zip(formal, (a.strip() for a in actual)))
            tag = f'.{number}.{depth}.{i}'
            out = []
            for n, t in body:
                t = re.sub(r'\w+', lambda w: swap.get(w[0], w[0]), t)
                out.append((number, re.sub(r'@(\w+)', lambda w: w[1] + tag, t)))      # @name: a label of this macro's own
            yield from expand(out, macros, names, depth + 1)
            continue
        yield number, label, operation, operand


def value_of(text, names, number):
    if text in names:
        return names[text]
    try:
        return int(text, 0)
    except ValueError:
        raise Error(f'line {number}: what is {text}?')


class Piece:
    def __init__(self, rombank):
        self.rombank, self.items, self.fixed, self.whole, self.low = rombank, [], None, False, False

    def size(self):
        return sum(len(i['bytes']) for i in self.items)


def read(path):
    """The source as pieces. An item is what may not be cut: a byte, a jump of two, or a label."""
    names, macros, pieces = {}, {}, []
    lines = list(enumerate(open(path, encoding='utf-8').read().split('\n'), 1))
    rombank, piece, whole, fixed = 0, None, False, None

    def need():
        nonlocal piece, whole, fixed
        if piece is None:
            piece = Piece(rombank)
            piece.whole, piece.fixed = whole, fixed
            whole, fixed = False, None
            pieces.append(piece)
        return piece

    def put(number, data, **more):
        need().items.append(dict(line=number, bytes=data, label=None, to=None, far=False, **more))

    after_jmx = False
    for number, label, operation, operand in expand(lines, macros, names):
        if label:
            need().items.append(dict(line=number, bytes=[], label=label, to=None, far=False))
        if operation is None:
            continue
        if operation == '.rombank':
            rombank, piece = value_of(operand, names, number), None
        elif operation == '.whole':
            piece, whole = None, True
        elif operation == '.at':
            piece, fixed = None, value_of(operand, names, number)
        elif operation == '.slot':
            page, n, how = (w.strip() for w in operand.split(','))
            piece, fixed = None, value_of(page, names, number) * 256 + value_of(n, names, number) * 16 + (0 if '[' in how else 1)
        elif operation in PLAIN:
            put(number, [PLAIN[operation]])
        elif operation == 'BNK':
            put(number, [0x68 | value_of(operand, names, number) << 1])
        elif operation in MEMORY:
            m = re.match(r'(\[|#)?(\w+)\]?$', operand)
            if not m:
                raise Error(f'line {number}: {operation} {operand}?')
            code = MEMORY[operation][{'[': 0, None: 1, '#': 2}[m[1]]]
            n = value_of(m[2], names, number)
            if code is None or not 0 <= n < 16:
                raise Error(f'line {number}: there is no {operation} {operand}')
            put(number, [code << 4 | n])
        elif operation in JUMPS:
            put(number, [JUMPS[operation], 0], jump=operation)
            piece.items[-1]['to'] = operand
            if operation == 'JMP':
                piece = None
        elif operation == 'JMX':
            # two instructions that belong together: the jump, and the LDA whose nibble says where to
            page, what = (w.strip() for w in operand.split(','))
            m = re.match(r'(\[)?(\w+)\]?$', what)
            put(number, [0xEC | value_of(page, names, number), (0 if m[1] else 0x10) | value_of(m[2], names, number)])
            piece = None
        else:
            raise Error(f'line {number}: {operation}?')
    return pieces


def assemble(path):
    pieces = read(path)
    home = {}                                           # a label's ROM bank
    for p in pieces:
        for item in p.items:
            if item['label']:
                if item['label'] in home:
                    raise Error(f'line {item["line"]}: {item["label"]} is there twice')
                home[item['label']] = p.rombank
    serial = {i['to'] for p in pieces for i in p.items if i.get('jump') in ('JRH', 'JRL')}
    for p in pieces:
        p.low = any(i['label'] in serial for i in p.items)
    # a jump to another ROM bank. With a condition it goes by way of a JMP in this one
    stubs = {}
    for p in list(pieces):
        for item in p.items:
            if item['to'] is None:
                continue
            if item['to'] not in home:
                raise Error(f'line {item["line"]}: where is {item["to"]}?')
            if home[item['to']] == p.rombank:
                continue
            if item['jump'] == 'JMP':
                item['far'], item['bytes'] = True, [0x68 | home[item['to']] << 1]
            else:
                key = p.rombank, item['to']
                if key not in stubs:
                    stub = Piece(p.rombank)
                    name = f'{item["to"]}.from{p.rombank}'
                    stub.items = [dict(line=item['line'], bytes=[], label=name, to=None, far=False),
                                  dict(line=item['line'], bytes=[0x68 | home[item['to']] << 1], label=None, to=item['to'], far=True, jump='JMP')]
                    pieces.append(stub)
                    stubs[key] = name
                    home[name] = p.rombank
                item['to'] = stubs[key]
    rom, where, pads, placed = [[None] * 1024 for _ in range(4)], {}, [], []

    # what has to start at a certain place wants its first two bytes there free, whoever comes first
    kept = {(p.rombank, p.fixed + k) for p in pieces if p.fixed is not None for k in range(2)}

    def fits(rombank, items, a, limit=1024):
        """Can these items stand at a? Gives the places of the JMPs that go into other ROM banks, or None."""
        size = sum(len(i['bytes']) for i in items)
        if a + size > limit or any(rom[rombank][a + k] is not None or (rombank, a + k) in kept for k in range(size)):
            return None
        wants, at = [], a
        for i in items:
            if i['far']:
                other = home[i['to']]
                if at + 2 >= 1024 or any(rom[other][at + k] is not None or (other, at + k) in kept for k in (1, 2)):
                    return None
                wants.append((other, at + 1, i['to']))
            at += len(i['bytes'])
        return wants

    def put(rombank, items, a, wants):
        for other, at, to in wants:
            rom[other][at] = rom[other][at + 1] = 0
            pads.append((other, at, to))
        for i in items:
            i['at'] = a
            i['rombank'] = rombank
            if i['label']:
                where[i['label']] = a
            for byte in i['bytes']:
                rom[rombank][a] = byte
                a += 1
            placed.append(i)

    def holes(rombank):
        a = 0
        while a < 1024:
            if rom[rombank][a] is None:
                b = a
                while b < 1024 and rom[rombank][b] is None:
                    b += 1
                yield b - a, a
                a = b
            else:
                a += 1

    count = [0]

    def settle(p, items, limit):
        """Find a place for the whole of it, the tightest hole first. If there is none, cut it."""
        size = sum(len(i['bytes']) for i in items)
        for length, start in sorted(h for h in holes(p.rombank) if h[0] >= size):
            for a in range(start, start + length - size + 1):
                wants = fits(p.rombank, items, a, limit)
                if wants is not None:
                    return put(p.rombank, items, a, wants)
        if p.whole:
            raise Error(f'line {items[0]["line"]}: no place for a .whole of {size} bytes in ROM bank {p.rombank}')
        for length, start in sorted(holes(p.rombank), reverse=True):
            for a in range(start, min(start + length, limit)):
                room, n, used = min(start + length, limit) - a - 2, 0, 0
                while n < len(items) and used + len(items[n]['bytes']) <= room:
                    used += len(items[n]['bytes'])
                    n += 1
                while n and (items[n - 1]['bytes'] == [] or used < 4):      # a label goes with what follows it
                    n -= 1
                    used -= len(items[n]['bytes'])
                if not n or used < 4 or n == len(items):
                    continue
                count[0] += 1
                name = f'on{count[0]}'
                home[name] = p.rombank
                head = items[:n] + [dict(line=items[n]['line'], bytes=[0xE0, 0], label=None, to=name, far=False, jump='JMP')]
                wants = fits(p.rombank, head, a, limit)
                if wants is None:
                    continue
                put(p.rombank, head, a, wants)
                return settle(p, [dict(line=items[n]['line'], bytes=[], label=name, to=None, far=False)] + items[n:], limit)
        raise Error(f'line {items[0]["line"]}: ROM bank {p.rombank} is full: {size} bytes have no place')

    for p in pieces:                                    # first what has to stand where it stands
        if p.fixed is not None:
            kept -= {(p.rombank, p.fixed), (p.rombank, p.fixed + 1)}
            wants = fits(p.rombank, p.items, p.fixed)
            if wants is None:                           # too long for the gap to the next slot, or its JMP into another ROM bank has no place: go on elsewhere
                for n in range(len(p.items) - 1, -1, -1):
                    name = f'on{count[0] + 1}'
                    home[name] = p.rombank
                    head = p.items[:n] + [dict(line=p.items[n]['line'], bytes=[0xE0, 0], label=None, to=name, far=False, jump='JMP')]
                    if (not n or p.items[n - 1]['bytes']) and sum(len(i['bytes']) for i in head) <= 15 and fits(p.rombank, head, p.fixed) is not None:
                        count[0] += 1
                        put(p.rombank, head, p.fixed, fits(p.rombank, head, p.fixed))
                        rest = Piece(p.rombank)
                        rest.items = [dict(line=p.items[n]['line'], bytes=[], label=name, to=None, far=False)] + p.items[n:]
                        pieces.append(rest)
                        break
                else:
                    raise Error(f'line {p.items[0]["line"]}: something stands at {p.fixed:03X} of ROM bank {p.rombank} already')
            else:
                put(p.rombank, p.items, p.fixed, wants)
    loose = [p for p in pieces if p.fixed is None]
    for p in sorted(loose, key=lambda p: (not p.low, not p.whole, -p.size())):
        settle(p, p.items, 256 if p.low else 1024)
    # every label has its place now: fill in the jumps
    def jump(rombank, at, code, to):
        target = where[to]
        rom[rombank][at], rom[rombank][at + 1] = code | target >> 8, (target >> 4 & 15) | (target & 15) << 4
    for i in placed:
        if i['to'] and not i['far']:
            jump(i['rombank'], i['at'], i['bytes'][0], i['to'])
            if i['jump'] in ('JRH', 'JRL') and where[i['to']] > 255:
                raise Error(f'line {i["line"]}: {i["to"]} is not in the first 256 bytes')
    for other, at, to in pads:
        jump(other, at, 0xE0, to)
    image = bytes(b if b is not None else 0x60 for r in rom for b in r)
    return image, [sum(b is not None for b in r) for r in rom], placed, pads, where, home


NAMES = ['LDA [{}]', 'LDA {}', 'LDA #{}', 'AND {}', 'STA [{}]', 'STA {}', None, 'LDM {}', 'ADC [{}]', 'ADC {}', 'ADC #{}', 'XOR {}', 'SBC [{}]', 'SBC {}']


def name_of(rom, at):
    """One instruction as text, and how many bytes it has. at: the ROM bank times 1024, plus the address."""
    byte, after = rom[at], rom[at & ~1023 | at + 1 & 1023]
    if byte < 0xE0:
        if byte >> 4 == 6:
            n = byte & 15
            words = [f'BNK {n >> 1 & 3}'] if n & 8 else [w for w, on in (('ROR', n >> 1 == 1), ('CLC', n >> 1 == 2), ('OUT', n >> 1 == 3)) if on]
            return ' '.join(words + ['INM'] * (n & 1)) or 'NOP', 1
        return NAMES[byte >> 4].format(byte & 15), 1
    if byte >> 2 == 0x3B:
        return f'JMX {byte & 3},' + NAMES[after >> 4].format(after & 15)[4:], 2
    name = [k for k, v in JUMPS.items() if v == byte & 0xFC][0]
    return f'{name} {(byte & 3) << 8 | (after & 15) << 4 | after >> 4:03X}', 2


def main():
    path = sys.argv[1]
    image, used, placed, pads, where, home = assemble(path)
    base = path[:-4]
    open(base + '.bin', 'wb').write(image)
    source = open(path, encoding='utf-8').read().split('\n')
    at = {}
    for i in placed:
        at.setdefault((i['rombank'], i['at']), [None, []])
        if i['label']:
            at[i['rombank'], i['at']][1].append(i['label'])
        if i['bytes']:
            at[i['rombank'], i['at']][0] = i
    for other, a, to in pads:
        at[other, a] = [dict(line=None, to=to), []]
    with open(base + '.lst', 'w', encoding='utf-8') as f:
        f.write('; Made by tools/asm.py. ROM bank:address, the bytes, the instruction, and the comment of the line it is from.\n'
                '; A JMP with nothing behind it was put in by the assembler: a piece goes on elsewhere, or a jump comes in from another ROM bank.\n')
        for (rombank, a), (item, labels) in sorted(at.items()):
            for label in labels:
                f.write(f'{label}:\n')
            if item:
                text, size = name_of(image, rombank * 1024 + a)
                if item.get('to'):
                    text = re.sub(r' [0-9A-F]{3}$', ' ' + item['to'], text) if not item.get('far') else f'{text}      -> {item["to"]}'
                note = source[item['line'] - 1].partition(';')[2].strip() if item['line'] else ''
                f.write(f'{rombank}:{a:03X}  {image[rombank * 1024 + a]:02X} {format(image[rombank * 1024 + a + 1], "02X") if size == 2 else "  "}  {text:<24}{"; " + note if note else ""}'.rstrip() + '\n')
    print(f'{base}.bin: ' + ', '.join(f'{u} of 1024' for u in used) + f' bytes in the four ROM banks, {sum(used)} in all')


if __name__ == '__main__':
    main()
