; =================================================================================================================================
;  WRITING A VALUE
; =================================================================================================================================
.segment 2
OUTCHAR2: NOTE
        STA [MORE]
        LDA #15
OUTCHAR: NOTE
        STA [BACK]
        LDA #1
        STA [NLF]
        JMP EMIT
; LDA #n, JMP NEWLINE: a CR and an LF. It goes on at .slot NLR,n,LDA [c]. X and Y are lost
.any
NEWLINE: NOTE1
        STA [NLRET]
        CHAR 13,0
        SEND 0
.segment 2
.slot SENT,0,LDA [c]
        CHAR 10,0
        SEND 1
.slot SENT,1,LDA [c]
        NOTE
        LDA #0
        STA [NLF]
        INM
        JMX NLR,[NLRET]

; JMP SHOW: T is written as one would type it. In the end it goes to RETURN. So who wants something shown leaves a row that says what comes then.
; A list is shown one thing after another, and its rest waits in a row
.any
SHOW:   CARRYOF T3
        JC SHNUM
        LDA T3
        JZ SHATOM
        CLC
        ADC #15
        JZ SHPAIR           ; 1
        CLC
        ADC #15
        JZ SHNAME           ; 2
        CLC
        ADC #14
        JZ SHFUN            ; 4
        CLC
        ADC #15
        JZ SHTEXT           ; 5
        JMP RETURN          ; nothing
SHATOM: LDA T1
        JZ SHNIL
        STA Y               ; a built-in is its own character
        COPY T0,X
        PUT 3               ; (that one goes to RETURN)
SHNIL:  CHAR 8,2            ; (
        PUT 4
.segment 2
.slot SENT,4,LDA [c]
        JMP SHCLOSE
.any
SHCLOSE: CHAR 9,2
        PUT 3
SHNAME: TTOU
        LDA #0
        JMP NEXT2
.slot NX2,0,LDA r
        JMP SHN1
.any
SHN1:   TTOU
        LDA #0
        JMP SPELL
.slot SPR,0,LDA [c]
        JMP RETURN
SHTEXT: CHAR 2,2            ; "
        PUT 5
.segment 2
.slot SENT,5,LDA [c]
        JMP SHT1
.any
SHT1:   TTOU
        LDA #1
        JMP SPELL
.slot SPR,1,LDA [c]
        CHAR 2,2
        PUT 3
SPELLT: TTOU
        LDA #0
        JMP SPELL

; LDA #n, JMP SPELL: the letters of the list U go out. It goes on at .slot SPR,n,LDA [c]. Each thing of it is two letters: T0 and T1 the first one, T2
; and T3 the second, with 8 more in T3, which makes it a number
.segment 7
SPELL:  NOTE1
        STA [SPRET]
SP1:    LDA U2
        JZ SP4
        LDA #1
        JMP NEXT2
.slot NX2,1,LDA r
        JMP SP2
.any
SP2:    COPY T0,X
        COPY T1,Y
        PUT 6
.segment 2
.slot SENT,6,LDA [c]
        JMP SP3
.any
SP3:    COPY T2,X
        LDA T3
        CLC
        ADC #8
        STA Y
        JNZ SP5
        LDA X
        JZ SP1              ; an odd number of letters
SP5:    PUT 7
.segment 2
.slot SENT,7,LDA [c]
        JMP SP1
.segment 7
SP4:    NOTE1
        JMX SPR,[SPRET]

; A function shows its arguments and its body
.any
SHFUN:  TTOU
        LDA #2
        JMP NEXT2
.slot NX2,2,LDA r
        JMP SF1
.any
SF1:    FRAME
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        SET [15],SRESTC
        CHAR 8,2
        PUT 8
.segment 2
.slot SENT,8,LDA [c]
        CHAR 12,5
        PUT 9
.slot SENT,9,LDA [c]
        JMP SHREST

; A pair. ' ^ _ @ # ` with one thing behind them stand right before it
.any
SHPAIR: TTOU
        LDA #3
        JMP NEXT2
.slot NX2,3,LDA r
        JMP SH1
.any
SH1:    FRAME
        .each n 0 1 2 3
        KEEP U{n},{n}
        .end
        KEEP T0,4
        KEEP T1,5
        KEEP T2,6
        KEEP T3,8
        SET [15],SRESTC
        LDA T3
        JNZ SHLIST
        LDA T1
        JZ SHLIST           ; ()
        LDA U3
        CLC
        ADC #15
        JNZ SHLIST
        LDA #1
        JMP BEFORE
SHBEF:  LDA #4
        JMP NEXT2
.slot NX2,4,LDA r
        JMP SH2
.any
SH2:    LDA U3
        JNZ SHLIST
        LDA U1              ; (a built-in)
        JNZ SHLIST
        FRAME
        GET 4,X
        GET 5,Y
        PUT 10
.segment 2
.slot SENT,10,LDA [c]
        JMP SHOW
.any
SHLIST: CHAR 8,2
        PUT 11
.segment 2
.slot SENT,11,LDA [c]
        JMP SH3
.any
SH3:    FRAME
        .each a 4,T0 5,T1 6,T2 8,T3
        GET {a}
        .end
        UPSC
        JMP SHOW
; The rest of a list
.slot RET,SRESTC,LDA [c]
        JMP SHREST
.any
SHREST: FRAME
        LDA [3]
        JNZ SR1
        LDA [1]
        JZ SHCLOSE          ; ()
SR1:    CHAR 0,2
        PUT 12
.segment 2
.slot SENT,12,LDA [c]
        JMP SR2
.any
SR2:    FRAME
        LDA [3]
        CLC
        ADC #15
        JNZ SR3
        GET 0,U0
        GET 1,U1
        GET 2,U2
        LDA #5
        JMP NEXT2
.slot NX2,5,LDA r
        JMP SR4
.any
SR4:    FRAME
        .each n 0 1 2 3
        KEEP U{n},{n}
        .end
        UPS
        JMP SHOW
SR3:    CHAR 10,3           ; its second half is no list:  (1 : 2)
        PUT 13
.segment 2
.slot SENT,13,LDA [c]
        CHAR 0,2
        PUT 14
.slot SENT,14,LDA [c]
        JMP SR5
.any
SR5:    FRAME
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        LDA #0
        STA [1]
        STA [3]
        UPS
        JMP SHOW

; Is the built-in in T0 and T1 one of ' ^ _ @ # ` ? A says who asks: 1 is SHOW, and 0 the reader
.any
BEFORE: STA Y
        LDA T1
        CLC
        ADC #14
        JZ BE1
        LDA T0              ; 40 and 60
        JZ BEYES
        LDA T1
        CLC
        ADC #11
        JNZ BENO
        LDA T0              ; 5E and 5F
        CLC
        ADC #2
        JC BEYES
        JMP BENO
BE1:    LDA T0              ; 23 and 27
        CLC
        ADC #9
        JZ BEYES
        CLC
        ADC #4
        JZ BEYES
BENO:   LDA Y
        JNZ SHLIST
        JMP RDNOT
BEYES:  LDA Y
        JNZ SHBEF
        JMP RDBEF

; A number. The digits come out last one first, so each waits in a row. E1 counts them, and E0 tells DIVIDE where to go on
.any
SHNUM:  LDA T3
        CLC
        ADC #4
        JC SHN2             ; 12 and more: below 0
        ADC #4
        STA T3
        JMP SHN3
SHN2:   NEG4 T0,T1,T2,T3
        CHAR 13,2           ; -
        PUT2 0
.segment 2
.slot SENT2,0,LDA [c]
        JMP SHN3
.any
SHN3:   SET E1,0
SHN4:   FRAME
        LDA #10
        STA [0]
        LDA #0
        STA [1]
        STA [2]
        STA [3]
        SET E0,4
        JMP DIVIDE
.slot DVR,4,LDA r
        JMP SHN5
.any
SHN5:   FRAME
        KEEP U0,4
        UPS
        UP E1
        .each n 0 1 2 3
        LDA T{n}
        JNZ SHN4
        .end
SHN6:   DOWNS
        FRAME
        GET 4,X
        SET Y,3
        PUT2 1
.segment 2
.slot SENT2,1,LDA [c]
        JMP SHN7
.any
SHN7:   DOWN E1
        JZ RETURN
        JMP SHN6
