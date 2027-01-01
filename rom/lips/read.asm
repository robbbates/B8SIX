; =================================================================================================================================
;  READING: CHARACTERS BECOME PAIRS
; =================================================================================================================================
; A whole line, or a whole program, is read at once, as if there were brackets around it. Each thing that is complete goes into a row, and a ( into one too. When the )
; comes, everything back to the ( becomes a list. That is made from behind: the last thing is done first.
;
; LDA #n, JMP READLINE: types a line and reads it. What was read is in T, a list, and it goes on at .slot TOR,n,LDA [c]
.any
READLINE: FRAME
        STA [7]
        NOTE2
        LDA #0
        STA [PASTE]
        STA [DEP0]
        STA [DEP1]
        LDA #TOPC
        JMP RPUSHL
RPUSHL: FRAME
        STA [15]
        LDA #0
        STA [2]
        STA [5]
        UPSC
        JMP EDIT
; A row with no address in it. A is its kind
RPUSH:  FRAME
        STA [15]
        LDA #0
        STA [2]
        STA [5]
RPUSHED: UPSC
; The next thing
RD:     LDA #0
        JMP GETC
.segment 4
.slot GCR,0,LDA [c]
        JMX RCL,Y           ; the character's high nibble
.slot RCL,0,LDA r
        JMP RC0
.slot RCL,1,LDA r
        JMP RD
.slot RCL,2,LDA r
        JMP RC2
.slot RCL,3,LDA r
        JMP RC3
.slot RCL,4,LDA r
        JMP RC4
.slot RCL,5,LDA r
        JMP RC5
.slot RCL,6,LDA r
        JMP RC4
.slot RCL,7,LDA r
        JMP RC7
.any
RC0:    LDA X
        JNZ RD              ; a new line and the like are blanks
        NOTE2               ; the end of the text
        LDA [PASTE]
        JNZ RC01
        LDA [DEP0]          ; is a ( still open? Then there has to be another line
        JNZ EDIT
        LDA [DEP1]
        JNZ EDIT
RC01:   LDA #TOPC
        JMP CLOSE
RC2:    LDA X               ; 20-2F
        JZ RD
        CLC
        ADC #14
        JZ TEXTS            ; "
        CLC
        ADC #10
        JZ OPEN             ; (
        CLC
        ADC #15
        JZ RCCLOSE          ; )
        CLC
        ADC #12
        JZ MINUS            ; -
RCOWN:  COPY X,T0           ; a built-in
        COPY Y,T1
        LDA #0
        STA T2
        STA T3
        LDA #0
        JMP BEFORE
RC3:    LDA X               ; 30-3F
        CLC
        ADC #6
        JNC DIGITS
        CLC
        ADC #15
        JZ COMMENT          ; ;
        CLC
        ADC #13
        JZ RCBAD            ; >
        JMP RCOWN
RC4:    LDA X               ; 40 and 60 are @ and `. The others are letters
        JZ RCOWN
        JMP NAME
RC5:    LDA X
        CLC
        ADC #5
        JNC NAME
        JZ RCBAD            ; [
        CLC
        ADC #14
        JZ RCBAD            ; ]
        JMP RCOWN
RC7:    LDA X
        CLC
        ADC #5
        JNC NAME
        CLC
        ADC #13
        JZ RCOWN            ; ~
RCBAD:  COPY X,T0
        COPY Y,T1
        LDA #0
        STA T2
        STA T3
        JMP ERRC
COMMENT: LDA #1             ; up to the end of the line
        JMP GETC
.slot GCR,1,LDA [c]
        JMP CMT1
.any
CMT1:   LDA Y
        JNZ COMMENT
        LDA X
        JZ RC0
        CLC
        ADC #6
        JZ RD               ; an LF, or a CR
        CLC
        ADC #13
        JZ RD
        JMP COMMENT

; ' ^ _ @ # ` right before something take it: ^l is (^ l). With a blank or a ) behind it, such a character is itself
RDBEF:  LDA #2
        JMP GETC
.slot GCR,2,LDA [c]
        JMP RB1
.any
RB1:    NOTE2
        LDA #0              ; (that one is read again)
        STA [STEP]
        LDA Y
        CLC
        ADC #14
        JNC RDNOT           ; 00-1F
        JNZ RB2
        LDA X
        JZ RDNOT            ; 20
        CLC
        ADC #7
        JZ RDNOT            ; 29 )
RB2:    FRAME
        KEEP T0,7
        KEEP T1,8
        LDA #PREC
        JMP RPUSH
RDNOT:  JMP RETURN
; What it takes is there. Two pairs: (that : ()), and then (' : those)
.slot RET,PREC,LDA [c]
        JMP RB3
.any
RB3:    LDA #0
        STA U0
        STA U1
        STA U2
        STA U3
        LDA #2
        JMP CONS
.slot COR,2,LDA [c]
        JMP RB4
.any
RB4:    TTOU
        FRAME
        GET 7,T0
        GET 8,T1
        LDA #0
        STA T2
        STA T3
        LDA #1              ; (that one goes to RETURN)
        JMP CONS

; One thing is complete, and it goes into a row
.slot RET,OPENC,LDA [c]
        JMP ITEM
.slot RET,TOPC,LDA [c]
        JMP ITEM
.slot RET,ITEMC,LDA [c]
        JMP ITEM
.any
ITEM:   UPS                 ; (the row that RETURN has found stays)
        FRAME
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        SET [15],ITEMC
        JMP RPUSHED

OPEN:   NOTE2
        LDA [DEP0]
        CLC
        ADC #1
        STA [DEP0]
        LDA [DEP1]
        ADC #0
        STA [DEP1]
        LDA #OPENC
        JMP RPUSH
RCCLOSE: NOTE2
        LDA [DEP0]
        CLC
        ADC #15
        STA [DEP0]
        LDA [DEP1]
        ADC #15
        STA [DEP1]
        LDA #OPENC
CLOSE:  STA E0              ; the kind of row where the list begins
        LDA #0
        STA U0
        STA U1
        STA U2
        STA U3
CL1:    DOWNS
        FRAME
        LDA [15]
        CLC
        ADC #2              ; 16 - ITEMC
        JZ CL2
        ADC #14             ; (the carry is off)
        XOR E0
        JNZ ERRB
        UTOT
        LDA E0
        CLC
        ADC #8              ; 16 - OPENC
        JZ RETURN
        JMP CLTOP
CL2:    .each n 0 1 2 3
        GET {n},T{n}
        .end
        LDA #3
        JMP CONS
.slot COR,3,LDA [c]
        JMP CL3
.any
CL3:    TTOU
        JMP CL1
.segment 7
CLTOP:  FRAME
        JMX TOR,[7]

; ---- numbers ---------------------------------------------------------------------------------------------------------------------------------------------
.any
MINUS:  LDA #3
        JMP GETC
.slot GCR,3,LDA [c]
        JMP MI1
.any
MI1:    LDA Y
        CLC
        ADC #13
        JNZ MI2
        LDA X
        CLC
        ADC #6
        JC MI2
        LDA #1
        JMP DIG1
MI2:    NOTE2
        LDA #0              ; no digit behind it
        STA [STEP]
        CHAR 13,2
        JMP RCOWN
.macro TWICE
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        .end
.endm
DIGITS: LDA #0
DIG1:   STA E0              ; 1: below 0
        TNONE
DIG2:   FRAME               ; T = T * 10 + X. 10 is 2 * (4 + 1)
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        TWICE
        TWICE
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC [{n}]
        STA T{n}
        .end
        TWICE
        LDA T0
        CLC
        ADC X
        STA T0
        .each n 1 2 3
        LDA T{n}
        ADC #0
        STA T{n}
        .end
        LDA #4
        JMP GETC
.slot GCR,4,LDA [c]
        JMP DIG3
.any
DIG3:   LDA Y
        CLC
        ADC #13
        JNZ DIG4
        LDA X
        CLC
        ADC #6
        JNC DIG2
DIG4:   NOTE2
        LDA #0
        STA [STEP]
        LDA E0
        JZ DIG5
        NEG4 T0,T1,T2,T3
DIG5:   LDA T3
        JMP TAG

; ---- names and texts -------------------------------------------------------------------------------------------------------------------------------------
; Two letters go into a row, and so on, and a row with 0 in column 3 is the end. E is the first of these rows. From a text, a list is made then. A name is
; looked for first among all names that there are.
TEXTS:  LDA #1
        JMP NA1
NAME:   LDA #0
NA1:    NOTE2
        STA [TEXT]
        COPY SL,E0
        COPY SM,E1
        COPY SH,E2
        SET T3,0            ; no letter waits
        NOTE2
        LDA [TEXT]
        JZ NALETTER         ; (a name's first letter is here already)
NAGET:  LDA #5
        JMP GETC
.slot GCR,5,LDA [c]
        JMP NA2
.any
NA2:    NOTE2
        LDA [TEXT]
        JZ NA3
        LDA Y               ; a text goes on up to the next quote, or the end of the line. (A tab ends it too: that is 09, and a new line 0A or 0D)
        JZ NASTEP
        CLC
        ADC #14
        JNZ NALETTER
        LDA X
        CLC
        ADC #14
        JZ NAEND
        JMP NALETTER
NA3:    LDA Y               ; a name goes on as long as there are letters and digits
        CLC
        ADC #13
        JNC NASTEP          ; 00-2F
        JZ NADIGIT
        ROR                 ; 4 to 7 are 1 to 4 now. So the carry is on for 4 and 6
        LDA X
        JC NA5
        ADC #5              ; 5 and 7
        JC NASTEP
        JMP NALETTER
NA5:    JNZ NALETTER
NASTEP: LDA #0              ; this character is read again
        STA [STEP]
        JMP NAEND
NADIGIT: LDA X
        CLC
        ADC #6
        JC NASTEP
NALETTER: LDA T3
        JNZ NA6
        COPY X,T0
        COPY Y,T1
        SET T2,0
        SET T3,8
        JMP NAGET
NA6:    COPY X,T2
        LDA Y
        CLC
        ADC #8
        STA T3
        LDA #0
NAPUSH: STA Y               ; 1: that was the last one
        FRAME
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        SET [15],ITEMC
        UPSC
        LDA Y
        JNZ NALAST
        SET T3,0
        JMP NAGET
NAEND:  LDA T3
        JZ NALAST
        LDA #1
        JMP NAPUSH
NALAST: FRAME
        SET [3],0
        NOTE2
        LDA [TEXT]
        JZ INTERN
; A text
        JMP LETTERS
.slot COR,5,LDA [c]
        JMP LT1
; The rows from E up to S become a list, and that is U
.any
LETTERS: LDA #0
        STA U0
        STA U1
        STA U2
        STA U3
LT2:    LDA SL
        XOR E0
        JNZ LT3
        LDA SM
        XOR E1
        JZ LTDONE           ; (there are never so many that SH would matter)
LT3:    DOWNS
        FRAME
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        LDA #5
        JMP CONS
LT1:    TTOU
        JMP LT2
LTDONE: NOTE2
        LDA [TEXT]
        JZ NEWNAME
        UTOT
        JZ RETURN           ; "" is ()
        SET T3,5
        JMP RETURN

; A name. Its first letter says which of sixteen lists it would be in
INTERN: COPY E0,SL          ; the first of its rows
        COPY E1,SM
        COPY E2,SH
        FRAME
        LDA [0]
        STA X
        ROW Z,Z,X
        GET 3,U0
        GET 4,U1
        GET 5,U2
IN1:    LDA U2
        JZ INNEW
        LDA #6
        JMP NEXT2
.slot NX2,6,LDA r
        JMP IN2
.any
IN2:    FRAME
        KEEP T0,4           ; the name
        KEEP T1,5
        KEEP T2,6
        KEEP U0,7           ; the rest of the list
        KEEP U1,8
        KEEP U2,9
        TTOU
        LDA #7              ; its letters
        JMP NEXT2
.slot NX2,7,LDA r
        JMP IN3
.any
IN3:    TTOU
IN4:    LDA #8
        JMP NEXT2
.slot NX2,8,LDA r
        JMP IN5
.any
IN5:    FRAME
        .each n 0 1 2 3
        LDA [{n}]
        XOR T{n}
        JNZ INNOT
        .end
        UPS
        LDA U2
        JNZ IN4
        FRAME
        LDA [3]
        JNZ INNOT           ; it has more letters than that
        JMP INTAKE
INNOT:  COPY E0,SL          ; the next one to compare is the first one again
        COPY E1,SM
        COPY E2,SH
        FRAME
        GET 7,U0
        GET 8,U1
        GET 9,U2
        JMP IN1
INNEW:  FRAME               ; a new one. Find the last row again
        LDA [3]
        JZ LETTERS
        UPS
        JMP INNEW
NEWNAME: UTOT               ; (its letters : nothing), and that pair is a name
        LDA #0
        STA U0
        STA U1
        STA U2
        SET U3,6
        LDA #6
        JMP CONS
.slot COR,6,LDA [c]
        JMP NN2
.any
NN2:    SET T3,2
        FRAME
        KEEP T0,4
        KEEP T1,5
        KEEP T2,6
        LDA [0]
        STA X
        ROW Z,Z,X           ; (the name : the list that it belongs to)
        GET 3,U0
        GET 4,U1
        GET 5,U2
        JZ NN3
        LDA #1
NN3:    STA U3
        LDA #7
        JMP CONS
.slot COR,7,LDA [c]
        JMP NN4
.any
NN4:    FRAME
        LDA [0]
        STA X
        ROW Z,Z,X
        KEEP T0,3
        KEEP T1,4
        KEEP T2,5
INTAKE: COPY E0,SL
        COPY E1,SM
        COPY E2,SH
        FRAME
        GET 4,T0
        GET 5,T1
        GET 6,T2
        SET T3,2
        JMP RETURN

; LDA #n, JMP GETC: the next character of the text comes into X and Y. It goes on at .slot GCR,n,LDA [c], with MAR on row 002. U is lost. The line that was typed is in
; columns 4 and 5 of rows 010 to 0FF. What Ctrl-R has read is in rows 300 to 7EF, columns 0 and 1, and then 2 and 3, and so on up to 7
.any
GETC:   NOTE2
        STA [GRET]
        LDA [SRC0]
        CLC
        ADC [STEP]
        STA [SRC0]
        STA U0
        LDA [SRC1]
        ADC #0
        STA [SRC1]
        STA U1
        LDA [SRC2]
        ADC #0
        STA [SRC2]
        STA U2
        SET [STEP],1
        LDA U2
        CLC
        ADC #9
        JNZ GE1
        LDA U1
        CLC
        ADC #1
        JNZ GE1
        LDA #0              ; 7F0: the next pair of columns
        STA U1
        STA [SRC1]
        LDA #3
        STA U2
        STA [SRC2]
        LDA [SRCC]
        CLC
        ADC #1
        STA [SRCC]
GE1:    LDA [SRCC]
        STA X
        JMP GE2
.segment 4
GE2:    ROW U2,U1,U0
        JMX GCP,X
.macro GCSLOT2 n a b
.slot GCP,n,LDA r
        GET a,X
        GET b,Y
        JMP GE3
.endm
.each a 0,0,1 1,2,3 2,4,5 3,6,7
        GCSLOT2 {a}
.end
GE3:    LDA #7              ; (80 and more is no character here)
        AND Y
        STA Y
        NOTE2
        JMX GCR,[GRET]
