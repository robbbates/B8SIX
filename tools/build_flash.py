#!/usr/bin/env python3
"""Make rom/flash.bin, what goes into the 29F010 or 29F040, from the ROM banks of rom/banks.json.

    python3 tools/build_flash.py

Four toggles are the flash's address lines A13 to A16, so they choose one of 16 ROM banks of 8K. rom/banks.json says which program is in
which. A ROM bank that nobody has filled yet gets a copy of ROM bank 0, so that the machine does something wherever the toggles are.
"""
import json
import os

ROM = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'rom')
SIZE, COUNT = 8192, 16


def banks():
    """{number: (name, its 8192 bytes)}"""
    out = {}
    for n, bank in json.load(open(os.path.join(ROM, 'banks.json'))).items():
        image = open(os.path.join(ROM, bank['file']), 'rb').read()
        assert len(image) == SIZE and image[:2] == b'\x60\x60', f'{bank["file"]}: a ROM bank is 8192 bytes, and begins with two NOPs'
        out[int(n)] = bank['name'], image
    return out



if __name__ == '__main__':
    have = banks()
    flash = b''.join(have.get(n, have[0])[1] for n in range(COUNT))
    open(os.path.join(ROM, 'flash.bin'), 'wb').write(flash)
    print(f'rom/flash.bin: {len(flash):,} bytes. ' + ', '.join(f'ROM bank {n}: {name}' for n, (name, _) in sorted(have.items())))
