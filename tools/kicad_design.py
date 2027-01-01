"""What is on the board: every part, and which net each of its pins is on.

The GALs' pins are read from gal/*.pld, so the schematic can't disagree with the chips.
tools/build_kicad.py draws this. Net names in ~{...} are active when low.
"""
import os
import re

import gal

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')

# Pins whose name in the .pld file differs from the wire they are on.
WIRES = {
    'ALU': {f'Q{i}': f'D{i}' for i in range(4)},    # A's outputs are on the data bus
}
INSIDE = {'C0', 'C1', 'C2', 'C3', 'CY'}             # used only inside the ALU

GAL_REFS = {'PC': 'U1', 'MAR': 'U2', 'ALU': 'U3', 'CTL': 'U4'}


def bar(name, low):
    return '~{' + name + '}' if low else name


def gal_part(name):
    """{pin number: (pin name, net or None, kind)} for one GAL."""
    _, pins, equations = gal.parse(open(os.path.join(ROOT, 'gal', name + '.pld')).read())
    outputs = {e[1] for e in equations}
    pinout = {}
    for i, (label, low) in enumerate(pins):
        wire = WIRES.get(name, {}).get(label, label)
        kind = 'output' if label in outputs and i else 'input'
        if re.fullmatch(r'Q\d', label):
            kind = 'tri_state'
        if label == 'GND' or label == 'VCC':
            wire, kind = {'GND': 'GND', 'VCC': '+5V'}[label], 'power_in'
        net = None if label == 'NC' or label in INSIDE else bar(wire, low)
        pinout[i + 1] = (bar(label, low) if label != 'NC' else 'NC', net, 'no_connect' if label == 'NC' else kind)
    return pinout


def pins(text):
    """'1 A16 GND in, 2 ...' to {1: ('A16', 'GND', 'input')}.  A net of - means not connected."""
    kinds = {'in': 'input', 'out': 'output', 'io': 'bidirectional', 'z': 'tri_state', 'p': 'power_in', 'x': 'passive', 'nc': 'no_connect'}
    table = {}
    for item in text.split(','):
        number, label, net, kind = item.split()
        table[int(number)] = (label, None if net == '-' else net, kinds[kind])
    return table


# A 29F040 in a DIP. A 29F010 has the same pins, and nothing on 1 and 30. A11 and A12 come from CTL,
# with A10: they choose one of 8 segments. The four toggles are A13 to A16: one of 16 ROM banks of 8K, which is all of a 29F010.
FLASH = pins('''1 A18 GND in, 2 A16 S8 in, 3 A15 S4 in, 4 A12 B12 in, 5 A7 PC7 in, 6 A6 PC6 in, 7 A5 PC5 in, 8 A4 PC4 in,
 9 A3 PC3 in, 10 A2 PC2 in, 11 A1 PC1 in, 12 A0 PC0 in, 13 DQ0 I0 out, 14 DQ1 I1 out, 15 DQ2 I2 out, 16 GND GND p, 17 DQ3 I3 out,
 18 DQ4 I4 out, 19 DQ5 I5 out, 20 DQ6 I6 out, 21 DQ7 I7 out, 22 ~{CE} GND in, 23 A10 B10 in, 24 ~{OE} GND in, 25 A11 B11 in,
 26 A9 PC9 in, 27 A8 PC8 in, 28 A13 S1 in, 29 A14 S2 in, 30 A17 GND in, 31 ~{WE} +5V in, 32 VCC +5V p''')

# A 62256. Its address is a row, A0 to A10, and a column, A11 to A14, which is the instruction's low nibble. Half of every byte is
# not used. The oscillator is on its /CE: it sleeps in the first half of every cycle, and a write ends with the clock's edge.
SRAM = pins('''1 A14 I3 in, 2 A12 I1 in, 3 A7 A7 in, 4 A6 A6 in, 5 A5 A5 in, 6 A4 A4 in, 7 A3 A3 in, 8 A2 A2 in, 9 A1 A1 in, 10 A0 A0 in,
 11 DQ0 D0 io, 12 DQ1 D1 io, 13 DQ2 D2 io, 14 GND GND p, 15 DQ3 D3 io, 16 DQ4 - nc, 17 DQ5 - nc, 18 DQ6 - nc, 19 DQ7 - nc, 20 ~{CE} CLK in,
 21 A10 A10 in, 22 ~{OE} ~{OE} in, 23 A11 I0 in, 24 A9 A9 in, 25 A8 A8 in, 26 A13 I2 in, 27 ~{WE} ~{WE} in, 28 VCC +5V p''')

SUPERVISOR = pins('1 ~{RST} ~{RST} x, 2 VCC +5V p, 3 GND GND p')
OSCILLATOR = pins('1 EN - nc, 7 GND GND p, 8 OUT CLK_OUT out, 14 VCC +5V p')

DIP24 = 'Package_DIP:DIP-24_W7.62mm_Socket'
# reference: (part, name on the board, footprint, pins, and how the symbol lists them: left | right)
CHIPS = {ref: ('ATF22V10C-15PU', name, DIP24, gal_part(name), None) for name, ref in GAL_REFS.items()}
CHIPS.update({
    'U5': ('29F040-70, DIP', 'ROM', 'Package_DIP:DIP-32_W15.24mm_Socket', FLASH, None),
    'U6': ('AS6C62256-55PCN', 'RAM', 'Package_DIP:DIP-28_W15.24mm_Socket', SRAM, None),
    'U7': ('DS1813-5+', 'RESET', 'Package_TO_SOT_THT:TO-92_Inline_Wide', SUPERVISOR, ([], [1])),
    'X1': ('1.8432 MHz, 5 V', 'CLOCK', 'Oscillator:Oscillator_DIP-14', OSCILLATOR, ([1], [8])),
})
NOT_FITTED = set()

HEADER = 'Connector_PinHeader_2.54mm:PinHeader_{}_P2.54mm_Vertical'
AXIAL = 'Resistor_THT:R_Axial_DIN0207_L6.3mm_D2.5mm_P10.16mm_Horizontal'
# reference: (library symbol, value, footprint, {pin: net})
SMALL = {
    'RN1': ('Device:R_Network10', '10 x 2.2k', 'Resistor_THT:R_Array_SIP11', {1: '+5V', **{i + 2: f'A{i}' for i in range(10)}}),
    'R7': ('Device:R', '2.2k', AXIAL, {1: '+5V', 2: 'A10'}),            # the eleventh pull-up of the row: RN1 has ten
    'R1': ('Device:R', '33', AXIAL, {1: 'CLK_OUT', 2: 'CLK'}),          # it takes the ringing out of the clock's edges
    **{f'R{i + 2}': ('Device:R', '2.2k', AXIAL, {1: f'I{i}', 2: f'D{i}'}) for i in range(4)},
    'R6': ('Device:R', '10k', AXIAL, {1: '+5V', 2: 'RX'}),              # with no cable the line is at rest
    'SW1': ('Switch:SW_Push', 'RESET', 'Button_Switch_THT:SW_PUSH_6mm', {1: '~{RST}', 2: 'GND'}),
    'J1': ('Connector_Generic:Conn_01x06', 'USB SERIAL', HEADER.format('1x06'), {1: 'GND', 2: 'GND', 3: 'CABLE_5V', 4: 'RX', 5: 'TX', 6: None}),
    'JP1': ('Connector_Generic:Conn_01x02', 'CABLE POWER', HEADER.format('1x02'), {1: 'CABLE_5V', 2: '+5V'}),
    # VMH11's way in for the power: a fuse, and a diode that takes the current if the supply is the wrong one or the wrong way round
    'J2': ('Connector:Barrel_Jack_Switch', '5V regulated, centre +', 'Connector_BarrelJack:BarrelJack_Horizontal', {1: 'VIN', 2: 'GND', 3: 'GND'}),
    'F1': ('Device:Polyfuse', 'MF-RHT200 (2 A)', 'Fuse:Fuse_Bourns_MF-RHT200', {1: 'VIN', 2: '+5V'}),
    'D1': ('Device:D_Zener', 'P6KE6.8A', 'Diode_THT:D_DO-15_P10.16mm_Horizontal', {1: '+5V', 2: 'GND'}),
    'R8': ('Device:R', '1k', AXIAL, {1: '+5V', 2: 'LED_A'}),
    'D2': ('Device:LED', 'POWER', 'LED_THT:LED_D3.0mm', {1: 'GND', 2: 'LED_A'}),
    # the toggles. At +5V one counts what it says, and RN2 holds the line low when it is open. Three holes each: a small slide switch fits, or
    # a header with wires to a toggle on a panel
    **{f'SW{i + 2}': ('Switch:SW_SPDT', f'ROM BANK +{1 << i}', HEADER.format('1x03'), {1: '+5V', 2: f'S{1 << i}', 3: None}) for i in range(4)},
    'RN2': ('Device:R_Network04', '4 x 10k', 'Resistor_THT:R_Array_SIP5', {1: 'GND', **{i + 2: f'S{1 << i}' for i in range(4)}}),
    'C8': ('Device:C_Polarized', '47uF', 'Capacitor_THT:CP_Radial_D6.3mm_P2.50mm', {1: '+5V', 2: 'GND'}),
}
CAPPED = ['U1', 'U2', 'U3', 'U4', 'U5', 'U6', 'X1']                     # a capacitor at each of these
for i, chip in enumerate(CAPPED):
    SMALL[f'C{i + 1}'] = ('Device:C', '100nF', 'Capacitor_THT:C_Disc_D3.0mm_W1.6mm_P2.50mm', {1: '+5V', 2: 'GND'})
DECOUPLES = {f'C{i + 1}': chip for i, chip in enumerate(CAPPED)}


def nets():
    """{net: set of (reference, pin number as text)}, from the tables above."""
    out = {}
    for ref, (_, _, _, table, _) in CHIPS.items():
        for number, (_, net, _) in table.items():
            if net:
                out.setdefault(net, set()).add((ref, str(number)))
    for ref, (_, _, _, table) in SMALL.items():
        for number, net in table.items():
            if net:
                out.setdefault(net, set()).add((ref, str(number)))
    return out


def check():
    """The mistakes KiCad's electrical rules check would look for."""
    kinds = {}
    for ref, (_, _, _, table, _) in CHIPS.items():
        for number, (label, net, kind) in table.items():
            if net:
                kinds.setdefault(net, []).append((kind, ref, label))
            elif kind == 'input':
                raise SystemExit(f'{ref} pin {number} ({label}) is an input with nothing on it')
    everything = nets()
    for net, members in everything.items():
        if len(members) < 2:
            raise SystemExit(f'{net} has only one pin on it: {members}')
        drivers = [k for k in kinds.get(net, []) if k[0] == 'output']
        shared = [k for k in kinds.get(net, []) if k[0] in ('tri_state', 'bidirectional')]
        if len(drivers) > 1 or drivers and shared:
            raise SystemExit(f'{net} is driven twice: {drivers + shared}')
        listening = [k for k in kinds.get(net, []) if k[0] == 'input']
        small = [m for m in members if m[0] in SMALL]
        if listening and not drivers and not shared and not small and net not in ('+5V', 'GND', '~{RST}'):
            raise SystemExit(f'nothing drives {net}')
    return everything
