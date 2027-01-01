# Lips: the design

A small Lisp for a ROM bank of B8SIX. The name is Robb's: Lisp with two sounds changed round, and `( )` looks like lips. He chose single characters for what is built in, and letters for the names that a program makes. **It is in ROM bank 2 now,** and [`docs/lips.md`](../docs/lips.md) teaches it. This page is how the design came about. What was decided while the ROM was made is in [`handoff-lips.md`](handoff-lips.md).

| | |
|---|---|
| [`rom/lips/model.js`](../rom/lips/model.js) | The language, made the way the ROM is: the same values, pairs, rows of waiting work, and collector |
| [`rom/lips/programs/`](../rom/lips/programs) | Nine programs |

## The characters

| | | |
|---|---|---|
| **Can't be made out of the others** | `'` `:` `^` `_` `@` `=` `?` `\` | quote, cons, car, cdr, atom, eq, if, lambda |
| | `#` | Is it a number? |
| | `!` `-` `<` | Give a name a value, subtract, less |
| | `` ` `` | Work out a list as a program |
| | `.` `,` `$` `~` | Print, one character, a key, read |
| **Could be, but are needed all the time** | `+` `*` `/` `%` `&` | `&` does one thing after another. `(%)` alone is a random number |

- **`'` `^` `_` `@` `#` `` ` `` can stand right before the one thing they take.** `^_l` is `(^ (_ l))`. With a space or a `)` behind it, such a character is itself, so `(map ^ l)` works.
- `(? test this test this ... otherwise)`. `()` is "no", and everything else is "yes", 0 too.
- **A name that is given nothing is `()`.** So a function may have names of its own behind its arguments, and `!` sets the nearest one. There is no `let`.
- What a function does last leaves nothing waiting. So a loop is a function that calls itself, and it may do so for ever.

## What the programs changed

The first try had the eleven characters of the plan, and `+ * / . , $ ~`. Writing programs in it showed what was missing:

| | What was written | Now |
|---|---|---|
| Is it a number? | A list of all names, to ask if it is one of them. **Nothing else could say it** | `#x` |
| Two things in a row | Functions that did nothing but take three arguments | `(& a b c)` |
| A name for something in between | One more function, for nothing but its argument | A name that is given nothing |
| `(^ (_ (_ x)))` | | `^__x` |
| Left over | `(- a (* 10 (/ a 10)))` | `(% a 10)` |
| 256 rows for waiting work | 103 were used by sorting 40 numbers | 512 |

## What a value is

Four nibbles. The top bit says "a number", and the other 15 are the number: -16384 to 16383. If not, the top nibble is a kind (nothing, pair, name, built-in, function, text: 6 of 8), and the other three are a pair's address. A pair is 8 nibbles, so two stand in a row, and all of RAM would be 4,096 of them.

**Two letters make 14 bits, and that is a number.** So a text, and the spelling of a name, is a list of numbers, and the collector needs to know nothing about letters.

**What has to wait fits into one row:** a nibble that says what to do then, and five addresses of three nibbles.

| RAM, in rows | |
|---|---|
| 1,279 | Pairs, two in a row: 2,558 |
| 256 | In half of the columns 239 more pairs. In the other half the collector's marks, a bit for each pair, the line that is typed, the lists of names, and notes |
| 511 | What waits. The collector keeps 16 of them for itself |
| 2 | The program from Ctrl-R, and the registers |

## What they took

| | Steps | Rows | Pairs alive, at a collection | Seconds on B8SIX, measured | The guess before there was a ROM |
|---|---|---|---|---|---|
| Lists | 1,113 | 37 | | 0.2 | under 1 |
| Factorials to 20! | 30,990 | 27 | 229 | 4.8 | 4 |
| Eight queens | 72,656 | 29 | 269 | 9.7 | 10 |
| Primes, and a sort of 40 | 20,021 | 104 | 389 | 2.9 | 3 |
| Lips in Lips, the tenth Fibonacci number | 116,180 | 41 | 573 | 15.8 | 15 |
| Tic-tac-toe, its longest thought | | 39 | 709 | 125 | 120 |

The cycles of the ROM were counted on the model of the machine. For tic-tac-toe it is the longest of all 63 ways to play the first two squares, and the shortest takes 7 seconds.

Tic-tac-toe was played through: of all games that one can play against it, it wins 540, and 117 are a draw.

## What was not known then

- **Does it fit into 8K?** Yes: 6,730 bytes, with all that was on the list.
- The editor is as simple as BASIC's.
- `(1 : 2)` is how a pair looks whose second half is no list. It can't be typed in like that.
- The numbers wrap round at 16384, and nobody says so. As in B8Script.
