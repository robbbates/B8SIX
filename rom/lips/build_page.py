"""Makes rom/lips/try.html, one file with the model and the programs in it.    python3 rom/lips/build_page.py"""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
TITLES = [('lists', 'Lists: a few functions that make the rest'), ('factorial', 'Factorials, with all their digits'), ('hanoi', 'The tower of Hanoi'), ('queens', 'Eight queens'),
          ('sort', 'Primes, and quicksort'), ('derive', 'Calculus'), ('lips', 'Lips, written in Lips'), ('animal', 'Think of an animal: it learns'), ('tictactoe', 'Tic-tac-toe: it can\'t be beaten')]
read = lambda *p: open(os.path.join(HERE, *p), encoding='utf-8').read()
programs = [dict(title=t, text=read('programs', n + '.lips')) for n, t in TITLES]
assert len(programs) == len(os.listdir(os.path.join(HERE, 'programs')))
page = read('page.html').replace('/*MODEL*/', read('model.js')).replace('/*PROGRAMS*/', json.dumps(programs).replace('</', '<\\/'))
open(os.path.join(HERE, 'try.html'), 'w', encoding='utf-8').write(page)
print(f'rom/lips/try.html: {len(page):,} characters, {len(programs)} programs')
