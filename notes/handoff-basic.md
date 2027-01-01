# Handoff: BASIC in ROM bank 1

The stage is [`stage-basic.md`](stage-basic.md). Branch `basic`.

**Where it stands, 1 January 2027: no code yet.** The three questions below are worked out, and wait for Robb's choice. Nothing here was tried on the model.

## What the numbers rest on

- B8Script's parts were counted with the assembler's own reader: 6,385 bytes of source, and 7,094 in the ROM. So the second bytes and the jumps between segments add 11%. **All the byte numbers below have these 11% in them.**
- The words' letters were written out with `.text`, and that is exact: 4.6 bytes for each letter.
- What B8Script doesn't have is a guess, and may be wrong by a fifth.
- A ROM bank has 8,192 bytes, but 7,094 took many tries to place. So the plan is **7,000**.

## What BASIC needs in any case: about 5,700 bytes

| Part | Bytes | How sure |
|---|---|---|
| Serial line, keys, the line editor, Ctrl-R, Ctrl-E | 1,300 | B8Script's |
| Setup, prompt, printing a number, `*` and `/` | 800 | B8Script's |
| A line goes into the program, or out of it, in order | 550 | Half of it B8Script's |
| The letters of the 19 words | 350 | Exact |
| Packing a line, and `LIST` | 450 | Guess |
| Working out an expression, with brackets and comparisons | 600 | Guess |
| `PRINT` `INPUT` `LET` `IF` `GOTO` `GOSUB` `RETURN` `FOR` `NEXT` `END` `REM` `RUN` `NEW` `RND` `ABS`, and `:` | 1,350 | Guess |
| Errors, and Ctrl-C | 300 | B8Script's, changed |

That leaves **about 1,300 for everything else, give or take 400.**

Words have to be packed in any case. A program can't read the ROM, so the list of words is in RAM, and to look through it at every statement would be slow. Packed, a word is one character above 7F, and two `JMX` find its code.

## 1. Statements and functions

"Of 98" is how many of the 98 games in VMH11's `banks/languages/basic/ahl` use it. They show what people who wrote games reached for. (They aren't meant to run here: about half want decimals.)

| | Bytes | Of 98 | What it gains | Recommended |
|---|---|---|---|---|
| `INKEY(n)`: wait up to n ms for a key, 0 if none came | 145 | - | Games that move. It is the clock as well. See below | Yes |
| `DIM A(n)`, one dimension | 200 | 54 | Boards, lists. Up to 3,582 numbers, and they take nothing from the program: see 2 | Yes |
| `AT r,c` in `PRINT` | 85 | - | Draw anywhere on the screen. Not in the stage's list | Yes |
| `CHR$(n)` in `PRINT` | 45 | 13 | Any character, and the terminal's colours | Yes |
| `TAB(n)`, and the columns of a `,` | 75 | 97 | Tables | Yes |
| `MOD` | 35 | 0 | `/` has the rest already | Yes |
| `AND` `OR` | 125 | 20 | Without them, `IF A=1 THEN IF B=2 THEN` and `*` and `+` do it | Yes |
| `ON n GOTO`, `ON n GOSUB` | 70 | 21 | Without it, a row of `IF`s, or `GOTO 100*N` | Yes |
| `DATA` `READ` `RESTORE`, numbers only | 200 | 28 | Maps and shapes | Yes, and the first to go if the room runs out |
| A second dimension, `A(r,c)` | 90 | 21 | `A(R*8+C)` does it | If there is room at the end |
| String variables `A$` to `Z$`, up to 31 characters, `=` and `<>` | 500 | 61 | "What is your name?", and answers in words | No: see below |
| `PEEK` `POKE` | 155 | 0 | There is nothing to reach but the RAM | No |

**Why `INKEY(n)` and not `INKEY`.** There is no UART. A key is only heard by who listens while it comes, and that is a quarter of a thousandth of a second. An `INKEY` that looks and goes on would miss nearly every key. One that waits hears it.

The choice is between two sets, for both don't fit:

| | Has | Bytes, with 4K and `OV` | Good for |
|---|---|---|---|
| **A, moves** (recommended) | All the rows with a Yes | 6,925 | Snake, Breakout, a lander, mazes, board games, number games |
| **B, talks** | Strings, `INKEY(n)`, `DIM`, `AT`, `CHR$`, `MOD`. No `DATA`, `AND`, `OR`, `ON`, `TAB` | 6,955 | Hangman with a friend's word, a quiz, adventures |

## 2. How big a program may be

| | Packed | That is, typed | ROM | Speed |
|---|---|---|---|---|
| One pair of columns | 2K | about 2.8K | 0 | The quickest |
| **Two** (recommended) | 4K | about 5.5K | 170 | About 4 cycles more for each character. A guess: 5% slower |
| Three | 6K | about 8.3K | 210 | The same as two |

- **Packing gains less than the stage says:** measured on the 98 games, a typed text is 1.37 times as long as the packed one, spaces and all, and not 1.5 times.
- **The program and the numbers don't compete.** Characters are in columns 8 to 15. Columns 0 to 7 of rows 100 to 7FE are empty, and there 3,582 numbers have a place.
- **Ctrl-R can't pack while it reads:** it has 72 cycles between two characters. So the text goes into those empty columns first, 7,164 characters at most, and is packed after the Ctrl-Z. That is why three pairs gain little: a program that fills them doesn't come in with one paste. (That a character can be stored there in 72 cycles is counted on paper.)

## 3. Errors

| | Looks like | ROM | |
|---|---|---|---|
| One letter, as B8Script | `Z 120` | 60 less | Nobody knows these letters from elsewhere |
| **Microsoft's two** (recommended) | `/0 IN 120` | in the 5,700 | Known since 1975 |
| Words | `DIVISION BY ZERO IN 120` | about 400 more | Would cost `DATA`, `ON` and `AND` |

The codes would be `SN` `UL` `NF` `RG` `/0` `OM` `BS` `DD` `OD` `OV` `FC`.

Two things that could go with them:

| | ROM | Gains | Recommended |
|---|---|---|---|
| `OV` when `+` `-` `*` go past 32767 | 65 | `300*300` is an error, and not 24464 | Yes |
| After an error, Ctrl-E alone opens the line that failed | 10 | No number to type | Yes |

## Next

1. Robb chooses: set A or B, how many pairs, which errors.
2. Write `docs/basic.md` as the manual first, for the reference is written from it. Then the reference, and then `rom/basic/`.
