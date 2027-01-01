; Names and rows of instructions that every ROM here uses. docs/instruction-set.md has the instructions.
;
; ---- THE REGISTERS -------------------------------------------------------------------------------------------------------------------
; A row has eleven bits, and LDM takes them four at a time, the top ones first. The bit that MAR can't hold is taken from the nibble only
; if its register is 2, 6, 10 or 14. So a row's top nibble lives in one of those, and the other two never do. The assembler checks it.
T0 = 0              ; T, a number of 16 bits: the top of the stack. T2, T1, T0 is also the row of a byte in memory
T1 = 1
T2 = 2
T3 = 14
IL = 4              ; I, the place in the program. IH, IM, IL is a row
IM = 5
IH = 6
SL = 8              ; S, the next free row of the data stack:   ROW Z,SH,SL
SH = 9
RL = 11             ; R, the next free row of the return stack: ROW Z,RH,RL
RH = 15
Z  = 10             ; always 0
X  = 3              ; X and Y are for whoever needs them. Often a character: X its low nibble, Y its high one
Y  = 7
; Registers 12 and 13 can't be used: their places are the byte 0FFF, in the middle of the heap.

; ---- THE COLUMNS OF MEMORY -------------------------------------------------------------------------------------------------------------
; A byte is in two columns, the low nibble first. There are four pairs, of 2K each. An address has 13 bits: T3 and the top bit of T2
; say which pair, and the rest is the row.
A0 = 10             ; 0000-07FE   (07FF is two registers)
B0 = 11
A1 = 12             ; 0800-0FFF
B1 = 13
A2 = 14             ; 1000-17FE   (17FF is two registers)
B2 = 15
A3 = 8              ; 1800-1FFE   (1FFF is two registers)
B3 = 9

; The stacks are in columns 0-3 and 4-7, rows 010 to 0FF. Rows 000 to 00F are for notes.

; Row 000 is serial.asm's:
R0    = 0           ; what comes in while a character goes out: the last eight bits that were seen
R1    = 1
KX    = 2           ; a key that came at such a time, and waits
KY    = 3
BACK  = 4           ; where EMIT and GETKEY go on
COUNT = 5
KEYED = 6           ; not 0: a key waits
MORE  = 7           ; where EMIT goes on, if BACK is 15

; ---- ROWS OF INSTRUCTIONS ---------------------------------------------------------------------------------------------------------------
.macro ROW a b c            ; point MAR at a row
        LDM a
        LDM b
        LDM c
.endm
.macro NOTE                 ; point MAR at row 000
        ROW Z,Z,Z
.endm
.macro NOTE1                ; at row 001, and so on. INM adds 1 to the row
        NOTE
        INM
.endm
.macro NOTE2
        NOTE1
        INM
.endm
.macro NOTE3
        NOTE2
        INM
.endm
.macro CHAR lo hi           ; X and Y = a character
        LDA #lo
        STA X
        LDA #hi
        STA Y
.endm
.macro SET r n              ; a register or a column = a number
        LDA #n
        STA r
.endm
.macro TSET a b c d         ; T = a number, the highest nibble first
        LDA #d
        STA T0
        LDA #c
        STA T1
        LDA #b
        STA T2
        LDA #a
        STA T3
.endm
.macro WAIT n               ; do nothing for 4n + 1 cycles. A and the carry are lost
        LDA #n
@more:  CLC
        ADC #15
        JNZ @more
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
.macro UP2 lo hi full       ; add 1 to a stack's place. Go to full if it was the last row
        LDA lo
        CLC
        ADC #1
        STA lo
        JNC @done
        LDA hi
        ADC #0
        STA hi
        JC full
@done:
.endm
.macro DOWN2 lo hi empty    ; take 1 from it. Go to empty if it comes below row 010
        LDA lo
        CLC
        ADC #15             ; (this carries, but for a 0)
        STA lo
        JC @done
        LDA hi
        ADC #15
        STA hi
        JZ empty
@done:
.endm
.macro UP3 a b c            ; add 1 to an address of three nibbles
        LDA a
        CLC
        ADC #1
        STA a
        JNC @done
        LDA b
        ADC #0
        STA b
        LDA c
        ADC #0
        STA c
@done:
.endm
.macro STEP3 a b c          ; the same, always 10 cycles and a byte less. For where nobody is in a hurry
        LDA a
        CLC
        ADC #1
        STA a
        LDA b
        ADC #0
        STA b
        LDA c
        ADC #0
        STA c
.endm
.macro DOWN3 a b c
        LDA a
        CLC
        ADC #15
        STA a
        LDA b
        ADC #15
        STA b
        LDA c
        ADC #15
        STA c
.endm
.macro TUP                  ; T = T + 1
        LDA T0
        CLC
        ADC #1
        STA T0
        JNC @done
        LDA T1
        ADC #0
        STA T1
        LDA T2
        ADC #0
        STA T2
        LDA T3
        ADC #0
        STA T3
@done:
.endm
.macro PUSH                 ; a copy of T goes on the stack
        ROW Z,SH,SL
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        UP2 SL,SH,FULLS
.endm
.macro UNDER                ; MAR goes to the number under T, and that is taken off the stack
        DOWN2 SL,SH,EMPTYS
        ROW Z,SH,SL
.endm
.macro POP                  ; the number under T becomes T
        UNDER
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
.endm
.macro BELOW lo hi off none ; MAR goes off - 16 rows below a stack's place: 15 is the last row, 14 the one before. X and Y are lost
        LDA lo
        CLC
        ADC #off
        STA X
        LDA hi
        ADC #15
        JZ none
        STA Y
        ROW Z,Y,X
.endm
.macro PARKI                ; I goes on the return stack. (The fourth nibble is 0, for a program may look at it as a number)
        ROW Z,RH,RL
        LDA IL
        STA [4]
        LDA IM
        STA [5]
        LDA IH
        STA [6]
        LDA #0
        STA [7]
.endm
.macro LOADI                ; and comes back from the row that MAR is on
        LDA [4]
        STA IL
        LDA [5]
        STA IM
        LDA [6]
        STA IH
.endm
.macro PART r0 r1 r2 r3     ; go to one of four, by the pair of columns that T's address is in. A and the carry are lost
        LDA T2
        CLC
        ADC #8              ; the carry is the top bit of T2
        LDA T3
        JC @upper
        JZ r0
        JMP r2
@upper: JZ r1
        JMP r3
.endm
.macro PARTO r0 r1 r2 r3    ; the same for a store, which must not go to an address that isn't there: 2000 and on
        LDA T2
        CLC
        ADC #8
        LDA T3
        JC @upper
        JZ r0
        CLC
        ADC #14
        JC OUTSIDE
        JMP r2
@upper: JZ r1
        CLC
        ADC #14
        JC OUTSIDE
        JMP r3
.endm
.macro GETT                 ; the byte at T goes into X and Y
        ROW T2,T1,T0
        PART @g0,@g1,@g2,@g3
.each r 0 1 2 3
@g{r}:  LDA [A{r}]
        STA X
        LDA [B{r}]
        JMP @got
.end
@got:   STA Y
.endm
.macro NEG4 a b c d         ; 0 minus it: registers or columns
        CLC
        LDA #0
        SBC a
        STA a
        LDA #0
        SBC b
        STA b
        LDA #0
        SBC c
        STA c
        LDA #0
        SBC d
        STA d
.endm
.macro ROWOF name          ; T1 and T0: the row of a text of start.asm
        LDA #name0
        STA T0
        LDA #name1
        STA T1
.endm
.macro SAY name then       ; print it. Then the program goes on at .slot GOT,then
        ROWOF name
        LDA #then
        JMP SAYIT
.endm
