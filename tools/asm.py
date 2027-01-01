#!/usr/bin/env python3
"""The six-chip machine's assembler.

    python3 tools/asm.py rom/lite.asm          writes rom/lite.bin and rom/lite.lst

An instruction is one byte: the high four bits say what, and the low four bits say with which column or number.
A jump is two bytes. What can stand after LDA, ADC and so on:

    LDA r       a register: one of 16 nibbles that need no row     LDA [c]     column c of the row that MAR points at
    LDA #n      the number n itself

    .segment n          the code from here on goes into segment n. A ROM bank has eight, of 1K
    .slot page,n,LDA [c]    this piece starts where JMX page,[c] lands when the nibble is n   (LDA r: where JMX page,r lands)
    .at a               this piece starts at address a of the segment
    .whole              this piece may not be cut. For code that counts cycles
    .macro NAME a b / .endm     a name for a row of lines. a and b are replaced where they stand as words
    .each n 0 1 2 3 / .end      the lines between, once for each number. {n} is replaced
    .text A B NAME "words"  the instructions that write this text to memory, from MAR's row on, into columns A and B. ~ stands for an
                        ESC, ^ for a CR LF, and ` for a quote. NAME0 and NAME1 are the two low nibbles of its row, as long as MAR's
                        row is the one that .row has named, and only .text has moved it since
    .row n              MAR's row (its low eight bits), for .text
    .use file           the lines of another file, from the same folder or one beside it
    NAME = 5            a name for a number

A PIECE is the code from a place that is jumped to, up to an unconditional jump. Nothing says where it has to stand but .slot and
.at, so the assembler finds it a place, and it may cut a long one in two with a JMP (2 bytes, 2 cycles).

The second byte of a jump is not behind the first one, but in the page that is jumped to, at the address after the first one's:
that is how the machine wants it. So it is somebody else's neighbour there. In the listing it says whose it is.

A jump to another segment is one byte here and two there: SEG n at offset k changes the segment, so the next byte comes from
offset k + 1 of the other one. There the assembler puts the JMP. MAR is lost if the other one is 4 to 7.

JRH and JRL, which look at the serial line, have to stay in their page. The assembler puts all pieces that they join into one.
"""
import os
import random
import re
import sys

MEMORY = {'LDA': (0, 1, 2), 'STA': (4, 5, None), 'ADC': (8, 9, 10), 'SBC': (12, 13, None), 'AND': (None, 3, None), 'XOR': (None, 11, None), 'LDM': (None, 7, None)}
PLAIN = {'NOP': 0x60, 'INM': 0x61, 'ROR': 0x62, 'CLC': 0x64, 'OUT': 0x66}
JUMPS = {'JMP': 0xE0, 'JZ': 0xE4, 'JNZ': 0xE8, 'JC': 0xF0, 'JNC': 0xF4, 'JRH': 0xF8, 'JRL': 0xFC}


class Error(SystemExit):
    pass


FAVOUR, POPULAR = 6, 5
made = [0]                          # how many macros have been written out, for the names of their own labels


def expand(lines, macros, names, depth=0):
    """Macros and .each written out. Gives (line number, label, operation, operand) for each line."""
    i = 0
    while i < len(lines):
        number, raw = lines[i]
        text = raw.split(';')[0].rstrip()
        i += 1
        m = re.match(r'\s*\.text\s+(\w+)\s+(\w+)\s+(\w+)\s+"(.*)"\s*$', text)
        if m:
            words = m[4].replace('~', '\x1b').replace('^', '\r\n').replace('`', '"')
            names[m[3] + '0'], names[m[3] + '1'] = names['.row'] & 15, names['.row'] >> 4
            names['.row'] += len(words)
            for operation, operand in write(words, m[1], m[2]):
                yield number, None, operation, operand
            continue
        if text.split()[:1] == ['.row']:
            names['.row'] = value_of(text.split()[1], names, number)
            continue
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
            made[0] += 1
            tag = f'.{made[0]}'
            out = []
            for n, t in body:
                t = re.sub(r'\w+', lambda w: swap.get(w[0]) or (swap[w[0][:-1]] + w[0][-1] if w[0][:-1] == 'name' and 'name' in swap else w[0]), t)
                out.append((number, re.sub(r'@([\w{}]+)', lambda w: w[1] + tag, t)))      # @name: a label of this macro's own
            yield from expand(out, macros, names, depth + 1)
            continue
        yield number, label, operation, operand


def write(text, low, high):
    """The instructions for .text. A nibble that is in A already need not be loaded again, so the two are written in the order that saves most."""
    a = None
    for c in text.encode('latin1'):
        pair = [(c & 15, low), (c >> 4, high)]
        if pair[1][0] == a:
            pair.reverse()
        for n, column in pair:
            if n != a:
                yield 'LDA', f'#{n}'
            a = n
            yield 'STA', f'[{column}]'
        yield 'INM', ''


def source(path):
    """The lines, with those of the files that it uses. A line's number is the file and the line."""
    out = []
    for n, text in enumerate(open(path, encoding='utf-8').read().split('\n'), 1):
        if text.split(';')[0].split()[:1] == ['.use']:
            name = text.split(';')[0].split()[1]
            out += source(os.path.join(os.path.dirname(path), name))
        else:
            out.append((f'{os.path.basename(path)} {n}', text))
    return out


def value_of(text, names, number):
    if text in names:
        return names[text]
    try:
        return int(text, 0)
    except ValueError:
        raise Error(f'line {number}: what is {text}?')


class Piece:
    def __init__(self, segment):
        self.segment, self.items, self.fixed, self.whole = segment, [], None, False

    def size(self):
        return sum(len(i['bytes']) for i in self.items)


def read(path):
    """The source as pieces. An item is what may not be cut: a byte, a jump of two, or a label."""
    names, macros, pieces = {}, {}, []
    lines = source(path)
    segment, piece, whole, fixed = 0, None, False, None

    def need():
        nonlocal piece, whole, fixed
        if piece is None:
            piece = Piece(segment)
            piece.whole, piece.fixed = whole, fixed
            whole, fixed = False, None
            pieces.append(piece)
        return piece

    def put(number, data, **more):
        need().items.append(dict(line=number, bytes=data, label=None, to=None, far=False, **more))

    last = []                                           # the registers of the LDMs just before
    for number, label, operation, operand in expand(lines, macros, names):
        if label:
            need().items.append(dict(line=number, bytes=[], label=label, to=None, far=False))
        if operation is None:
            continue
        if operation == '.segment':
            segment, piece = value_of(operand, names, number), None
        elif operation == '.whole':
            piece, whole = None, True
        elif operation == '.at':
            piece, fixed = None, value_of(operand, names, number)
        elif operation == '.slot':
            page, n, how = (w.strip() for w in operand.split(','))
            piece, fixed = None, value_of(page, names, number) * 256 + value_of(n, names, number) * 16 + (0 if '[' in how else 1)
        elif operation in PLAIN:
            put(number, [PLAIN[operation]])
        elif operation == 'SEG':
            put(number, [seg(value_of(operand, names, number))])
        elif operation in MEMORY:
            m = re.match(r'(\[|#)?(\w+)\]?$', operand)
            if not m:
                raise Error(f'line {number}: {operation} {operand}?')
            code = MEMORY[operation][{'[': 0, None: 1, '#': 2}[m[1]]]
            n = value_of(m[2], names, number)
            if code is None or not 0 <= n < 16:
                raise Error(f'line {number}: there is no {operation} {operand}')
            put(number, [code << 4 | n])
            last = (last + [n])[-3:] if operation == 'LDM' else []
            if len(last) == 3:
                # (the same register again is fine: that is how Z, which is 0, makes row 000)
                if last[0] & 3 != 2 or any(r & 3 == 2 and r != last[0] for r in last[1:]):
                    raise Error(f'line {number}: a row wants its top nibble, and only that, from register 2, 6, 10 or 14, and not {last}')
                last = []
        elif operation in JUMPS:
            put(number, [JUMPS[operation], 0], jump=operation)
            piece.items[-1]['to'] = operand
            if operation == 'JMP':
                piece = None
        elif operation == 'JMX':
            # two instructions that belong together: the jump, and the LDA whose nibble says where to
            page, what = (w.strip() for w in operand.split(','))
            m = re.match(r'(\[)?(\w+)\]?$', what)
            put(number, [0xEC | value_of(page, names, number), (0 if m[1] else 0x10) | value_of(m[2], names, number)], jmx=value_of(page, names, number))
            piece = None
        else:
            raise Error(f'line {number}: {operation}?')
    return pieces


def second(at, page):
    """Where a jump's second byte stands: one place after the first, but in the page that is jumped to."""
    return page << 8 | at + 1 & 255


class Full(Exception):
    pass


def assemble(path):
    """Tries some orders in which to place the pieces, and takes the first that works. What had no place comes earlier the next time."""
    sooner, dice = {}, random.Random(1)
    for _ in range(400):
        try:
            return lay_out(read(path), dice, sooner)
        except Full as e:
            why, key = e.args
            sooner[key] = sooner.get(key, 0) + 1
    raise Error(why)


def lay_out(pieces, dice, sooner):
    home = {}                                           # a label's segment
    for p in pieces:
        for item in p.items:
            if item['label']:
                if item['label'] in home:
                    raise Error(f'line {item["line"]}: {item["label"]} is there twice')
                home[item['label']] = p.segment
    # a jump to another segment: SEG here, and a JMP over there. With a condition it goes by way of a JMP in this one
    stubs = {}
    for p in list(pieces):
        for item in p.items:
            if item['to'] is None:
                continue
            if item['to'] not in home:
                raise Error(f'line {item["line"]}: where is {item["to"]}?')
            if home[item['to']] == p.segment:
                continue
            if item['jump'] in ('JRH', 'JRL'):
                raise Error(f'line {item["line"]}: {item["jump"]} has to stay in its page')
            if item['jump'] == 'JMP':
                item['far'], item['bytes'] = True, [seg(home[item['to']])]
            else:
                key = p.segment, item['to']
                if key not in stubs:
                    stub = Piece(p.segment)
                    name = f'{item["to"]}.from{p.segment}'
                    stub.items = [dict(line=item['line'], bytes=[], label=name, to=None, far=False),
                                  dict(line=item['line'], bytes=[seg(home[item['to']])], label=None, to=item['to'], far=True, jump='JMP')]
                    pieces.append(stub)
                    stubs[key] = name
                    home[name] = p.segment
                item['to'] = stubs[key]
    # pieces that JRH and JRL join have to be in one page together
    owner = {i['label']: p for p in pieces for i in p.items if i['label']}
    group = {id(p): {id(p)} for p in pieces}
    for p in pieces:
        for i in p.items:
            if i.get('jump') in ('JRH', 'JRL'):
                both = group[id(p)] | group[id(owner[i['to']])]
                for k in both:
                    group[k] = both
    joined = {k for k, g in group.items() if len(g) > 1} | {id(p) for p in pieces if any(i.get('jump') in ('JRH', 'JRL') for i in p.items)}
    page_of = {}                                        # of a group, once its first piece has a place

    rom = [[None] * 1024 for _ in range(8)]             # what stands there. SOFT: kept for a second byte, until it is known where that goes
    SOFT, where, waiting, placed, count = 'soft', {}, {}, [], [0]
    # the two bytes where a slot begins are its own until it has its place: with two, there can always be a JMP
    kept = {(p.segment, p.fixed + k) for p in pieces if p.fixed is not None for k in (0, 1)}

    def fits(segment, items, a, page=None):
        """Can these items stand at a? Gives what has to be written where, or None."""
        write, at, here = {}, a, {}

        def take(s, k, value):
            if k >= 1024 or rom[s][k] is not None or (s, k) in kept or (s, k) in write:
                return False
            write[s, k] = value
            return True
        spots = []
        for i in items:
            if i['label']:
                here[i['label']] = at
            spots.append(at)
            size = len(i['bytes'])
            if i.get('jump') == 'JMP' and i['to'] and not i['far'] or i.get('jmx') is not None:
                size = 1                                # nothing behind it is ever reached. What follows may be anybody's
            for k in range(size):
                # the second byte of a jump with a condition is stepped over if the jump isn't taken. It is filled in further down
                if not (k == 1 and i.get('jump')) and not take(segment, at + k, i['bytes'][k]):
                    return None
            at += size
        if page is not None and (a >> 8 != page or at - 1 >> 8 != page):
            return None
        soft, far = [], []
        for i, at in zip(items, spots):
            if i.get('jmx') is not None:
                if at & 255 == 255 or not take(segment, second(at, i['jmx']), i['bytes'][1]):
                    return None
            elif i['to'] and not i['far']:
                if at & 255 == 255:
                    return None
                target = here.get(i['to'], where.get(i['to']))
                if target is None:
                    if i['jump'] != 'JMP' and not free(segment, at + 1, write) or i['jump'] == 'JMP' and not free(segment, at + 1, write):
                        return None
                    write[segment, at + 1] = SOFT
                    soft.append((i, at))
                else:
                    if i['jump'] in ('JRH', 'JRL') and target >> 8 != at >> 8:
                        return None
                    write[segment, at] = i['bytes'][0] | target >> 8
                    if not take(segment, second(at, target >> 8), swap(target)):
                        return None
            elif i['far']:
                other, k = home[i['to']], at + 1
                target = where.get(i['to'])
                if k >= 1024 or k & 255 == 255:
                    return None
                # A JMP to the same place may stand there already, for a third segment. Then it does for both
                if target is not None and rom[other][k] == 0xE0 | target >> 8 and rom[other][second(k, target >> 8)] == swap(target):
                    continue
                if not take(other, k, 0xE0):
                    return None
                if target is None:
                    if not free(other, k + 1, write):
                        return None
                    write[other, k + 1] = SOFT
                    soft.append((dict(to=i['to'], bytes=[0xE0, 0], jump='JMP', line=i['line'], segment=other), k))
                else:
                    write[other, k] = 0xE0 | target >> 8
                    if not take(other, second(k, target >> 8), swap(target)):
                        return None
        # jumps that were waiting for a label in here
        given = []
        for label, target in here.items():
            for i, at in waiting.get(label, ()):
                s = i.get('segment', segment)
                if i['jump'] in ('JRH', 'JRL') and target >> 8 != at >> 8:
                    return None
                k = second(at, target >> 8)
                if k != at + 1 and not take(s, k, swap(target)):
                    return None
                given.append((s, at, i['bytes'][0] | target >> 8, k, swap(target)))
        return write, here, soft, given, spots

    def free(s, k, write):
        return k < 1024 and rom[s][k] is None and (s, k) not in kept and (s, k) not in write

    def put(segment, items, a, plan):
        write, here, soft, given, spots = plan
        for (s, k), value in write.items():
            rom[s][k] = value
        for s, at, first, k, low in given:
            rom[s][at], rom[s][k] = first, low
            if k != at + 1:
                assert rom[s][at + 1] is SOFT
                rom[s][at + 1] = None
        for label in here:
            waiting.pop(label, None)
        where.update(here)
        for i, at in soft:
            waiting.setdefault(i['to'], []).append((i, at))
        for i, at in zip(items, spots):
            i['at'], i['segment_'] = at, segment
            placed.append(i)

    def holes(segment, pages):
        for page in pages:
            a, end = page << 8, page + 1 << 8
            while a < end:
                if free(segment, a, {}):
                    b = a
                    while b < end and free(segment, b, {}):
                        b += 1
                    yield b - a, a
                    a = b
                else:
                    a += 1

    def body(items):
        return sum(1 if i.get('jump') == 'JMP' or i.get('jmx') is not None else len(i['bytes']) for i in items)

    def settle(p, items, page):
        """Find a place for the whole of it, the tightest hole first. If there is none, cut it."""
        size, pages, best = body(items), range(4) if page is None else [page], None
        for length, start in sorted(h for h in holes(p.segment, pages) if h[0] >= size):
            for a in range(start, start + length - size + 1):
                plan = fits(p.segment, items, a, page)
                if plan:
                    cost = sum(key[0] != p.segment for key in plan[0])              # bytes in other segments
                    if best is None or cost < best[0]:
                        best = cost, a, plan
                    if not cost:
                        break
            if best and not best[0]:
                break
        if best:
            return put(p.segment, items, *best[1:])
        if not p.whole:
            for length, start in sorted(holes(p.segment, pages), reverse=True):
                for a in range(start, start + min(length, 12)):
                    for n in range(len(items) - 1, 0, -1):
                        if body(items[:n]) > start + length - a - 1 or items[n - 1]['label'] and not items[n - 1]['bytes'] or body(items[:n]) < 4:
                            continue
                        name = f'on{count[0] + 1}'
                        home[name] = p.segment
                        head = items[:n] + [dict(line=items[n]['line'], bytes=[0xE0, 0], label=None, to=name, far=False, jump='JMP')]
                        plan = fits(p.segment, head, a, page)
                        if plan:
                            count[0] += 1
                            before = save()
                            put(p.segment, head, a, plan)
                            try:
                                return settle(p, [dict(line=items[n]['line'], bytes=[], label=name, to=None, far=False)] + items[n:], page)
                            except Full as e:                   # the rest has no place. Take it back, and cut elsewhere
                                restore(before)
                                tries[0] -= 1
                                if tries[0] < 0:
                                    raise
                            break
        raise Full(f'line {items[0]["line"]}: {size} bytes have no place in segment {p.segment}', p.items[0]['line'])

    tries, rests = [0], []

    def place_fixed(p):
        """A piece that has to stand where it stands. All of it, or as much as goes, and a JMP to the rest."""
        kept.difference_update({(p.segment, p.fixed), (p.segment, p.fixed + 1)})
        for n in range(len(p.items), -1, -1):
            # a jump with a condition, to a place that isn't known yet, would be in the way of that place later: there are many slots
            known = {i['label'] for i in p.items[:n]} | set(where)
            if any(i.get('jump') not in (None, 'JMP') and i['to'] not in known for i in p.items[:n]):
                continue
            rest, name = p.items[n:], f'on{count[0] + 1}'
            home[name] = p.segment
            head = p.items[:n] + ([dict(line=rest[0]['line'], bytes=[0xE0, 0], label=None, to=name, far=False, jump='JMP')] if rest else [])
            plan = fits(p.segment, head, p.fixed)
            if plan:
                put(p.segment, head, p.fixed, plan)
                if rest:
                    count[0] += 1
                    more = Piece(p.segment)
                    more.items = [dict(line=rest[0]['line'], bytes=[], label=name, to=None, far=False)] + rest
                    rests.append(more)
                return
        raise Full(f'line {p.items[0]["line"]}: something stands at {p.fixed:03X} of segment {p.segment} already', None)

    def save():
        return [r[:] for r in rom], dict(where), {k: v[:] for k, v in waiting.items()}, len(placed)

    def restore(state):
        for r, old in zip(rom, state[0]):
            r[:] = old
        where.clear()
        where.update(state[1])
        waiting.clear()
        waiting.update({k: v[:] for k, v in state[2].items()})
        del placed[state[3]:]

    def place(p):
        tries[0] = 30
        if id(p) not in joined:
            try:
                return settle(p, p.items, None)
            except Full as e:
                why = e
            # Too many jumps wait for this one, and no place is good for them all. Then some of them go by way of a JMP of their own
            state = save()
            jumps = [(i['label'], w) for i in p.items if i['label'] for w in waiting.get(i['label'], ())]
            dice.shuffle(jumps)
            for n in range(1, len(jumps) + 1):
                tries[0] = 10
                for label, w in jumps[:n]:
                    waiting[label].remove(w)
                try:
                    settle(p, p.items, None)
                    for label, w in jumps[:n]:
                        count[0] += 1
                        name = f'by{count[0]}'
                        home[name] = p.segment
                        waiting[name] = [(dict(w[0], to=name), w[1])]
                        settle(p, [dict(line=w[0]['line'], bytes=[], label=name, to=None, far=False),
                                   dict(line=w[0]['line'], bytes=[0xE0, 0], label=None, to=label, far=False, jump='JMP')], None)
                    return
                except Full:
                    restore(state)
            raise why
        key = min(group[id(p)])
        for page in [page_of[key]] if key in page_of else sorted(range(4), key=lambda g: -sum(n for n, _ in holes(p.segment, [g]))):
            try:
                settle(p, p.items, page)
                page_of[key] = page
                return
            except Full as e:
                failed = e
        raise failed

    # The order. A jump to a place that is known has to find one free byte, in that page. But a place that jumps wait for already has to find
    # one for each of them, all at once. So the places that many want come first. Then the slots, and then the rest, big ones before small
    comes = {}
    for p in pieces:
        own = {i['label'] for i in p.items}
        for i in p.items:
            if i['to'] and i['to'] not in own:
                comes[i['to']] = comes.get(i['to'], 0) + 1
    wanted = {id(p): sum(comes.get(i['label'], 0) for i in p.items if i['label']) for p in pieces}
    luck = lambda p: dice.uniform(.7, 1.3) * 1.5 ** sooner.get(p.items[0]['line'], 0)
    loose = [p for p in pieces if p.fixed is None]
    for p in sorted((p for p in loose if id(p) in joined), key=lambda p: (not p.whole, -p.size() * luck(p))):
        place(p)
    for p in sorted((p for p in loose if id(p) not in joined and (wanted[id(p)] >= POPULAR or p.size() == 1)), key=lambda p: -wanted[id(p)] * luck(p)):
        place(p)
    for p in pieces:
        if p.fixed is not None:
            place_fixed(p)
    for p in sorted([p for p in loose if id(p) not in joined and wanted[id(p)] < POPULAR and p.size() > 1] + rests, key=lambda p: -(p.size() + FAVOUR * wanted.get(id(p), 0)) * luck(p)):
        place(p)
    assert not waiting, waiting.keys()
    image = bytes(b if isinstance(b, int) else 0x60 for r in rom for b in r)
    return image, [sum(b is not None for b in r) for r in rom], placed, where, home


def swap(target):
    return (target >> 4 & 15) | (target & 15) << 4


def seg(n):
    """SEG n. Its two low bits are in the middle, and the third is the one that INM has: see docs/instruction-set.md."""
    return 0x68 | (n & 3) << 1 | n >> 2


NAMES = ['LDA [{}]', 'LDA {}', 'LDA #{}', 'AND {}', 'STA [{}]', 'STA {}', None, 'LDM {}', 'ADC [{}]', 'ADC {}', 'ADC #{}', 'XOR {}', 'SBC [{}]', 'SBC {}']


def name_of(rom, at):
    """One instruction as text, and where its second byte is, or None. at: the segment times 1024, plus the address."""
    byte = rom[at]
    if byte < 0xE0:
        if byte >> 4 == 6:
            n = byte & 15
            words = [f'SEG {n >> 1 & 3 | (n & 1) << 2}'] if n & 8 else [w for w, on in (('ROR', n >> 1 == 1), ('CLC', n >> 1 == 2), ('OUT', n >> 1 == 3)) if on]
            return ' '.join(words + ['INM'] * (n & 9 == 1)) or 'NOP', None
        return NAMES[byte >> 4].format(byte & 15), None
    k = at & ~1023 | second(at & 1023, byte & 3)
    after = rom[k]
    if byte >> 2 == 0x3B:
        return f'JMX {byte & 3},' + NAMES[after >> 4].format(after & 15)[4:], k
    name = [n for n, v in JUMPS.items() if v == byte & 0xFC][0]
    return f'{name} {(byte & 3) << 8 | (after & 15) << 4 | after >> 4:03X}', k


def main():
    path = sys.argv[1]
    image, used, placed, where, home = assemble(path)
    base = path[:-4]
    open(base + '.bin', 'wb').write(image)
    text_of = dict(source(path))
    at, seconds = {}, {}
    for i in placed:
        key = i['segment_'] * 1024 + i['at']
        line = at.setdefault(key, [None, []])
        if i['label']:
            line[1].append(i['label'])
        if i['bytes']:
            line[0] = i
            if i['far']:
                at.setdefault(home[i['to']] * 1024 + i['at'] + 1, [None, []])[0] = dict(line=None, to=i['to'], far=False, bytes=[0, 0])
    for key, (item, _) in at.items():
        if item:
            k = name_of(image, key)[1]
            if k is not None:
                seconds[k] = key
    with open(base + '.lst', 'w', encoding='utf-8') as f:
        f.write('; Made by tools/asm.py. Segment:address, the byte, the instruction, and the comment of the line it is from.\n'
                "; (2nd of 0:123) is the second byte of the jump at 0:123. It stands in the page that is jumped to, and is in the way of nobody.\n"
                '; A JMP with nothing behind it was put in by the assembler: a piece goes on elsewhere, or a jump comes in from another segment.\n')
        for key in sorted(set(at) | set(seconds)):
            item, labels = at.get(key, (None, []))
            for label in labels:
                f.write(f'{label}:\n')
            place = f'{key >> 10}:{key & 1023:03X}  {image[key]:02X}  '
            if item:
                text = name_of(image, key)[0]
                if item.get('to'):
                    text = re.sub(r' [0-9A-F]{3}$', ' ' + item['to'], text) if not item.get('far') else f'{text}      -> {item["to"]}'
                note = text_of[item['line']].partition(';')[2].strip() if item['line'] else ''
                f.write(f'{place}{text:<24}{"; " + note if note else ""}'.rstrip() + '\n')
            elif key in seconds:
                f.write(f'{place}  (2nd of {seconds[key] >> 10}:{seconds[key] & 1023:03X})\n')
    print(f'{base}.bin: ' + ', '.join(map(str, used)) + f' bytes of 1,024 in the eight segments, {sum(used):,} of 8,192')


if __name__ == '__main__':
    main()
