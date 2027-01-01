#!/usr/bin/env python3
"""Make simulator/index.html, one file that runs in any browser, from simulator/page.html, machine.js, the ROM and the programs.

    python3 tools/build_simulator.py
"""
import base64
import json
import os
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
read = lambda *p: open(os.path.join(ROOT, *p), encoding='utf-8').read()


def short(words, room=400):
    """The first sentences, as many as there is room for."""
    words = re.sub(r'\s+', ' ', words).replace(' for B8S Lite, in a tweet', '').replace(' for B8S Lite', '')
    out = ''
    for sentence in re.findall(r'.+?[.?!](?= |$)', words):
        if out and len(out) + len(sentence) > room:
            break
        out += sentence + ' '
    return out.strip()


programs = [dict(name=os.path.basename(c['name'])[:-4], about=short(c['about']), text=c['text']) for c in json.loads(read('test', 'cases.json'))]
programs.sort(key=lambda p: p['name'])
page = read('simulator', 'page.html')
page = page.replace('/*MACHINE*/', read('simulator', 'machine.js'))
page = page.replace('/*ROM*/', base64.b64encode(open(os.path.join(ROOT, 'rom', 'lite.bin'), 'rb').read()).decode())
page = page.replace('/*PROGRAMS*/', json.dumps(programs, ensure_ascii=True).replace('</', '<\\/'))
open(os.path.join(ROOT, 'simulator', 'index.html'), 'w', encoding='utf-8').write(page)
print(f'simulator/index.html: {len(page):,} characters, {len(programs)} programs')
