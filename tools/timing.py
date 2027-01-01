#!/usr/bin/env python3
"""Work out how fast B8SIX can be clocked, and whether its resistors are right. From datasheets: nothing here has been measured.

    python3 tools/timing.py

Every path starts at a rising edge of the oscillator and has to be over at the next one. Unlike on VMH11, two kinds of line are moved by
a resistor and not by a chip, and that takes time: R times C, and some. The sums for that are at the bottom.

  GAL   Microchip ATF22V10C-15.  pd: an input to an output, or an output to let go.  co: clock to an output.  s: ready before the clock.
        keeper: each of its pins holds on to the level it had, and it takes some 40 uA to change its mind (datasheet 0735, chapter 8)
  ROM   a 29F040 or 29F010 in 70 ns.  high: what it can give while its output stays at 2.4 V (Am29F040B, MBM29F040C: 2.5 mA)
  RAM   Alliance AS6C62256-55.  high, low: the mA it gives at 2.4 V and takes at 0.4 V.  off: /OE high to outputs let go, and
        write: how long /WE has to last. These two are from memory of its datasheet: check
"""
from math import log

PD, CO, S, KEEPER = 15, 8, 10, 0.040
ROM, ROM_HIGH, ROM_LOW = 70, 2.5, 12
RAM, RAM_OFF, RAM_HIGH, RAM_LOW, RAM_WRITE = 55, 20, 1.0, 2.0, 45
MHZ, DUTY = 1.8432, 0.45
R, ROW = 2.2, 2.2                       # kilohms: R2 to R5, and RN1
BUS = 10 + 4 * 8 + 10                   # pF on a data line: the RAM, PC, MAR, and the ALU twice, and 10 cm of wire
LINE = 8 + 8 + 10                       # pF on a row line: the RAM, MAR, and wire
VCC, LOW, HIGH = 5.0, 0.8, 2.0          # what a GAL takes for a 0 and for a 1
RAM_IS_1 = 2.4                          # the AS6C62256 wants more than a GAL does


def move(start, end, to, r, c):
    """ns from start to the level `to`, when r kilohms pull a line of c pF towards end."""
    return r * c * log((start - end) / (to - end))


keepers = 4 * KEEPER * R                # volts: the four pins on a data line, all holding on to the old level, as if they did so all the way
fall = move(VCC, 0.2 + keepers, LOW, R, BUS)
rise = move(0, VCC - 0.4 - keepers, HIGH, R, BUS)
row = move(0.2, VCC - KEEPER * ROW, RAM_IS_1, ROW, LINE)
step = 1000 / MHZ
byte = PD + CO + ROM                    # CLKD, PC, and the ROM has its byte out
free = byte + PD + RAM_OFF              # CTL takes /OE away, and the RAM lets go of the bus
add = 3 * PD + S                        # from the bus through C1, C2, C3 and into the carry
paths = {
    'the ROM has its byte out': byte,
    'ADC #: the RAM lets go, the resistors turn the bus over, three carries': free + max(fall, rise) + add,
    'a jump: the same bus, and then PC': free + max(fall, rise) + S,
    'a condition: the same bus, T, and CTL': free + max(fall, rise) + PD + S,
    'ADC r: MAR lets go, RN1 pulls the row up, RAM, three carries': byte + PD + row + RAM + add,
    'ADC [c]: the column, RAM, three carries': byte + PD + RAM + add,
}
if __name__ == '__main__':
    print(f'{MHZ} MHz: a cycle is {step:.0f} ns. With {R}k between the ROM and the data bus:')
    print(f'  a data line goes from 1 to 0 in {fall:.0f} ns, and from 0 to 1 in {rise:.0f}. A row line goes up in {row:.0f}')
    for name, ns in paths.items():
        print(f'  {ns:4.0f} ns  {name}')
    worst = max(paths.values())
    print(f'The longest is {worst:.0f} ns, so {step - worst:.0f} are left, and {1000 / worst:.2f} MHz would be the end')
    early = byte + PD + row
    print(f'A write: the row and column have to stand {early:.0f} ns after the edge, and /WE comes after {DUTY * step:.0f} at the earliest. It lasts {DUTY * step:.0f}, and {RAM_WRITE} is enough')
    pull = (2.4 - 0.4) / R
    print(f'While the RAM says 0 and the ROM 1, the ROM has to give {pull:.1f} mA and stay at 2.4 V. A 29F0x0 promises {ROM_HIGH}, and an SST39SF0x0 only 0.4')
    print(f'While the RAM says 1 and the ROM 0, the RAM has to give {(HIGH + .2 - .2) / R:.1f} mA at {HIGH + .2:.1f} V. It promises {RAM_HIGH}')
    assert worst < step and early < DUTY * step and RAM_WRITE < DUTY * step and pull < ROM_HIGH
