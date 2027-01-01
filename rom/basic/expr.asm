; =================================================================================================================================
;  AN EXPRESSION
; =================================================================================================================================
; LDA #n, JMP EVAL: what begins at C is worked out, and T is its value. C is the first character that doesn't belong to it. Then it goes
; on at .slot EVR,n,LDA [c]. EVALNEXT begins behind C.
;
; How: an operator has to wait until what is on its right is known, and that may have a stronger operator in it. So R is a list of
; operators that wait, and S one of the numbers on their left. A row of R:
;     4  how strong it is: 2 OR   3 AND   5 < = >   6 + -   7 * /   8 a - in front   9 a function.  And 0 is a bracket, or a caller
;     5  which one: the pages APPLY and FUN have them. For strength 0: 0 is a bracket, and 1 somebody who has called EVAL
;     6  the TYPE of what is on the left. Or where the caller wants it to go on
;     7  for < = >: 1, 2 and 4, added up
; When an operator comes, all that wait and are at least as strong are done first. What is no operator has strength 0, so it does them
; all, down to the bracket or the caller.
.segment 1
EVALNEXT: STA X
        LDA #9
        STA Y
        JMP EV1
EVAL:   STA X
        LDA #10
        STA Y
EV1:    ROW Z,RH,RL
        LDA X
        STA [6]
        LDA #0
        STA [4]
        LDA #1
        STA [5]
PUSHR:  UP2 RL,RH,ERROM     ; Y says what then: 9 is the next character, and a value. 10 is a value
        LDA Y
        CLC
        ADC #6
        JZ VALUE
        LDA Y
        JMP ADV
.slot ADVR,9,LDA r
        JMP VALUE

; A value begins at C
.any
VALUE:  LDA C1
        CLC
        ADC #13
        JZ DIGIT
        CLC
        ADC #15
        JZ VAR              ; 4
        CLC
        ADC #15
        JZ VAR              ; 5
        CLC
        ADC #12
        JZ FUNC             ; 9
        CLC
        ADC #15
        JZ FUNCMID          ; A
        CLC
        ADC #8
        JNZ ERRSN
        LDA C0              ; 2
        JZ VPLUS            ; a space: there can be one in what INPUT gets
        CLC
        ADC #14
        JZ STRLIT           ; "
        CLC
        ADC #10
        JZ BRACKET          ; (
        CLC
        ADC #13
        JZ VPLUS            ; +
        CLC
        ADC #14
        JZ VMINUS           ; -
        CLC
        ADC #15
        JNZ ERRSN
        STA C0              ; . begins a fraction of up to four digits: N / 10000
        NOTE2
        LDA #12
        JMP DIGIT1
VMINUS: LDA #7
        STA X
        LDA #8
        JMP UNARY
VPLUS:  LDA #9
        JMP ADV
BRACKET: LDA #0
        STA X
        JMP UNARY
FUNC:   LDA C0              ; 98 to 9F. (What is below that can't begin a value)
        STA X
        CLC
        ADC #8
        JNC ERRSN
        CLC
        ADC #14
        JZ VPLUS            ; 9A, INT: there is nothing behind the point anyway
FUNC9:  LDA #9
UNARY:  STA Y               ; operator X, of strength A, with nothing on its left
        ROW Z,RH,RL
        LDA Y
        STA [4]
        LDA X
        STA [5]
        LDA #9
        STA Y
        JMP PUSHR

FUNCMID: LDA #10             ; A3, MID$, has INT's place among the functions
        STA X
        JMP FUNC9

; A whole number. T = T * 10 + C, and that is T added up ten times
DIGIT:  LDA C0
        CLC
        ADC #6
        JC ERRSN            ; 3A to 3F: : ; < = > ?
        NOTE2
        LDA #0
DIGIT1: STA [SIGN]
        LDA C0
        STA T0
        LDA #0
        STA T1
        STA T2
        STA T3
        LDA #10
        JMP ADV
DG1:    ROW Z,SH,SL
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        LDA C0
        STA T0
        LDA #0
        STA T1
        STA T2
        STA T3
        LDA #6
        STA X
DG2:    CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC [{n}]
        STA T{n}
        .end
        UP X
        JNC DG2
        NOTE2
        LDA [SIGN]
        JZ DG5
        CLC
        ADC #1
        STA [SIGN]
        JC FRACT            ; that was the fourth digit
        LDA C1
        JZ DG1              ; (an extra 0)
DG5:    LDA #10
        JMP ADV
.slot ADVR,10,LDA r
        JMP DG3
.any
DG3:    LDA C1
        CLC
        ADC #13
        JNZ DG4
        LDA C0
        CLC
        ADC #6
        JNC DG1
DG4:    NOTE2
        LDA [SIGN]
        JZ ISNUM
        LDA #0              ; .5 is .5000
        STA C0
        STA C1
        JMP DG1
ISNUM:  LDA #0
        JMP SETTYPE
.any
SETTYPE: STA X
        NOTE
        LDA X
        STA [TYPE]
        JMP OPER

VAR:    LDA #4
        JMP NAME
.slot LVR,4,LDA [c]
        JMP VAR1
.any
VAR1:   DOWNR
        ROW T2,T1,T0        ; what the variable has
        LDA [0]
        STA T0
        LDA [1]
        STA T1
        LDA [2]
        STA T2
        LDA [3]
        STA T3
        NOTE
        LDA [TYPE]
        JZ OPER
        LDA T0              ; a string: 0 and 3 are T1 and T2
        STA T1
        LDA T3
        STA T2
        LDA #0
        STA T0
        STA T3
        JMP OPER

; A text in quotes. It is copied to where strings are made
STRLIT: LDA #2
        STA Y
        LDA #11
        JMP ADV
.slot ADVR,11,LDA r
        JMP TAKETEXT
.any
TAKETEXT: TEMP T1
        LDA #0
        STA T0
        LDA #1
        STA T2
        JMP TT1             ; up to a character 2Y, or the end. INPUT does this too
TT1:    LDA C1
        JZ TT3
        CLC
        ADC #14
        JNZ TT2
        LDA C0
        XOR Y
        JZ TT3
TT2:    ROW T2,T1,T0
        LDA C0
        STA [A2]
        LDA C1
        STA [B2]
        LDA #12
        JMP ADV
.slot ADVR,12,LDA r
        JMP TT4
TT4:    UP T0
        JNC TT1
        UP T1
        ROR
        JC TT1
        LDA #15             ; 31 are enough. The last place is used again and again
        STA T0
        DOWN T1
        JMP TT1
TT3:    ROW T2,T1,T0
        LDA #0
        STA [A2]
        STA [B2]
        STA T0
        ROW5
        LDA [TMP]
        STA T1
        NOTE
        LDA #1
        STA [TYPE]
        LDA Y
        CLC
        ADC #4
        JZ INTEXT           ; it was a comma: INPUT
        LDA C1
        JZ OPER             ; (the line ended, and there was no quote)
        LDA #13
        JMP ADV
.slot ADVR,13,LDA r
        JMP OPER

; ---- behind a value: which operator comes? Y is how strong it is, and X which one ------------------------------------------------------
.segment 1
OPER:   JRL OPKEY           ; (a statement can take long, and a key doesn't wait: so this is one more place to look for Ctrl-C)
OPER1:  LDA #0
        STA Y
        LDA C1
        CLC
        ADC #14
        JZ OP2
        CLC
        ADC #15
        JZ OP3
        CLC
        ADC #10
        JNZ REDUCE
        LDA C0              ; 94 AND, 95 OR
        CLC
        ADC #12
        JZ OPAO
        CLC
        ADC #15
        JNZ REDUCE
OPAO:   LDA #7
        CLC
        SBC C0              ; 3 or 2
        JMP OPY
OP2:    LDA C0              ; 2A * 2B + 2D - 2F /
        CLC
        ADC #6
        JNC REDUCE
        JZ OPSTRONG
        CLC
        ADC #15
        JZ OPWEAK
        CLC
        ADC #14
        JZ OPWEAK
        CLC
        ADC #14
        JNZ REDUCE
OPSTRONG: LDA #7
        JMP OPY
OPWEAK: LDA #6
OPY:    STA Y
        LDA C0              ; (the low nibble of what it is written with is its number too)
        JMP OPX
OP3:    LDA C0              ; 3C < 3D = 3E >
        CLC
        ADC #6
        JNC ERRSN           ; a digit: a fraction had more than four, or there is something missing
        CLC
        ADC #14
        JNC REDUCE
        CLC
        ADC #13
        JC REDUCE           ; ?
        LDA #5
        STA Y
        LDA #2
OPX:    STA X
REDUCE: DOWNR
        LDA [4]
        CLC
        SBC Y
        JC WAITS            ; what waits is weaker, so the new one waits too
        LDA [4]
        JZ BOTTOM
        CLC
        ADC #7
        JZ REDFUN
        JMX APPLY,[5]
REDFUN: JMX FUN,[5]
OPKEY:  LDA #4              ; (as LISTEN does)
        NOTE
        STA [BACK]
        JMP LATE
BOTTOM: LDA [5]
        JNZ CALLER
        IS 14,7,COMMA       ; )
        LDA #13
        JMP ADV
COMMA:  IS 14,4,ERRSN       ; LEFT$ and MID$ have more than one thing in their bracket. So the bracket stays, and the first one waits
        PUSH
        JMP WA1
CALLER: JMX EVR,[6]
WAITS:  UP2 RL,RH,ERROM
        PUSH
        NOTE
        LDA [TYPE]
        STA T0
        ROW Z,RH,RL
        LDA T0
        STA [6]
        LDA X
        STA [5]
        LDA Y
        STA [4]
        CLC
        ADC #11
        JNZ WA1
        STA Y               ; < = >: there may be two
REL1:   LDA C0
        CLC
        ADC #5              ; 1, 2 or 3
        CLC
        ADC #13
        JNC REL2            ; 1 and 2 stay
        ADC #0              ; 3 becomes 4. (A is 0, and the carry is on)
REL2:   ADC #3
        CLC
        ADC Y
        STA Y
        LDA #14
        JMP ADV
.slot ADVR,14,LDA r
        LDA C1
        CLC
        ADC #13
        JNZ REL3
        LDA C0
        CLC
        ADC #4
        JNC REL3
        JMP REL1
.segment 1
REL3:   ROW Z,RH,RL
        LDA Y
        STA [7]
        LDA #10
        STA Y
        JMP PUSHR
WA1:    LDA #9
        STA Y
        JMP PUSHR

; ---- the operators ---------------------------------------------------------------------------------------------------------------------------
; The left one is the last on S, and T is the right one. MAR is on the operator's row of R
.slot APPLY,5,LDA [c]
        UNDER
        .each n 0 1 2 3
        LDA [{n}]
        AND T{n}
        STA X
        LDA [{n}]
        XOR T{n}            ; (that clears the carry)
        ADC X
        STA T{n}
        .end
        JMP OPER
.slot APPLY,4,LDA [c]
        UNDER
        .each n 0 1 2 3
        LDA [{n}]
        AND T{n}
        STA T{n}
        .end
        JMP OPER
.macro TYPES odd             ; X is the left one's type. Go to odd, with both added up in A, if they are not two whole numbers
        LDA [6]
        STA X
        NOTE
        LDA [TYPE]
        CLC
        ADC X
        JNZ odd
.endm
.slot APPLY,11,LDA [c]
        TYPES PLODD
PLUS1:    UNDER
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC T{n}
        STA T{n}
        .end
        JNC OPER
CARRY:  NOTE                ; two fractions that are 1 or more together, or less than 0, are none
        LDA [TYPE]
        JZ OPER
        JMP ERRTM
.slot APPLY,13,LDA [c]
        TYPES MIODD
MINUS1:    UNDER
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        STA T{n}
        .end
        JC CARRY
        JMP OPER
; A whole number and a fraction: the answer is a whole number, without what is behind the point
.segment 1
PLODD:  ROR                 ; 1 and 3: a string, and no string
        JC ERRTM
        CLC
        ADC #14
        JZ PLUS1              ; two fractions
        LDA X
        JZ PLRIGHT
        CLC
        ADC #15
        JZ CONCAT
        UNDER               ; .5 + n is n
        JMP ISNUM
PLRIGHT: STA [TYPE]         ; n + .5 is n
        STA T0
        STA T1
        STA T2
        STA T3
        JMP PLUS1
.segment 1
MIODD:  ROR
        JC ERRTM
        CLC
        ADC #14
        JZ MINUS1
        LDA X
        JNZ ERRTM
        STA [TYPE]          ; n - .5 is n - 1
        STA T1
        STA T2
        STA T3
        LDA #1
        STA T0
        JMP MINUS1
.slot APPLY,7,LDA [c]
NEGATE: NEG4 T0,T1,T2,T3
        JMP OPER
.slot APPLY,2,LDA [c]
        LDA [6]
        STA X
        NOTE
        LDA [TYPE]
        XOR X
        JNZ ERRTM
        LDA X
        CLC
        ADC #15
        JZ STRCOMP
        JMP COMPARE
.any
COMPARE: UNDER
        .each n 0 1 2 3
        LDA [{n}]
        XOR T{n}
        JNZ UNEQUAL
        .end
EQUAL:  LDA #2
        JMP TRUTH
UNEQUAL: LDA X              ; (fractions have no sign)
        JNZ UNEQ1
        LDA T3              ; with the top bits turned over, a borrow tells which is less
        CLC
        ADC #8
        STA T3
        LDA [3]
        CLC
        ADC #8
        STA [3]
UNEQ1:  CLC
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        .end
LESSER: JC LESS1
        LDA #4
        JMP TRUTH
LESS1:  LDA #1
TRUTH:  STA X               ; 1 less, 2 equal, 4 greater. Is that one of those that were asked for?
        ROW Z,RH,RL         ; (the operator's row is still there)
        LDA [7]
        AND X
        JZ TR1
        LDA #15
TR1:    STA T0
        STA T1
        STA T2
        STA T3
        JMP ISNUM
; Two strings. The left one is at Z, X, and the right one at T2, T1. T0 is the place in both
.any
STRCOMP: UNDER
        LDA [1]
        STA X
        LDA [2]
        STA Z
SC1:    ROW T2,T1,T0
        LDA [A2]
        STA Y
        LDA [B2]
        STA T3
        ROW Z,X,T0
        LDA [A2]
        XOR Y
        JNZ SC2
        LDA [B2]
        XOR T3
        JNZ SC2
        LDA Y
        JNZ SC3
        LDA T3
        JNZ SC3
        STA Z               ; both end here
        JMP EQUAL
SC3:    UP T0
        JNC SC1
        UP T1
        UP X
        JMP SC1
SC2:    CLC
        LDA [A2]
        SBC Y
        LDA [B2]
        SBC T3
        LDA #0
        STA Z
        JMP LESSER
