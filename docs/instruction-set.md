# Instruction set

An instruction is one byte and one cycle. The high nibble is the code, and the low nibble, **c** or **n**, says with what. A jump is two bytes and two cycles.

There is **A**, 4 bits, and a carry. There is **MAR**, which points at a row of the RAM. Everything else is in the RAM: 2,048 rows of 16 nibbles.

| Written | Is |
|---|---|
| `[c]` | Column c of the row that MAR points at |
| `r` | Register r: column r of the last row, `7FF`. It doesn't matter where MAR is, and MAR stays there |
| `#n` | The number n, 0 to 15 |

## The codes

| Code | Written | Does | Carry |
|---|---|---|---|
| `0c` `1r` `2n` | `LDA [c]` `LDA r` `LDA #n` | A = it | |
| `3r` | `AND r` | A = the bits that are in both | |
| `4c` `5r` | `STA [c]` `STA r` | It = A | |
| `7r` | `LDM r` | **MAR moves up four bits, and register r comes in at the bottom.** Three of them make a row, the highest nibble first. See [Rows](#rows) | |
| `8c` `9r` `An` | `ADC [c]` `ADC r` `ADC #n` | A = A + it + carry | On if the sum passed 15 |
| `Br` | `XOR r` | A = the bits that are in just one | **Off** |
| `Cc` `Dr` | `SBC [c]` `SBC r` | A = A - it - carry | On if it had to borrow |

| Code | Written | Does | Carry |
|---|---|---|---|
| `60` | `NOP` | Nothing | |
| `61` | `INM` | MAR goes to the next row. But not from `3FF` or `7FF`: there it goes back to `000` or `400` | |
| `62` | `ROR` | A moves one place to the right. The carry comes in at the top | The bit that falls out |
| `64` | `CLC` | | Off |
| `66` | `OUT` | **The carry goes out on the serial line.** Then it is a `ROR` | The bit that falls out |
| `68` `6A` `6C` `6E` | `SEG 0` to `SEG 3` | The next byte comes from that segment, and from the next address | |
| `69` `6B` `6D` `6F` | `SEG 4` to `SEG 7` | The same, and an `INM` with it: MAR is lost | |

`NOP`, `ROR`, `CLC` and `OUT` can have an `INM` with them as well: that is the bit with the value 1.

## Rows

A row has eleven bits, and `LDM` brings four at a time. So three of them in a row make one, and of the first nibble three bits count. **That first nibble has to be in register 2, 6, 10 or 14, and the other two in none of these.** MAR can't hold the eleventh bit, and [CTL takes it](hardware.md#one-cycle) when it sees such a register's number. (The same register three times is fine, if it is 0: `LDM 10` three times is row 000.)

## The jumps

| First byte | Written | Jumps if |
|---|---|---|
| `E0` + p | `JMP` | Always |
| `E4` + p | `JZ` | A is 0 |
| `E8` + p | `JNZ` | A is not 0 |
| `EC` + p | `JMX p,[c]` or `JMX p,r` | Always, to one of 16 places: see below |
| `F0` + p | `JC` | Carry |
| `F4` + p | `JNC` | No carry |
| `F8` + p | `JRH` | The serial line is high |
| `FC` + p | `JRL` | The serial line is low |

p is the page, 0 to 3: bits 8 and 9 of the address. The second byte is the rest, **with its two nibbles changed round**.

**The second byte is not behind the first one. It is in the page that is jumped to,** at the address after the first one's. A jump at `013` to `2A5` is `E2` at `013` and `5A` at `214`. If the condition doesn't hold, the machine steps over `014`, whatever is there. So no jump can begin at an address that ends with `FF`. [Why](hardware.md#jumps).

`JRH` and `JRL` have to stay in their own page, and p is that one. [Why](hardware.md#the-serial-line).

**`JMX`** is how a program goes where a nibble says. Its second byte is an `LDA` from RAM, which is done as well, so A has the nibble afterwards. It is also bits 4 to 7 of the address. Bits 0 to 3 are 0 for `LDA [c]` and 1 for `LDA r`. So `JMX 2,[5]` goes to `200`, `210`, `220` and so on, as column 5 says.

## What is not there, and how to do without

| Wanted | Write |
|---|---|
| Take 1 from A | `CLC`, `ADC #15` |
| Is A equal to 6? | `CLC`, `ADC #10`, `JZ` |
| Is A 10 or more? | `CLC`, `ADC #6`, `JC` |
| The carry on | `LDA #1`, `ROR`, or `LDA #15`, `CLC`, `ADC #1`, which leaves a 0 in A |
| OR | AND, XOR, and add the two: `OR` in [`core.asm`](../rom/b8script/core.asm) |
| A constant taken away | Add 16 less it |
| A subroutine | Put a nibble that says who called where the routine finds it. The routine ends with a `JMX` on that nibble |

## An addition of 16 bits

A number is four nibbles in one row, the lowest in column 0. This adds the one that MAR points at to the one in registers 0 to 3. It is 13 bytes and 13 cycles, and the address is never touched:

```
        CLC
        LDA [0]
        ADC 0
        STA 0
        LDA [1]
        ADC 1
        STA 1
        LDA [2]
        ADC 2
        STA 2
        LDA [3]
        ADC 3
        STA 3
```

Nothing but `ADC`, `SBC`, `XOR`, `ROR`, `OUT` and `CLC` touches the carry. So there can be jumps, `LDM`s and stores inside a long sum.

## The assembler

`python3 tools/asm.py rom/b8script/b8script.asm`. What it has besides the instructions is at the top of [`tools/asm.py`](../tools/asm.py).

Nobody could place the second bytes of some thousand jumps by hand. So the source doesn't say where a piece of code stands, and the assembler finds a place for it: it cuts one in two if it has to, makes a `JMP` to another segment out of a `SEG` and a jump over there, and lets two jumps share a byte if the same one would do for both. If it finds no place for something, it begins again and places that earlier. That can take a minute. What worked is kept in
the `.fit` file, and is tried first the next time.

In the listing, a line like `(2nd of 0:0FE)` is such a second byte, and says whose it is.
