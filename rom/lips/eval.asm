; =================================================================================================================================
;  WORKING IT OUT
; =================================================================================================================================
; EVAL: T is an expression, and E the names that are known. RETURN: T is its value, and the last row that waits says what is done with it.
; Everything here is one of the two in the end, and nothing ever calls itself.
.segment 0
.whole
.at 0                       ; reset comes here. The PC and CTL may wake up a cycle apart, so the first two bytes must be NOPs
        NOP
        NOP
        JMP START
.segment 0
EKEY:   LISTEN 1            ; the line is low. Is it a Ctrl-C? See edit.asm. T, U's address, E and S are as before after that
        JMP LATE
RKEY:   LISTEN 0            ; the same, but it goes on at RETURN
        JMP LATE
EVAL:   JRL EKEY
        LDA T3
        CLC
        ADC #15
        JZ LIST             ; 1
        JNC RETURN          ; 0. (Here the carry is on for everything else)
        ADC #14
        JZ LOOK             ; 2
RETURN: JRL RKEY
        DOWNS               ; everything but lists and names stands for itself
        FRAME
        JMX RET,[15]

; A list. T becomes its first thing, and U the rest: NEXT does the same, but here the time counts most
LIST:   ROW T2,T1,T0
        CARRYOF T2
        JC LI1
        .each a 4,U0 5,U1 6,U2 7,U3 0,T0 1,T1 2,T2 3,T3
        GET {a}
        .end
        JMP LI2
LI1:    .each a 12,U0 13,U1 14,U2 15,U3 8,T0 9,T1 10,T2 11,T3
        GET {a}
        .end
LI2:    LDA T3
        JZ OP               ; a built-in
        LDA #FUNCC          ; anything else has to be worked out, and a function should come out
; What is still to do waits in a row, and T is worked out first. A says what happens then. U is what is still to do
PUSHEV: FRAME
        STA [15]
        KEEP U0,0
        KEEP U1,1
        KEEP U2,2
        KEEP U3,6
        KEEP E0,3
        KEEP E1,4
        KEEP E2,5
PUSHED: UPSC
        JMP EVAL

; ---- a name's value ------------------------------------------------------------------------------------------------------------------------
; E is a list of (name : value). Go through it until a pair has this name. T is the name. If it is found, MAR is on its pair and the program goes to low or high,
; after the half of the row that it is in. If not, it goes to none. U and X, Y, T3 are lost
.macro SEARCH low high none
        COPY E0,U0
        COPY E1,U1
        COPY E2,U2
@look:  JZ none             ; (A is U2)
        ROW U2,U1,U0
        CLC
        ADC #8
        JC @upper
        .each a 4,X 5,Y 6,T3 0,U0 1,U1 2,U2     ; the next pair of the list waits in X, Y and T3
        GET {a}
        .end
@pair:  ROW U2,U1,U0
        CLC
        ADC #8
        JC @upper2
        LDA [0]
        XOR T0
        JNZ @no
        LDA [1]
        XOR T1
        JNZ @no
        LDA [2]
        XOR T2
        JZ low
@no:    COPY X,U0
        COPY Y,U1
        COPY T3,U2
        JMP @look
@upper: .each a 12,X 13,Y 14,T3 8,U0 9,U1 10,U2
        GET {a}
        .end
        JMP @pair
@upper2: LDA [8]
        XOR T0
        JNZ @no
        LDA [9]
        XOR T1
        JNZ @no
        LDA [10]
        XOR T2
        JZ high
        JMP @no
.endm
LOOK:   SEARCH LKLOW,LKHIGH,LKNONE
LKNONE: ROW T2,T1,T0        ; the name's own pair has the value that it has outside of functions
        CARRYOF T2
        JC LKN1
        LDA [7]
        CLC
        ADC #10
        JZ LKBAD            ; 6: it has none
LKLOW:  .each a 4,T0 5,T1 6,T2 7,T3
        GET {a}
        .end
        JMP RETURN
LKN1:   LDA [15]
        CLC
        ADC #10
        JZ LKBAD
LKHIGH: .each a 12,T0 13,T1 14,T2 15,T3
        GET {a}
        .end
        JMP RETURN
LKBAD:  LDA #2
        STA T3
        JMP ERRU

; ---- calling a function -----------------------------------------------------------------------------------------------------------------------
; What stood at the beginning of the list has been worked out. MAR is on the row where the arguments wait
.slot RET,FUNCC,LDA [c]
        JMP FUNC
.segment 0
FUNC:   LDA T3
        JZ FUOP
        CLC
        ADC #12
        JNZ ERRF            ; 4 is a function
        LDA [6]
        CLC
        ADC #14
        JC ERRF             ; (a list of arguments that is no list)
        ; Its pair is ((arguments and body) : the names around it). The row becomes one of the kind ARGC
        ROW T2,T1,T0
        CARRYOF T2
        JC FU1
        .each a 4,U0 5,U1 6,U2 0,T0 1,T1 2,T2
        GET {a}
        .end
        JMP FU2
FU1:    .each a 12,U0 13,U1 14,U2 8,T0 9,T1 10,T2
        GET {a}
        .end
FU2:    FRAME
        KEEP U0,9
        KEEP U1,10
        KEEP U2,11
        ROW T2,T1,T0        ; (arguments : body)
        CARRYOF T2
        JC FU3
        .each a 4,U0 5,U1 6,U2 0,T0 1,T1 2,T2
        GET {a}
        .end
        JMP FU4
FU3:    .each a 12,U0 13,U1 14,U2 8,T0 9,T1 10,T2
        GET {a}
        .end
FU4:    FRAME
        .each a T0,6 T1,7 T2,8 U0,12 U1,13 U2,14
        KEEP {a}
        .end
        SET [15],ARGC
        JMP BIND
.segment 1                  ; (beside NEWPAIR)
BKEY:   LISTEN 4
        JMP LATE
; The next argument. MAR is on the row. First the name gets a pair, with () for its value, and that goes in front of the names that the function
; will know. Then the argument is worked out, if there is one, and its value takes the place of the (). So a name that is given nothing is ()
BIND:   JRL BKEY            ; (between this and the next EVAL is the longest time that nobody looks at the line)
        LDA [8]
        JZ BODY
        STA U2
        GET 6,U0
        GET 7,U1
        ROW U2,U1,U0
        CARRYOF U2
        JC BI1
        .each a 0,T0 1,T1 2,T2 3,T3 4,U0 5,U1 6,U2
        GET {a}
        .end
        JMP BI2
BI1:    .each a 8,T0 9,T1 10,T2 11,T3 12,U0 13,U1 14,U2
        GET {a}
        .end
BI2:    FRAME
        KEEP U0,6
        KEEP U1,7
        KEEP U2,8
        LDA #1
        JMP NEWPAIR         ; (name : ())
.slot NPR,1,LDA r
        JMP BI3
BI3:    ROW U2,U1,U0
        CARRYOF U2
        JC BI4
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        LDA #0
        STA [4]
        STA [5]
        STA [6]
        STA [7]
        JMP BI5
BI4:    KEEP T0,8
        KEEP T1,9
        KEEP T2,10
        KEEP T3,11
        LDA #0
        STA [12]
        STA [13]
        STA [14]
        STA [15]
BI5:    COPY U0,T0          ; (that pair : the names so far)
        COPY U1,T1
        COPY U2,T2
        SET T3,1
        LDA #2
        JMP NEWPAIR
.slot NPR,2,LDA r
        JMP BI6
BI6:    FRAME               ; the names so far are at 9-11, and this pair takes their place there
        GET 9,X
        GET 10,Y
        GET 11,T3
        KEEP U0,9
        KEEP U1,10
        KEEP U2,11
        ROW U2,U1,U0
        CARRYOF U2
        JC BI8
        KEEP T0,0
        KEEP T1,1
        KEEP T2,2
        SET [3],1
        KEEP X,4
        KEEP Y,5
        KEEP T3,6
        JZ BI7
        LDA #1
BI7:    STA [7]
        JMP BI10
BI8:    KEEP T0,8
        KEEP T1,9
        KEEP T2,10
        SET [11],1
        KEEP X,12
        KEEP Y,13
        KEEP T3,14
        JZ BI9
        LDA #1
BI9:    STA [15]
BI10:   FRAME
        LDA [2]
        JZ BIND             ; no argument for this name
        STA U2
        GET 0,U0
        GET 1,U1
        GET 3,E0
        GET 4,E1
        GET 5,E2
        ROW U2,U1,U0
        CARRYOF U2
        JC BI11
        .each a 0,T0 1,T1 2,T2 3,T3 4,U0 5,U1 6,U2 7,U3
        GET {a}
        .end
        JMP BI12
BI11:   .each a 8,T0 9,T1 10,T2 11,T3 12,U0 13,U1 14,U2 15,U3
        GET {a}
        .end
BI12:   CLC                 ; (A is U3)
        ADC #14
        JC NXBAD            ; the rest of the arguments is no list
        FRAME
        KEEP U0,0
        KEEP U1,1
        KEEP U2,2
        JMP PUSHED
; The argument has its value. The pair (name : ()) is the first thing of the list at 9-11
.slot RET,ARGC,LDA [c]
        JMP ARG
.segment 1
ARG:    GET 9,U0
        GET 10,U1
        GET 11,U2
        ROW U2,U1,U0
        CARRYOF U2
        JC AR1
        GET 0,U0
        GET 1,U1
        GET 2,U2
        JMP AR2
AR1:    GET 8,U0
        GET 9,U1
        GET 10,U2
AR2:    ROW U2,U1,U0
        CARRYOF U2
        JC AR3
        .each a T0,4 T1,5 T2,6 T3,7
        KEEP {a}
        .end
        JMP AR4
AR3:    .each a T0,12 T1,13 T2,14 T3,15
        KEEP {a}
        .end
AR4:    FRAME
        JMP BIND
; No names are left. The row is free again, and so the last thing that a function does leaves nothing behind that waits for it
BODY:   LDA [2]
        JNZ ERRA
        GET 9,E0
        GET 10,E1
        GET 11,E2
        GET 12,U0
        GET 13,U1
        GET 14,U2
        SET U3,1
        JMP SEQ
FUOP:   LOADUE              ; a name for a built-in. T has it, and U what is behind it
        JMP OP
.segment 0
; ---- a built-in. T is its character, and U what stands behind it ------------------------------------------------------------------------------------
OP:     LDA T1
        CLC
        ADC #14
        JZ OP2
        LDA T1
        JZ ERRF             ; (() 5): that is no function
        JMX OPH,T1          ; 3 to 7
OP2:    JMX OPA,T0
