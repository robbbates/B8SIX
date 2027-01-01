; =================================================================================================================================
;  AFTER A RESET, THE >, AND THE ERRORS
; =================================================================================================================================
; RESET keeps what was made. How can it know that there is something, and not just what RAM has when the power comes on? By four nibbles in row 003: 5A3C
.any
START:  LDA #0
        STA Z
        NOTE
        STA [KEYED]
        SET [NLF],1
        NOTE3
        LDA [10]
        CLC
        ADC #11
        JNZ FRESH
        LDA [11]
        CLC
        ADC #6
        JNZ FRESH
        LDA [12]
        CLC
        ADC #13
        JNZ FRESH
        LDA [13]
        CLC
        ADC #4
        JZ KEPT
FRESH:  SET [10],5
        SET [11],10
        SET [12],3
        SET [13],12
        LDA #1
        STA U1
        ROW Z,U1,Z          ; no last line for Ctrl-E
        LDA #0
        STA [4]
        STA [5]
        LDA #0
        JMP NEW
KEPT:   NOTE1               ; it may have been in the middle of anything: so the collector has to begin again
        LDA #0
        STA [P0]
        STA [P1]
        SET [P2],3
        JMP PROMPT
; Everything is forgotten. A: 0 is for the prompt, 1 reads what Ctrl-R has brought, and 2 is an error
NEW:    STA T0
        LDA #0
        STA U0
NEW1:   ROW Z,Z,U0          ; no names
        LDA #0
        STA [5]
        UP U0
        JNC NEW1
        SET SL,0
        SET SM,0
        SET SH,1
        FRAME
        LDA #0              ; no program
        STA [2]
        STA [5]
        STA [15]
        LDA T0
        JZ KEPT
        NOTE1
        LDA #0
        STA [P0]
        STA [P1]
        SET [P2],3
        LDA T0
        CLC
        ADC #15
        JNZ ERRM
        NOTE2
        LDA #0
        STA [SRCC]
        STA [SRC0]
        STA [SRC1]
        STA [STEP]
        STA [DEP0]
        STA [DEP1]
        SET [SRC2],3
        SET [PASTE],1
        SET SL,1
        FRAME
        SET [7],1
        LDA #TOPC
        JMP RPUSH
READEND: LDA #1
        JMP NEW
NEWTOO: LDA #2
        JMP NEW
.slot TOR,1,LDA [c]        ; all of it is read. The list waits for Ctrl-G
        JMP PR1
.any
PR1:    SET SL,0
        FRAME
        KEEP T0,0
        KEEP T1,1
        KEEP T2,2
; Ready for the next line
PROMPT: SET SL,1
        SET SM,0
        SET SH,1
        NOTE
        LDA [NLF]
        JZ PR2
        LDA #7
        JMP NEWLINE
.slot NLR,7,LDA [c]
        JMP PR2
.any
PR2:    CHAR 14,3           ; >
        PUT2 5
.segment 2
.slot SENT2,5,LDA [c]
        LDA #0
        JMP READLINE
; The line is read. Each thing in it is worked out, and its value is shown
.slot TOR,0,LDA [c]
        TTOU
        LDA #1
        JMP EACH
.any
EACH:   FRAME               ; U is a list, and A says what is done with a value: 1 shows it, and 2 is a program
        STA [7]
        LDA U2
        JZ PROMPT
        LDA #0
        STA E0
        STA E1
        STA E2
        LDA #13
        JMP NEXT
.slot NXR,13,LDA r
        LDA #METAC
        JMP PUSHEV
.slot RET,METAC,LDA [c]
        JMP META
.segment 7
META:   FRAME
        JMX MET,[7]
.slot MET,1,LDA [c]
        JMP EA3
.any
EA3:    LDA T3
        CLC
        ADC #10
        JZ EA5              ; nothing
        FRAME
        SET [7],3
        UPS
        NOTE
        LDA [NLF]
        JZ SHOW
        LDA #8
        JMP NEWLINE
.slot NLR,8,LDA [c]
        JMP SHOW
.slot MET,3,LDA [c]
        LDA #9
        JMP NEWLINE
.slot NLR,9,LDA [c]
        JMP EA5
.any
EA5:    FRAME
        LOADUE
        LDA #1
        JMP EACH
.slot MET,2,LDA [c]
        JMP EA6
.any
EA6:    FRAME
        LOADUE
        LDA #2
        JMP EACH
; Ctrl-G
EDGO:   LDA #10
        JMP NEWLINE
.slot NLR,10,LDA [c]
        JMP GO1
.any
GO1:    SET SL,0
        SET SM,0
        SET SH,1
        FRAME
        GET 0,U0
        GET 1,U1
        GET 2,U2
        LDA #1
        STA U3
        STA SL
        LDA #2
        JMP EACH

; Ctrl-L: all that has a value, as (! name value). So a terminal can save it, and Ctrl-R reads it again. What waits is in row 101: 0-2 the rest of a list of names,
; 8 which of the sixteen, and 3-5 and 9 the value
LISTALL: LDA #5
        JMP NEWLINE
.slot NLR,5,LDA [c]
        JMP LL0
.any
LL0:    SET SL,1
        SET SM,0
        SET SH,1
        LDA #0
LL1:    STA X
        FRAME
        STA [8]
        SET [15],METAC
        SET [7],4
        ROW Z,Z,X
        GET 3,U0
        GET 4,U1
        GET 5,U2
LL2:    LDA U2
        JZ LL8
        LDA #9
        JMP NEXT2
.slot NX2,9,LDA r
        JMP LL3
.any
LL3:    FRAME
        KEEP U0,0
        KEEP U1,1
        KEEP U2,2
        TTOU
        LDA #10
        JMP NEXT2
.slot NX2,10,LDA r
        JMP LL4
.any
LL4:    LDA U3
        CLC
        ADC #10
        JZ LL7              ; it has no value
        FRAME
        KEEP U0,3
        KEEP U1,4
        KEEP U2,5
        KEEP U3,9
        CHAR 8,2
        PUT2 6
.segment 2
.slot SENT2,6,LDA [c]
        CHAR 1,2
        PUT2 7
.slot SENT2,7,LDA [c]
        CHAR 0,2
        PUT2 8
.slot SENT2,8,LDA [c]
        TTOU
        LDA #2
        JMP SPELL
.slot SPR,2,LDA [c]
        CHAR 0,2
        PUT2 9
.segment 2
.slot SENT2,9,LDA [c]
        JMP LL5
.any
LL5:    FRAME
        .each a 3,T0 4,T1 5,T2 9,T3
        GET {a}
        .end
        UPS
        LDA T3              ; a list and a name need a '
        JZ SHOW
        CLC
        ADC #13
        JC SHOW
        CHAR 7,2
        PUT 10
.slot MET,4,LDA [c]
        CHAR 9,2
        PUT2 10
.segment 2
.slot SENT2,10,LDA [c]
        LDA #11
        JMP NEWLINE
.slot NLR,11,LDA [c]
        JMP LL7
.any
LL7:    FRAME
        GET 0,U0
        GET 1,U1
        GET 2,U2
        JMP LL2
LL8:    FRAME
        LDA [8]
        CLC
        ADC #1
        JNC LL1
        JMP PROMPT

; ---- errors ------------------------------------------------------------------------------------------------------------------------------------------
; A letter, and T, the thing that was wrong
.macro FAIL lo hi
        SET E0,lo
        LDA #hi
        JMP ERR
.endm
.macro FAIL0 lo hi          ; only the letter
        SET E0,lo
        SET T3,6
        LDA #hi
        JMP ERR
.endm
ERRL:   FAIL 12,4           ; it is no list
ERRN:   FAIL 14,4           ; no number
ERRF:   FAIL 6,4            ; no function
ERRU:   FAIL 5,5            ; unknown: a name without a value
ERRV:   FAIL 1,2            ; ! wants a name
ERRC:   FAIL 3,4            ; a character that means nothing
ERRA:   FAIL0 1,4           ; too many arguments
ERRB:   FAIL0 2,4           ; brackets: there is a ) without its (, or the other way round
ERRD:   FAIL0 4,4           ; too deep: no row is free for what has to wait
ERRM:   FAIL0 13,4          ; the memory is full
ERRZ:   FAIL0 10,5          ; division by zero
ERR:    STA E1
        SET SL,1
        SET SM,0
        SET SH,1
        NOTE
        LDA [NLF]
        JZ ER1
        LDA #12
        JMP NEWLINE
.slot NLR,12,LDA [c]
        JMP ER1
.any
ER1:    CHAR 15,3           ; ?
        PUT2 11
.segment 2
.slot SENT2,11,LDA [c]
        COPY E0,X
        COPY E1,Y
        PUT2 12
.slot SENT2,12,LDA [c]
        LDA T3
        CLC
        ADC #10
        JZ EDSTOP
        CHAR 0,2
        PUT2 13
.slot SENT2,13,LDA [c]
        JMP ER2
.any
ER2:    FRAME
        SET [7],5
        SET [15],METAC
        UPS
        JMP SHOW
.slot MET,5,LDA [c]
        JMP EDSTOP
; Ctrl-C
.any
STOP:   NOTE
        LDA #0
        STA [KEYED]
        LDA [NLF]
        JZ ST1
        LDA #13
        JMP NEWLINE
.slot NLR,13,LDA [c]
        JMP ST1
.any
ST1:    CHAR 14,5
        PUT2 14
.segment 2
.slot SENT2,14,LDA [c]
        CHAR 3,4
        PUT2 15
.slot SENT2,15,LDA [c]
        JMP EDSTOP
