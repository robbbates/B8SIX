; B8S Lite for the six-chip machine: the interpreter that is in its ROM.
;
; B8S Lite is Robb's small language, a part of B8Script. Every command is one character. It is described in the B8Script
; repository, under B8Script-interpreters/z80/lite. What this one leaves out is in docs/lite.md.
;
; HOW TO READ THIS. docs/instruction-set.md has the instructions. An instruction is one byte and one cycle, and a jump is two of each.
; A row of RAM is 16 nibbles, and MAR points at a row. LDA 5 is register 5. LDA [5] is column 5 of MAR's row.
; The code is in pieces, and the assembler chooses where each one stands. So the order here is the order to read it in.
;
; A NUMBER has 16 bits, in four nibbles, the lowest first. The top of the data stack is always in registers T0-T3.
;
; THE ROWS. An address of a row has three nibbles, and LDM takes them one at a time, the highest first. Of the first only two bits count.
;     row        columns 0-3              4-7                         8-15
;     000        scratch: NUM's marker    4 a way back, 5 a count     memory, a byte in each pair of columns:
;     001-00F    the data stack           the return stack              10,11  bytes 000-3FF: the program, and what follows it
;     030        "this RAM has been       (not used)                    12,13  bytes 400-7FF
;                set up" : B 8 5 3                                      14,15  bytes 800-BFE
;     3FF        the registers                                           8, 9  bytes C00-C7F: the line that ? reads
;                                                                             bytes E82-EF5: the words A-Z, the variables a-z
; So an address is always a byte's place in one 4K memory, whatever it is the address of.

; ---- the registers --------------------------------------------------------------------------------------------------------------
T0 = 0              ; the top of the data stack
T1 = 1
T2 = 2
T3 = 3
IL = 4              ; IP, the place in the program: the next character's address, low nibble first
IM = 5
IH = 6
Z  = 7              ; always 0. Rows below 100 begin with it
SP = 8              ; the next free row of the data stack
RP = 9              ; the next free row of the return stack
X  = 14             ; X and Y are for whoever needs them. Often a character: X its low nibble, Y its high one
Y  = 15
; (Registers 10 to 13 can't be used: row 3FF has the last bytes of the program's memory there.)

; ---- the columns of memory: low nibble, high nibble --------------------------------------------------------------------------------
A0 = 10
B0 = 11
A1 = 12
B1 = 13
A2 = 14
B2 = 15
A3 = 8
B3 = 9
; and two columns of row 000
BACK  = 4           ; where a routine goes back to
COUNT = 5

; ---- rows of instructions that come again and again ---------------------------------------------------------------------------------
.macro ROW a b c            ; point MAR at a row
        LDM a
        LDM b
        LDM c
.endm
.macro UP r                 ; add 1 to one nibble
        LDA r
        CLC
        ADC #1
        STA r
.endm
.macro DOWN r               ; take 1 from it: adding 15 does that, in four bits
        LDA r
        CLC
        ADC #15
        STA r
.endm
.macro PUSH                 ; a copy of T goes on the stack
        ROW Z,Z,SP
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        UP SP
.endm
.macro UNDER                ; MAR goes to the number under T, and that is taken off the stack
        DOWN SP
        ROW Z,Z,SP
.endm
.macro POP                  ; the number under T becomes T
        UNDER
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
.endm
.macro STEP                 ; IP goes to the next character. MAR stays. Seven cycles, and six more once in 16
        CLC
        LDA IL
        ADC #1
        STA IL
        JNC @done
        LDA IM
        ADC #0
        STA IM
        LDA IH
        ADC #0
        STA IH
@done:
.endm
.macro HERE                 ; MAR goes to the character at IP
        ROW IH,IM,IL
.endm
.macro WAIT n               ; do nothing for 4n + 1 cycles. A and the carry are lost
        LDA #n
@more:  CLC
        ADC #15
        JNZ @more
.endm
.macro NEXTT                ; T goes one byte further, for an address in memory
        CLC
        LDA T0
        ADC #1
        STA T0
        JNC @done
        LDA T1
        ADC #0
        STA T1
        LDA T2
        ADC #0
        STA T2
@done:
.endm

; =================================================================================================================================
;  THE START, AND THE LOOP THAT EVERYTHING COMES BACK TO
; =================================================================================================================================
.rombank 0
DISP = 1                    ; page 1: where a character's high nibble leads
PUNCT = 2                   ; page 2: where the low nibble leads, for a space to /
DIGITS = 3                  ; page 3: the same for 0 to ?

.at 0                       ; reset comes here. The first instruction has to be a NOP, for it may be run twice, or not at all
        NOP
        NOP
        LDA #0
        STA Z
        JMP SETUP

; Take the character at IP, step over it, and go where its high nibble says.
NEXT:   HERE
        CLC
        LDA IL
        ADC #1
        STA IL
        JC NXPAGE
NX2:    JMX DISP,[B0]
NXPAGE: LDA IM              ; once in 16 characters the carry goes on
        ADC #0
        STA IM
        LDA IH
        ADC #0
        STA IH
        JMP NX2

.slot DISP,0,LDA [c]        ; a NUL ends the program. Any other control character is nothing
        LDA [A0]
        JZ STOP
        JMP NEXT
.slot DISP,1,LDA [c]
        JMP NEXT
.slot DISP,2,LDA [c]        ; space to /
        JMX PUNCT,[A0]
.slot DISP,3,LDA [c]        ; 0 to ?
        JMX DIGITS,[A0]
.slot DISP,4,LDA [c]        ; @ and A to O
        LDA [A0]
        JZ FETCH
        JMP WORD
.slot DISP,5,LDA [c]        ; P to Z, and [ ] ^
        LDA [A0]
        CLC
        ADC #5              ; from 11 on it is no letter
        JNC WORD
        JZ DEFINE           ; 11: [
        ADC #13             ; (the carry is on: that is 14 more)
        JZ RETURN           ; 13: ]
        JMP ADDTO           ; 14: ^
.slot DISP,6,LDA [c]        ; a to o
        JMP VAR
.slot DISP,7,LDA [c]        ; p to z, and { | } ~
        LDA [A0]
        CLC
        ADC #5
        JNC VAR
        JZ PARK             ; 11: {
        CLC
        ADC #15
        JZ OR               ; 12: |
        CLC
        ADC #15
        JZ UNPARK           ; 13: }
        JMP NEGATE          ; 14: ~

.slot PUNCT,0,LDA [c]
        JMP NEXT
.slot PUNCT,1,LDA [c]
        JMP STORE
.slot PUNCT,2,LDA [c]
        JMP STRING
.slot PUNCT,3,LDA [c]
        JMP NUMBER
.slot PUNCT,4,LDA [c]
        JMP PRINT
.slot PUNCT,5,LDA [c]
        JMP SWAP
.slot PUNCT,6,LDA [c]
        JMP BITAND
.slot PUNCT,7,LDA [c]
        JMP CHAR
.slot PUNCT,8,LDA [c]
        JMP OPEN
.slot PUNCT,9,LDA [c]
        JMP CLOSE
.slot PUNCT,10,LDA [c]
        JMP TIMES
.slot PUNCT,11,LDA [c]
        JMP PLUS
.slot PUNCT,12,LDA [c]
        JMP BYTE
.slot PUNCT,13,LDA [c]
        JMP MINUS
.slot PUNCT,14,LDA [c]
        JMP PUTBYTE
.slot PUNCT,15,LDA [c]
        JMP DIVIDE

.each n 0 1 2 3 4 5 6 7 8 9
.slot DIGITS,{n},LDA [c]
        JMP DIGIT
.end
.slot DIGITS,10,LDA [c]
        JMP DUP
.slot DIGITS,11,LDA [c]
        JMP DROP
.slot DIGITS,12,LDA [c]
        JMP LESS
.slot DIGITS,13,LDA [c]
        JMP EQUAL
.slot DIGITS,14,LDA [c]
        JMP MORE
.slot DIGITS,15,LDA [c]
        JMP KEY

; ---- numbers and variables ----------------------------------------------------------------------------------------------------------
; 0 to 9: the whole number, as far as there are digits. MAR is on the first one.
DIGIT:  LDA [A0]
        STA X
        PUSH
        LDA X
        STA T0
        LDA #0
        STA T1
        STA T2
        STA T3
DG1:    HERE                ; is the next character a digit too?
        LDA [B0]
        CLC
        ADC #13
        JNZ NEXT
        LDA [A0]
        CLC
        ADC #6
        JC NEXT             ; : ; < = > ?
        LDA [A0]
        STA X
        STEP
        ROW Z,Z,SP          ; T = T * 10 + X. The free row above the stack holds T * 2
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        STA [{n}]
        .end
        .each twice 4 8
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        .end
        .end
        LDA X               ; * 8, and now + the digit. The sum of the lowest nibbles can carry twice, so the digit goes in first:
        CLC                 ; the low nibble of T * 8 is 0 or 8, and that of T * 2 is even, so X goes into T * 2
        ADC [0]
        STA [0]
        .each n 1 2 3
        LDA [{n}]
        ADC #0
        STA [{n}]
        .end
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC T{n}
        STA T{n}
        .end
        JMP DG1

; a to z: the address of the variable. It is E00 and twice the letter's code
VAR:    LDA [A0]
        STA X
        LDA [B0]
        STA Y
        PUSH
        LDA X
        CLC
        ADC X
        STA T0
        LDA Y
        ADC Y
        STA T1
        LDA #14
        STA T2
        LDA #0
        STA T3
        JMP NEXT

; ---- the stack ------------------------------------------------------------------------------------------------------------------------
DUP:    PUSH
        JMP NEXT
DROP:   POP
        JMP NEXT
SWAP:   DOWN SP
        ROW Z,Z,SP
        .each n 0 1 2 3
        LDA [{n}]
        STA X
        LDA T{n}
        STA [{n}]
        LDA X
        STA T{n}
        .end
        UP SP
        JMP NEXT

; ---- sums: ( a b -- answer ). b is T, and a is at MAR after UNDER ---------------------------------------------------------------------------
PLUS:   UNDER
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC T{n}
        STA T{n}
        .end
        JMP NEXT
MINUS:  UNDER
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        STA T{n}
        .end
        JMP NEXT
NEGATE: CLC
        .each n 0 1 2 3
        LDA #0
        SBC T{n}
        STA T{n}
        .end
        JMP NEXT
BITAND: UNDER
        .each n 0 1 2 3
        LDA [{n}]
        AND T{n}
        STA T{n}
        .end
        JMP NEXT
OR:     UNDER               ; there is no OR. The bits in both, and the bits in just one: together they are it
        .each n 0 1 2 3
        LDA [{n}]
        AND T{n}
        STA X
        LDA [{n}]
        XOR T{n}            ; (XOR clears the carry)
        ADC X               ; no bit is in both, so nothing carries
        STA T{n}
        .end
        JMP NEXT

; ---- compares: -1 for yes, 0 for no ------------------------------------------------------------------------------------------------------
EQUAL:  UNDER
        .each n 0 1 2 3
        LDA [{n}]
        XOR T{n}
        JNZ NO
        .end
YES:    LDA #15
        JMP FILL
NO:     LDA #0
FILL:   STA T0
        STA T1
        STA T2
        STA T3
        JMP NEXT
; Numbers have a sign. With the top bit of both turned over, 8000 is the smallest and 7FFF the biggest, and a borrow tells which is less.
.macro TURN
        UNDER
        LDA T3
        CLC
        ADC #8
        STA T3
        LDA [3]
        CLC
        ADC #8
        STA [3]
        CLC
.endm
LESS:   TURN
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        .end
        JC YES
        JMP NO
MORE:   TURN
        .each n 0 1 2 3
        LDA T{n}
        SBC [{n}]
        .end
        JC YES
        JMP NO

; =================================================================================================================================
;  MEMORY: @ ! ^ , .
; =================================================================================================================================
; An address is a byte's. T2, T1 and T0 are its row, and the top two bits of T2 say which pair of columns. T3 is not looked at.
;
; A number in memory is two bytes, in two rows that follow each other. Row 3FF is the last, and there the next byte is in row 000 of
; the next pair of columns. MAR goes round to 000 by itself, so only the columns are left to do: EDGE0 and EDGE1.
.rombank 1
.macro PART r0 r1 r2 r3     ; go to one of four, by T2. A is lost. The last comes first, for the variables are there
        LDA T2
        CLC
        ADC #4
        JC r3               ; 12 and more
        ADC #8              ; 4 and more carry now, and leave 0 and more
        JNC r0
        ADC #11             ; (and the carry: that is 12)
        JNC r1
        JMP r2
.endm
.macro ATEDGE e0 e1         ; is it row 3FF? MAR is on it already. Goes on if not
        LDA T0
        AND T1
        CLC
        ADC #1
        JNC @no
        LDA T2
        CLC
        ADC #13
        JZ e0               ; 3FF
        CLC
        ADC #12
        JZ e1               ; 7FF
@no:
.endm

FETCH:  ROW T2,T1,T0        ; @ ( address -- n )
        ATEDGE FE0,FE1
        PART F0,F1,F2,F3
.each r 0 1 2 3
F{r}:   LDA [A{r}]
        STA T0
        LDA [B{r}]
        STA T1
        INM
FH{r}:  LDA [A{r}]
        STA T2
        LDA [B{r}]
        STA T3
        JMP NEXT
.end
FE0:    LDA [A0]
        STA T0
        LDA [B0]
        STA T1
        INM
        JMP FH1
FE1:    LDA [A1]
        STA T0
        LDA [B1]
        STA T1
        INM
        JMP FH2

; ! ( n address -- ). MAR can't be on n and on the address at once, so n has to wait in registers: X, Z, Y and T3. An address doesn't need
; T3. Z is lent: nothing asks for it here, and it is 0 again before the next ROW that wants it.
.macro TAKE                 ; n to X, Z, Y, T3
        LDA [0]
        STA X
        LDA [1]
        STA Z
        LDA [2]
        STA Y
        LDA [3]
        STA T3
.endm
STORE:  UNDER
        TAKE
        ROW T2,T1,T0
        ATEDGE SE0,SE1
        PART S0,S1,S2,S3
.each r 0 1 2 3
S{r}:   LDA X
        STA [A{r}]
        LDA Z
        STA [B{r}]
        INM
SH{r}:  LDA Y
        STA [A{r}]
        LDA T3
        STA [B{r}]
        JMP GIVEZ
.end
SE0:    LDA X
        STA [A0]
        LDA Z
        STA [B0]
        INM
        JMP SH1
SE1:    LDA X
        STA [A1]
        LDA Z
        STA [B1]
        INM
        JMP SH2
GIVEZ:  LDA #0
        STA Z
        JMP DROP

; ^ ( n address -- new ): add n to the number there, and leave the sum
ADDTO:  UNDER
        TAKE
        ROW T2,T1,T0
        ATEDGE AE0,AE1
        PART AD0,AD1,AD2,AD3
.macro ADDLOW a b           ; the low byte. Nothing up to the high one touches the carry
        CLC
        LDA X
        ADC [a]
        STA [a]
        STA T0
        LDA Z
        ADC [b]
        STA [b]
        STA T1
        INM
.endm
.each r 0 1 2 3
AD{r}:  ADDLOW A{r},B{r}
AH{r}:  LDA Y
        ADC [A{r}]
        STA [A{r}]
        STA T2
        LDA T3
        ADC [B{r}]
        STA [B{r}]
        STA T3
        JMP ZEROZ
.end
AE0:    ADDLOW A0,B0
        JMP AH1
AE1:    ADDLOW A1,B1
        JMP AH2
ZEROZ:  LDA #0
        STA Z
        JMP NEXT

; , ( address -- byte )
BYTE:   ROW T2,T1,T0
        PART B0R,B1R,B2R,B3R
.each r 0 1 2 3
B{r}R:  LDA [A{r}]
        STA T0
        LDA [B{r}]
        JMP BY1
.end
BY1:    STA T1
        LDA #0
        STA T2
        STA T3
        JMP NEXT

; . ( byte address -- )
PUTBYTE: UNDER
        LDA [0]
        STA X
        LDA [1]
        STA Y
        ROW T2,T1,T0
        PART P0,P1,P2,P3
.each r 0 1 2 3
P{r}:   LDA X
        STA [A{r}]
        LDA Y
        STA [B{r}]
        JMP DROP
.end

; =================================================================================================================================
;  THE SERIAL LINE
; =================================================================================================================================
; There is no UART. A bit is 48 cycles: 38,400 a second at 1.8432 MHz. A character is a 0, eight bits with the lowest first, and a 1.
; OUT puts the carry on the line, and it stays there until the next OUT. All that is left is to count cycles, and that is why these
; pieces are .whole: a JMP that the assembler puts in would take two.
.rombank 2
WAYBACK = 3                 ; page 3: where EMIT and GETKEY go back to, by the nibble that the caller left in column BACK of row 000

; X and Y go out. The caller has MAR on row 000. X, Y and A are lost.
.macro SEND back            ; the character in X and Y. The program goes on at the slot with this number
        ROW Z,Z,Z
        LDA #back
        STA [BACK]
        JMP EMIT
.endm
.whole
EMIT:   LDA #7              ; nine turns: 7 to 15
        STA [COUNT]
        CLC
        OUT                 ; the 0 that a character starts with
        WAIT 9
        NOP
EM1:    LDA #15             ; the carry on: a 1 follows the eight bits in, and is the ninth to go out
        CLC
        ADC #1
        LDA Y               ; the character one place to the right. Its lowest bit falls into the carry
        ROR
        STA Y
        LDA X
        ROR
        STA X
        OUT
        LDA [COUNT]
        CLC
        ADC #1
        STA [COUNT]
        JC EM2
        WAIT 7
        NOP
        JMP EM1
EM2:    WAIT 10             ; the last 1 has to last, too
        JMX WAYBACK,[BACK]

; A character comes in, and nothing goes out. The line has just gone low. MAR is on row 000.
; 8 goes into Y, so that a 1 falls out after the eighth bit has been taken in: that is the count.
.whole
GETKEY: LDA #8
        STA Y
        LDA #0
        STA X
        WAIT 15             ; to the middle of the first bit
GK1:    LDA #0
        JRL GK2             ; (a jump that looks at the line: GK2 has to be in the first 256 bytes)
        LDA #15
GK2:    ROR                 ; the bit is in the carry
        LDA Y
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JC GK3
        WAIT 8
        JMP GK1
GK3:    WAIT 9
        JRL QUIET           ; no 1 at the end: it was no character, we came in at the middle of one
        LDA X               ; Ctrl-C ends a program
        CLC
        ADC #13
        JNZ GK4
        LDA Y
        JZ STOP
GK4:    JMX WAYBACK,[BACK]
; Wait until the line has been high for longer than a character is, and then for a new one
QUIET:  LDA #0
        STA X
QU1:    WAIT 6
        JRL QUIET
        UP X
        JNC QU1
        .each n 0 1 2 3
        LDA T{n}
        JNZ MS0             ; n?: back to counting the time
        .end
        JMP GK0
GK0:    JRH GK0
        JMP GETKEY

; ---- ? ----------------------------------------------------------------------------------------------------------------------------------
; n? above 0: wait up to n ms for a key   ( n -- key rest ), or ( n -- 0 0 )
; 0?: wait for a key                      ( 0 -- key )
; n? below 0: read a line                 ( n -- address )
.macro AWAIT back           ; the next character that comes goes to this slot of page 3
        ROW Z,Z,Z
        LDA #back
        STA [BACK]
.endm
KEY:    LDA T3
        CLC
        ADC #8
        JC LINE
        .each n 0 1 2 3
        LDA T{n}
        JNZ KEYMS
        .end
        AWAIT 11
        JMP FORKEY
FORKEY: JRL QUIET           ; in the middle of a character?
        JMP GK0
.slot WAYBACK,11,LDA [c]
        LDA X
        STA T0
        LDA Y
        STA T1
        JMP NEXT
KEYMS:  AWAIT 12
        JRL QUIET
MS0:    LDA #1              ; 15 times round this is a thousandth of a second
        STA X
MS1:    LDA #0
MS2:    JRL GETKEY
        NOP
        CLC
        ADC #15
        JNZ MS2
        UP X
        JNC MS1
        JRL GETKEY
        CLC                 ; T = T - 1. Adding F to each nibble takes 1 from it, or nothing if the one before carried
        .each n 0 1 2 3
        LDA T{n}
        ADC #15
        STA T{n}
        .end
        .each n 0 1 2 3
        LDA T{n}
        JNZ MS0
        .end
        JMP DUP             ; the time is over: 0 0
.slot WAYBACK,12,LDA [c]    ; the key goes under the time that was left
        ROW Z,Z,SP
        LDA X
        STA [0]
        LDA Y
        STA [1]
        LDA #0
        STA [2]
        STA [3]
        UP SP
        JMP NEXT
; A line goes to C00 and on, and ends with a CR. The editor below reads it
LINE:   LDA #0
        STA T0
        STA T1
        STA T3
        LDA #12
        STA T2
        JMP EDIT
LINEEND: LDA T2             ; it was the end of a program, and not of a line
        CLC
        ADC #4
        JNC STOP
        LDA #0
        STA T0
        STA T1
        STA T3
        JMP NEXT

; ---- ' $ # -------------------------------------------------------------------------------------------------------------------------------
CHAR:   LDA T0
        STA X
        LDA T1
        STA Y
        SEND 2
.slot WAYBACK,2,LDA [c]
        JMP DROP

; $ ( address -- ): a text up to its quote. After a / the next character loses its bit 6, so /M is a CR and /J an LF.
; T3 is 1 while that / has just been seen
PRINT:  ROW T2,T1,T0
        PART PR0,PR1,PR2,PR3
.each r 0 1 2 3
PR{r}:  LDA [A{r}]
        STA X
        LDA [B{r}]
        STA Y
        JMP PRGOT
.end
PRGOT:  NEXTT
        LDA T3
        JNZ PRAFTER
        LDA Y               ; is it 22, the quote, or 2F, the / ?
        CLC
        ADC #14
        JNZ PROUT
        LDA X
        CLC
        ADC #14
        JZ DROP
        CLC
        ADC #3
        JNZ PROUT
        LDA #1
        STA T3
        JMP PRINT
PRAFTER: LDA #0
        STA T3
        LDA Y
        CLC
        ADC #12
        JNC PROUT           ; below 40: as it is
        STA Y
PROUT:  SEND 1
.slot WAYBACK,1,LDA [c]
        JMP PRINT

; # ( n -- ): as a decimal number. The digits come out last one first, so they wait on the data stack, above an F
NUM:    LDA T3
        CLC
        ADC #8
        JNC NM1
        LDA #13             ; 2D: -
        STA X
        LDA #2
        STA Y
        SEND 3
.slot WAYBACK,3,LDA [c]
        CLC
        .each n 0 1 2 3
        LDA #0
        SBC T{n}
        STA T{n}
        .end
        JMP NM1
NM1:    ROW Z,Z,SP
        LDA #15
        STA [0]
        UP SP
NM2:    LDA #0              ; T / 10, a bit at a time. X is what is left over, and never more than 19
        STA X
        STA Y
NM3:    CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        .end
        LDA X
        ADC X
        STA X
        JC NMTAKE           ; 16 or more
        CLC
        ADC #6
        JC NMTOOK           ; 10 or more, and this is already 10 less
        JMP NM4
NMTAKE: CLC
        ADC #6
NMTOOK: STA X
        UP T0               ; (T0 has just been doubled, so this can't carry)
NM4:    UP Y
        JNC NM3
        ROW Z,Z,SP
        LDA X
        STA [0]
        UP SP
        .each n 0 1 2 3
        LDA T{n}
        JNZ NM2
        .end
NM5:    UNDER
        LDA [0]
        STA X
        CLC
        ADC #1
        JC DROP             ; the F
        LDA #3
        STA Y
        SEND 4
.slot WAYBACK,4,LDA [c]
        JMP NM5
NUMBER: JMP NUM

; =================================================================================================================================
;  TYPING A PROGRAM, AND THE FOUR COMMANDS
; =================================================================================================================================
; T is where the next character goes: in the program, or from C00 on for a line.
; What comes in goes out again at once, each bit half a bit later. So a program can be pasted at full speed: to read a
; character first and then to send it would take two characters' time. A new line takes more, for an LF has to be sent.
EDIT:   JRH EDIT            ; (the piece of the loop that looks at the line: it has to be quick)
        JMP ED0
.whole
ED0:    WAIT 4
        NOP
        NOP
        CLC
        OUT                 ; the 0 goes out
        LDA #8              ; as in GETKEY
        STA Y
        LDA #0
        STA X
        WAIT 9
        NOP
ED1:    LDA #0
        JRL ED2
        LDA #15
ED2:    ROR                 ; the bit is in the carry, and in A three times more
        OUT                 ; it goes out, and the next of the three comes into the carry
        LDA Y
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JC ED3
        WAIT 7
        NOP
        NOP
        NOP
        JMP ED1
ED3:    LDA Y               ; from here to the OUT below are the 34 cycles that the last bit has to last
        JZ EDCTL
        CLC
        ADC #15
        JZ EDCTL
        LDA X               ; 7F, which many terminals send for the backspace key
        CLC
        ADC #1
        JNC ED4
        LDA Y
        CLC
        ADC #9
        JZ EDCTL
ED4:    ROW T2,T1,T0
        LDA T2
        CLC
        ADC #4
        JC ED5
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
        JMP ED6
ED5:    LDA X
        STA [A3]
        LDA Y
        STA [B3]
ED6:    LDA #1
        ROR
        OUT                 ; the 1 at the end
        NEXTT
        JMP EDFULL
EDFULL: LDA T2              ; 3F0: a program can't be longer
        CLC
        ADC #13
        JNZ EDLINE
        LDA T1
        CLC
        ADC #1
        JC ENDTEXT
        JMP EDIT
EDLINE: LDA T1              ; C80: and no line longer than 128
        CLC
        ADC #8
        JNC EDIT
        LDA T2
        CLC
        ADC #4
        JNC EDIT
        JMP EDCR

EDCTL:  WAIT 5
        LDA #1
        ROR
        OUT
        WAIT 11             ; and a whole bit of it, before anything else goes out
        LDA Y
        JZ EDC0
        CLC
        ADC #9
        JZ EDDEL            ; 7F
        LDA X
        CLC
        ADC #5
        JNZ EDIT
        LDA T2              ; 1B, ESC: the program is complete. In a line it is nothing
        CLC
        ADC #4
        JC EDESC
        ROW T2,T1,T0
        LDA #0
        STA [A0]
        STA [B0]
        LDA #1
        STA T3              ; "this was the end": see LINEEND
EDESC:  LDA #12             ; 5C: the ESC has gone back to the terminal, which now waits for what belongs to it. ESC \ means nothing
        STA X
        LDA #5
        STA Y
        SEND 5
ENDTEXT: ROW T2,T1,T0       ; there is no more room
        LDA #0
        STA [A0]
        STA [B0]
        JMP STOP
EDC0:   LDA X
        CLC
        ADC #13
        JZ STOP             ; 03, Ctrl-C
        CLC
        ADC #6
        JZ EDCR             ; 0D
        CLC
        ADC #5
        JZ EDBACK           ; 08
        JMP EDIT
EDCR:   ROW T2,T1,T0
        LDA T2
        CLC
        ADC #4
        JC EDCR2
        LDA #13
        STA [A0]
        LDA #0
        STA [B0]
        NEXTT
        JMP EDLF
EDCR2:  LDA #13
        STA [A3]
        LDA #0
        STA [B3]
        LDA #1              ; this line is complete
        STA T3
EDLF:   LDA #10
        STA X
        LDA #0
        STA Y
        SEND 5
.slot WAYBACK,5,LDA [c]
        LDA T3
        JNZ LINEEND
        JMP EDIT
; The backspace key. 08 has moved the cursor already, and 7F has not
EDDEL:  LDA T0
        JNZ EDD1
        LDA T1
        JNZ EDD1
        LDA T2
        JZ EDIT             ; there is nothing to take back
        CLC
        ADC #4
        JZ EDIT
EDD1:   LDA #8
        STA X
        LDA #0
        STA Y
        SEND 15
.slot WAYBACK,15,LDA [c]
        JMP EDB1
EDBACK: LDA T0
        JNZ EDB1
        LDA T1
        JNZ EDB1
        LDA T2
        JZ EDB0
        CLC
        ADC #4
        JNZ EDB1
EDB0:   LDA #0              ; nothing to take back: the cursor goes to where it was
        STA X
        LDA #2
        STA Y
        SEND 5
EDB1:   CLC                 ; T = T - 1
        LDA T0
        ADC #15
        STA T0
        LDA T1
        ADC #15
        STA T1
        LDA T2
        ADC #15
        STA T2
        LDA #0
        STA X
        LDA #2
        STA Y
        SEND 0
.slot WAYBACK,0,LDA [c]
        LDA #8
        STA X
        LDA #0
        STA Y
        SEND 5

; ---- the commands -------------------------------------------------------------------------------------------------------------------------
;     N  new: the variables are cleared, and what is typed is the program, up to ESC
;     A  add: the program is listed, and typing goes on at its end. The backspace key takes characters away
;     L  list
;     G  go
; The stacks are empty here, so SP is free to hold the command, and RP says what follows a new line: 0 the prompt, or else the command.
STOP:   LDA #0
        STA RP
        STA T0              ; (QUIET looks at T: a command has all the time in the world)
        STA T1
        STA T2
        STA T3
CRLF:   LDA #13
        STA X
        LDA #0
        STA Y
        SEND 8
.slot WAYBACK,8,LDA [c]
        LDA #10
        STA X
        LDA #0
        STA Y
        SEND 9
.slot WAYBACK,9,LDA [c]
        LDA RP
        JNZ OBEY
        LDA #14
        STA X
        LDA #3
        STA Y
        SEND 10             ; >
.slot WAYBACK,10,LDA [c]
        JMP ASK
ASK:    AWAIT 13
        JMP FORKEY
.slot WAYBACK,13,LDA [c]
        LDA Y
        CLC
        ADC #12
        JNC ASK             ; below 40: no letter
        LDA X
        STA SP
        LDA #1
        STA RP
        SEND 14             ; the command, as it was typed
.slot WAYBACK,14,LDA [c]
        JMP CRLF
OBEY:   LDA SP              ; the low nibble is enough: N is 4E and n is 6E
        CLC
        ADC #9
        JZ RUN              ; 7: G
        CLC
        ADC #6
        JZ LIST             ; 1: A
        CLC
        ADC #5
        JZ LIST             ; 12: L
        CLC
        ADC #14
        JNZ STOP
        JMP CLEAR           ; 14: N
LIST:   ROW T2,T1,T0
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        JNZ LI1
        LDA X
        JZ LIEND
LI1:    SEND 6
.slot WAYBACK,6,LDA [c]
        ROW T2,T1,T0        ; an LF after a CR
        LDA [B0]
        JNZ LI2
        LDA [A0]
        CLC
        ADC #3
        JNZ LI2
        LDA #10
        STA X
        LDA #0
        STA Y
        SEND 7
.slot WAYBACK,7,LDA [c]
        JMP LI2
LI2:    NEXTT
        JMP LIST
LIEND:  LDA SP
        CLC
        ADC #15
        JZ EDIT             ; A: T is at the end
        JMP STOP
RUN:    LDA #1
        STA SP
        STA RP
        LDA #0
        STA IL
        STA IM
        STA IH
        JMP NEXT

; =================================================================================================================================
;  WORDS, BLOCKS AND SKIPPING
; =================================================================================================================================
.rombank 3
SKIPPED = 3                 ; page 3: where SKIP goes back to, by the nibble in Y

.macro CELL                 ; MAR goes to the word or variable whose letter is in X and Y: byte E00 and twice its code. X and Y are lost
        LDA X
        CLC
        ADC X
        STA X
        LDA Y
        ADC Y
        STA Y
        LDA #14
        STA Z               ; (Z is lent, as in STORE)
        ROW Z,Y,X
        LDA #0
        STA Z
.endm
; A to Z: the place to come back to goes on the return stack, and IP becomes the word's address
WORD:   LDA [A0]
        STA X
        LDA [B0]
        STA Y
        ROW Z,Z,RP
        LDA IL
        STA [4]
        LDA IM
        STA [5]
        LDA IH
        STA [6]
        UP RP
        CELL
        LDA [A3]
        STA IL
        LDA [B3]
        STA IM
        INM
        LDA [A3]
        STA IH
        JMP NEXT
; ]
RETURN: DOWN RP
        ROW Z,Z,RP
LOADIP: LDA [4]
        STA IL
        LDA [5]
        STA IM
        LDA [6]
        STA IH
        JMP NEXT

; [x: the place after the letter goes into that letter's word or variable. Then over it all, to the ]
DEFINE: HERE
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        STEP
        CELL
        LDA IL
        STA [A3]
        LDA IM
        STA [B3]
        INM
        LDA IH
        STA [A3]
        LDA #0
        STA [B3]
        LDA #2
        STA Y
        JMP SKIP
.slot SKIPPED,2,LDA r
        JMP NEXT

; { and }: a number to the return stack, and back
PARK:   ROW Z,Z,RP
        LDA T0
        STA [4]
        LDA T1
        STA [5]
        LDA T2
        STA [6]
        LDA T3
        STA [7]
        UP RP
        JMP DROP
UNPARK: PUSH
        DOWN RP
        ROW Z,Z,RP
        LDA [4]
        STA T0
        LDA [5]
        STA T1
        LDA [6]
        STA T2
        LDA [7]
        STA T3
        JMP NEXT

; ( ( flag -- ): true: the block's start goes on the return stack, and in. False: over it, and if a ( follows at once, into that one
OPEN:   .each n 0 1 2 3
        LDA T{n}
        JNZ OPTRUE
        .end
        POP
        LDA #0
        STA Y
        JMP SKIP
.macro ISOPEN no            ; is there a ( at IP? Then step over it
        HERE
        LDA [B0]
        CLC
        ADC #14
        JNZ no
        LDA [A0]
        CLC
        ADC #8
        JNZ no
        STEP
.endm
.slot SKIPPED,0,LDA r
        ISOPEN NEXT
        JMP ENTER
OPTRUE: POP
ENTER:  ROW Z,Z,RP
        LDA IL
        STA [4]
        LDA IM
        STA [5]
        LDA IH
        STA [6]
        UP RP
        JMP NEXT

; ) ( flag -- ): true: back to the block's start. False: out of it, and over every ( ) that follows at once, for those are elses
CLOSE:  .each n 0 1 2 3
        LDA T{n}
        JNZ AGAIN
        .end
        POP
CL1:    ISOPEN OUTOF
        LDA #1
        STA Y
        JMP SKIP
.slot SKIPPED,1,LDA r
        JMP CL1
OUTOF:  DOWN RP
        JMP NEXT
AGAIN:  POP
        LDA RP
        CLC
        ADC #15
        STA X
        ROW Z,Z,X
        JMP LOADIP

; Go on to behind the ) or ] that closes what has just been opened. X counts what is opened on the way. Y says where to go then
SKIP:   LDA #0
        STA X
SK1:    HERE
        STEP
        LDA [B0]
        CLC
        ADC #14
        JZ SK2              ; 20 to 2F
        CLC
        ADC #13
        JNZ SK1
        LDA [A0]            ; 50 to 5F
        CLC
        ADC #5
        JZ SKDOWN           ; 5B: [
        CLC
        ADC #14
        JZ SKUP             ; 5D: ]
        JMP SK1
SK2:    LDA [A0]
        CLC
        ADC #8
        JZ SKDOWN           ; 28: (
        CLC
        ADC #15
        JZ SKUP             ; 29: )
        CLC
        ADC #7
        JNZ SK1             ; 22: a text. A bracket in it is no bracket
SKTEXT: HERE
        STEP
        LDA [B0]
        CLC
        ADC #14
        JNZ SKTEXT
        LDA [A0]
        CLC
        ADC #14
        JZ SK1              ; the quote that ends it
        CLC
        ADC #3
        JNZ SKTEXT
        STEP                ; a /: and whatever follows
        JMP SKTEXT
SKDOWN: UP X                ; one level down
        JMP SK1
SKUP:   LDA X
        JZ SKDONE
        DOWN X
        JMP SK1
SKDONE: JMX SKIPPED,Y

; The quote: push the address of the text, and go on behind it
STRING: PUSH
        LDA IL
        STA T0
        LDA IM
        STA T1
        LDA IH
        STA T2
        LDA #0
        STA T3
ST1:    HERE
        STEP
        LDA [B0]
        CLC
        ADC #14
        JNZ ST1
        LDA [A0]
        CLC
        ADC #14
        JZ NEXT
        CLC
        ADC #3
        JNZ ST1
        STEP
        JMP ST1

; =================================================================================================================================
;  * AND /
; =================================================================================================================================
; Both want four registers more than there are. So IP waits on the return stack meanwhile, and IL, IM, IH and X are a number, P.
.macro PARKIP
        ROW Z,Z,RP
        LDA IL
        STA [4]
        LDA IM
        STA [5]
        LDA IH
        STA [6]
        LDA #0
        STA IL
        STA IM
        STA IH
        STA X
.endm
PISANSWER: LDA IL           ; T = P, and IP is IP again
        STA T0
        LDA IM
        STA T1
        LDA IH
        STA T2
        LDA X
        STA T3
        ROW Z,Z,RP
        JMP LOADIP

; * ( a b -- product ): for each bit of b, from the lowest, a or nothing is added to P, and a doubles. It ends when no bit of b is left
TIMES:  PARKIP
        UNDER
TM1:    CLC
        .each n 3 2 1 0
        LDA T{n}
        ROR
        STA T{n}
        .end
        JNC TM2
        CLC
        LDA IL
        ADC [0]
        STA IL
        LDA IM
        ADC [1]
        STA IM
        LDA IH
        ADC [2]
        STA IH
        LDA X
        ADC [3]
        STA X
TM2:    CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC [{n}]
        STA [{n}]
        .end
        .each n 0 1 2 3
        LDA T{n}
        JNZ TM1
        .end
        JMP PISANSWER

; / ( a b -- quotient rest ): a goes out at the top, a bit at a time, into P. Whenever b can be taken from P, a gets a 1 at the bottom.
; After 16 bits a is the quotient. a and b are to be 0 to 32767, as in every B8S Lite
DIVIDE: PARKIP
        UNDER
        LDA #0
        STA Y               ; 16 turns
        LDA [3]
        JNZ DV1
        LDA [2]
        JNZ DV1
        LDA [1]             ; a is below 256: eight of them would only bring out zeros
        STA [3]
        LDA [0]
        STA [2]
        LDA #0
        STA [1]
        STA [0]
        LDA #8
        STA Y
DV1:    CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC [{n}]
        STA [{n}]
        .end
        .each r IL IM IH X
        LDA {r}
        ADC {r}
        STA {r}
        .end
        CLC
        LDA IL
        SBC T0
        LDA IM
        SBC T1
        LDA IH
        SBC T2
        LDA X
        SBC T3
        JC DV2              ; P is less than b
        CLC
        LDA IL
        SBC T0
        STA IL
        LDA IM
        SBC T1
        STA IM
        LDA IH
        SBC T2
        STA IH
        LDA X
        SBC T3
        STA X
        UP [0]
DV2:    UP Y
        JNC DV1
        UP SP               ; the quotient stays where a was
        JMP PISANSWER

; =================================================================================================================================
;  AFTER A RESET
; =================================================================================================================================
.rombank 0
; The program is still there after a reset, but not after the power was off. RAM wakes up with anything in it, so four nibbles that
; only we would put there tell the two apart: row 030.
SETUP:  LDA #3
        STA X
        ROW Z,X,Z
        LDA [0]
        CLC
        ADC #5
        JNZ COLD
        LDA [1]
        CLC
        ADC #8
        JNZ COLD
        LDA [2]
        CLC
        ADC #11
        JNZ COLD
        LDA [3]
        CLC
        ADC #13
        JNZ COLD
        JMP STOP
COLD:   LDA #11
        STA [0]
        LDA #8
        STA [1]
        LDA #5
        STA [2]
        LDA #3
        STA [3]
        ROW Z,Z,Z           ; no program
        LDA #0
        STA [A0]
        STA [B0]
        STA SP              ; (so that CLEAR comes back to STOP)
        JMP CLEAR
; Every word and variable is 0: bytes E80 to EFF. N comes here too, and goes on to the editor with T = 0
CLEAR:  LDA #14
        STA X
        LDA #8              ; 8 to 15: eight times 16 bytes
        STA Y
        ROW X,Y,Z
CLR1:   LDA #0
        STA X
CLR2:   LDA #0
        STA [A3]
        STA [B3]
        INM
        UP X
        JNC CLR2
        UP Y
        JNC CLR1
        LDA SP
        JZ STOP
        JMP EDIT
