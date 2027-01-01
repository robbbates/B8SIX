# B8S Lite on B8SIX

The ROM has an interpreter for [B8S Lite](https://github.com/robbbates/B8Script/blob/main/B8Script-interpreters/z80/lite/README.md), and a small editor: 2,832 of its 4,096 bytes. That page has the language. This one has what is different here, and how it is made.

## To use it

A terminal at **38,400 baud, 8 bits, no parity, 1 stop bit, no flow control**, that knows ANSI codes. After a reset there is a `>`. It wants one letter, and no Return:

| | |
|---|---|
| `N` | New. Everything is forgotten, and what you type now is the program. **Esc ends it** |
| `A` | Add. The program is listed, and you go on at its end. The backspace key takes characters away |
| `L` | List |
| `G` | Go. The `>` comes back when the program ends |

- **A program can be pasted.** Characters may follow each other without a gap. After a Return they may not, for the machine sends a new line then and doesn't listen: set the terminal to wait a millisecond after each line.
- **RESET stops anything, and the program is still there.** Ctrl-C does too, but only while a program waits for a key.
- **A key that is pressed while the machine is busy is lost,** and one that is pressed just before it looks may come in wrong. There is no UART that would keep it.

## What is different from Lite on a Z80

| | Here |
|---|---|
| A program | At most 1,008 characters |
| Memory for it and behind it | 3,071 bytes, from address 0 |
| The data stack | 15 numbers |
| The return stack: words, blocks and `{` | 15 |
| A line that `?` reads | At most 128 characters |
| `` ` ``, machine code | Is nothing |
| A variable's address | Different from any other Lite's, but the variables are in a row there as well, two bytes each |

Everything else is as it is there. So is this: **nothing is checked.** A 16th number on the stack overwrites the first.

Of the 61 programs in the collection, 36 are short enough. 30 of those run. SIEVE wants 8.6K of memory, TICTAC goes 34 deep, and HEXLOAD, MON, MON30 and HEXDUMP have Z80 code in them.

## How long things take

In cycles, from one command to the next. 1,843 of them are a thousandth of a second.

| | |
|---|---|
| To find a command | 15 |
| `:` and `;`, the two together | 69 |
| `:` and `+`, the two together | 74 |
| `@`, of a variable | 43 |
| `*`, of 7 and 9 | About 215 |
| `/`, of 1000 and 7 | About 810 |
| To print a character | 480, for the serial line can't go faster |

## How it is made

[`rom/lite.asm`](../rom/lite.asm) explains itself from the top. These are the ideas that it rests on:

**A character is two nibbles, and each is a jump.** `NEXT` takes the character at IP and does a `JMX` on its high nibble. For a space to `?` there is a second `JMX` on the low one. So there is no table, and the 16 places that a `JMX` can reach have a `JMP` each.

**A number is a row.** Its four nibbles are columns 0 to 3. So to push one is to point MAR once and store four times.

**The stacks, and the program's memory, are in the same rows.** Columns 0 to 3 of rows 1 to 15 are the data stack, 4 to 7 the return stack, and columns 8 to 15 of all rows are four times 1K of bytes, a byte in two columns. Which
two it is has to be in the instruction, so `@` and `!` have each of their ends written four times.

**The top of the stack is in registers.** That leaves eight others. Multiplying and dividing want more, so IP waits on the return stack meanwhile.

**A way back is a nibble.** Who sends a character leaves a number in row 0, and the routine ends with a `JMX` on it.

**What is typed goes back bit by bit.** To take in a character and then to send it would be two characters' time, and a pasted program would lose every other one. So `EDIT` sends each bit as soon as it has seen it.

## How it was tested

`test/test_lite.js` types each of the 30 programs into the model as a terminal would, with the keys of B8Script's own tests, and compares every character with what B8Script's reference interpreter prints: 104 runs. `test/test_editor.js` does the same for the commands. `test/test_rom.py` runs the ROM
on the fuses of the GALs, and `test/test_gals.py` shows that the model and the fuses do the same with every instruction.
