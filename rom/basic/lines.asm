; =================================================================================================================================
;  THE PROGRAM'S LINES
; =================================================================================================================================
; A line's text goes behind all the others, and stays there. What puts the lines in order is a row for each, 100 and on:
;     0-3  its number     4-5  the next line's row, and 0 after the last     6-8  where its text is
; Row 100 is no line: there 4-5 say which one is the first. So to put a line between two others, two rows change and nothing moves.
; The price: what a changed line had before is lost room, until the program is read again.

; A line has been typed, and packed
.any
ENTERED: LDA C1
        JZ PROMPT           ; nothing at all
        CLC
        ADC #13
        JNZ STATE
        LDA C0
        CLC
        ADC #6
        JC STATE
        LDA #14
        JMP EVAL            ; it begins with a number. (What follows can't be an operator)
.slot EVR,14,LDA [c]
        JMP LINE
.any
LINE:   LDA C1
        JZ LINEOUT
        NOTE1
        LDA [END0]
        STA X
        LDA [END1]
        STA Y
        LDA [END2]
        STA Z
LI1:    ROW IH,IM,IL        ; the text goes to Z, Y, X
        LDA [A0]
        STA C0
        LDA [B0]
        STA C1
        UP IL
        JNC LI2
        UP IM
LI2:    ROW Z,Y,X
        LDA Z
        CLC
        ADC #8
        JC LI3
        LDA C0
        STA [A0]
        LDA C1
        STA [B0]
        JMP LI4
LI3:    LDA C0
        STA [A1]
        LDA C1
        STA [B1]
LI4:    UP X
        JNC LI5
        UP Y
        JNC LI5
        UP Z
        CLC
        ADC #9
        JNZ LI4A
        LDA #8
        STA Z
LI4A:   LDA Z
        CLC
        ADC #1
        JC ERROMZ           ; page 15
LI5:    LDA C1
        JNZ LI1
        LDA Z
        STA SL              ; (S is empty, and R as well)
        LDA #0
        STA Z
        NOTE1
        LDA [END0]
        STA IL
        LDA [END1]
        STA IM
        LDA [END2]
        STA C0
        LDA X
        STA [END0]
        LDA Y
        STA [END1]
        LDA SL
        STA [END2]
        LDA C0
        STA SL
        LDA #1
        JMP FIND
ERROMZ: LDA #0
        STA Z
        JMP ERROM
.slot FINDR,1,LDA r
        JMP LINE2
.any
LINE2:  JC LINENEW
        ENTROW Y,X          ; there is one with this number: it gets the new text
        JMP LI7
LINENEW: NOTE1
        LDA [LAST0]
        CLC
        ADC #1
        STA [LAST0]
        STA RL
        LDA [LAST1]
        ADC #0
        STA [LAST1]
        STA RH
        JC ERROM            ; 255 lines
        ENTROW C1,C0        ; the line before it, or row 100
        LDA RL
        STA [4]
        LDA RH
        STA [5]
        ENTROW RH,RL
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        LDA X
        STA [4]
        LDA Y
        STA [5]
LI7:    LDA IL
        STA [6]
        LDA IM
        STA [7]
        LDA SL
        STA [8]
        JMP PROMPT
LINEOUT: LDA #2             ; a number and nothing else: that line goes
        JMP FIND
.slot FINDR,2,LDA r
        JMP LINE3
.any
LINE3:  JC PROMPT
        ENTROW Y,X
        LDA [4]
        STA X
        LDA [5]
        STA Y
        ENTROW C1,C0
        LDA X
        STA [4]
        LDA Y
        STA [5]
        JMP PROMPT

; ---- LIST --------------------------------------------------------------------------------------------------------------------------------------
.any
LIST:   NOTE1               ; the lines come one by one as if they ran, but they go to LISTLINE
        LDA #8
        STA [MODE]
        LDA #0
        STA X
        STA Y
        JMP NEXTLINE
.slot ADVR,8,LDA r
        JMP LISTLINE
.any
LISTLINE: LDA #1
        JMP LINENUM
LINENUM: STA SL             ; T = the line's number, and it is printed
        NOTE1
        LDA [ENT0]
        STA X
        LDA [ENT1]
        STA Y
        ENTROW Y,X
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
        LDA SL
        STA X
        LDA #0
        STA SL
        LDA X
        JMP NUMU
.slot NUMR,1,LDA [c]
        JMP LSPACE
LSPACE: CHAR 0,2
        PUT2 0
.segment 2
.slot SENT2,0,LDA [c]
        JMP LS1
.any
LS1:    LDA C1              ; C goes out, or the word that it stands for
        JZ LSEND
        CLC
        ADC #8
        JC LSWORD
        LDA C0
        STA X
        LDA C1
        STA Y
        PUT2 1
.segment 2
.slot SENT2,1,LDA [c]
        JMP LSADV
.any
LSADV:  ADV2 1
.slot ADVR2,1,LDA r
        JMP LS1
LSEND:  LDA #5
        JMP NEWLINE
.slot NLR,5,LDA [c]
        JMP STATE           ; (C is the line's end, so that is what comes next. And STATE looks for Ctrl-C)
LSWORD: STA SL              ; (S is empty.) A statement, 80 to 8F, has a space behind it: SL is 0 then. Functions, 98 and on, have none
        JZ LW1
        CLC
        ADC #14
        JZ LSA
        LDA C0
        CLC
        ADC #8
        JC LW1
        LDA #0              ; 90 to 97 have one on both sides
        STA SL
        CHAR 0,2
        PUT2 2
.segment 2
.slot SENT2,2,LDA [c]
        JMP LW1
.any
LSA:    LDA C0              ; A3, MID$, is a function, and A0 to A2 are statements
        CLC
        ADC #13
        JZ LW1
        LDA #0
        STA SL
LW1:    LDA #7              ; T is the place in the list of words, and C is counted down to 80
        STA T2
        LDA #0
        STA T1
        STA T0
LW2:    LDA C0
        JNZ LW3
        LDA C1
        CLC
        ADC #8
        JZ LW5
LW3:    ROW T2,T1,T0
        LDA [B1]
        STA X
        UP T0
        JNC LW4
        UP T1
LW4:    LDA X
        CLC
        ADC #8
        JNC LW3
        LDA C0
        CLC
        ADC #15
        STA C0
        LDA C1
        ADC #15
        STA C1
        JMP LW2
LW5:    ROW T2,T1,T0
        LDA [A1]
        STA X
        LDA [B1]
        STA Y
        CLC
        ADC #8
        JNC LW6
        STA Y
        STA C0              ; (not 0: it was the last letter)
LW6:    UP T0
        JNC LW7
        UP T1
LW7:    PUT2 3
.segment 2
.slot SENT2,3,LDA [c]
        JMP LW8
.any
LW8:    LDA C0
        JZ LW5
        LDA SL
        JNZ LW9
        CHAR 0,2
        PUT2 4
.segment 2
.slot SENT2,4,LDA [c]
        JMP LSADV
LW9:    LDA #0
        STA SL
        JMP LSADV
