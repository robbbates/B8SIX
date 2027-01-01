# Handoff: Lips in ROM bank 2

The stage is [`stage-lips.md`](stage-lips.md). **It is done,** 1 January 2027, and the pull request waits for Robb. The stage asked for a branch `lips-rom`. The session could only push to `claude/clever-lamport-v8vxp8`, so it is there.

[`docs/lips.md`](../docs/lips.md) teaches the language, and says how it is made, how quick it is and how much goes in. This page has only what isn't there.

## What was decided, and why

Robb left the design to the session. Everything on the stage's list went in, so nothing had to go out. What the ROM does differently from the first model, and the model does the same now:

| Decided | Why |
|---|---|
| Collector: free rows behind those that wait, and a second look at all pairs if there were none | `docs/lips.md` has the two ways in a table. It costs fewer bytes than turning the addresses round, and a RESET in the middle breaks nothing |
| No list of free pairs, and no tidying up. The next pair is the next one without a mark | Less code, and no long pause |
| What is missing is `()`, everywhere | One rule instead of an error for each character, and the code gets shorter |
| `.` gives back nothing, and the `>` shows nothing for it | Otherwise each `(. x)` at the `>` would have a `()` behind it |
| A whole line, or a whole program, is read before the first thing in it is worked out | So a wrong bracket is found before anything happens |
| `(%)`: the last number times 25173 and 13849 more, as in BASIC, but the nibbles are turned round | The low bits of such a number are no good: the lowest one just goes 0 1 0 1, and `(% (%) 2)` would show it |
| Errors: a letter, and the thing | The thing says more than a word would |
| Ctrl-R forgets everything. RESET keeps everything | Ctrl-R as in the other two ROMs. RESET cost 50 bytes, and it is the way out if Ctrl-C isn't heard |
| A text ends at the end of its line | With a quote that is missing, only that line is wrong |

## What was found on the way

- **Ctrl-C was missed every second time.** The line was only looked at once for each step. What is heard from the middle of a character can only be told from Return if at least five of its 0s are left. Now RETURN and each argument of a function look too, and five of six are heard.
- `(())` jumped to the NOPs at 000, and so it was a RESET without a word. `(() 1)` was shown without its `(()`. The random expressions in the test found both within a second.
- `.segment`, `.any` and `.slot` end a piece of code. If nothing jumps away before that, the program falls into whatever the assembler put there. `tools/asm.py` doesn't say so.

## What is left

- 1,449 bytes of 8,192 are empty. There are 6,078 bytes of source now, and above 6,500 or so there would be no place. So perhaps 400 can be used. **`tools/asm.py` alone doesn't find a place any more:** after a change, run `python3 tools/fit.py rom/lips/lips.asm 100`. It took a minute each time, and once it found none in 100 seconds, and the same source with one part in another segment went in.
- **Where the time goes,** from eight queens: looking up names 20%, taking a pair apart 19%, filling a row and taking it back 13%, and the rest in small parts. To be quicker: don't fill a row for an argument that is only a number or a name. That may save 15 to 20%, and would cost about 150 bytes. Nobody has tried it. It was left alone because the code is plainer as it is, and it is as quick as was hoped.
- **Characters that seemed to be missing:** a key without waiting for it, for games where something moves. And a way to take a text apart: `^` and `_` of a text would give numbers of two letters each, which is no help. Neither is needed by the nine programs.
- Known, and left as it is: a list for `` ` `` that was made with `:` and ends in something other than `()` is mostly the error L, but not everywhere. In a `?` and in a function's names nobody looks.

## Checked afterwards, in another session

The ROM against the model as it was before this stage, with 2,240 expressions by chance and nine programs whose answers are known (Collatz, Ackermann, permutations, Church's numbers, 2 to the 100, a merge sort and others). One fault came out, and it was in the plan already, so the ROM and the model agreed on it: **in a function without arguments, `!` gave back the name and not the value.** It looked whether any names of a function are known, and such a function has none. Now it looks as well whether anything waits. 13 bytes.

Lips has no keyboard of its own on the page (Robb, 1 January 2027): a phone has one, and it has parentheses. Only the keys that a game asks for are buttons: y and n for the animals, 1 to 9 for tic-tac-toe.
