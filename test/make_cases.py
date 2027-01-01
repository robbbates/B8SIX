#!/usr/bin/env python3
"""Write test/cases.json: B8S Lite programs, the keys to type, and what B8Script's reference interpreter prints for them.

    python3 test/make_cases.py ../B8Script         a clone of robbbates/B8Script

The programs and the keys are that repository's own: the ones it checks its Lite programs with. Here are those whose text is at most
1,000 characters and that keep to 3K of memory. Keys are a list of [how many looks at the keyboard find nothing first, the key].
"""
import json
import os
import sys

ROOT = os.path.abspath(sys.argv[1])
sys.path.insert(0, os.path.join(ROOT, 'B8Script-interpreters', 'z80', 'lite'))
sys.path.insert(0, os.path.join(ROOT, 'B8Script-interpreters', 'testing'))
import corpus
from run import LiteRef

# what does not run here, and why
NOT = {'programs/SIEVE.B8S': '8.6K of memory', 'programs/HEXLOAD.B8S': 'it calls Z80 code', 'programs/MON.B8S': 'it calls Z80 code', 'programs/small/MON30.B8S': 'it calls Z80 code',
       'games/tweet280/TICTAC.B8S': 'its stacks go 29 and 34 deep, and here they have 15 places'}

keys, cases = corpus.keys(), []
for name in corpus.rewrites():
    text = open(os.path.join(corpus.LITEDIR, name), 'rb').read()
    if name not in keys:
        continue
    if len(text) > 1000 or name in NOT:
        print(f'{name}: {len(text)} characters{", " + NOT[name] if name in NOT else ""}: not here')
        continue
    runs = []
    for k in keys[name]:
        want = LiteRef(text, k, idle=1000).run(maxsteps=100_000_000).decode('latin1')
        typed, looks = [], 0
        for c in k:
            if c:
                typed.append([looks, c])
                looks = 0
            else:
                looks += 1
        runs.append(dict(keys=typed, want=want))
    about = []                          # the first lines of the commented source say what it is
    for line in open(os.path.join(corpus.LITEDIR, name[:-4] + '.TXT'), encoding='latin1').read().split('\n'):
        line = line.strip().rstrip(';').strip('"').replace('/"', '"').replace('//', '/')
        if not line or line.startswith('Rewritten for'):
            break
        about.append(line)
    cases.append(dict(name=name, about=' '.join(about), text=text.decode('latin1'), runs=runs))
    print(name, len(runs), 'runs')
json.dump(cases, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cases.json'), 'w'), separators=(',', ':'))
