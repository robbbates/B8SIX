; Lips for B8SIX, in ROM bank 2: a small Lisp of single characters. docs/lips.md teaches it, and says how this is made.
;
; HOW TO READ THIS. docs/instruction-set.md has the instructions, and ../shared/names.asm the rows of instructions that everybody uses. Begin
; there. The assembler chooses where each piece of code stands, so the order here is the order to read it in:
;
;     ../shared/serial.asm    a character out, a character in
;     eval.asm        working out an expression, and calling a function. The heart of it
;     ops.asm         what the 22 characters do
;     muldiv.asm      * / % and (%)
;     pairs.asm       taking a pair apart, making one, and the collector
;     show.asm        writing a value
;     read.asm        characters become pairs
;     edit.asm        the line that is being typed, and Ctrl-R
;     start.asm       after a reset, the >, and the errors
;
; rom/lips/model.js does all this in JavaScript, in the same steps and with the same names for what waits. Where this is hard to follow, look there.
;
; A VALUE is four nibbles. If the top bit is on, it is a number, and the other 15 bits say which: -16384 to 16383. If not, the top nibble is
; its kind, and the other three are the address of a pair:
;     0   ()                  all four are 0
;     0   a built-in          the lowest two nibbles are its character
;     1   a pair              :
;     2   a name              its pair is (spelling : value)
;     4   a function          its pair is ((arguments and body) : the names around it)
;     5   a text              its pair is the first of a list of numbers, each of which is two letters
;     6   nothing             what a name has that nobody has given a value, and what . gives back
;
; A PAIR is eight nibbles, half a row: two values. An address is a row, and its top bit says which half. That bit is just the one that LDM
; does not look at. So ROW T2,T1,T0 finds the row, and then the top bit of T2 decides between columns 0-7 and 8-15.
; Row 000 is no place for a pair, and no address of a pair begins with a 0. So an address whose top nibble is 0 is no address, but the end of a list.
;
; THE RAM
;     rows 000-0FF    columns 0-2 the collector's marks: a bit for each pair. See pairs.asm
;     rows 000-00F    columns 3-5 sixteen lists of names. The low nibble of a name's first letter says which. Columns 6-15 notes
;     rows 010-0FF    columns 4-5 the line that is typed. Columns 8-15 pairs
;     row  100        columns 0-2 the program that Ctrl-R has read
;     rows 101-2FF    what waits
;     rows 300-7FE    pairs: 2,797 with those above
;
; WHAT WAITS. When something has to be worked out first, a row says how it goes on then. Column 15 has one of the numbers below, and RETURN
; looks at it. Most rows have a list of what is still to do in columns 0-2 and 6, and in 3-5 the names that were known there.
; The collector has to know where a row has addresses, and the number says that too: 15 has five, 13 and 14 have a value in 0-3, and all the
; others have two addresses, in 0-2 and 3-5.
.use ../shared/names.asm
IFC    = 0          ; ?     the test
SETC   = 1          ; !     the value
PRINTC = 2          ; .     what is to be printed
ONEC   = 3          ; the only argument of a built-in. Column 7 says of which
LEFTC  = 4          ; the first of two
FUNCC  = 5          ; the function itself
SEQC   = 6          ; one of several things that are done one after another
PREC   = 7          ; the reader: what stands behind ' and the like. Columns 7 and 8 have that character
OPENC  = 8          ; the reader: a (
TOPC   = 9          ; the reader: the beginning of the text. Column 7 says what is done with all of it
METAC  = 10         ; the rest: column 7 says what
SRESTC = 11         ; the printer: the rest of a list
RIGHTC = 13         ; the second of two arguments. 0-3 the first one's value, and 7 the built-in
ITEMC  = 14         ; the reader: one thing of a list
ARGC   = 15         ; an argument of a function: 0-2 the arguments behind it, 3-5 the names where they are worked out, 6-8 what they will be called,
                    ; 9-11 the names that the function will know, 12-14 what it does

; ---- THE REGISTERS. A row's top nibble has to be in 2, 6, 10 or 14
T3 = 3              ; T, a value. T2, T1, T0 is a row too
U0 = 4              ; U, another one. It is mostly the list that is gone through
U1 = 5
U2 = 6
U3 = 7
X  = 7              ; (the characters' X is the same register. So a character takes U's kind away, but not its address)
SL = 8              ; S, the next free row
SM = 9
SH = 10
E0 = 11             ; E, the names that are known here: a list of (name : value). 0 outside of all functions
E1 = 12
E2 = 13
Z  = 14
Y  = 15

; ---- THE NOTES
; row 000, for serial.asm. Columns 0-5 are taken
R0    = 8
R1    = 9
KX    = 10
KY    = 11
BACK  = 12
COUNT = 13
KEYED = 14
MORE  = 15
NLF   = 7           ; not 0: something stands in this line, so a > needs a new one
; row 001
P0    = 6           ; the last pair that was given away
P1    = 7
P2    = 8
CDR0  = 9           ; to 12: CONS's second half waits here
CDR3  = 12
CRET  = 13          ; where CONS goes on
NLRET = 14          ; and NEWLINE
SPRET = 15          ; and SPELL
; row 002
SRCC  = 6           ; the reader's place: which pair of columns, and the row
SRC0  = 7
SRC1  = 8
SRC2  = 9
STEP  = 10          ; 0: the same character once more
GRET  = 11          ; where GETC goes on
DEP0  = 12          ; how many ( are open
DEP1  = 13
TEXT  = 14          ; 1: in a text, 0: in a name
PASTE = 15          ; 1: it reads what Ctrl-R has brought
; row 003
SEED  = 6           ; to 9: the last number of (%)
MAGIC = 10          ; to 13: see start.asm
OVER  = 14          ; 1: the collector had no room for something
; row 004
CNT0  = 6           ; how many pairs are in use
CNT1  = 7
CNT2  = 8

; ---- PAGES where a routine goes on. 4 times the segment, and 0 to 3
OPH   = 0           ; the built-ins whose characters are 30 and on
OPB   = 0           ; (those that are 3A to 3F. They are not in the way of OPH's 3 to 7)
OPA   = 1           ; those that are 20 to 2F
OPS   = 2           ; their work, when the arguments are there
RET   = 3           ; RETURN
NXR   = 4           ; NEXT
MRK   = 5           ; where a pair's mark is
NPR   = 6           ; NEWPAIR
COR   = 7           ; CONS
SENT  = 11          ; serial.asm's three
SENT2 = 10
GOT   = 9
NLR   = 8           ; NEWLINE
GFL   = 12          ; the collector: a row's addresses
TST   = 13          ; and looking at a mark
GCP   = 16          ; GETC's pairs of columns
RCL   = 17          ; what a character is
GCR   = 18          ; GETC
NX2   = 19          ; NEXT2
DVR   = 20          ; multiplying and dividing
RDP   = 24          ; Ctrl-R
MET   = 28          ; METAC
SPR   = 29          ; SPELL
TOR   = 30          ; TOPC

; ---- ROWS OF INSTRUCTIONS
.macro GET c r              ; a register = a column
        LDA [c]
        STA r
.endm
.macro KEEP r c             ; a column = a register
        LDA r
        STA [c]
.endm
.macro COPY a b
        LDA a
        STA b
.endm
.macro TTOU                 ; U = T
        .each n 0 1 2 3
        COPY T{n},U{n}
        .end
.endm
.macro UTOT
        .each n 0 1 2 3
        COPY U{n},T{n}
        .end
.endm
.macro TNONE                ; T = ()
        LDA #0
        STA T0
        STA T1
        STA T2
        STA T3
.endm
.macro FRAME                ; MAR goes to row S
        ROW SH,SM,SL
.endm
.macro DOWNS                ; S = S - 1
        LDA SL
        CLC
        ADC #15
        STA SL
        JC @done
        LDA SM
        ADC #15
        STA SM
        JC @done
        DOWN SH
@done:
.endm
.macro UPS                  ; S = S + 1, where that row was there before, or where there is room left behind 2F0
        UP3 SL,SM,SH
.endm
.macro UPSC                 ; the same, and it looks if there is room. The last 16 rows are for the collector
        LDA SL
        CLC
        ADC #1
        STA SL
        JNC @done
        LDA SM
        ADC #0
        STA SM
        LDA SH
        ADC #0
        STA SH
        CLC
        ADC #14             ; 2
        JNZ @done
        LDA SM
        CLC
        ADC #1
        JZ ERRD             ; 2F
@done:
.endm
.macro LOADUE               ; U and E come back from the row that MAR is on
        GET 0,U0
        GET 1,U1
        GET 2,U2
        GET 6,U3
        GET 3,E0
        GET 4,E1
        GET 5,E2
.endm
.macro NOTE4
        NOTE3
        INM
.endm
.macro CARRYOF r            ; the carry is the top bit of r: which half of a row
        LDA r
        CLC
        ADC #8
.endm
; PUT n: the character in X and Y goes out. It goes on at .slot SENT,n,LDA [c]. PUT2 n: at SENT2. X and Y are lost, and so is U3, for that is X
.macro PUT n
        LDA #n
        JMP OUTCHAR
.endm
.macro PUT2 n
        LDA #n
        JMP OUTCHAR2
.endm
.segment 2
.use ../shared/serial.asm
.use eval.asm
.use ops.asm
.use muldiv.asm
.use pairs.asm
.use show.asm
.use read.asm
.use edit.asm
.use start.asm
