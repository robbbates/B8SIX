# BASIC on B8SIX

ROM bank 1 has a small BASIC: whole numbers, strings, arrays, and the statements that the games of the 1970s are made of. It is an experiment: how much BASIC goes into 8K of a 4-bit machine that can't even read its own ROM? This page says what there is, what there isn't, and how it is made.

```
>10 INPUT "HOW HIGH";N
>20 FOR I=1 TO N
>30 PRINT TAB(N-I);LEFT$("*****************",2*I-1)
>40 NEXT I
>RUN
```

## To use it

Set the four toggles to ROM bank 1, and press RESET. A terminal at **38,400 baud, 8 bits, no parity, 1 stop bit, no flow control** shows a `>`.

A line that begins with a number is kept, in the order of the numbers. The number alone deletes the line. Spaces don't count, but a word can't have one in it: `GOTO`, and not `GO TO`. Any other line is done at once. A line has up to 112 characters, and small letters become capitals, but not in quotes and not behind `REM`.

| | |
|---|---|
| `RUN` or Ctrl-G | The program runs |
| `LIST` | The whole program. Ctrl-C ends it |
| `NEW` | The program is forgotten |
| Backspace | In the line. There are no arrow keys |
| Ctrl-E | What is left of the line before this one comes back. So type up to where it was wrong, put it right, and press Ctrl-E |
| Ctrl-C | It lets go of the line, or stops the program |
| Ctrl-R | **Read** a whole program at full speed, until a Ctrl-Z. It takes the place of the old one |

**To load a program:** Ctrl-R, paste it or send the file, and Ctrl-Z. Nothing is shown while it comes. Then its lines are taken in, and if something goes wrong there is an error. **To save one:** let the terminal write a file, and `LIST`.

**If Ctrl-C does nothing, press it again.** There is no UART that would keep a key. A program looks at the serial line a few times in every statement, and a key that comes in between is lost. While you type a line, a third of a thousandth of a second between two keys is enough, but to paste anything use Ctrl-R. **RESET forgets the program.**

## Numbers

Whole numbers from -32768 to 32767. What is too big comes round at the other end, and nobody says so: `32767+1` is `-32768`. `7/2` is `3` and `-7/2` is `-3`.

**A fraction** can be used in an expression, but it can't be kept or printed. `RND(1)` is one, from 0 up to 1, and so is a number that begins with a point, with up to four digits: `.5`

| | |
|---|---|
| A number `*` a fraction | The whole part of it. So `INT(6*RND(1)+1)` throws a die. The number must not be below 0 |
| A fraction `*` a fraction | A fraction |
| A fraction and a fraction, with `+` `-` or compared | A fraction, or the comparison. `RND(1)<.25` is true one time in four |
| A number `+` a fraction | The number. So `INT(A+.5)` is `A` |
| A number `-` a fraction | The number less 1, which is the whole part of it |
| `A=RND(1)`, `PRINT .5`, `.9+.9` | The error `TM` |
| `/`, a `-` in front, and the functions | They don't look at what they get. With a fraction or a string where a number has to be, they give nonsense |

There are no numbers like `1.5`.

## Names

| | |
|---|---|
| Numbers | A letter, or a letter and a digit: `A` `B7` |
| Strings | A letter and `$`, or a letter, one of the digits 0 to 3, and `$`: `A$` `N2$`. Up to 31 characters |
| Arrays | The same names with one index or two, which begin with 0: `A(5)` `B$(2,3)`. `A` and `A(5)` have nothing to do with each other |

`DIM A(20),B$(3,4)` makes an array. An array without a `DIM` gets 11 by 11 elements when it is first used, and there is room for six of those. All numbers are 0 in the beginning, and all strings are empty.

## Expressions

From the strongest to the weakest: brackets and functions, `-` in front, `*` `/`, `+` `-`, `=` `<` `>` `<=` `>=` `<>`, `AND`, `OR`. What is true is -1, and what is false is 0. `AND` and `OR` work on all 16 bits. Strings can be compared, and `A$+B$` puts one behind the other.

| | |
|---|---|
| `RND(1)` | A fraction by chance. It doesn't matter what number is in the brackets. Each is the last one, in 65536ths, times 25173 and 13849 more. The first one comes from what the RAM has when the power comes on |
| `INT(n)` | `n`, for all numbers are whole already. It is there for the programs that have it |
| `ABS(n)` | Without its sign |
| `LEN(a$)` `ASC(a$)` | How many characters, and the code of the first one |
| `CHR$(n)` | The character with the code n |
| `LEFT$(a$,n)` `MID$(a$,i,n)` | The first n characters, and n characters from the i-th on |
| `INKEY(n)` | Waits up to n thousandths of a second for a key. Its code, or 0 |

## Statements

More than one can be in a line, with `:` between them.

| | |
|---|---|
| `PRINT` | Numbers, strings and texts. Behind a number comes a space, and in front of it a space or a `-`. `;` puts the next one right behind, and `,` at the next column that is a multiple of 16. At the end they keep the cursor in the line. Beside a text in quotes the `;` can be left out. `TAB(n)` goes to column n, if it isn't past it |
| `INPUT A,B$` or `INPUT "NAME";N$` | Asks with a `? `. More than one answer can be in a line, with commas between. If there are too few it asks again. An answer may be an expression: `3*4`. Small letters in an answer stay small: that is good for a string, and the error `SN` for a number |
| `LET A=5` or `A=5` | |
| `IF n THEN` ... `ELSE` ... | Behind `THEN` and `ELSE` there is a line's number, or statements up to the end of the line. Without `THEN` a statement may follow at once: `IF A=5 GOTO 100` |
| `GOTO` `GOSUB` `RETURN` | |
| `ON n GOTO 10,20,30` | The n-th of them, and with `GOSUB` as well. If there is none, it goes on behind them |
| `FOR I=1 TO 9 STEP 2`, `NEXT I`, `NEXT J,I` | A loop is done once at least. `NEXT` needs its name |
| `DATA 5,"A",WORD` `READ A,B$` `RESTORE` | `DATA` has to be the first statement in its line. Its spaces don't count, but between quotes they do |
| `DIM`, `REM`, `END`, `STOP` | |

## Errors

Two letters, and the line: `ZD 120`

| | | | |
|---|---|---|---|
| `SN` | This is no BASIC | `OD` | `READ`, and no more `DATA` |
| `UL` | There is no such line | `RG` | `RETURN` without `GOSUB` |
| `SI` | There is no element with this index | `OM` | The memory is full, or a string would be too long |
| `TM` | A string where a number has to be, or the other way round, or a fraction | `ZD` | Division by zero |
| | | `^C` | Ctrl-C |

## How much goes in

| | |
|---|---|
| A program | 3,328 characters, but a word like `PRINT` counts as one, and spaces don't count. So it is about 4,500 as you type it, and up to 255 lines. Ctrl-R takes up to 5,119 |
| Strings that are in use | 40 |
| Arrays | 1,007 places in all. Each array needs one for each element, and one more. So `DIM A(1005)` is the greatest |
| `GOSUB` inside `GOSUB` | More than 200 deep |

When a line is changed, the room of the old one is lost until the program is loaded again.

## What it doesn't have

Decimals, `^`, `SQR`, `SIN` and their family, `DEF FN`, `RANDOMIZE` (leave the line out), `RIGHT$`, `STR$`, `VAL`, `NOT`, `NEXT` without a name, a way to save a program but `LIST`, and a cursor that goes back into the line.

## Programs for it

Twelve were written for it. They are in [`rom/basic/programs/`](../rom/basic/programs), and [the page](https://robbbates.github.io/B8SIX/simulator/index.html) types them in: a number to guess, matches, a moon lander, hangman, tic-tac-toe, a road to stay on, a maze, 256 rules, the tower of Hanoi, a calendar, 50 digits of e, and the Mandelbrot set.

**The games from David Ahl's books** are in [VMH11's repository](https://github.com/robbbates/VMH11/tree/main/banks/languages/basic/ahl), 98 of them. Nothing was changed in them, and random answers were typed in. These 44 ran without an error, to their end or for as long as the test lasted. Nobody has played them through here, so that is all it says:

ACEYDUCY, BAGELS, BATNUM, BATTLE, BOMBARD, BOMBSAWY, BOWLING, BOXING, BUZZWORD, CALENDAR, CHANGE, CHEMIST, CHOMP, COMBAT, CUBE, DIAMOND, DICE, EVENWIN2, EVENWINS, GOMOKO, HAMURABI, HELLO, HILO, HORSRACE, HURKLE, LETTER, LIFE2, LITQUIZ, MATCHES, MATHDICE, NAME, NICOMA, ONECHECK, PIZZA, QUEEN, REVERSE, ROCKSCIS, SLALOM, SLOTS, STARS, SYNONYM, TICTAC2, TRAP, WORD.

Where they reckon with a division's decimals, they now reckon with its whole part, and a game can be a little different for that. Most of the others want decimals, `SQR`, `SIN` or `DEF FN`, or they are too long.

## How long things take

| | Thousandths of a second |
|---|---|
| `FOR` and `NEXT`, once around | 0.31 |
| `A=A+1` | 0.49 |
| `A=I*3` | 0.86 |
| `GOSUB` and `RETURN` | 0.49 |
| `A=INT(6*RND(1)+1)` | 1.7 |
| `PRINT I;` with the three digits' way over the line | 2.7 |

50 digits of e take 9 seconds, and the Mandelbrot set, 55 by 13, takes 55.

## How it is made

[`rom/basic/basic.asm`](../rom/basic/basic.asm) says which file has what, and where everything is in the RAM. It has 7,279 of the ROM bank's 8,192 bytes, and a tenth of that is jumps from one segment to another.

**A word is one character.** When a line comes in, `PRINT` becomes the character 80, and spaces go. The list of the words has to be in RAM, for a program can't read the ROM, and to look through it at each statement would take too long. Packed, two `JMX` go straight to the code for a word. `LIST` makes words of them again.

**An expression has a stack for numbers and one for operators.** When an operator comes that is not stronger than the last one, the last one is done first. A `(` waits until its `)` comes.

**Each number on the stack says what it is:** a number, a string, or a fraction. For a fraction, the 16 bits count 65536ths. `*` makes 32 bits of two times 16, and with a fraction it takes the upper half. That is all there is to `INT(6*RND(1)+1)`.

**The RAM** has 2,048 rows of 16 nibbles, and the two nibbles of a character have to be in two columns that the instruction names. So columns 10 to 13 have the program, 14 and 15 the strings, and 0 to 9 the numbers:

| Columns 0 to 9, rows | |
|---|---|
| `010`-`0FF` | The expressions' two stacks, and where `GOSUB` came from |
| `100`-`1FF` | For each line: its number, where its text is, and which line is next |
| `200`-`3FF` | The variables. The row is made from the name, so nobody has to look for one |
| `400`-`7EF` | The arrays, and beside them what `FOR` has to know about each variable |

**While a program runs, it listens** for Ctrl-C at the beginning of a statement, at each operator, and in every turn of `*` and `/`. A key that isn't Ctrl-C is kept for the next `INKEY`.

**To change it:** `python3 tools/asm.py rom/basic/basic.asm`. The ROM is so full that the assembler may look for a place for everything and never come to an end. Then stop it, and use `tools/fit.py`, which says how it does that.

## How it was tested

`node test/test_basic.js` types each program into the model of the machine, runs it, and compares what is printed with [`test/ref_basic.js`](../test/ref_basic.js), character by character. That is a second BASIC, in JavaScript, which was written from this page and not from the ROM. So where the two agree, either the page is right or the same mistake was made twice. There are small programs for each statement and each error, 60 programs of random expressions, and the twelve programs with typed answers. Another part does by hand what has no reference: the editor's keys, Ctrl-R, Ctrl-C, and a memory that is full.

`python3 test/test_rom.py 1` runs one program on the four GALs' fuses, in half a minute.

**What was not tested:** a real board, for there is none yet, and a real terminal program.
