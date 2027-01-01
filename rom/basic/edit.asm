; =================================================================================================================================
;  THE LINE THAT IS BEING TYPED, AND CTRL-R
; =================================================================================================================================
; LDA #n, JMP EDIT: a line is read into page 0. I is where the next character goes. A 00 is the end. Then I is at its beginning, and it goes
; on at .slot EDR,n,LDA [c]
.any
EDIT:   STA Y
        ROW4
        LDA Y
        STA [ERET]
        LDA #0
        STA IL
        STA IM
        STA IH
ED1:    JMP EDGET
.segment 2
EDGET:  LISTEN 2
        LDA [KEYED]
        JZ KEYWAIT
        LDA #0
        STA [KEYED]
        LDA [KX]
        STA X
        LDA [KY]
        STA Y
        JMP EDKEY
.slot GOT,2,LDA [c]
        JMP EDKEY
.any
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
EDPUT:  LDA IM              ; 112 are enough
        CLC
        ADC #9
        JC ED1
        ROW Z,IM,IL
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
EDMORE: UP IL
        JNC EDECHO
        UP IM
EDECHO: SEND 11
.segment 2
.slot SENT,11,LDA [c]
        JMP ED1
.any
EDCTRL: LDA X
        CLC
        ADC #13
        JZ PROMPTNL         ; 3, Ctrl-C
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
        JZ EDLIST           ; 12, Ctrl-L
        CLC
        ADC #15
        JNZ ED1
        ROW Z,IM,IL         ; 13, Enter
        LDA #0
        STA [A0]
        STA [B0]
        STA IL
        STA IM
        LDA #1
        JMP NEWLINE
.segment 5
.slot NLR,1,LDA [c]
        ROW4
        JMX EDR,[ERET]
EDGO:   LDA #2
        JMP NEWLINE
.slot NLR,2,LDA [c]
        LDA #1
        JMP CLEAR
EDLIST: LDA #3
        JMP NEWLINE
.slot NLR,3,LDA [c]
        JMP LIST
; Ctrl-E: what the last line had from here on comes back
.any
EDAGAIN: ROW Z,IM,IL
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        JZ ED1
        UP IL
        JNC EA1
        UP IM
EA1:    SEND 12
.segment 2
.slot SENT,12,LDA [c]
        JMP EDAGAIN
.any
EDBACK: LDA IL
        JNZ EB1
        LDA IM
        JZ ED1
EB1:    LDA IL
        CLC
        ADC #15
        STA IL
        LDA IM
        ADC #15
        STA IM
        CHAR 8,0
        SEND 13
.segment 2
.slot SENT,13,LDA [c]
        CHAR 0,2
        SEND 14
.slot SENT,14,LDA [c]
        CHAR 8,0
        SEND 11

; ---- Ctrl-R: a whole program at full speed, up to a Ctrl-Z ---------------------------------------------------------------------------------------
.macro RDSLOT n a b
.slot RDP,n,LDA r
        ROW IH,IM,IL
        LDA X
        STA [a]
        LDA Y
        STA [b]
        JMP RDSTEP
.endm
.macro PLSLOT n a b
.slot RDG,n,LDA r
        ROW IH,IM,IL
        LDA [a]
        STA C0
        LDA [b]
        STA C1
        JMP PLSTEP
.endm
.macro PLNEXT              ; one character further
        UP IL
        JNC @ok
        UP IM
        JNC @ok
        UP IH
        CLC
        ADC #9
        JNZ @ok
        LDA #2
        STA IH
        UP T2
@ok:
.endm
; There is no time to do anything with it: from the middle of a character's last bit it is 72 cycles to the next one. So it goes to where the
; numbers are, columns 0 to 7 of rows 200 to 6FF: four pairs of columns, and T2 says which. I is the row
.any
READ:   LDA #4
        JMP NEWLINE
.slot NLR,4,LDA [c]
        JMP READ1
.segment 6
READ1:  LDA #0
        STA IL
        STA IM
        STA T2
        LDA #2
        STA IH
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
        LDA X               ; 1A, Ctrl-Z: a 00 is the end
        CLC
        ADC #6
        JNZ RDPUT
        STA X
        STA Y
RDPUT:  JMX RDP,T2
.each n 0,0,1 1,2,3 2,4,5 3,6,7
        RDSLOT {n}
.end
RDSTEP: LDA Y
        JNZ RDS1
        LDA X
        JZ READEND
RDS1:   UP IL
        JNC RDNEXT
        LDA IM
        ADC #0
        STA IM
        JNC RDNEXT
        UP IH
        CLC
        ADC #9
        JNZ RDNEXT
        LDA #2
        STA IH
        UP T2
        CLC
        ADC #12
        JNZ RDNEXT
        JMP ERROM

READEND: ROW5                ; The old program goes, and the lines come one by one, as if somebody typed them
        LDA #0
        STA [0]
        STA [1]
        STA [3]
        LDA #2
        STA [2]
        LDA #1
        STA [PASTE]
        JMP NEWPROG
; The next line comes into page 0. PASTE says that there are more. (A program is over, or a line has been stored)
PULL:   ROW5
        LDA [0]
        STA IL
        LDA [1]
        STA IM
        LDA [2]
        STA IH
        LDA [3]
        STA T2
        LDA #0
        STA T0
        STA T1
PL1:    JMX RDG,T2
.each n 0,0,1 1,2,3 2,4,5 3,6,7
        PLSLOT {n}
.end
PLSTEP: LDA C1
        JNZ PL2
        LDA C0
        JZ PLEND
        CLC
        ADC #6
        JZ PL3              ; an LF or a CR is the end of a line
        CLC
        ADC #13
        JZ PL3
PL2:    LDA T1
        CLC
        ADC #9
        JC PL5              ; 112 are enough
        ROW Z,T1,T0
        LDA C0
        STA [A0]
        LDA C1
        STA [B0]
        UP T0
        JNC PL5
        UP T1
PL5:    PLNEXT
        JMP PL1
PL3:    ROW Z,T1,T0
        LDA #0
        STA [A0]
        STA [B0]
        PLNEXT
        ROW5
        LDA IL
        STA [0]
        LDA IM
        STA [1]
        LDA IH
        STA [2]
        LDA T2
        STA [3]
        JMP PACKIT
PLEND:  LDA #0
        JMP CLEAR

; ---- a line is packed, from page 0 to page 7 ------------------------------------------------------------------------------------------------------
; Spaces go, and a word becomes one character from 80 on. Not between quotes, and not behind REM.
; T1 and T0 are the place in page 0, and IM and IL the one in page 7. T3: 0, or 1 between quotes. Behind DATA words stay words, so there it is 2
; and 3. Behind REM it is 5: that is like a text in quotes.
; SH and SL are the number of the word that is tried, and RH and RL a letter of it, in page F. (R and S are empty)
.slot EDR,0,LDA [c]
        JMP PACKIT
.any
PACKIT: LDA #0
        STA IL
        STA IM
        STA T0
        STA T1
        STA T3
        LDA #7
        STA IH
PK1:    ROW Z,T1,T0
        LDA [A0]
        STA C0
        LDA [B0]
        STA C1
        JZ PKEND
        CLC
        ADC #14
        JZ PK20
        LDA T3
        JNZ PKCOPY
        LDA C1
        CLC
        ADC #12
        JC PKWORD           ; a letter
PKCOPY: ROW IH,IM,IL
        LDA C0
        STA [A0]
        LDA C1
        STA [B0]
        UP IL
        JNC PKSKIP
        UP IM
PKSKIP: UP T0
        JNC PK1
        UP T1
        JMP PK1
PK20:   LDA C0
        JNZ PK21
        LDA T3              ; a space
        ROR
        JNC PKSKIP
        JMP PKCOPY
PK21:   CLC
        ADC #14
        JNZ PKCOPY
        LDA #1              ; a quote: 0 becomes 1, and 1 becomes 0
        XOR T3
        STA T3
        JMP PKCOPY
.any
PKWORD: LDA C1              ; small letters become capitals
        CLC
        ADC #10
        JNC PW0
        ADC #3              ; (and the carry: 4 and 5)
        STA C1
        LDA C1
        STA [B0]
PW0:    LDA #0
        STA SL
        STA RL
        STA RH
        LDA #8
        STA SH
PW1:    LDA T0
        STA X
        LDA T1
        STA Y
PW2:    ROW IH,RH,RL
        LDA [A1]
        STA C0
        LDA [B1]
        STA C1
        ROW Z,Y,X
        LDA [A0]
        XOR C0
        JNZ PWNO
        LDA [B0]
        XOR C1
        CLC
        ADC #14             ; 2 is a small letter
        JZ PWSAME
        CLC
        ADC #2
        JZ PWSAME
        CLC
        ADC #8
        JZ PWFOUND          ; 8: it was the word's last letter
        CLC
        ADC #14
        JZ PWFOUND          ; 10: and a small one
PWNO:   ROW IH,RH,RL        ; to the next word
        LDA [B1]
        STA C1
        UP RL
        JNC PWN1
        UP RH
PWN1:   LDA C1
        CLC
        ADC #8
        JNC PWNO
        UP SL
        JNC PWN2
        UP SH
PWN2:   ROW IH,RH,RL
        LDA [B1]
        JNZ PW1
        ROW Z,T1,T0         ; it is no word
        LDA [A0]
        STA C0
        LDA [B0]
        STA C1
        JMP PKCOPY
PWSAME: UP X
        JNC PWS1
        UP Y
PWS1:   UP RL
        JNC PW2
        UP RH
        JMP PW2
PWFOUND: LDA X
        STA T0
        LDA Y
        STA T1
        LDA SL
        STA C0
        LDA SH
        STA C1
        CLC                 ; REM is 8A, and DATA A0
        ADC #8
        JZ PWF8
        CLC
        ADC #14
        JNZ PKCOPY
        LDA SL
        JNZ PKCOPY
        LDA #2
        JMP PWF9
PWF8:   LDA SL
        CLC
        ADC #6
        JNZ PKCOPY
        LDA #5
PWF9:        STA T3
        JMP PKCOPY
PKEND:  ROW IH,IM,IL        ; (C1 is 0: that is the end, whatever C0 is)
        LDA #0
        STA [A0]
        STA [B0]
        STA IL
        STA IM
        STA SL
        STA RL
        LDA #1
        STA SH
        STA RH
        LDA #0
        STA T3
        LDA #15
        JMP FETCH
.slot ADVR2,0,LDA r
        JMP ENTERED
