; =================================================================================================================================
;  PRINT, NUMBERS, INPUT, AND KEYS
; =================================================================================================================================
; PUT n: the character in X and Y goes out, and the cursor's column is counted. It goes on at .slot SENT,n,LDA [c]. PUT2 n: at SENT2.
; X and Y are lost. SPACE n and SPACE2 n are the same for a space
.macro SPACE n
        LDA #n
        JMP OUTSPACE
.endm
.macro SPACE2 n
        LDA #n
        JMP OUTSPAC2
.endm
.macro PUT n
        LDA #n
        JMP OUTCHAR
.endm
.macro PUT2 n
        LDA #n
        JMP OUTCHAR2
.endm
.segment 2
OUTSPAC2: NOTE
        STA [MORE]
        LDA #15
OUTSPACE: NOTE
        STA [BACK]
        CHAR 0,2
        LDA [BACK]
        JMP OUTCHAR
OUTCHAR2: NOTE
        STA [MORE]
        LDA #15
OUTCHAR: NOTE
        STA [BACK]
        INM
        LDA [COL0]
        CLC
        ADC #1
        STA [COL0]
        LDA [COL1]
        ADC #0
        STA [COL1]
        NOTE
        JMP EMIT

; LDA #n, JMP NEWLINE: a CR and an LF. It goes on at .slot NLR,n,LDA [c]. X and Y are lost
.any
NEWLINE: STA Y
        ROW5
        LDA Y
        STA [NLRET]
        CHAR 13,0
        SEND 0
.segment 2
.slot SENT,0,LDA [c]
        CHAR 10,0
        SEND 1
.slot SENT,1,LDA [c]
        JMP NL1
.segment 5
NL1:    NOTE1
        LDA #0
        STA [COL0]
        STA [COL1]
        ROW5
        JMX NLR,[NLRET]

; LDA #n, JMP NUM: T as a decimal number, with a space or a - in front. NUMU: without that, and without a sign. It goes on at
; .slot NUMR,n,LDA [c]. X, Y and T are lost. The digits come out last one first, so they wait on S, above an F
.any
NUM:    STA X
        NOTE3
        LDA X
        STA [NRET]
        CHAR 0,2
        LDA T3
        CLC
        ADC #8
        JNC NU0
        LDA #13
        STA X
        NEG4 T0,T1,T2,T3
NU0:    PUT 2
.segment 2
.slot SENT,2,LDA [c]
        JMP NU1
.any
NUMU:   STA X
        NOTE3
        LDA X
        STA [NRET]
NU1:    LDA #15
        JMP NUPUSH
NUPUSH: STA X
        ROW Z,SH,SL
        LDA X
        STA [0]
        UP2 SL,SH,ERROM
        LDA X
        CLC
        ADC #1
        JC NU2
        .each n 0 1 2 3
        LDA T{n}
        JNZ NU2
        .end
        JMP NU3
NU2:    JMP NUDIV
.segment 4
NUDIV:  NOTE2               ; T / 10. This is how MULDIV begins, without the way over S
        LDA #10
        STA [0]
        LDA #9
        STA [MRET]
        LDA #0
        STA [1]
        STA [2]
        STA [3]
        STA [4]
        STA [5]
        STA [6]
        STA [7]
        STA Y
        JMP DV1
.slot MULR,9,LDA [c]
        LDA [4]             ; what is left over is the digit
        JMP NUPUSH
.any
NU3:    UNDER
        LDA [0]
        STA X
        CLC
        ADC #1
        JC NU4              ; the F
        LDA #3
        STA Y
        PUT 3
.segment 2
.slot SENT,3,LDA [c]
        JMP NU3
.segment 4
NU4:    NOTE3
        JMX NUMR,[NRET]

; LDA #n, JMP LIT: C is a quote, and the text up to the next one goes out. It goes on at .slot LITR,n,LDA [c], with C behind it
.any
LIT:    STA Y
        ROW4
        LDA Y
        STA [LRET]
LT1:    ADV2 10
.slot ADVR2,10,LDA r
        JMP LT2
.any
LT2:    LDA C1
        JZ LT4
        CLC
        ADC #14
        JNZ LT3
        LDA C0
        CLC
        ADC #14
        JZ LT5
LT3:    LDA C0
        STA X
        LDA C1
        STA Y
        PUT 4
.segment 2
.slot SENT,4,LDA [c]
        JMP LT1
LT5:    ADV2 11
.slot ADVR2,11,LDA r
        JMP LT4
.segment 4
LT4:    ROW4
        JMX LITR,[LRET]

; ---- PRINT -----------------------------------------------------------------------------------------------------------------------------------
.slot ADVR,2,LDA r
        JMP PRINT
.any
PRINT:  ROW5
        LDA #1              ; a new line at the end, if nothing else comes
PR0:    STA [NLF]
PR1:    LDA C1
        JZ PREND
        CLC
        ADC #14
        JZ PR20
        CLC
        ADC #15
        JZ PR30
        CLC
        ADC #10
        JNZ PRITEM
        LDA C0              ; 93 TAB, 97 ELSE
        CLC
        ADC #13
        JZ PRTAB
        CLC
        ADC #12
        JZ PREND
PRITEM: LDA #13
        JMP EVAL
PR20:   LDA C0
        CLC
        ADC #14
        JZ PRLIT            ; "
        CLC
        ADC #6
        JZ PRCOMMA          ; ,
        JMP PRITEM
PR30:   LDA C0
        CLC
        ADC #6
        JZ PREND            ; :
        CLC
        ADC #15
        JNZ PRITEM
PRSEMI: ADV2 12             ; ;
.slot ADVR2,12,LDA r
        JMP PR4
PR4:    ROW5
        LDA #0
        JMP PR0
PRLIT:  LDA #0
        JMP LIT
.slot LITR,0,LDA [c]
        JMP PRINT
PRCOMMA: SPACE 5           ; to the next column that is a multiple of 16
.segment 2
.slot SENT,5,LDA [c]
        JMP PC1
.any
PC1:    NOTE1
        LDA [COL0]
        JZ PRSEMI
        JMP PRCOMMA
PRTAB:  LDA #12
        JMP EVALNEXT
.slot EVR,12,LDA [c]
        JMP TAB1
.any
TAB1:   NOTE1
        CLC
        LDA [COL0]
        SBC T0
        LDA [COL1]
        SBC T1
        JNC PRINT
        SPACE 6
.segment 2
.slot SENT,6,LDA [c]
        JMP TAB1
PREND:  ROW5
        LDA [NLF]
        JZ DONE
        LDA #0
        JMP NEWLINE
.slot NLR,0,LDA [c]
        JMP DONE
.slot EVR,13,LDA [c]
        JMP PRVALUE
.any
PRVALUE: NOTE
        LDA [TYPE]
        CLC
        ADC #15
        JZ PRSTR
        JC ERRTM            ; 2, a fraction
        LDA #0
        JMP NUM
.slot NUMR,0,LDA [c]
        SPACE 7
.segment 2
.slot SENT,7,LDA [c]
        JMP PRINT
.any
PRSTR:  ROW T2,T1,T0
        LDA [A2]
        STA X
        LDA [B2]
        STA Y
        JNZ PS1
        LDA X
        JZ PRINT
PS1:    PUT 8
.segment 2
.slot SENT,8,LDA [c]
        JMP PS2
.any
PS2:    UP T0
        JNC PRSTR
        UP T1
        JMP PRSTR

; ---- INPUT -----------------------------------------------------------------------------------------------------------------------------------
; I is either in the program, or in the line that is typed: that one is in page 0. So EVAL can read the numbers in it
.slot ADVR,3,LDA r
        JMP INPUT
.any
INPUT:  ROW4
        LDA #0
        STA [MORE1]
        IS 14,14,IN2        ; "
        LDA #1
        JMP LIT
.slot LITR,1,LDA [c]
        ADV2 13             ; (the ; behind it)
.slot ADVR2,13,LDA r
        JMP IN2
.any
IN2:    LDA #5
        JMP NAME
.slot LVR,5,LDA [c]
        JMP IN3
.any
IN3:    ROW4                ; I waits
        LDA IL
        STA [0]
        LDA IM
        STA [1]
        LDA IH
        STA [2]
        LDA [MORE1]
        JZ INASK
        CLC
        ADC #14
        JZ RDITEM
        LDA [4]
        STA IL
        LDA [5]
        STA IM
        LDA #0
        STA IH
        ADV2 14
INASK:  CHAR 15,3
        PUT 9
.segment 2
.slot SENT,9,LDA [c]
        SPACE 10
.slot SENT,10,LDA [c]
        LDA #1
        JMP EDIT
.slot EDR,1,LDA [c]
        LDA #14
        JMP FETT            ; (I is at the beginning of the line)
.slot ADVR2,14,LDA r
        JMP IN4
.any
IN4:    NOTE
        LDA [TYPE]
        JNZ INSTR
        LDA C1              ; nothing at all is 0
        JZ INNONE
INEVAL: LDA #15
        JMP EVAL
INNONE: TSET 0,0,0,0
        JMP IN5
.slot EVR,15,LDA [c]
        JMP IN5
INSTR:  IS 14,14,INSTR1     ; (a quote)
        JMP INEVAL
INSTR1: LDA #12             ; up to a comma
        STA Y
        JMP TAKETEXT
INTEXT: JMP IN5
IN5:    LDA #3
        JMP ASSIGN
.slot ASR,3,LDA [c]
        JMP IN6
.any
IN6:    DOWNR
        ROW4
        LDA [MORE1]
        CLC
        ADC #14
        JZ RDAWAY
        LDA #0
        STA [MORE1]
        IS 14,4,IN7
        LDA #1
        STA [MORE1]
        LDA IL
        STA [4]
        LDA IM
        STA [5]
IN7:    ROW4
        LDA [0]
        STA IL
        LDA [1]
        STA IM
        LDA [2]
        STA IH
        LDA #15
        JMP FETT
.slot ADVR2,15,LDA r
        JMP IN8
IN8:    IS 14,4,DONE
        ADV2 13

; ---- READ and RESTORE ---------------------------------------------------------------------------------------------------------------------
; READ is like INPUT, but the line that is read is one of the program's. DATA has to be the first thing in its line
.any
READDATA: ROW4
        LDA #2
        STA [MORE1]
        ADV2 13
RDITEM: ROW6
        LDA [0]
        STA IL
        LDA [1]
        STA IM
        LDA [2]
        STA IH
RDFET:  LDA #2
        JMP FETT
.slot ADVR2,2,LDA r
        JMP RD1A
RD1A:   IS 14,4,RD1B
RDADV:  ADV2 14             ; behind a comma, or DATA
RD1B:   IS 6,0,RDLINE       ; (the beginning of such a line)
        JMP RDADV
RDLINE: ROW6                ; no comma: the next line with DATA
        LDA [4]
        STA X
        LDA [5]
        STA Y
        ENTROW Y,X
        LDA [4]
        STA X
        LDA [5]
        STA Y
        JNZ RDL1
        LDA X
        JZ ERROD
RDL1:   ROW Z,Z,T0
        LDA X
        STA [4]
        LDA Y
        STA [5]
        ENTROW Y,X
        LDA [6]
        STA IL
        LDA [7]
        STA IM
        LDA [8]
        STA IH
        JMP RDFET
RDAWAY: ROW6
        LDA IL
        STA [0]
        LDA IM
        STA [1]
        LDA IH
        STA [2]
        JMP IN7
RESTORE: ROW6               ; (CLEAR comes here too. C0 is what it has been told)
        LDA #0
        STA [0]             ; 000, the typed line, where there is no comma
        STA [1]
        STA [2]
        STA [4]
        STA [5]
        LDA C0
        CLC
        ADC #14
        JZ RESTORED
        LDA C0
        JMP REST
RESTORED: LDA #1            ; RESTORE in a program: on to the next character, and DONE
        JMP ADV

; ---- keys --------------------------------------------------------------------------------------------------------------------------------------
; INKEY(n): waits up to n thousandths of a second for a key. T is its code then, or 0. Whoever only looks would miss nearly all: a key is
; on the line for a quarter of a thousandth, and nobody keeps it
.segment 2
INKEY:  LISTEN 0
        LDA [KEYED]
        JZ MS0
        LDA #0
        STA [KEYED]
        LDA [KX]
        STA X
        LDA [KY]
        STA Y
        JMP KEYGOT
MS0:    LDA #1              ; 15 times round this is a thousandth of a second
        STA X
MS1:    LDA #0
MS2:    JRL MSKEY
        NOP
        CLC
        ADC #15
        JNZ MS2
        UP X
        JNC MS1
        JRL MSKEY
        .each n 0 1 2 3
        LDA T{n}
        JNZ MS3
        .end
        JMP ISNUM           ; the time is over, and T is 0
MS3:    CLC                 ; T = T - 1. Adding F to each nibble takes 1 from it, or nothing if the one before carried
        .each n 0 1 2 3
        LDA T{n}
        ADC #15
        STA T{n}
        .end
        JMP MS0
MSKEY:  JMP GETKEY
RESUME: LDA [BACK]          ; it was no character
        JZ MS0
        CLC
        ADC #14
        JZ KEYWAIT
        JMP LKEND
.slot GOT,0,LDA [c]
        JMP KEYGOT
.any
KEYGOT: LDA X
        STA T0
        CLC
        ADC #13
        JNZ KG1
        LDA Y
        JZ BREAK            ; Ctrl-C
KG1:    LDA Y
        STA T1
        LDA #0
        STA T2
        STA T3
        JMP ISNUM

; A program that computes has found the line low, between two statements. See LATE in serial.asm. This looks at what came of it
.segment 2
POLLED: LISTEN 1
        JMP LATE
.slot GOT,1,LDA [c]
        JMP LOOKED
.slot GOT,3,LDA [c]
        JMP LOOKED
.slot GOT,4,LDA [c]
        JMP LOOKED
.any
LOOKED: LDA Y
        JZ LKCTRL
        CLC
        ADC #8
        JC LKPART
LKKEEP: NOTE                ; a whole key. It waits for the next INKEY or INPUT
        LDA X
        STA [KX]
        LDA Y
        STA [KY]
        LDA #1
        STA [KEYED]
        JMP LKEND
LKCTRL: LDA X
        CLC
        ADC #13
        JNZ LKKEEP
        JMP BREAK
; Only its last bits. Ctrl-C ends with six 0s, and no other key does. So it was one if here are at least four, and 1s above them: F0, E0,
; C0 or 80
LKPART: LDA X
        JNZ LKEND
        LDA Y
        CLC
        ADC #1
        JZ BREAK
        CLC
        ADC #1
        JZ BREAK
        CLC
        ADC #2
        JZ BREAK
        CLC
        ADC #4
        JZ BREAK
LKEND:  NOTE                ; who has looked? 1 is STATE, 4 OPER, and 3 a * or / in the middle
        LDA [BACK]
        CLC
        ADC #15
        JZ ST1
        CLC
        ADC #13
        JZ OPER1
        LDA [R1]
        STA Y
        JMP MUAGAIN
