# Would one more chip be worth it?

Thinking only, 1 January 2027, for [`stage-seventh-chip.md`](stage-seventh-chip.md). Nothing is built or simulated. The equations below assemble with `tools/gal.py` on a copy. The timing is `tools/timing.py`'s sums, done again by hand.

## The answer

**Yes, but as a socket that may stay empty: a fifth 22V10 beside R2 to R5, here called BUS.** It puts the constant on the data bus in place of the resistors and holds the ROM bank, so on paper the clock doubles to 3.6864 MHz and a program can reach all 128K of code. It does nothing for data from the ROM, for 8 bits, for a card, for the two columns or for a clock. **The UART does not help vastly, and it can't come alone:** it needs this GAL or one like it, so it is chip eight, and then its gain is small.

## The chips I took seriously

| Chip | Wishes 1, 2, 3 | The code | The serial line | Speed | Pins and codes | Costs | How sure |
|---|---|---|---|---|---|---|---|
| **Fifth 22V10, BUS** | Nothing. A card's clock could be its spare output | 8K to 128K, by `STA 15`. The second bytes stay where they are | 57,600 by counting. 115,200 if a bit fits into 32 cycles | 478 ns to 259: 1.84 to 3.69 MHz. 2.46 for sure | 1 output and 3 inputs left. No code used | A chip, four 1k, RN1 as 1k, a fifth GAL's current, register 15 | It fits. Timing on paper: medium |
| **UART, TL16C550C** | A card on its spare pins, as VMH11 | Gives back the serial code, not counted | 115,200 for sure. 16 characters wait, no key is lost, the program runs on | None | Frees TX, RX, `OUT`, `JRH`, `JRL`. 4 outputs, 4 inputs | 40 pins, **and a GAL to hang it on** | Sure that it takes two chips |
| **Second ALU, for 8 bits** | 2 yes. 1 gets worse: a constant stays 4 bits | Nothing | Nothing | Seven carries, not three: 60 ns more | It wants 15 inputs, and the low half has no pin for its carry out | Two chips at least, all GALs anew | Sure that one is not enough |
| **Second flash beside the RAM** | 1 for 0 bytes of code: text is read where it is | Nothing | Nothing | None | Needs an output, and the RAM silenced | Chip eight | Sure |

**Why the UART can't come alone.** Three things are missing, and each is what BUS is made of. There is no code for it and no output to strobe it. It can't share `/OE` and `/WE` with the RAM, for the RAM's one select is the oscillator, so nothing can silence it. And it has 8 data pins on a bus of 4: the top half of a key has no way in. (Through four resistors onto I0 to I3 it can be written, not read.)

**What it would gain then.** The line itself is the limit: 1,920 characters are half a second at 38,400, whoever shifts the bits. So the gain is 115,200 for sure, no lost key, and the program running while 16 characters go out. That is real, and it is what games miss. But it is two chips for it, and wish 1 is untouched. (Measured: B8Script's `.text` is 49 characters, about 220 bytes, 3% of its ROM. BASIC has none.)

## BUS, in enough detail to build

**Why a GAL and not a 74HCT125:** a buffer has to be told when nobody talks, and no output is free to tell it. A GAL works that out itself, and has six outputs over.

**Why this enable:** a 22V10 has one product for a pin's enable. "Nobody talks" is six cases: codes 2, 6, A, E, F and a jump's second byte. But it is also "the RAM is neither read nor written", and CTL makes those two lines already.

```
pins in:  CLK  /OE  /WE (both from CTL)  I0-I4  /RST         free: 10, 11, 13
D0   = I0                      ; and D1-D3 alike: onto the data bus
D0.E = /OE * /WE               ; nobody else talks
B13.R = WE * I4*I3*I2*I1*I0 * D0   ; STA 15: A is on the bus. B14-B16 alike, from D1-D3
      + /WE*B13 + /I4*B13 + /I3*B13 + /I2*B13 + /I1*B13 + /I0*B13   ; hold
B13.E = OWN                    ; to the flash's A13-A16, where the toggles are
OWN.R = OWN + WE * I4*I3*I2*I1*I0
AR    = RST
```

9 outputs, 38 products, 7 on the fullest pin.

- **The ALU:** `Q0.E` to `Q3.E` become `WE`, from `/WE` on its free pin 11. Then A comes on and BUS goes off by the same line, and the two never fight for longer than two chips differ. With A's own decoding it would be 15 ns each time.
- **The toggles stay.** After a reset OWN is off, BUS lets go, and the toggles choose as today. The first `STA 15` takes the four lines. So each toggle needs 1k to +5V, or BUS would fight it.
- **The instruction set:** nothing new. `STA 15` also sets the ROM bank, and register 15 keeps a copy to read. The next byte comes from the next address in the other ROM bank, as after a `SEG`. `WE` has `/J` in it, so a jump's second byte that reads `5F` does nothing.
- **Empty socket:** R2 to R5 stay in. They pull the way BUS drives. Without the chip it is today's machine. With the ALU changed as above its longest path is 493 ns, not 478, because A lets go 15 ns later.

| At 3.6864 MHz, 271 ns | ns |
|---|---|
| The constant is on the bus: ROM 78, CTL 15, BUS 15 | 108 |
| `ADC #`, and a condition with GO and PC | 163, 148 |
| **`ADC r`: the RAM wakes up at 149, 55, three carries** | **259** |
| A register's row is up, with RN1 and R7 at 1k. The RAM wakes at 122 at the earliest | 109 |

With 2.2k the rows need 129 ns: too late. So 3.072 MHz with nothing changed, or 1k. At 2.4576 MHz everything has 50 ns and more.

**Not checked:** all of the logic, in the simulator or `test_gals.py`. That a bit of serial fits into 32 cycles. What an oscillator's duty really is: the sum takes 45 to 55%, and at 60% it fails by 2 ns. Five GALs on a USB port. Whether the board has room. An assembler that places code across ROM banks.

## Looked good, and failed

- **A 28C256 beside the RAM**, text and storage in one: like the flash, nothing silences the RAM.
- **An RTC-72421**, a clock with a 4-bit bus and 16 registers, made like a row: the same. So there is still no clock.
- **Ending the second-byte puzzle:** PC has 12 pins in: eight address bits, LD, GO, `/RST`, the clock. Ten bits come in two parts whatever is added. Only a PC of two chips ends it.
- **A third cycle in a jump**, BUS keeping the page meanwhile: CTL needs a third state, and has no output.
- **A second flash for a word of 16 bits**, a jump in one cycle: PC would need 13 pins, and all other code doubles.
- **ROM bytes as a nibble and its column**, 2 bytes for a byte, not 4 or 5: a mode in three GALs, for 49 characters.
- **The handshake of idea 6 on BUS's spare output:** it wants I5 to I7 and J, four inputs for three. It or the toggles.
- **An ATF750C or a CPLD in a socket:** flip-flops are not what is missing. Pins are.

## How far is that from VMH11?

BUS is no step towards it. The machine stays what it is: 4 bits, one cycle, no instruction register, a line that is counted. It is the same idea, twice as fast and with a way out of 8K. The UART and the 8 bits are steps towards it, and bad ones: 8 chips for the UART, 9 or more for both, and then it is a VMH11 with a column in every instruction and a PC of 10 bits. **Whoever wants wishes 1 to 3 wants VMH11.** If six chips is the point, leave it at six, and give the board the socket.
