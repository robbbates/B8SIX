#!/usr/bin/env python3
"""Make simulator/index.html, one file that runs in any browser, from simulator/page.html, machine.js, the ROM banks, the programs of test/cases.json, and
the keys of simulator/keys.json.

    python3 tools/build_simulator.py

Another ROM bank can have programs too. Its entry in rom/banks.json says so: "programs" is a file beside its .bin, a list of
{"name": ..., "title": ..., "about": ..., "text": ...}, or with "file" and a path in place of "text", and "most" is how many characters such a text may have. The page types all of them
in the same way: when a > comes, Ctrl-R, the text, and Ctrl-Z. When the next > comes, Ctrl-G.
"""
import base64
import json
import os
import re

import build_flash

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
read = lambda *p: open(os.path.join(ROOT, *p), encoding='utf-8').read()


def short(words, room=400):
    """The first sentences, as many as there is room for."""
    words = re.sub(r'\s+', ' ', words).replace(' for B8Script, in a tweet', '').replace(' for B8Script', '')
    out = ''
    for sentence in re.findall(r'.+?[.?!](?= |$)', words):
        if out and len(out) + len(sentence) > room:
            break
        out += sentence + ' '
    return out.strip()


programs = []
for c in json.loads(read('test', 'cases.json')):
    name, words = os.path.basename(c['name'])[:-4], short(c['about'])
    title = re.match(r'(.+?)(?:, solo|[.:,]|$)', words)[1]
    title = {'MANDEL': 'Mandelbrot set', 'MANDEL31': 'Mandelbrot set, a small one'}.get(name) or (title.title() if title.isupper() else title)
    title += ' in a tweet' * ('/tweet' in c['name'])
    programs.append(dict(name=name, title=f'{title}, {len(c["text"])} characters', about=words, text=c['text'], bank=0))
entries = json.loads(read('rom', 'banks.json'))
for n, e in entries.items():
    if 'programs' in e:
        folder = os.path.join('rom', os.path.dirname(e['file']))
        for p in json.loads(read(folder, e['programs'])):
            text = p['text'] if 'text' in p else read(folder, p['file'])
            programs.append(dict(name=p['name'], title=p['title'], about=p['about'], text=text, bank=int(n)))
programs.sort(key=lambda p: (p['bank'], p['title'].lower()))
keys = json.loads(read('simulator', 'keys.json'))
for p in programs:
    if p['name'] not in keys and p['name'] not in ('MANDEL', 'MANDEL31'):
        print(p['name'], 'has no buttons in simulator/keys.json')
banks = {n: dict(name=name, most=entries[str(n)].get('most', 2000), rom=base64.b64encode(image).decode()) for n, (name, image) in build_flash.banks().items()}
page = read('simulator', 'page.html')
for mark, value in (('/*MACHINE*/', read('simulator', 'machine.js')), ('/*BANKS*/', json.dumps(banks)), ('/*KEYS*/', json.dumps({k: v for k, v in keys.items() if k != 'what'})),
                    ('/*PROGRAMS*/', json.dumps(programs, ensure_ascii=True).replace('</', '<\\/'))):
    assert page.count(mark) == 1, mark
    page = page.replace(mark, value)
open(os.path.join(ROOT, 'simulator', 'index.html'), 'w', encoding='utf-8').write(page)
print(f'simulator/index.html: {len(page):,} characters, {len(programs)} programs')
