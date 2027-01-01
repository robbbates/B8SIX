#!/usr/bin/env python3
"""Find a place for everything in a ROM that is nearly full. tools/asm.py does that itself, but for BASIC its own search would take hours.

    python3 tools/fit.py rom/basic/basic.asm [seconds]

It is for when the source has changed, and asm.py does not come to an end. It uses all processors, for ten minutes at most if nothing else is said. How
long it takes is partly luck: on four of them once two and a half minutes, and once one minute in PyPy. What it finds goes into the .fit beside the source, and then asm.py makes the ROM as always.

Why it is hard: a jump inside one of the ROM's eight segments takes two bytes, and one to another segment takes more. So what belongs together should be
in the same segment. But each has 1,024 bytes, and the slots of the JMX jumps have fixed places in it. asm.py begins anywhere and makes it better bit
by bit. With this little room that is not enough.

So here the big question comes first, and by itself: which segment does each piece of code (from one .any to the next) live in? That is done by
ANNEALING, which is named after metal that cools slowly. Move a piece to another segment, and count the jumps between segments. If there are fewer,
good. If there are more, do it all the same now and then: often in the beginning, when it is "hot", and hardly ever at the end. That way it gets out of
a dead end that looks good from close by. The best of six goes to asm.py's own search, which finds the places inside the segments. If that gets no
further for 25 turns, we begin again.
"""
import gc
import math
import multiprocessing
import os
import random
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import asm

SEGMENTS = 8


def homes(source, seed):
    """({piece: its segment}, how many jumps go from one segment to another)"""
    pieces, dice = asm.read(source, {}), random.Random(seed)
    groups = sorted({p.group for p in pieces if p.group is not None})
    number = {g: SEGMENTS + i for i, g in enumerate(groups)}            # 0 to 7 are the segments themselves, with the code that has to be there
    count = SEGMENTS + len(groups)
    of = lambda p: p.segment if p.group is None else number[p.group]

    size, owner = [0] * count, {}
    for p in pieces:
        size[of(p)] += p.size() + 3 * (p.fixed is not None)             # (what lies around a slot is hard to use. So count a bit more for it)
        for i in p.items:
            if i['label']:
                owner[i['label']] = of(p)

    # How much one piece has to do with another. Several conditional jumps to the same place can share one long jump, and each JMP needs its own
    calls = [{} for _ in range(count)]
    for p in pieces:
        for i in p.items:
            if i['to'] and i['to'] in owner and owner[i['to']] != of(p):
                seen = calls[of(p)].get(i['to'], 0)
                calls[of(p)][i['to']] = seen + 1 if i['jump'] == 'JMP' else max(seen, 3)
    ties = [{} for _ in range(count)]
    for k in range(count):
        for label, cost in calls[k].items():
            o = owner[label]
            ties[k][o] = ties[k].get(o, 0) + cost
            ties[o][k] = ties[o].get(k, 0) + cost

    at = list(range(SEGMENTS)) + [dice.randrange(SEGMENTS) for _ in groups]
    load = [0] * SEGMENTS
    for k in range(count):
        load[at[k]] += size[k]
    mean = sum(load) / SEGMENTS
    too_full = lambda bytes: max(0, bytes - mean) ** 2 * .02

    heat = 12.
    while heat > .15:
        for _ in range(20000):
            k, new = dice.randrange(SEGMENTS, count), dice.randrange(SEGMENTS)
            old = at[k]
            if old == new:
                continue
            worse = sum(cost * ((at[o] != new) - (at[o] != old)) for o, cost in ties[k].items())
            worse += too_full(load[old] - size[k]) + too_full(load[new] + size[k]) - too_full(load[old]) - too_full(load[new])
            if worse <= 0 or dice.random() < math.exp(-worse / heat):
                at[k] = new
                load[old] -= size[k]
                load[new] += size[k]
        heat *= .97
    crossing = sum(cost for k in range(count) for o, cost in ties[k].items() if at[o] != at[k]) // 2
    return {g: at[number[g]] for g in groups}, crossing


def work(job):
    """One processor's part: good homes, then asm.py's search, again and again. The name of the .fit that it has found, or None"""
    source, me, end = job
    fit, lay_out, dice = f'{source[:-4]}.fit{me}', asm.lay_out, random.Random(time.time() + me * 1000)
    while time.time() < end:
        start, crossing = min((homes(source, dice.random()) for _ in range(6)), key=lambda found: found[1])
        best, best_turn, turn = None, 0, 0

        def watched(*args):                     # asm.py calls this for each turn. We look at how near it came, and when to give up
            nonlocal best, best_turn, turn
            turn += 1
            if time.time() > end or turn - best_turn > 25:
                raise SystemExit
            try:
                return lay_out(*args)
            except asm.Full as e:
                if best is None or e.args[3] > best:
                    best, best_turn = e.args[3], turn
                raise
        asm.lay_out = watched
        try:
            asm.search(source, fit, start, {}, dice.randrange(10 ** 6), 10 ** 6)
            gc.collect()                        # (PyPy closes a file only then)
            return fit
        except SystemExit:
            print(f'{crossing} jumps between segments, and {turn} turns: no place', flush=True)
    return None


if __name__ == '__main__':
    source, seconds = os.path.abspath(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 600
    print(f'{sum(p.size() for p in asm.read(source, {})):,} bytes before the jumps between segments', flush=True)
    found, many = None, os.cpu_count()
    with multiprocessing.Pool(many) as pool:
        for found in pool.imap_unordered(work, [(source, k, time.time() + seconds) for k in range(many)]):
            if found:
                pool.terminate()
                break
    if found:
        os.replace(found, source[:-4] + '.fit')
    for k in range(many):
        if os.path.exists(f'{source[:-4]}.fit{k}'):
            os.remove(f'{source[:-4]}.fit{k}')
    if not found:
        sys.exit('No place was found. Try again, or make something shorter')
    sys.argv = ['asm.py', source]
    asm.main()
