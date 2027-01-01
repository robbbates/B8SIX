; =================================================================================================================================
;  * AND /
; =================================================================================================================================
; Both want four registers more than there are. So I waits on the return stack meanwhile, and IL, IM, IH and X are a number, P.
.segment 4
.macro BORROWI
        PARKI
        STA IL              ; (PARKI leaves a 0 in A)
        STA IM
        STA IH
        STA X
.endm
PISANSWER: LDA IL           ; T = P, and I is I again
        STA T0
        LDA IM
        STA T1
        LDA IH
        STA T2
        LDA X
        STA T3
        ROW Z,RH,RL
        LOADI
        JMP NEXT

; * ( a b -- product ): for each bit of b, from the lowest, a or nothing is added to P, and a doubles. It ends when no bit of b is left
TIMES:  BORROWI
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

; / ( a b -- quotient rest ). Without the signs: a goes out at the top, a bit at a time, into P. Whenever b can be taken from P, a gets a 1
; at the bottom. After 16 bits a is the quotient, and P the rest.
; The signs: the quotient is negative if just one of a and b is, and the rest if a is
DIVIDE: .each n 0 1 2 3
        LDA T{n}
        JNZ DVGOOD
        .end
        JMP ERRZ
DVGOOD: UNDER
        LDA [3]
        STA X
        NOTE1
        LDA X
        STA [SIGNA]
        LDA T3
        STA [SIGNB]
        CLC
        ADC #8
        JNC DVB
        NEG4 T0,T1,T2,T3
DVB:    ROW Z,SH,SL
        LDA X
        CLC
        ADC #8
        JNC DVA
        NEG4 [0],[1],[2],[3]
DVA:    BORROWI
        STA Y               ; 16 turns. But as long as a's top nibble is 0, four of them would only bring out zeros
        ROW Z,SH,SL
DVSKIP: LDA [3]
        JNZ DV1
        LDA [2]
        STA [3]
        LDA [1]
        STA [2]
        LDA [0]
        STA [1]
        LDA #0
        STA [0]
        LDA Y
        CLC
        ADC #4
        STA Y
        JNC DVSKIP
        JMP DVSIGN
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
DVSIGN: NOTE1               ; T is free now: T0 is a's sign, and A will be a's against b's
        LDA [SIGNA]
        STA T0
        LDA [SIGNB]
        XOR T0
        CLC
        ADC #8
        ROW Z,SH,SL
        JNC DVREST
        NEG4 [0],[1],[2],[3]
DVREST: LDA T0
        CLC
        ADC #8
        JNC DVEND
        NEG4 IL,IM,IH,X
DVEND:  UP2 SL,SH,FULLS     ; the quotient stays where a was
        JMP PISANSWER
