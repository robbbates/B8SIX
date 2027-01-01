; =================================================================================================================================
;  * / % AND (%)
; =================================================================================================================================
; Times: T and columns 0-3 of row S, 16 bits. For each bit that falls out of T at the bottom, the other number is added to U, and that one is doubled in
; each turn. It is over when T is 0: so a small number in T is quick. What is more than 16 bits is lost, and so it doesn't matter that numbers below 0 look
; like big ones. E0 says where it goes on, at .slot DVR,n,LDA r, with the product in T
.segment 5
TIMES:  LDA #0
        STA U0
        STA U1
        STA U2
        STA U3
        FRAME
ML1:    CLC
        .each r T3 T2 T1 T0
        LDA {r}
        ROR
        STA {r}
        .end
        JNC ML2
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC U{n}
        STA U{n}
        .end
ML2:    CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC [{n}]
        STA [{n}]
        .end
        .each n 0 1 2 3
        LDA T{n}
        JNZ ML1
        .end
        UTOT
        JMX DVR,E0
; Divided: T by columns 0-3 of row S, both not below 0. T goes out at the top, a bit at a time, into U. Whenever the other number can be taken from
; U, T gets a 1 at the bottom. So T becomes the answer, and U what is left over
DIVIDE: LDA #0
        STA U0
        STA U1
        STA U2
        STA U3
        STA Y
        FRAME
DV0:    LDA T3              ; four turns at once, as long as T begins with four 0s
        JNZ DV1
        COPY T2,T3
        COPY T1,T2
        COPY T0,T1
        SET T0,0
        LDA Y
        CLC
        ADC #4
        STA Y
        JNC DV0
        JMX DVR,E0          ; (T was 0)
DV1:    CLC
        .each r T0 T1 T2 T3 U0 U1 U2 U3
        LDA {r}
        ADC {r}
        STA {r}
        .end
        CLC
        .each n 0 1 2 3
        LDA U{n}
        SBC [{n}]
        .end
        JC DV2
        .each n 0 1 2 3
        LDA U{n}
        SBC [{n}]
        STA U{n}
        .end
        UP T0
DV2:    UP Y
        JNC DV1
        JMX DVR,E0

.any
MUL:    FRAME
        NUMBERS
        SET E0,0
        LDA T3              ; (its top bit is no part of the number, and would cost turns)
        CLC
        ADC #8
        STA T3
        JMP TIMES
.slot DVR,0,LDA r
        LDA T3
        JMP TAG
; A number without its sign: it was 8000 and more, so 8 and 4, the sign, make a carry. Below 0, 0 - n in 16 bits is just what is wanted. And from the
; others the top bit has to go
.macro ABS a b c d sign
        SET sign,0
        LDA d
        CLC
        ADC #4
        JC @neg
        ADC #4
        STA d
        JMP @done
@neg:   NEG4 a,b,c,d
        SET sign,1
@done:
.endm
DIV:    SET E0,1
        JMP DI1
MOD:    SET E0,2
DI1:    FRAME
        NUMBERS
        TTOU                ; the two change places
        .each n 0 1 2 3
        GET {n},T{n}
        KEEP U{n},{n}
        .end
        ABS T0,T1,T2,T3,E1
        ABS [0],[1],[2],[3],E2
        .each n 0 1 2 3
        LDA [{n}]
        JNZ DIVIDE
        .end
        JMP ERRZ
.slot DVR,1,LDA r
        LDA E1              ; the answer is below 0 if just one of them is
        XOR E2
        JMP SIGNED
.slot DVR,2,LDA r
        UTOT                ; what is left over has the sign of the first one
        LDA E1
SIGNED: JZ SI1
        NEG4 T0,T1,T2,T3
SI1:    LDA T3
        JMP TAG

; (%): the next number is the last one * 25173 + 13849, in 16 bits. The upper bits of that are the good ones, for the lowest one only goes on and off.
; So what is given back has its nibbles the other way round: 0 to 16383
.any
RND:    NOTE3
        GET 6,T0
        GET 7,T1
        GET 8,T2
        GET 9,T3
        FRAME
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        TSET 6,2,5,5
        SET E0,3
        JMP TIMES
.slot DVR,3,LDA r
        JMP RN1
.any
RN1:    NOTE3
        LDA T0              ; + 3619 in hex
        CLC
        ADC #9
        STA [6]
        STA Y
        LDA T1
        ADC #1
        STA [7]
        STA X
        LDA T2
        ADC #6
        STA [8]
        STA T1
        LDA T3
        ADC #3
        STA [9]
        STA T0
        COPY X,T2
        LDA #3
        AND Y
        CLC
        ADC #8
        STA T3
        JMP RETURN
