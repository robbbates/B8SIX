# 44 games from BASIC Computer Games

David Ahl's *BASIC Computer Games* of 1978 is the book that a generation typed in. These 44 of its games run on [B8SIX's BASIC](../../../docs/basic.md), and [the page](https://robbbates.github.io/B8SIX/simulator/index.html) types them in. Whose they are, and what Ahl says about using them: [`LICENSE.txt`](LICENSE.txt). The listings came from [VMH11](https://github.com/robbbates/VMH11/tree/main/banks/languages/basic/ahl), which has more of them.

**Answer in capitals.** The book's computers had no others, so a game takes `YES`, and not `yes`. Ctrl-C ends a game that does not end by itself.

| | |
|---|---|
| `ACEYDUCY.BAS` | Acey Ducey, a card game |
| `BAGELS.BAS` | find a number of three digits |
| `BATNUM.BAS` | take from the pile, against the computer |
| `BATTLE.BAS` | find the ships from a code |
| `BOMBARD.BAS` | your platoons against the computer's |
| `BOMBSAWY.BAS` | a bomber in World War II |
| `BOWLING.BAS` | ten pins, for up to 4 players |
| `BOXING.BAS` | three rounds of boxing |
| `BUZZWORD.BAS` | phrases for a report |
| `CALENDAR.BAS` | a calendar for 1979 |
| `CHANGE.BAS` | the right change |
| `CHEMIST.BAS` | water it down, or it blows up |
| `CHOMP.BAS` | bite the cookie, and leave the poison |
| `COMBAT.BAS` | a small war |
| `CUBE.BAS` | from corner to corner, past the mines |
| `DIAMOND.BAS` | a pattern of diamonds |
| `DICE.BAS` | throws two dice, and counts |
| `EVENWINS.BAS` | 27 marbles, and an even number wins |
| `EVENWIN2.BAS` | the same game, but it learns |
| `GOMOKO.BAS` | five in a row |
| `HAMURABI.BAS` | rule Sumeria for ten years |
| `HELLO.BAS` | a talk with the computer |
| `HILO.BAS` | guess the jackpot |
| `HORSRACE.BAS` | bet on a horse |
| `HURKLE.BAS` | find the Hurkle |
| `LETTER.BAS` | guess the letter |
| `LIFE2.BAS` | Life, as a fight for two |
| `LITQUIZ.BAS` | a quiz on children's books |
| `MATHDICE.BAS` | sums with dice |
| `NAME.BAS` | plays with your name |
| `NICOMA.BAS` | guesses your number |
| `ONECHECK.BAS` | jump the checkers off the board |
| `PIZZA.BAS` | deliver the pizzas |
| `QUEEN.BAS` | one queen, to the corner |
| `REVERSE.BAS` | put the numbers in order |
| `ROCKSCIS.BAS` | rock, scissors, paper |
| `SLALOM.BAS` | ski past the gates |
| `SLOTS.BAS` | a one-armed bandit |
| `STARS.BAS` | guess the number by the stars |
| `SYNONYM.BAS` | another word for it |
| `TICTAC2.BAS` | noughts and crosses, with a board |
| `TRAP.BAS` | trap the number between two |
| `MATCHES.BAS` | 23 matches, and the last one loses |
| `WORD.BAS` | find a word of five letters |

## What was changed

33 of them are as they were printed. In the other 11 some lines are different. This BASIC has whole numbers only, from -32768 to 32767, and these lines counted on more than that.

| | Why | Lines |
|---|---|---|
| `BATTLE` | The splash/hit ratio is given as `3 TO 5`, and there is praise only for no splash at all | 1520, 1560, 1570 |
| `BOMBARD` | It could run over the end of its array, if its dice were bad. So could the original | 1190 |
| `CHANGE` | Prices are in cents | 10, 95, 120-225, 350 |
| `COMBAT` | 7200 men in place of 72000, and a tenth of each army | 4-16, 2002, 2005 |
| `EVENWIN2` `EVENWINS` | `B/2=INT(B/2)` asks if B is even. In whole numbers it always is, so that is `B=B/2*2` now | 140, 150, 360, and 490-530, 620, 630, 710, 720, 760, 920 |
| `HAMURABI` | A sum went past 32767, there was a plague in every year, and the rats never rested. What starved in an average year is counted in tenths of a percent | 322, 522, 533, 542, 553, 860, 880, 890, 895, 965 |
| `HORSRACE` | No bet was small enough, and its arrays had no room. Now a bet has to be under 400 | 210, 280, 660, 780 |
| `QUEEN` | It kept a fraction | 3000-3020 |
| `SLALOM` | It kept its time with fractions, and now it has tenths of a second. And it reads its gates from the first one on in each race. The original went on where it was, until there were none left | 490, 555, 650-730, 970, 1240, 1270, 1290, 1350, 1550, 1630, 1900, 1910 |
| `SYNONYM` | `HELP` stopped the program when all words had been given. So it did in the original | 340, 345 |

Two games are a little different, and were left as they are. `CHEMIST` wants a whole number of liters, so it forgives a little more. And `HORSRACE` gives the odds without their decimals, and pays what it says.

## How they were tested

Each game was played with answers that make sense for it, by a program, many times over. The same answers and the same dice went to VMH11's BASIC for the original listing, which has decimals. So whatever was different came from the whole numbers. That is how the lines above were found, and with them the games take the same course. Nobody has sat down and played all of them.

Two rounds of each are kept in `answers.json`, and `test/test_basic.js` plays them on the ROM.
