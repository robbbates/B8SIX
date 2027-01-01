; B8SCRIPT for B8SIX: the interpreter and the editor in ROM bank 0.
;
; B8Script is Robb's language. Every command is one character. The language is described in https://github.com/robbbates/B8Script, in
; docs/b8script.md. docs/b8script.md of THIS repository says how to use the ROM, and what is different here.
;
; HOW TO READ THIS. docs/instruction-set.md has the instructions. One is one byte and one cycle, and a jump is two of each.
; A row of RAM is 16 nibbles, and MAR points at a row. LDA 5 is register 5. LDA [5] is column 5 of MAR's row.
; The code is in pieces, and the assembler chooses where each one stands. So the order here is the order to read it in:
;
;     ../shared/names.asm     the registers, the columns of memory, and rows of instructions that everybody uses. Begin there
;     core.asm                segment 0   the loop, numbers, sums and compares
;     memory.asm          segment 1   @ ! ^ , . _ and the hex loader
;     ../shared/serial.asm    segment 2   a character out, a character in
;     console.asm             segment 2   $ # ' ?
;     control.asm             segment 3   words, ( ) [ ] \ and strings
;     muldiv.asm              segment 4   * and /
;     events.asm              segment 4   events and the break key
;     edit.asm                segment 5   the line that is being typed
;     program.asm             segment 6   the keys of the editor: list, edit, read, write, find
;     texts.asm, start.asm    segment 7   after a reset, the texts, and the error report
;
; A NUMBER has 16 bits, in four nibbles, the lowest first. The top of the data stack is always in T, and so the other numbers are in the
; rows from 010 up to the one before S. (Row 010 itself has nothing: it is the T of an empty stack.)
;
; AN ADDRESS is a byte's place in 8K:
;     0000        an 03: see WORD
;     0001-07CF   the program, a 00, and the line that was typed last, if it was one to be run
;     07E0-07FB   short programs of the interpreter's own, see HELPERS
;     0800-17FE   the heap. Its limit is 17FF
;     1800-187F   the line that is being typed, or that ? has read
;     1880-1EFF   nobody's
;     1F00-1F7F   texts: see texts.asm
;     1F82-1FF5   the words A-Z and the variables a-z: 1F00 and twice the letter
;
; NOTES, in the columns of the stacks. Row 000 is in serial.asm. Row 001:
DONE   = 0          ; where PRINT goes on at the end of a text
AFTER  = 1          ; where NUM goes on
SLASH  = 2          ; PRINT has just seen a /
ASKED  = 3          ; the line that is typed is for: 0 the editor, 1 a ? in a program
SIGNA  = 4          ; the top nibbles of what / divides. Their bits 3 are the signs
SIGNB  = 5
; row 002
N0     = 0          ; the editor's line number: N2, N1, N0
N1     = 1
N2     = 2
LIMIT0 = 3          ; the longest line that may be typed
LIMIT1 = 4
CHANGE = 5          ; 1: the line that is typed takes the place of line N
FROM0  = 6          ; where the text begins in the line that was typed, behind its number
FROM1  = 7
; row 003
H0     = 0          ; the heap's top: H3, H2, H1, H0
H1     = 1
H2     = 2
H3     = 3
E0     = 4          ; the place of an error, or where a skip began: E2, E1, E0
E1     = 5
E2     = 6
CODE   = 7          ; the key that the editor obeys, by its low nibble
; row 004: "B853", if this RAM has been set up. Rows 005 to 008: the events 0 to 3, in columns 4 to 6. Row 009:
FIRST0 = 0          ; the first character of the line that was typed last
FIRST1 = 1
STEPN  = 2          ; where the error report goes on
LET0   = 3          ; the error's letter
LET1   = 4
RDEEP0 = 5          ; the return stack's place when it happened
RDEEP1 = 6
COLUMN = 7          ; (row 00A, columns 0 to 2, is the error's column)

.use ../shared/names.asm
.use texts.asm
.use core.asm
.use memory.asm
.segment 2
SENT  = 3                   ; page 3: where EMIT goes on, by the nibble in BACK
SENT2 = 2                   ; page 2: 16 more, by the nibble in MORE. They are the editor's
GOT   = 1                   ; page 1: where GETKEY goes on (0 to 4), PRINT (5 to 9, in DONE), and NUM (10 to 15, in AFTER)
.use ../shared/serial.asm
.use console.asm
.use control.asm
.use muldiv.asm
.use events.asm
.use edit.asm
.use program.asm
.use start.asm
