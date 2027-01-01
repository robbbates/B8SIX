; =================================================================================================================================
;  * AND /, AND THE FUNCTIONS
; =================================================================================================================================
; LDA #n, JMP MULDIV: the left number is the last on S, and T is the right one. Without signs. T is the answer, and it goes on at
; .slot MULR,n,LDA [c], with MAR on row 002.  n below 8: times. 4-7 there are the upper half of the product then, 16 bits more.
; 8 and more: divided by. 4-7 are what is left over. X and Y are lost
.macro ADDTO b a
        LDA [a]
        ADC [b]
        STA [a]
.endm
.macro LESSBY a b
        LDA [a]
        SBC [b]
.endm
.macro TAKE a b
        LDA [a]
        SBC [b]
        STA [a]
.endm

.segment 4
MULDIV: STA X
        NOTE2
        LDA X
        STA [MRET]
        .each n 0 1 2 3     ; the right number goes there, and the left one into T
        LDA T{n}
        STA [{n}]
        .end
        LDA #0
        STA [4]
        STA [5]
        STA [6]
        STA [7]
        UNDER
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
        LDA #0
        STA Y               ; 16 turns
MUAGAIN: NOTE2
        LDA [MRET]
        CLC
        ADC #8
        JC DV1
; Times: the lowest bit of T says if the other number is added to the upper half. Then both halves move one place to the right, and the
; lowest bit of the upper one comes into T at the top, where there is room now
ML1:    JRL MUKEY
        LDA T0
        ROR
        JNC ML2
        CLC
        .each a 0,4 1,5 2,6 3,7
        ADDTO {a}
        .end
ML2:    .each c [7] [6] [5] [4] T3 T2 T1 T0
        LDA {c}
        ROR
        STA {c}
        .end
        UP Y
        JNC ML1
        JMP MDEND
; Divided: T goes out at the top, a bit at a time, into the upper half. Whenever the other number can be taken from that, T gets a 1 at the
; bottom
DV1:    JRL MUKEY
        CLC
        .each c T0 T1 T2 T3 [4] [5] [6] [7]
        LDA {c}
        ADC {c}
        STA {c}
        .end
        CLC
        .each a 4,0 5,1 6,2 7,3
        LESSBY {a}
        .end
        JC DV2
        .each a 4,0 5,1 6,2 7,3
        TAKE {a}
        .end
        UP T0
DV2:    UP Y
        JNC DV1
MDEND:  JMX MULR,[MRET]
; This takes so long that a key would be missed: so it looks at the line too, once in each turn
MUKEY:  LDA #3              ; (as LISTEN does)
        NOTE
        STA [BACK]
        LDA Y
        STA [R1]
        JMP LATE
; *. If one of the two is a fraction, which is what RND(1) gives, the upper half is the answer: n * f, without what is behind the point
.segment 1                  ; (with the other operators: a way to segment 4 would lose MAR)
.slot APPLY,10,LDA [c]
        LDA [6]
        STA X
        NOTE
        LDA [TYPE]
        CLC
        ADC X               ; 0, or 2 or 4
        JZ MU1
        CLC
        ADC #12
        JZ MU2
        LDA #0
        STA [TYPE]          ; n * f is a whole number. f * f stays a fraction
MU2:    LDA #4
MU1:    JMP MULDIV
.segment 4
.slot MULR,0,LDA [c]
        JMP ISNUM
.slot MULR,4,LDA [c]
        .each n 0 1 2 3
        LDA [L{n}]
        STA T{n}
        .end
        JMP OPER

; A fraction's four digits are in T. They go into the upper half, and that is divided by 10000
.segment 4
FRACT:  NOTE2
        .each n 0 1 2 3
        LDA T{n}
        STA [L{n}]
        .end
        LDA #0
        STA T0
        STA T1
        STA T2
        STA T3
        STA Y
        STA [0]
        LDA #1              ; 2710 in hex
        STA [1]
        LDA #7
        STA [2]
        LDA #2
        STA [3]
        LDA #10
        STA [MRET]
        JMP DV1
.slot MULR,10,LDA [c]
        NOTE
        LDA #2
        STA [TYPE]
        LDA C1
        JZ FRA1
        LDA #13
        JMP ADV
FRA1:   LDA #13             ; (C was an extra 0)
        JMP FETCH

; /
.slot APPLY,15,LDA [c]
        JMP DIVIDE
.any
DIVIDE: .each n 0 1 2 3
        LDA T{n}
        JNZ DI1
        .end
        JMP ERRZ
DI1:    BELOW SL,SH,15,ERROM
        LDA [3]
        STA X
        CLC
        ADC #8
        JNC DI2
        NEG4 [0],[1],[2],[3]
DI2:    LDA T3
        STA Y
        CLC
        ADC #8
        JNC DI3
        NEG4 T0,T1,T2,T3
DI3:    NOTE2
        LDA X               ; the answer is negative if just one of them is
        XOR Y
        STA [SIGN]
        LDA #8
        JMP MULDIV
.segment 4
.slot MULR,8,LDA [c]
        LDA [SIGN]
        JMP SIGNED
.any
SIGNED: CLC                 ; T becomes -T if A is 8 or more
        ADC #8
        JC NEGATE
        JMP OPER

; ---- the functions: 98 and on. T is what is behind them ------------------------------------------------------------------------------------
; RND: a fraction. The next one is the last one * 25173 + 13849, and only its upper bits are of any use, which is what * takes
.slot FUN,8,LDA [c]
        JMP RND
.any
RND:    NOTE3
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
        PUSH
        TSET 6,2,5,5
        LDA #3
        JMP MULDIV
.slot MULR,3,LDA [c]
        JMP RND2
.any
RND2:   NOTE3
        LDA T0              ; + 3619 in hex
        CLC
        ADC #9
        STA T0
        STA [0]
        LDA T1
        ADC #1
        STA T1
        STA [1]
        LDA T2
        ADC #6
        STA T2
        STA [2]
        LDA T3
        ADC #3
        STA T3
        STA [3]
        LDA #2
        JMP SETTYPE
.slot FUN,9,LDA [c]       ; ABS
        LDA T3
        JMP SIGNED
.slot FUN,11,LDA [c]
        JMP CHR
.any
CHR:    LDA T0              ; CHR$: a string of one character
        STA T3
        LDA T1
        STA Y
        TEMP T1
        LDA T3
        STA X
        LDA #0
        STA T0
        LDA #1
        STA T2
        ROW T2,T1,T0
        LDA X
        STA [A2]
        LDA Y
        STA [B2]
        INM
        LDA #0
        STA [A2]
        STA [B2]
        LDA #1
        JMP SETTYPE
.slot FUN,12,LDA [c]
        JMP INKEY
.slot FUN,13,LDA [c]
        JMP LEN
.any
LEN:    ROW T2,T1,T0        ; a string begins at a row that is a multiple of 32. So the last five bits of the row where it ends are its length
        LDA [A2]
        JNZ LN2
        LDA [B2]
        JZ LN3
LN2:    UP T0
        JNC LEN
        UP T1
        JMP LEN
LN3:    LDA T1
        ROR                 ; the fifth bit is in the carry
        LDA #0
        STA T2
        STA T3
        ADC #0
        STA T1
        JMP ISNUM
.slot FUN,14,LDA [c]
        JMP ASC
.any
ASC:    ROW T2,T1,T0
        LDA [A2]
        STA T0
        LDA [B2]
        STA T1
        LDA #0
        STA T2
        STA T3
        JMP ISNUM

; LEFT$(a$,n), MID$(a$,i,n) and a$ + b$. T is the last one, and the others are on S. The string is copied from its first character on, and
; then cut off. For + the other one is copied behind it, and nothing is cut off. C counts the characters that MID$ leaves out first: each
; is copied too, and the next one takes its place. So the end is found, even if it comes before the i-th
.slot FUN,15,LDA [c]
        LDA #0
        JMP LEFT
.slot FUN,10,LDA [c]
        JMP MID
.any
CONCAT: LDA T1              ; where the right one is waits in the place of n
        STA T0
        LDA T2
        STA T1
        LDA #1
LEFT:   STA X               ; A: 1 is for +
        NOTE2
        LDA X
        STA [SIGN]
        LDA T0
        STA [0]
        LDA T1
        STA [1]
        LDA #0
        STA C0
        STA C1
        JMP MID1
MID:    NOTE2               ; n waits
        LDA #0
        STA [SIGN]
        LDA T0
        STA [0]
        LDA T1
        STA [1]
        UNDER
        LDA [0]             ; i - 1
        CLC
        ADC #15
        STA C0
        LDA [1]
        ADC #15
        STA C1
MID1:   UNDER
        LDA [1]             ; (a string begins at a row that ends with 0)
        STA T1
        LDA [2]
        STA T2
        TEMP Y
        LDA #0
        STA X
        STA T0
MID1A:  LDA #1
        STA Z
MID2:   ROW T2,T1,T0        ; from T2, T1, T0 to 1, Y, X
        LDA [A2]
        STA T3
        LDA [B2]
        ROW Z,Y,X           ; (A stays as it is)
        STA [B2]
        LDA T3
        STA [A2]
        JNZ MID3
        LDA [B2]
        JZ MID5
MID3:   UP T0
        JNC MID4
        UP T1
MID4:   LDA C0
        JNZ MID8
        LDA C1
        JNZ MID8
        UP X
        JNC MID2
        UP Y
        ROR
        JC MID2
        JMP ERROM           ; more than 31
MID8:   LDA C0
        CLC
        ADC #15
        STA C0
        LDA C1
        ADC #15
        STA C1
        JMP MID2
MID5:   STA Z               ; (0)
        NOTE2
        LDA [SIGN]
        JZ MID7
        LDA #0              ; now the other one
        STA [SIGN]
        STA T0
        LDA [0]
        STA T1
        LDA [1]
        STA T2
        LDA #15             ; (so that it isn't cut off)
        STA [1]
        JMP MID1A
MID7:   LDA [0]
        STA T0
        LDA [1]
        STA Y
        LDA #1
        STA T2
        ROW5
        LDA [TMP]
        STA T1
        LDA Y
        CLC
        ADC #14
        JC MID6             ; 32 and more: it stays as long as it is
        ADC #2
        CLC
        ADC T1
        STA Y
        ROW T2,Y,T0
        LDA #0
        STA [A2]
        STA [B2]
MID6:   LDA #0
        STA T0
        NOTE
        LDA #1
        STA [TYPE]
        LDA #13
        JMP FETCH           ; (C was needed here)
