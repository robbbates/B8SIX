# Lips on B8SIX

Lips is a small Lisp in ROM bank 2. All that is built in has a name of one character, and what you make yourself has names of letters. This page teaches it to somebody who knows [B8Script](b8script.md) or [BASIC](basic.md) and has never seen a Lisp. First ten small steps, then a whole program line by line, then everything that there is, and how it is made.

Set the four toggles to ROM bank 2, press RESET, and there is a `>`. [The page](https://robbbates.github.io/B8SIX/simulator/index.html) has it too: choose one of the programs under "Lips", and when it is done, type.

Type what stands behind a `>`, and the machine answers what stands below. All of it was typed into the ROM, and [`test/test_lips.js`](../test/test_lips.js) does it again each time it runs.

## Ten small steps

### 1. Brackets: first what to do, then what to do it with

BASIC says `1+2`, B8Script says `1 2+`, and Lips says `(+ 1 2)`.

```
>(+ 1 2)
3
>(* (+ 1 2) (- 10 4))
18
```

That is all the grammar there is. A `(`, what is to be done, what it is done with, and a `)`. What it is done with may be in brackets itself, and then that is worked out first. So there is no order of `*` before `+` to remember.

A line goes on until its brackets are closed:

```
>(+ 1
2)
3
```

### 2. Names

`!` gives something a name. Then the name stands for it.

```
>(! a 5)
a
>a
5
>(! a (+ a 1))
a
>a
6
>b
?U b
```

BASIC's `A=A+1` is the third one. The last one is an error: U for unknown, and then the thing that is wrong.

### 3. Lists

Lips has numbers, and it has lists. A list is things in brackets. But the brackets in `(+ 1 2)` say "do this". How do you say "no, just the list"? With a `'` before it.

```
>'(red green blue)
(red green blue)
>(! l '(red green blue))
l
>^l
red
>_l
(green blue)
```

`^` is the first thing of a list, and `_` is the rest, without the first. All the others come from these two:

```
>^_l
green
>__l
(blue)
>___l
()
```

`()` is the list with nothing in it. And `:` does the opposite: it puts a thing in front of a list.

```
>(: 'white l)
(white red green blue)
>l
(red green blue)
>(: 1 ())
(1)
```

`l` is what it was. Lips makes new lists, and it leaves the old ones alone. And `white` needed a `'` too. Without it, it would be a name, and Lips would look for its value.

### 4. Functions

`\` makes a function. Behind it stand the names for what the function will get, in brackets, and then what it does.

```
>((\ (x) (* x x)) 12)
144
```

`(\ (x) (* x x))` is "take something, call it x, and give back x times x". It stood where a `+` could stand, and so it was done with the 12. Mostly one gives a function a name:

```
>(! square (\ (x) (* x x)))
square
>(square 12)
144
>(square (square 3))
81
>square
(\ (x) (* x x))
```

So a function is a thing like a number or a list, and `!` is all it takes to name it. `x` is the function's own. If there is another `x` outside, it stays as it is.

### 5. Asking

`()` means "no". Everything else means "yes", even 0. What compares gives back `1` or `()`.

```
>(< 1 2)
1
>(< 2 1)
()
>(? (< 1 2) "smaller" "not smaller")
"smaller"
```

`?` is IF, THEN and ELSE. There may be more questions in it: question, answer, question, answer, and in the end what to do if all were "no".

```
>(! sign (\ (n) (? (< n 0) "below" (= n 0) "nothing" "above")))
sign
>(sign -5) (sign 0) (sign 7)
"below"
"nothing"
"above"
```

### 6. A function that uses itself

How long is a list? There is nothing in the ROM for that, and nothing is needed. Think of it like this. **If there is nothing in it, 0. Otherwise it is one longer than its rest.** That is the whole program:

```
>(! length (\ (l) (? @l 0 (+ 1 (length _l)))))
length
>(length '(a b c d))
4
```

`@` asks: is this no pair, so is it the end of the list? For `(a b c d)` the machine has to know how long `(b c d)` is, and for that how long `(c d)` is, until there is nothing left. Then it goes back and adds the ones. This is how nearly everything is done in a Lisp: say what to do with nothing, and what to do with one thing and the rest.

### 7. A loop

There is no GOTO and no FOR. A loop is a function that ends with itself.

```
>(! count (\ (n) (? (= n 0) "done" (count (- n 1)))))
count
>(count 10000)
"done"
```

**The last thing that a function does leaves nothing waiting.** So this can go on for ever, and it takes no memory. `length` above is different: a `(+ 1 ...)` waits for each thing in the list, and there is room for about 490 of them. If that is not enough, carry the result along, and then nothing waits:

```
>(! sum (\ (l so) (? @l so (sum _l (+ so ^l)))))
sum
>(sum '(1 2 3 4) 0)
10
```

`so` is the sum so far. In BASIC it would be a variable that is changed each time around. Here it is handed on.

### 8. Printing, and one thing after another

At the `>`, each value is shown. In a program nothing is, and `.` prints. `(.)` begins a new line. A text stands in double quotes.

```
>(. "two and two is " (+ 2 2)) (.)
two and two is 4
```

`&` does one thing after another, and its value is that of the last one. It is the `:` between BASIC's statements.

```
>(! say (\ (l) (? @l (.) (& (. ^l "-") (say _l)))))
say
>(say '(a b c))
a-b-c-
```

What a function does may also be more than one thing: `(\ (x) (. x) (.) (+ x 1))`. So `&` is mostly needed in a `?`, where there is room for only one.

### 9. Handing a function over

A function is a thing like any other. So it can be handed to another one. `map` does something with each thing of a list, and it doesn't care what:

```
>(! map (\ (f l) (? @l () (: (f ^l) (map f _l)))))
map
>(map square '(1 2 3 4))
(1 4 9 16)
>(map (\ (x) (+ x 100)) '(1 2 3))
(101 102 103)
>(map ^ '((a b) (c d)))
(a c)
```

It can also be what comes out. And then **it remembers the names that were there when it was made:**

```
>(! adder (\ (n) (\ (x) (+ x n))))
adder
>(! add5 (adder 5))
add5
>(add5 10)
15
```

`adder` was done long ago, but `add5` still knows that its `n` is 5. It can even change it. So this is a counter, and nobody else can get at its number:

```
>(! counter (\ (n) (\ () (! n (+ n 1)) n)))
counter
>(! tick (counter 0))
tick
>(tick) (tick) (tick)
1
2
3
```

### 10. A program is a list

`(* a 7)` is a list of three things. Lips works out lists. So a program can make a program, take one apart, and have it worked out. That is what `` ` `` does.

```
>(! e '(* a 7))
e
>^e
*
>`e
42
>`(: '+ _e)
13
```

The last one took the `*` away and put a `+` there. In other languages that takes a book about compilers. [`derive.lips`](../rom/lips/programs/derive.lips) does it with formulas: it makes the formula for how fast another one climbs, and then works out both. And [`lips.lips`](../rom/lips/programs/lips.lips) is a small Lisp, written in this one. Its heart is seven lines.

## A program, line by line

[`animal.lips`](../rom/lips/programs/animal.lips) is a game that you may know from BASIC. Think of an animal, and it asks until it has it. If it is wrong, it learns a new question. In BASIC that took arrays and numbers that point to lines of them. Here what it knows is a list, and a list may have lists in it.

```lips
(! tree '("Does it live in water" "fish" "dog"))
```

All that it knows in the beginning. An animal is a text. A question is a list of three: the question, what it is if yes, and what it is if no. Each of these two can be an animal or another question. So it is a tree.

```lips
(! list (\ (a b c) (: a (: b (: c ())))))
```

Makes a list of three things. From the inside: put c in front of nothing, b in front of that, and a in front of that.

```lips
(! yes  (\ (key) (. "? ") (! key ($)) (, key) (.) (= key 121)))
```

Asks, and gives back whether the answer was y. `$` waits for a key and gives back its code. `,` prints one character, so that one can see what was pressed. 121 is y. The last thing is what comes out: `1` or `()`. And `key`? The function is called as `(yes)`, with nothing. **A name that is given nothing is `()`,** and so it is simply a name of the function's own, like a local variable.

```lips
(! walk (\ (t)
```

The game itself. It gets a tree, and gives back the same tree, with what it has learned in it.

```lips
  (? @t (& (. "Is it a " t) (? (yes) (& (. "I knew it!") (.) t) (learn t)))
```

Is `t` no pair? Then it is an animal. Say it. If that is right, be proud, and give back `t`, as it was. If not, `learn` makes a question out of it.

```lips
     (& (. ^t) (? (yes) (list ^t (walk ^_t) ^__t) (list ^t ^_t (walk ^__t)))))))
```

Otherwise it is a question. Print it: it is the first of the three. If yes, the new tree has the same question, **what comes out when one walks on in the second**, and the third as it was. If no, the same with the third. So on its way back it makes the new tree, and nothing had to be changed in the old one.

```lips
(! learn (\ (t animal question)
  (. "What was it? In quotes: ") (! animal (~))
  (. "What can I ask that is yes for it? In quotes: ") (! question (~))
  (list question animal t)))
```

It is called with one thing, `t`, the wrong animal. The other two are names of its own again. `~` reads a line and gives back what was typed: here a text. Where there was an animal, there is now a question with two animals, and that is all it takes to learn.

```lips
(! play (\ () (.) (. "Think of an animal.") (.) (! tree (walk tree)) (. "Again") (? (yes) (play) (& (. tree) (.)))))
(play)
```

`play` names the new tree, and if you like, it calls itself: a loop. In the end it prints all that it knows. That is a list which one could type in again.

## The 22 characters

| | | | |
|---|---|---|---|
| `'` | `'x` | Just x, not worked out | `'(1 2)` → `(1 2)` |
| `:` | `(: a l)` | A list with a in front of l. In truth, a pair: see below | `(: 1 '(2))` → `(1 2)` |
| `^` `_` | `^l` `_l` | The first thing of a list, and the rest | |
| `@` | `@x` | Is x no pair? So at the end of a list it is `1`, and for a number, a name or a text too | `@()` → `1` |
| `#` | `#x` | Is x a number? | `#'a` → `()` |
| `=` | `(= a b)` | Are they the same number, the same name, or the very same list? Two lists with the same things in them are not the same | `(= 'a 'a)` → `1` |
| `<` | `(< a b)` | Is a less than b? | |
| `?` | `(? q a q a ... b)` | The answer to the first question that isn't `()`. If all are, b, and without a b, `()` | |
| `\` | `(\ (a b) this that ...)` | A function. Its value is that of the last thing in it | |
| `!` | `(! name x)` | The nearest `name` becomes x: the function's own, or that of one around it, and otherwise the one that everybody knows. The value is x in a function, and the name outside of all functions | |
| `&` | `(& this that ...)` | One after another. The value is that of the last one | |
| `+` `-` `*` | `(+ a b)` | `(- a)` is a with the other sign | |
| `/` `%` | `(/ a b)` `(% a b)` | How often b goes into a, and what is left. `(/ -7 2)` is `-3`, and `(% -7 2)` is `-1` | |
| `%` | `(%)` | A number that nobody can foretell, from -16384 to 16383. `(% (%) 6)` is -5 to 5 | |
| `.` | `(. a b ...)` | Prints them, one right behind the other. A text loses its quotes. `(.)` begins a new line | |
| `,` | `(, n)` | Prints the character with the code n. 10 is a new line. The value is n | |
| `$` | `($)` | Waits for a key. Its code | |
| `~` | `(~)` | Reads a line, and gives back the first thing in it, not worked out. `()` if there is nothing in it | |
| `` ` `` | `` `x `` | x is worked out, and then what came out is worked out once more, as if it were typed at the `>` | |

And these belong to the writing: `(` `)` `"` for a text, and `;` for a note up to the end of the line.

- **`'` `^` `_` `@` `#` `` ` `` may stand right before the one thing they take.** `^_l` is the same as `(^ (_ l))`. With a space or a `)` behind it, such a character is just itself, so `(map ^ l)` works.
- **All of them take a fixed number of things,** and not as in other Lisps any number: `(+ 1 2 3)` is 3. What is too much is not even looked at.
- **What is missing is `()`.** So `(? q a)` gives `()` if the answer is no, and a name that is given nothing is a function's own variable. But to give a function more than it has names for is the error A.
- **A name** is letters and digits and begins with a letter. Small and capital letters are not the same. It may be as long as you like.
- **A number** goes from -16384 to 16383. What is too big comes round at the other end, and nobody says so: `(+ 16383 1)` is `-16384`.
- **A text** goes up to the next `"`, or to the end of the line. It is a thing for itself. `^` and `_` can't take it apart.
- **You can give a built-in another name:** `(! first ^)`, `(! print .)`. But you can't make `+` mean something else.

## The keys

| | |
|---|---|
| Return | If all brackets are closed, the line is worked out, and each thing in it is shown. Otherwise it goes on in the next line |
| Backspace | There are no arrow keys |
| Ctrl-E | What is left of the line before this one comes back. So type up to where it was wrong, put it right, and press Ctrl-E |
| Ctrl-C | It lets go of the line, or stops what is being worked out |
| Ctrl-R | **Read** a whole program at full speed, up to a Ctrl-Z. Everything that was made before is forgotten |
| Ctrl-G | **Go:** the program that came with Ctrl-R is worked out, and as often as you like |
| Ctrl-L | **List:** all that has a name and a value is written out, as `(! name value)` |
| RESET | Everything stays, as long as there is power. So it also helps when Ctrl-C doesn't |

**To save what you have made:** let the terminal write a file, and press Ctrl-L. **To load it:** Ctrl-R, send the file, Ctrl-Z, and Ctrl-G. Two things don't come back: the notes, and what a function remembers. `add5` above would be written as `(\ (x) (+ x n))`, and nobody would say what its `n` was.

**If Ctrl-C does nothing, press it again.** There is no UART that would keep a key, and the machine only looks at the line a few thousand times a second. While it computes it hears about five of six. Any other key may be lost too, unless it is waiting for one with `$` or `~`.

## Errors

A `?`, a letter, and mostly the thing that was wrong. Then there is a `>` again, and everything that had a name still has it.

| | | |
|---|---|---|
| `?U abc` | Unknown | This name has no value |
| `?F 5` | Function | The first thing in the brackets is none. `(5 1)`, and very often a `'` that was forgotten: `(1 2 3)` |
| `?N a` | Number | A number has to be there, and this is none |
| `?L 5` | List | A list has to be there. `^()` is this error too |
| `?! 5` | `!` | It wants a name, and then a value |
| `?C [` | Character | It means nothing in Lips: `[` `]` `{` `}` `\|` `>` |
| `?A` | Arguments | The function got more than it has names for |
| `?B` | Brackets | A `)` too many, or in a program from Ctrl-R one that is missing |
| `?D` | Deep | Too much is waiting: see step 7 |
| `?M` | Memory | It is full |
| `?Z` | Zero | Something was divided by it |
| `^C` | | Ctrl-C |

## How much goes in

| | |
|---|---|
| Pairs | 2,797. Each thing in a list takes one, and so do two letters of a text. A new name takes two and its letters, and a function that is called takes two for each of its names |
| What waits | 494. So a function like `length` can go 490 deep |
| A program for Ctrl-R | 5,055 characters with its notes and spaces. But while it is read, the text and its pairs have to be there at the same time, and then there is room for 1,500 pairs: about 4,000 characters with a few notes in them. The longest of the nine has 1,746, and needs 637 pairs |
| A line at the `>` | 239 characters. What goes on in the next line has 239 again |

A list of 2,500 numbers is no problem. When more than 2,720 pairs are in use, it says `?M`.

## How long things take

Measured on the model of the machine, which counts each cycle.

| | Thousandths of a second |
|---|---|
| A name, or a number | 0.1 |
| `(+ n 1)` | 0.3 |
| `(* n 3)`, `(/ n 7)` | 0.3, 0.6 |
| `(: n n)` | 0.4 |
| `(f n)`, where f does nothing | 0.6 |
| `(count (- n 1))` with its question, once around | 0.9 |

| | Seconds |
|---|---|
| Hanoi with four disks, calculus, the lists | 0.2 |
| Primes up to 100, and a quicksort of 40 numbers | 2.9 |
| Factorials up to 20! | 4.8 |
| Eight queens | 9.7 |
| Lips in Lips, the tenth Fibonacci number | 15.8 |
| Tic-tac-toe, the second move of the machine | 7 to 125 |

So it is about as quick as BASIC in the same machine: `FOR` and `NEXT` with an `A=A+1` in it take 0.8.

## How it is made

[`rom/lips/lips.asm`](../rom/lips/lips.asm) says which file has what, and where everything is in the RAM. [`rom/lips/model.js`](../rom/lips/model.js) does the same in JavaScript, in the same steps. Where the one is hard to follow, look in the other. It has 6,730 of the ROM bank's 8,192 bytes. The rest is not really free: the assembler has to find a place for everything, and it takes a minute of trying as it is.

**A pair is everything.** It is two values beside each other: in `(1 2 3)` the first pair has the 1, and the address of the second pair, which has the 2, and so on. The last one has `()`. `:` makes a pair, and `^` and `_` are its two halves. That is why they are quick, and why putting something in front of a list doesn't change it: the new pair just points to the old one. If the second half is no list, it is shown as `(1 : 2)`. You can't type that in, but `(: 1 2)` makes it.

**A value is four nibbles,** and so a pair is half a row of the RAM. If the top bit is on, the value is a number, and that leaves 15 bits. If not, the first nibble says what it is (a pair, a name, a function, a text, a built-in), and the other three are the address. So a value always says itself what it is, and no program can take a list for a number.

**Two letters make one number.** 15 bits are two letters of 7 bits. So a text is a list of numbers, and nothing in the ROM has to know where a text ends or how to move it.

**A name is a pair too:** its letters, and its value. There is one for each name, however often it stands in a program. So to ask if two names are the same is to compare two addresses, and the value is at hand. To find the letters again when something is read, there are sixteen lists of names, and the low nibble of the first letter says which one.

**What a function knows is a list** of pairs, (name : value), and behind them those of the function around it. To look up a name is to go through this list, and at its end comes the name's own value. To make a function is to make one pair: the program, and the list as it is now. That is all there is to "it remembers".

**Nothing calls itself.** The machine has no stack for that. To work out `(+ a (* b c))`, a row of the RAM is filled: what to do then, with what, and with which names. Then the inner one is worked out, and RETURN takes the last row and does a [`JMX`](instruction-set.md) on its last nibble, straight to the code that goes on. Reading and printing do the same, so there is one place for everything that waits, and one error when it is full. If there is nothing more to do, no row is filled. That is why a loop can go on for ever.

**The characters are not looked up in a table.** As in B8Script, two `JMX` go from the two nibbles of a character to its code.

**Who tidies up?** Pairs are made all the time, and nobody says when one is not needed any more. When all are used up, the collector comes. It begins with all names and with each row that waits, goes from pair to pair, and gives each one that it can reach a mark: one bit in a map. What has no mark is free. It takes 3 thousandths of a second if little is in use, and 240 if nearly everything is.

**And where does the collector itself remember where it still has to go?** This is the one hard question here. At each pair there are two ways, and while it goes down the one, something has to remember the other. There are two well-known answers:

| | What it costs | What it gains |
|---|---|---|
| Put the other way into a free row behind those that wait | If there is no free row, it can't go on | Simple, and quick |
| Turn the addresses in the pairs round while it goes down, and back again on the way up (Schorr and Waite, 1967) | A second bit for each pair, more code, every pair is written several times, and a RESET in the middle leaves all lists broken | It needs no room at all |

Lips has the first one, and a way out when the rows are full. **Then it just leaves the other way out, and makes a note that it did.** When it is done and there is such a note, it goes through all pairs once more, and looks for one that has a mark and points to one that has none. From there it goes on. It can't forget anything, for it only stops after a round in which nothing was left out. And it can't go on for ever, for each round gives at least one more pair its mark, and there are only 2,797. It only gets slower: then it may take half a second. That happens with lists that are more than 200 deep in each other's first halves, which hardly any program makes. The test has one that is 650 deep.

**Marks are not cleaned up after the collector.** The next free pair is simply the next one without a mark. So there is no second pass through the memory, and no list of free pairs.

## What it doesn't have

Decimals, long numbers ([`factorial.lips`](../rom/lips/programs/factorial.lips) makes its own), macros, a way to take a text apart, and `(+ 1 2 3)`. A whole line can be read with `~`, but not a key without waiting for it, as BASIC's `INKEY` can. So there are no games where something moves while you think.

**In other Lisps** `^` is called `car` and `_` is called `cdr`, after two parts of a word in the IBM 704, where the first Lisp ran. `:` is `cons`, `\` is `lambda`, `` ` `` is `eval`, `'` is `quote`, and `@` is `atom`. If you read a book about Lisp, that is all you have to know.
