; =================================================================================================================================
;  THE LINE THAT IS BEING TYPED, CTRL-R, AND KEYS
; =================================================================================================================================
; LDA #n, JMP WAITKEY: waits for a key. It goes on at EDKEY or KEYGOT, for n = 2 or 3. U is lost: it counts how long that takes, and nobody can foretell
; that. So it goes into the last number of (%)
.segment 2
WAITKEY: NOTE
        STA [BACK]
        LDA [KEYED]
        JZ WK1
        LDA #0
        STA [KEYED]
        GET KX,X
        GET KY,Y
        JMX GOT,[BACK]
WK1:    LDA U0
        CLC
        ADC #1
        STA U0
        LDA U1
        ADC #0
        STA U1
        JRL WK2
        JMP WK1
WK2:    JMP GETKEY
RESUME: LDA #15             ; what it was waiting for was no character. FF is none either
        STA X
        STA Y
        JMX GOT,[BACK]
.slot GOT,2,LDA [c]
        JMP WK3
.slot GOT,3,LDA [c]
        JMP WK3
.any
WK3:    NOTE3
        LDA [SEED]
        CLC
        ADC U0
        STA [SEED]
        LDA [7]
        ADC U1
        STA [7]
        NOTE
        LDA [BACK]
        CLC
        ADC #14
        JZ EDKEY
        JMP KEYGOT
; A program that computes has seen that the line is low. X is the lower nibble of what came, and Y the upper one. If it was seen from the beginning it is a key. But more often it is
; not, and then there are some of its 0s and behind them the 1s of a line where nobody sends: F8, F0, E0, C0. Ctrl-C has six 0s at its end, more than any
; key that one would type. So what has five or more of them was Ctrl-C
.segment 2
.each n 0 1 4
.slot GOT,{n},LDA [c]
        JMP BK1
.end
.any
BK1:    LDA Y
        JZ BK2
        CLC
        ADC #8
        JNC BK3
        LDA X
        JNZ BK4
        LDA Y
        CLC
        ADC #4
        JC STOP             ; C0, E0, F0
        JMP BK4
BK2:    LDA X
        CLC
        ADC #13
        JZ STOP
BK3:    NOTE                ; another key waits for ($)
        KEEP X,KX
        KEEP Y,KY
        SET [KEYED],1
BK4:    NOTE                ; who has looked?
        LDA [BACK]
        JZ RETURN
        CLC
        ADC #15
        JZ EVAL
        FRAME
        JMP BIND

; A line is read into rows 010 to 0FF, columns 4 and 5. A 00 is the end. T1 and T0 are the place. Then the reader goes on with it
.any
EDIT:   SET T0,0
        SET T1,1
ED1:    LDA #2
        JMP WAITKEY
EDKEY:  LDA Y
        JZ EDCTRL
        CLC
        ADC #8
        JC ED1              ; 80 and more: we began to look when a character was half over
        ADC #1
        JZ ED7
        CLC
        ADC #6
        JNZ EDPUT
        LDA X               ; 10 to 1F
        CLC
        ADC #14
        JZ READ             ; Ctrl-R
        JMP ED1
ED7:    LDA X               ; 7F. Many terminals send it for the backspace key
        CLC
        ADC #1
        JZ EDBACK
EDPUT:  LDA T1              ; 239 are enough
        AND T0
        CLC
        ADC #1
        JC ED1
        ROW Z,T1,T0
        KEEP X,4
        KEEP Y,5
EDNEXT: UP T0
        JNC EDECHO
        UP T1
EDECHO: PUT 2
.segment 2
.slot SENT,2,LDA [c]
        JMP ED1
.any
EDCTRL: LDA X
        CLC
        ADC #13
        JZ EDSTOP           ; 3, Ctrl-C
        CLC
        ADC #14
        JZ EDAGAIN          ; 5, Ctrl-E
        CLC
        ADC #14
        JZ EDGO             ; 7, Ctrl-G
        CLC
        ADC #15
        JZ EDBACK           ; 8
        CLC
        ADC #12
        JZ LISTALL          ; 12, Ctrl-L
        CLC
        ADC #15
        JNZ ED1
        ROW Z,T1,T0         ; 13, Enter
        LDA #0
        STA [4]
        STA [5]
        NOTE2               ; the reader begins at row 010
        LDA #0
        STA [SRC0]
        STA [SRC2]
        STA [STEP]
        SET [SRC1],1
        SET [SRCC],2
        LDA #2
        JMP NEWLINE
.slot NLR,2,LDA [c]
        JMP RD
EDSTOP: LDA #3
        JMP NEWLINE
.slot NLR,3,LDA [c]
        JMP PROMPT
; Ctrl-E: what the last line had from here on comes back
.any
EDAGAIN: ROW Z,T1,T0
        GET 4,X
        GET 5,Y
        JNZ EA1
        LDA X
        JZ ED1
EA1:    UP T0
        JNC EA2
        UP T1
EA2:    PUT2 2
.segment 2
.slot SENT2,2,LDA [c]
        JMP EDAGAIN
.any
EDBACK: LDA T0
        JNZ EB1
        LDA T1
        CLC
        ADC #15
        JZ ED1
EB1:    LDA T0
        CLC
        ADC #15
        STA T0
        LDA T1
        ADC #15
        STA T1
        CHAR 8,0
        PUT2 3
.segment 2
.slot SENT2,3,LDA [c]
        CHAR 0,2
        PUT2 4
.slot SENT2,4,LDA [c]
        CHAR 8,0
        PUT 2

; ---- Ctrl-R: a whole program at full speed, up to a Ctrl-Z ------------------------------------------------------------------------------------------------
; There is no time to do anything with it: from the middle of a character's last bit it is 72 cycles to the next one. What was made before is forgotten, for a program
; takes its place. So there is room in the rows of the pairs: 300 to 7EF, columns 0 to 7, which are given away last. T0 says which pair of columns, and
; U is the row. With T0 = 4 it was too long
.macro RDSLOT n a b
.slot RDP,n,LDA r
        ROW U2,U1,U0
        LDA X
        STA [a]
        LDA Y
        STA [b]
        JMP RDSTEP
.endm
.any
READ:   LDA #4
        JMP NEWLINE
.slot NLR,4,LDA [c]
        JMP READ1
.segment 6
READ1:  LDA #0
        STA U0
        STA U1
        STA T0
        SET U2,3
        JMP RDWAIT
.whole
RDNEXT: WAIT 1              ; (the eighth bit has to be over, for it may be a 0)
RDWAIT: JRH RDWAIT
        LDA #8
        STA Y
        LDA #0
        STA X
        WAIT 15
        NOP
RD1:    JRH RDH             ; ---- 48 cycles from here to here, as in GETKEY
        LDA #0
        JMP RD2
RDH:    LDA #15
        NOP
        NOP
RD2:    ROR
        LDA Y
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JC RDGOT
        WAIT 7
        NOP
        NOP
        NOP
        JMP RD1
RDGOT:  LDA Y
        CLC
        ADC #15
        JNZ RDPUT
        LDA X              ; 1A, Ctrl-Z: a 00 is the end
        CLC
        ADC #6
        JNZ RDPUT
        STA X
        STA Y
RDPUT:  JMX RDP,T0
.each n 0,0,1 1,2,3 2,4,5 3,6,7
        RDSLOT {n}
.end
.slot RDP,4,LDA r
        LDA Y
        JNZ RDNEXT
        LDA X
        JNZ RDNEXT
        JMP NEWTOO
RDSTEP: LDA Y
        JNZ RDS1
        LDA X
        JZ READEND
RDS1:   UP U0
        JNC RDNEXT
        LDA U1
        ADC #0
        STA U1
        JC RDS2
        CLC
        ADC #1
        JNZ RDNEXT
        LDA U2
        CLC
        ADC #9
        JNZ RDNEXT
        STA U1              ; 7F0: the next pair of columns
        SET U2,3
        UP T0
        JMP RDNEXT
RDS2:   UP U2
        JMP RDNEXT
