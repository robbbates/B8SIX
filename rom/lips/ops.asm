; =================================================================================================================================
;  THE BUILT-INS
; =================================================================================================================================
; First those that don't simply work out their arguments. U is what stands behind them. NEXT takes the first thing of U into T, and from () it takes ().
; So an argument that is missing is () everywhere.
.slot OPA,7,LDA r          ; '  quote: the thing itself
        LDA #0
        JMP NEXT
.slot NXR,0,LDA r
        JMP RETURN

; (? test this test this ... otherwise)
.slot OPH,3,LDA r          ; (3A to 3F have a page of their own)
        JMX OPB,T0
.slot OPB,15,LDA r
        JMP IF
IF:     LDA #1
        JMP NEXT
.slot NXR,1,LDA r
        JMP IF1
IF1:    LDA U2
        JZ EVAL             ; nothing behind it: so it is the "otherwise", and nothing has to wait
        LDA #IFC
        JMP PUSHEV
.slot RET,IFC,LDA [c]
        JMP IF2
IF2:    LOADUE
        LDA T3
        JNZ IFYES
        LDA T1
        JNZ IFYES
        LDA #2              ; (): step over what belongs to this test
        JMP NEXT
.slot NXR,2,LDA r
        JMP IF3
IF3:    LDA U2
        JNZ IF
        TNONE
        JMP RETURN
IFYES:  LDA #3
        JMP NEXT
.slot NXR,3,LDA r
        JMP EVAL

; (& this that ...)   and what a function does
.slot OPA,6,LDA r
        JMP SEQ
.slot RET,SEQC,LDA [c]
        JMP SEQ1
SEQ1:   LOADUE
SEQ:    LDA #4
        JMP NEXT
.slot NXR,4,LDA r
        JMP SEQ2
SEQ2:   LDA U2
        JZ EVAL             ; the last one: nothing waits. That is why a loop can go on for ever
        LDA #SEQC
        JMP PUSHEV

; (! name value)
.slot OPA,1,LDA r
        LDA #5
        JMP NEXT
.slot NXR,5,LDA r
        JMP SE1
.any
SE1:    LDA T3
        CLC
        ADC #14
        JNZ ERRV            ; not a name
        FRAME
        KEEP T0,8
        KEEP T1,9
        KEEP T2,10
        LDA #6
        JMP NEXT
.slot NXR,6,LDA r
        JMP SE2
.any
SE2:    LDA #SETC
        JMP PUSHEV
; The value is there. The nearest pair with this name gets it
.slot RET,SETC,LDA [c]
        JMP SE3
.segment 3
SE3:    .each a T0,11 T1,12 T2,13 T3,14
        KEEP {a}
        .end
        .each a 8,T0 9,T1 10,T2 3,E0 4,E1 5,E2
        GET {a}
        .end
        SEARCH SE5,SE5,SE4
SE4:    COPY T0,U0
        COPY T1,U1
        COPY T2,U2
SE5:    FRAME
        .each a 11,T0 12,T1 13,T2 14,T3
        GET {a}
        .end
        ROW U2,U1,U0
        CARRYOF U2
        JC SE6
        .each a T0,4 T1,5 T2,6 T3,7
        KEEP {a}
        .end
        JMP SE7
SE6:    .each a T0,12 T1,13 T2,14 T3,15
        KEEP {a}
        .end
; It gives back the value. Only if that goes straight to the > it is the name: then no names of a function are known, and nothing waits but row 101
SE7:    LDA E2
        JNZ RETURN
        LDA SL              ; is S 102?
        CLC
        ADC #14
        JNZ RETURN
        LDA SM
        JNZ RETURN
        LDA SH
        CLC
        ADC #15
        JNZ RETURN
        FRAME
        .each a 8,T0 9,T1 10,T2
        GET {a}
        .end
        SET T3,2
        JMP RETURN

; (\ (names) this that ...): a function. It is a pair: what is behind the \, and the names that are known here
.slot OPH,5,LDA r
        JMP OP5
.any
OP5:    LDA T0
        CLC
        ADC #1
        JZ CDRFN            ; 5F _
        CLC
        ADC #1
        JZ CARFN            ; 5E ^
        FRAME               ; 5C
        KEEP U0,8
        KEEP U1,9
        KEEP U2,10
        JZ ERRL             ; nothing behind it
        LDA #0              ; (the collector will look at this row, and has to find nothing in it)
        STA [2]
        STA [5]
        STA [15]
        LDA #7
        JMP NEXT
.slot NXR,7,LDA r
        JMP LA1
.any
LA1:    LDA T3              ; the names are a list, and so is the rest
        CLC
        ADC #14
        JC ERRL
        LDA U3
        CLC
        ADC #14
        JC ERRL
        FRAME
        .each a 8,T0 9,T1 10,T2
        GET {a}
        .end
        JZ LA2
        LDA #1
LA2:    STA T3
        COPY E0,U0
        COPY E1,U1
        COPY E2,U2
        JZ LA3
        LDA #1
LA3:    STA U3
        LDA #0
        JMP CONS
.slot COR,0,LDA [c]
        JMP LA4
.any
LA4:    SET T3,4
        JMP RETURN

; (. a b c) prints them, and (.) begins a new line. It gives back nothing, and so a > doesn't show a value
.slot OPA,14,LDA r
        JMP DOT
.any
DOT:    LDA U2
        JZ DONL
DO1:    LDA #8
        JMP NEXT
.slot NXR,8,LDA r
        JMP DO2
.any
DO2:    LDA #PRINTC
        JMP PUSHEV
.slot RET,PRINTC,LDA [c]
        JMP DO3
.any
DO3:    FRAME               ; the row stays. It gets another number
        SET [7],0
        SET [15],METAC
        UPS
        LDA T3
        CLC
        ADC #11
        JZ SPELLT           ; a text is printed without its quotes
        JMP SHOW
.slot MET,0,LDA [c]
        JMP DO4
.any
DO4:    FRAME
        LOADUE
        LDA U2
        JNZ DO1
DOEND:  TNONE
        SET T3,6
        JMP KEYCHECK
DONL:   LDA #0
        JMP NEWLINE
.slot NLR,0,LDA [c]
        JMP DOEND
; Who prints all the time never looks at the line for himself. But a key that came in meanwhile is known
.any
KEYCHECK: NOTE
        LDA [KEYED]
        JZ RETURN
        LDA [KY]
        JNZ RETURN
        LDA [KX]
        CLC
        ADC #13
        JNZ RETURN
        JMP STOP

; ---- one argument. A is the number of the built-in from here on: that is where OPS goes, when the argument is there ---------------------------------
.segment 0
CARFN:  LDA #0
        JMP UNARY
CDRFN:  LDA #1
        JMP UNARY
.slot OPH,4,LDA r          ; @
        LDA #2
        JMP UNARY
.slot OPA,3,LDA r          ; #
        LDA #3
        JMP UNARY
.slot OPH,6,LDA r          ; `
        LDA #4
        JMP UNARY
.slot OPA,12,LDA r         ; ,
        LDA #6
        JMP UNARY
UNARY:  FRAME
        STA [7]
        LDA #9
        JMP NEXT
.slot NXR,9,LDA r
        LDA #ONEC
        JMP PUSHEV
.slot RET,ONEC,LDA [c]
        JMX OPS,[7]

; ---- two arguments -----------------------------------------------------------------------------------------------------------------------------------
.slot OPB,10,LDA r         ; :
        LDA #7
        JMP BINARY
.slot OPB,13,LDA r         ; =
        LDA #8
        JMP BINARY
.slot OPB,12,LDA r         ; <
        LDA #9
        JMP BINARY
.slot OPA,13,LDA r         ; -
        LDA #10
        JMP BINARY
.slot OPA,11,LDA r         ; +
        LDA #11
        JMP BINARY
.slot OPA,10,LDA r         ; *
        LDA #12
        JMP BINARY
.slot OPA,15,LDA r         ; /
        LDA #13
        JMP BINARY
.slot OPA,5,LDA r          ; %
        LDA U2
        JZ RND              ; (%)
        LDA #14
        JMP BINARY
BINARY: FRAME
        STA [7]
        LDA #10
        JMP NEXT
.slot NXR,10,LDA r
        JMP BN1
BN1:    LDA U2
        JZ BN3
BN2:    LDA #LEFTC
        JMP PUSHEV
BN3:    FRAME               ; only one. For a - that is another built-in: 5
        LDA [7]
        CLC
        ADC #6
        JNZ BN2
        SET [7],5
        LDA #ONEC
        JMP PUSHEV
; The first one is there. Its value takes the place of the addresses in the row, and column 7 stays
.slot RET,LEFTC,LDA [c]
        JMP LEFT
LEFT:   LOADUE
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        SET [15],RIGHTC
        UPS
        LDA #11
        JMP NEXT
.slot NXR,11,LDA r
        JMP EVAL
.slot RET,RIGHTC,LDA [c]
        JMX OPS,[7]

; ---- the work itself. T is the only argument, or the second one. The first one is in columns 0-3 of MAR's row -----------------------------------------
.slot OPS,0,LDA [c]
        JMP CAR
.any
CAR:    LDA T3
        CLC
        ADC #15
        JNZ ERRL
        ROW T2,T1,T0
        CARRYOF T2
        JC CAR1
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        JMP RETURN
CAR1:   .each a 8,T0 9,T1 10,T2 11,T3
        GET {a}
        .end
        JMP RETURN
.slot OPS,1,LDA [c]
        JMP CDR
.any
CDR:    LDA T3
        CLC
        ADC #15
        JNZ ERRL
        ROW T2,T1,T0
        CARRYOF T2
        JC CDR1
        .each a 4,T0 5,T1 6,T2 7,T3
        GET {a}
        .end
        JMP RETURN
CDR1:   .each a 12,T0 13,T1 14,T2 15,T3
        GET {a}
        .end
        JMP RETURN
.segment 0
.slot OPS,2,LDA [c]        ; @ is it no pair?
        LDA T3
        CLC
        ADC #15
        JZ NO
        JMP YES
.slot OPS,3,LDA [c]        ; # is it a number?
        CARRYOF T3
        JC YES
        JMP NO
.slot OPS,8,LDA [c]
        JMP EQ
EQ:     .each n 0 1 2 3
        LDA [{n}]
        XOR T{n}
        JNZ NO
        .end
YES:    LDA #0              ; 1, a number
        STA T1
        STA T2
        LDA #1
        STA T0
        LDA #8
        STA T3
        JMP RETURN
NO:     TNONE
        JMP RETURN
.slot OPS,4,LDA [c]        ; ` work out what came out, as if it stood outside of all functions
        LDA #0
        STA E2
        JMP EVAL
.slot OPS,6,LDA [c]        ; , one character. 10 is a new line: a terminal wants two characters for it
        JMP COMMA
.any
COMMA:  CARRYOF T3
        JNC ERRN
        LDA T0
        STA X
        CLC
        ADC #6
        JNZ CM1
        LDA T1
        JZ CMNL
CM1:    COPY T1,Y
        PUT 3
.segment 2
.slot SENT,3,LDA [c]
        JMP RETURN
CMNL:   LDA #1
        JMP NEWLINE
.slot NLR,1,LDA [c]
        JMP RETURN
.slot OPS,7,LDA [c]        ; : a pair
        JMP PAIR
.any
PAIR:   FRAME
        TTOU
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        LDA #1
        JMP CONS
.slot COR,1,LDA [c]
        JMP RETURN

; Numbers. Both have the top bit on. What comes out is right but for that bit, and TAG sets it
.macro NUMBERS              ; are both numbers? If not, say which
        CARRYOF T3
        JNC ERRN
        LDA [3]
        CLC
        ADC #8
        JNC ERRN1
.endm
.slot OPS,11,LDA [c]
        JMP ADD
.segment 2
ADD:    NUMBERS
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC T{n}
        STA T{n}
        .end
TAG:    CLC                 ; (A is T3)
        ADC #8
        JC RETURN           ; it is on
        STA T3
        JMP RETURN
ERRN1:  .each n 0 1 2 3
        GET {n},T{n}
        .end
        JMP ERRN
.slot OPS,10,LDA [c]
        JMP SUB
SUB:    NUMBERS
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        STA T{n}
        .end
        JMP TAG
.slot OPS,5,LDA [c]
        JMP NEG
NEG:    CARRYOF T3
        JNC ERRN
        NEG4 T0,T1,T2,T3
        JMP TAG             ; (A is T3)
; Less: take the second from the first, and see if it has to borrow. The fourth bit of 15 is the sign. With 4 more the top nibble of a number below 0
; is 0 to 3, and that of the others is 12 to 15. So the order is right
.slot OPS,9,LDA [c]
        JMP LESS
LESS:   NUMBERS
        LDA [3]
        CLC
        ADC #4
        STA X
        LDA T3
        CLC
        ADC #4
        STA T3
        CLC
        .each n 0 1 2
        LDA [{n}]
        SBC T{n}
        .end
        LDA X
        SBC T3
        JC YES
        JMP NO
.slot OPS,12,LDA [c]
        JMP MUL
.slot OPS,13,LDA [c]
        JMP DIV
.slot OPS,14,LDA [c]
        JMP MOD

; ---- keys ------------------------------------------------------------------------------------------------------------------------------------------------
.slot OPA,4,LDA r          ; ($) waits for a key, and gives back its code
        JMP KEYFN
.any
KEYFN:  LDA #3
        JMP WAITKEY
KEYGOT: LDA Y               ; (from edit.asm. X and Y are the key)
        CLC
        ADC #8
        JC KEYFN            ; 80 and more: it was half over when we began to look
        COPY X,T0
        COPY Y,T1
        JNZ KG1
        LDA T0
        CLC
        ADC #13
        JZ STOP             ; Ctrl-C
KG1:    SET T2,0
        SET T3,8
        JMP RETURN
.slot OPH,7,LDA r          ; (~) reads a line, and gives back the first thing in it, not worked out
        JMP READFN
.any
READFN: LDA #2
        JMP READLINE
.slot TOR,2,LDA [c]
        JMP RF1
.any
RF1:    TTOU
        LDA U2
        JZ RETURN           ; an empty line is ()
        LDA #12
        JMP NEXT
.slot NXR,12,LDA r
        JMP RETURN
