#!/usr/bin/env python3
"""Is the schematic what tools/kicad_design.py says? KiCad reads the sheet, and its netlist has to be that one, pin for pin.

    python3 tools/check_kicad.py            needs kicad-cli, of KiCad 7 or later
"""
import os
import re
import subprocess
import tempfile

import kicad_design as design

SHEET = os.path.join(design.ROOT, 'kicad', 'b8six.kicad_sch')
with tempfile.TemporaryDirectory() as folder:
    out = os.path.join(folder, 'net')
    subprocess.run(['kicad-cli', 'sch', 'export', 'netlist', SHEET, '-o', out], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    text = open(out).read()
drawn = {}
for block in text[text.index('(nets'):].split('(net ')[1:]:
    name = re.search(r'\(name "([^"]*)"', block)[1].lstrip('/')
    pins = {(r, p) for r, p in re.findall(r'\(ref "([^"]+)"\)\s*\(pin "([^"]+)"', block) if r[0] != '#'}
    if not name.startswith('unconnected-'):
        drawn[name] = pins
wanted = design.check()
bad = 0
for name in sorted(set(wanted) | set(drawn)):
    a, b = wanted.get(name, set()), drawn.get(name, set())
    if a != b:
        bad += 1
        print(f'{name}: only in the design {sorted(a - b)}, only on the sheet {sorted(b - a)}')
print(f'{len(wanted)} nets, {sum(map(len, wanted.values()))} pins, bad: {bad}')
raise SystemExit(bool(bad))
