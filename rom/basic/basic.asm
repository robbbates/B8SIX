; A BASIC for B8SIX, in ROM bank 1. docs/basic.md says how to use it.
;
; HOW TO READ THIS. docs/instruction-set.md has the instructions, and ../shared/names.asm the registers and the rows of instructions that
; everybody uses. Begin there. The assembler chooses where each piece of code stands, so the order here is the order to read it in:
;
;     run.asm         a character of the program, the end of a statement, the next line, GOTO GOSUB RETURN IF ON FOR NEXT LET
;     expr.asm        working out an expression: what stands between operators, the operators, + - < AND OR
;     vars.asm        names, arrays, and putting a value into a variable
;     muldiv.asm      * and /, RND and the other functions
;     ../shared/serial.asm    a character out, a character in
;     print.asm       PRINT, numbers, INPUT
;     edit.asm        the line that is being typed, Ctrl-R, and packing a line
;     lines.asm       a line goes into the program, LIST
;     start.asm       after a reset, NEW, CLEAR, and the error report
;
; HOW A SUBROUTINE COMES BACK. There is no call instruction. Who wants something done puts a number into A and jumps there, and the routine
; ends with a JMX on that number. Each has a page of its own for that: see the names below.
;
; I AND C. I (IH, IM, IL) is a place in the program, and C (CH, CL) is always the character that stands there. ADV goes one further.
; IH's top bit says in which pair of columns: 1 to 6 are rows 100 to 6FF of the first pair, and 8 to 14 rows 000 to 6FF of the second.
; 7 and 15 are left out, because row 7FF is the registers. That makes 13 pages of 256 characters. And so 0 and 7 are free for:
;     000-07F     the line that is being typed
;     700-780     the same line, packed. It is run from there if it has no number
;     F00-        the words, and behind them a text or two
;
; THE NUMBERS are in columns 0 to 7, which have nothing to do with the characters:
;     rows 000-00F    notes
;     rows 010-0FF    columns 0-3 the numbers of an expression, S. Columns 4-7 its operators, and where GOSUB came from, R
;     rows 100-1FF    the lines: see lines.asm
;     rows 200-3FF    the variables: the row is the letter's code less 20, and the digit behind it. 15 is no digit. A$ is digit 14, and A0$
;                     to A3$ are 10 to 13
;         0-3 the number (a string: 0 and 3 say where it is)      4-6 the array of that name
;     rows 400-7EF    0-3 the arrays' elements. Columns 4-9 belong to FOR, for the variable 200 or 400 rows before:
;                     200 further: 4-7 the limit, 8-9 the line.   400 further: 4-7 the step, 8-9 IL and IM. (IH is at the variable, column 7)
;     While Ctrl-R reads, rows 200 to 6FF of these columns have the text that comes in.
;
; STRINGS are in columns 14 and 15, 32 characters for each, and a 00 is the end. Where: T2 and T1. Row 000 is the empty one, and 100 to 1FF
; are eight places for those that an expression makes, one after the other.
.use ../shared/names.asm
C0 = 12             ; C
C1 = 13
L0 = 4              ; columns 4 to 7, when they are one number
L1 = 5
L2 = 6
L3 = 7

; Notes. Row 000 is serial.asm's, and
TYPE  = 8           ; what the last value was: 0 a number, 1 a string, 2 a fraction: see RND
ARET  = 9           ; where ASSIGN goes on
; row 001
ENT0  = 0           ; the line that runs: its row is 1, ENT1, ENT0. 0 is the one that was typed
ENT1  = 1
END0  = 2           ; where the next line's text will go
END1  = 3
END2  = 4
LAST0 = 5           ; the last row that a line has
LAST1 = 6
MODE  = 7           ; what is done with a line: 0 it runs, 8 it is listed: these are ADV's numbers
COL0  = 8           ; the cursor's column
COL1  = 9
; row 002 is muldiv.asm's
SIGN  = 8           ; /: the sign. .5: how many digits there are. And for strings: 1 if one is put behind another
MRET  = 9
; row 003
NRET  = 7           ; where NUM goes on. 0-3 is RND's last number, 4-6 the next free row for an array
STR1  = 8           ; the last string that was given away
STR2  = 9
; row 004: 0-2 where INPUT is in the program, 4-6 and where in the typed line
MORE1 = 7           ; 1: there is more in that line
LRET  = 8           ; where LIT goes on
ERET  = 9           ; where the editor goes on
; row 005: 0-3 where in the text that Ctrl-R has read
PASTE = 4           ; 1: there is more of it
NLF   = 5           ; PRINT: 1 if a new line is wanted at the end

NLRET = 6           ; where NEWLINE goes on
TMP   = 7           ; the last place that an expression got for a string: 1 and this and 0 is the row
; row 006: where the next DATA is: 0-2 the place, and 5 and 4 its line

; Pages where a routine goes on. 4 times the segment, and 0 to 3
ADVR  = 3           ; ADV and FETCH
ADVR2 = 1           ; and ADV2
STM   = 2           ; the statements
FINDR = 21          ; FIND
EVR   = 7           ; EVAL
APPLY = 6           ; the operators
FUN   = 5           ; the functions
SENT  = 11          ; serial.asm's three
SENT2 = 10
GOT   = 9
LVR   = 15          ; NAME
ROWR  = 14          ; VROW
ASR   = 13          ; ASSIGN
MULR  = 19          ; MULDIV
NUMR  = 18          ; NUM
LITR  = 17          ; LIT
EDR   = 23          ; EDIT
NLR   = 22          ; NEWLINE
RDP   = 24          ; the four pairs of columns that Ctrl-R fills
RDG   = 25          ; and PULL reads

.macro DOWNR                ; the last row of R is free again, and MAR is on it
        LDA RL
        CLC
        ADC #15
        STA RL
        JC @done
        LDA RH
        ADC #15
        STA RH
@done:  ROW Z,RH,RL
.endm
.macro ENTROW hi lo         ; MAR goes to a line's row
        LDA #1
        STA Z
        ROW Z,hi,lo
        LDA #0
        STA Z
.endm
; ADV, for places that are not in a hurry: there are more than 16 of them. T3 is lost
.macro ADV2 n
        LDA #n
        STA T3
        LDA #15
        JMP ADV
.endm
.macro ROW4                 ; MAR goes to a row of notes. X is lost
        LDA #4
        STA X
        ROW Z,Z,X
.endm
.macro ROW6                 ; (this one loses T0)
        LDA #6
        STA T0
        ROW Z,Z,T0
.endm
.macro ROW5
        LDA #5
        STA X
        ROW Z,Z,X
.endm
.macro TEMP r                ; the next of the eight places for strings, where nobody needs the old one any more. X is lost
        ROW5
        LDA [TMP]
        CLC
        ADC #2
        STA [TMP]
        STA r
.endm
.macro IS hi lo no          ; go to no if C is another character
        LDA C1
        CLC
        ADC #hi             ; (16 less the nibble that is wanted)
        JNZ no
        LDA C0
        CLC
        ADC #lo
        JNZ no
.endm
.use run.asm
.use expr.asm
.use vars.asm
.use muldiv.asm
.segment 2
.use ../shared/serial.asm
.use print.asm
.use edit.asm
.use lines.asm
.use start.asm
