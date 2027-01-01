# B8Script on B8SIX

ROM bank 0 has an interpreter for [B8Script](https://github.com/robbbates/B8Script) 1.0, and an editor for its programs: 7,094 of its 8,192 bytes. [B8Script's own page](https://github.com/robbbates/B8Script/blob/main/docs/b8script.md) has the language. This one says how to use the ROM, what is different here, and how it is made.

## To use it

A terminal at **38,400 baud, 8 bits, no parity, 1 stop bit, no flow control**, that knows ANSI codes. After a reset there is a `>`.

| Type | What happens |
|---|---|
| `7 8*#` | It is done at once |
| `10 "HELLO"$` | The text becomes line 10. What was line 10, and all behind it, moves down. So to add a line at the end, give it a high number. Lines have no numbers of their own: they are counted |
| `10` | Line 10 is deleted |
| ` 7 8*#`, with a space in front | It is done at once, though it begins with a number |

And these keys, at any time:

| Key | |
|---|---|
| Ctrl-G | **Go** |
| Ctrl-L | **List**, or from line 10 on with `10` Ctrl-L. Any key stops it for a moment, and the next one lets it go on. Ctrl-C ends it |
| Ctrl-E | **Edit** line 10 with `10` Ctrl-E, and the next line with Ctrl-E alone |
| Ctrl-R | **Read** a whole program at full speed, until a Ctrl-Z. It takes the place of the old one |
| Ctrl-W | **Write** the program out, without line numbers, for the terminal to keep |
| Ctrl-N | **New**: the program is forgotten |
| ← → Home End, Backspace, Delete | In the line. Ctrl-A is Home as well |
| Ctrl-K | The rest of the line goes |
| Esc or ↓ | The whole line goes |
| ↑ | The line before this one comes back |
| Ctrl-C | It lets go of the line. In a program, it stops it |

**To load a program:** Ctrl-R, paste it or send the file, and Ctrl-Z. Nothing is shown while it comes. The end of a line may be a CR, an LF, or both.

**To save one:** let the terminal write a file, and press Ctrl-W. Nothing on the machine keeps a program when the power is off.

**RESET stops anything, and the program is still there.** Ctrl-C does nearly the same. At a `?` it always works. While a program computes, the machine looks at the serial line only now and then, for there is no UART that would keep a key. So hold Ctrl-C down until it works.

## Errors

A letter, and where: `Z524` is a division by zero, 524 characters after the program's first one. In a line that was done at once the count goes on behind the program's end.

| | | | |
|---|---|---|---|
| `S` `s` | Too much on the data stack, or too little | `W` | `[` and then something wrong |
| `R` `r` | The same for the return stack | `X` | A character above 7F |
| `H` | The heap is full | `Z` | Division by zero |
| `O` | A store outside the program's memory | `N` | A bracket without its partner |
| `U` | A word that nobody has defined | `B` | Ctrl-C |
| `Q` | A `"` without its partner | `?` | The program is too long, or the line |

## What is different from B8Script on a Z80

| | Here |
|---|---|
| A program | At most 1,998 characters, and it needs a little less if lines are to be done at once as well |
| The heap | 4,095 bytes |
| The data stack, the return stack | 239 numbers each |
| A line, typed or read by `?` | At most 127 characters |
| A key while the program computes | Is lost. While it prints, one key is kept |
| `` ` `` | Takes the address away, and does nothing. Z80 code would be of no use, and for the hex loader there was no room |
| The error report | Only the letter and the place. The stacks aren't shown |

All the other commands are there, with the checks that find the errors above, and the four events `[0` to `[3`.

Of the programs in the B8Script repository, **43 run, and not one was changed for it.** The longer ones don't fit. CHOMP wants one byte of heap more than there is, SIEVE wants 8K, and MON, MON30, HEXDUMP, LEDIT and HEXLOAD have Z80 code in them.

## How long things take

In cycles, from one command to the next. 1,843 of them are a thousandth of a second.

| | |
|---|---|
| `;` and `:` | 36 and 38 |
| `:` and `+`, the two together | 43 |
| A variable, and `@` | 56 each |
| To call a word, and its `]` | 66 and 19 |
| `*`, of 7 and 9 | 233 |
| `/`, of 1000 and 7 | 712 |
| To print a character | 480, for the serial line can't go faster |

## The memory

| Address | |
|---|---|
| `0001` to `07CF` | The program, and behind it the line that is done at once |
| `07E0` to `07FB` | The interpreter's own little programs |
| `0800` to `17FE` | The heap |
| `1800` to `187F` | The line that is being typed |
| `1880` to `1EFF` | Free |
| `1F00` to `1FF5` | Texts, then the words A to Z, then the variables a to z |

These are addresses for `@` and `!`. In the RAM a byte is two nibbles, side by side in a row. The stacks are in the other half of the first 256 rows.

## How it is made

[`rom/b8script/b8script.asm`](../rom/b8script/b8script.asm) says in which file to begin. These are the ideas that it rests on:

**A character is two nibbles, and each is a jump.** `NEXT` takes the character at I and does a `JMX` on its high nibble. For a space to `?` there is a second `JMX` on the low one. So there is no table.

**A number is a row.** Its four nibbles are columns 0 to 3. So to push one is to point MAR once and store four times. The top of the stack is in registers.

**Which two columns a byte is in has to be in the instruction.** There are four pairs, and so `@` and `!` have each of their ends written four times.

**A way back is a nibble.** Who sends a character leaves a number in row 0, and the routine ends with a `JMX` on it.

**Sending is listening.** A character takes 480 cycles to go out, and most of them are waiting. So the same loop watches the line for one that comes in. That is the only reason why a key isn't lost while a program prints.

**What is seldom needed is written in B8Script.** `@` and `!` across the edge of two column pairs, and `^`, are short programs in the language itself. The ROM writes them into RAM after a reset.

**A full or an empty stack costs nothing to find.** A stack's pointer is two nibbles. When the low one runs over, the high one has to change anyway, and that is the only moment when it can have come to the end.

## How it was tested

`test/test_b8script.js` types each of the 43 programs into the model as a terminal would, with the keys of B8Script's own tests, and compares every character with what B8Script's reference interpreter prints: 113 runs. `test/test_editor.js` does the same for the keys of the editor, the errors and the events. `test/test_rom.py` runs the ROM on the fuses of the GALs, and `test/test_gals.py` shows that the model and the fuses do the same with every instruction.
