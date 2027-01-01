#!/usr/bin/env python3
"""Write test/cases.json: B8Script programs, what is typed at each ?, and what B8Script's reference interpreter prints.

    python3 test/make_cases.py ../B8Script         a clone of robbbates/B8Script

The programs and the keys are that repository's own tests: test_games.py and test_tweets.py. Here are the programs that are short enough
for B8SIX. The reference says for every ? what came of it, and test/test_b8script.js does the same at the same ?:

    [0, key]            0?      key 0: none yet, so the idle event gets its turn
    [1, key, rest]      n?      the key, and how many milliseconds were left. key 0: the time ran out
    [2, text]           n~?     the line, without its CR
"""
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(sys.argv[1])
sys.path.insert(0, os.path.join(ROOT, 'B8Script-interpreters', 'testing'))
import test_games
import test_tweets
from ref import NeedKey, Ref

LONGEST = 1990
NOT = {'MON': 'it runs machine code', 'MON30': 'it runs machine code', 'HEXDUMP': 'it runs machine code', 'LEDIT': 'it runs machine code',
       'HEXLOAD': 'it loads machine code', 'SIEVE': '8K of heap', 'CHOMP': '4,096 bytes of heap, and there are 4,095'}


class Logged(Ref):
    """ref.py, with a note of what each ? gave. A ? with no keys left ends the run."""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.log = []

    def key_cmd(self):
        if not self.inp and not self.keys_at:
            raise NeedKey
        n = self.s(self.ds[-1])
        if n < 0:
            if 13 not in self.inp:              # the keys end in the middle of a line: stop before it
                raise NeedKey
            super().key_cmd()
            a = self.ds[-1]
            self.log.append([2, bytes(self.m[a:self.m.index(13, a)]).decode('latin1')])
            return
        before = len(self.fired)
        try:
            super().key_cmd()
        except NeedKey:
            if n == 0 and self.inp:             # a look that finds nothing, and no idle event: look again
                self.ip = self.at
                self.ds.append(0)
                return
            raise
        if n > 0:
            self.log.append([1, self.ds[-2], self.ds[-1]])
        else:
            self.log.append([0, 0 if len(self.fired) > before else self.ds[-1]])


def about(path):
    """The first lines of the commented source say what it is."""
    out = []
    for line in open(path[:-4] + '.TXT', encoding='latin1').read().split('\n'):
        line = line.strip().rstrip(';').strip('"').replace('/"', '"').replace('//', '/')
        if not line or len(' '.join(out)) > 300:
            break
        out.append(line)
    return ' '.join(out)


runs = {}                                       # path: [(keys, keys_at)]
for game, what, keys, *_ in test_games.TESTS:
    runs.setdefault(f'games/{game}.B8S', []).append((keys, ()))
for folder, tests in test_tweets.TESTS.items():
    for game, what, keys, *_ in tests:
        timed = isinstance(keys, test_tweets.Timed)
        runs.setdefault(f'games/{folder}/{game}.B8S', []).append((keys.keys, keys.at) if timed else (keys, ()))
runs['programs/PI.B8S'] = [(b'60\r', ())]
runs['programs/MANDEL.B8S'] = [(b'', ())]
for path in glob.glob(os.path.join(ROOT, 'programs', '**', '*.B8S'), recursive=True):
    runs.setdefault(os.path.relpath(path, ROOT), [(b'', ())])

cases = []
for name in sorted(runs):
    text = open(os.path.join(ROOT, name), 'rb').read()
    short = os.path.basename(name)[:-4]
    if len(text) > LONGEST or short in NOT or '/cpm/' in name:
        print(f'{name}: {len(text)} characters{", " + NOT[short] if short in NOT else ""}: not here')
        continue
    done = []
    for keys, at in runs[name]:
        r = Logged(text, keys, checked=True, keys_at=at)
        out = r.run(300_000_000).decode('latin1')
        if r.error:
            print('ERROR', name, out[-80:])
        done.append(dict(keys=r.log, want=out))
    cases.append(dict(name=name, about=about(os.path.join(ROOT, name)), text=text.decode('latin1'), runs=done))
    print(f'{name}: {len(text)} characters, {len(done)} runs, {sum(len(d["want"]) for d in done)} printed')
json.dump(cases, open(os.path.join(HERE, 'cases.json'), 'w'), separators=(',', ':'))
