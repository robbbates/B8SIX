; =================================================================================================================================
;  THE PROGRAM RUNS
; =================================================================================================================================
.segment 0
.whole
.at 0                       ; reset comes here. The PC and CTL may wake up a cycle apart, so the first two bytes must be NOPs
        NOP
        NOP
        JMP SETUP

; LDA #n, JMP ADV: I goes to the next character, and C is that one. It goes on at .slot ADVR,n,LDA r. FETCH: only C. X is lost
ADV:    STA X
        LDA IL
        CLC
        ADC #1
        STA IL
        JNC FET
        LDA IM
        ADC #0
        STA IM
        JNC FET
        LDA IH
        ADC #0
        STA IH
        CLC
        ADC #9              ; page 7 is left out
        JNZ FET
        LDA #8
        STA IH
        JMP FET
FETCH:  STA X
FET:    ROW IH,IM,IL
        LDA IH
        CLC
        ADC #8
        JC FE1
        LDA [A0]
        STA C0
        LDA [B0]
        STA C1
        JMX ADVR,X
FE1:    LDA [A1]
        STA C0
        LDA [B1]
        STA C1
        JMX ADVR,X

.slot ADVR,15,LDA r
        JMX ADVR2,T3

.any
ADVT:   STA T3              ; see ADV2
        LDA #15
        JMP ADV
FETT:   STA T3              ; and the same for FETCH
        LDA #15
        JMP FETCH
.segment 0

; A statement is over. What comes now has to be a : or the end of the line. Or ELSE, and then the rest is not for us
.slot ADVR,1,LDA r
DONE:   LDA C1
        JZ ENDLINE
        CLC
        ADC #7              ; 9
        JZ ENDLINE
        CLC
        ADC #6              ; 3
        JNZ ERRSN
        LDA C0
        CLC
        ADC #6              ; 3A
        JNZ ERRSN
        LDA #0
        JMP ADV
.slot ADVR,0,LDA r
STATE:  NOTE                ; has somebody pressed Ctrl-C?
        LDA [KEYED]
        JNZ STKEY
ST0:    JRL STLOOK
ST1:    LDA C1
        CLC
        ADC #8
        JNC STLET           ; (A is 0 for 8, 1 for 9 and 2 for A)
        JNZ ST9
        JMX STM,C0
STLOOK: JMP POLLED
STKEY:  LDA [KY]
        JNZ ST0
        LDA [KX]
        CLC
        ADC #13
        JNZ ST0
        JMP BREAK
STLET:  CLC                 ; below 80: a letter begins a LET. (A is 8 more than the nibble)
        ADC #4
        JNC DONE            ; nothing at all, or a second :
        LDA #0
        JMP NAME
ST9:    CLC
        ADC #14
        JZ STA
        LDA C0              ; 90 and more: STOP is 96
        CLC
        ADC #10
        JNZ DONE
        JMP PROMPT

STA:    LDA C0              ; A0 DATA, A1 READ, A2 RESTORE
        JZ ENDLINE
        CLC
        ADC #15
        JZ READDATA
        LDA #2
        STA C0
        JMP RESTORE

; The next line
ENDLINE: NOTE1
        LDA [ENT0]
        STA X
        LDA [ENT1]
        STA Y
        JNZ NEXTLINE
        LDA X
        JZ PROMPT           ; that was a line without a number
NEXTLINE: ENTROW Y,X        ; the line behind the one in Y and X
        LDA [4]
        STA X
        LDA [5]
        STA Y
        JNZ GOLINE
        LDA X
        JZ PROMPT           ; there is none
GOLINE: NOTE1               ; the line in Y and X
        LDA X
        STA [ENT0]
        LDA Y
        STA [ENT1]
        LDA [MODE]
        STA C0
        ENTROW Y,X
        LDA [6]
        STA IL
        LDA [7]
        STA IM
        LDA [8]
        STA IH
        LDA C0              ; STATE, or LISTLINE
        JMP FETCH

; ---- the statements, by the low nibble of their number ----------------------------------------------------------------------------------------
.slot STM,0,LDA r
        LDA #2
        JMP ADV             ; PRINT
.slot STM,1,LDA r
        LDA #3
        JMP ADV             ; INPUT
.slot STM,2,LDA r
        LDA #0
        JMP NAMENEXT        ; LET
.slot STM,3,LDA r
        LDA #0
        JMP EVALNEXT        ; IF
.slot STM,4,LDA r
        LDA #1
        JMP EVALNEXT        ; GOTO
.slot STM,5,LDA r
        LDA #2
        JMP EVALNEXT        ; GOSUB
.slot STM,6,LDA r
        JMP RETURN
.slot STM,7,LDA r
        LDA #1
        JMP NAMENEXT        ; FOR
.slot STM,8,LDA r
        LDA #2
        JMP NAMENEXT        ; NEXT
.slot STM,9,LDA r
        JMP PROMPT          ; END
.slot STM,10,LDA r
        JMP ENDLINE         ; REM
.slot STM,11,LDA r
        JMP LIST
.slot STM,12,LDA r
        LDA #1
        JMP CLEAR           ; RUN
.slot STM,13,LDA r
        JMP NEW
.slot STM,14,LDA r
        LDA #3
        JMP NAMENEXT        ; DIM
.slot STM,15,LDA r
        LDA #3
        JMP EVALNEXT        ; ON

; ---- GOTO GOSUB RETURN -------------------------------------------------------------------------------------------------------------------------
.slot EVR,1,LDA [c]
        JMP GO
.slot EVR,2,LDA [c]
        JMP GOSUB
.any
GOSUB:  NOTE1               ; I and the line wait on R
        LDA [ENT0]
        STA X
        LDA [ENT1]
        STA Y
        ROW Z,RH,RL
        LDA IL
        STA [4]
        LDA IM
        STA [5]
        LDA IH
        STA [6]
        LDA X
        STA [14]
        LDA Y
        STA [15]
        UP2 RL,RH,ERROM
GO:     LDA #3              ; T is a line's number
        JMP FIND
.slot FINDR,3,LDA r
        JC ERRUL
        JMP GOLINE
.any
RETURN: DOWN2 RL,RH,ERRRG
        ROW Z,RH,RL
        LOADI
        LDA [14]
        STA X
        LDA [15]
        STA Y
        LDA #0              ; behind ON n GOSUB there may be more numbers and commas. ON3 skips them
        STA T0
        LDA #4
        JMP GOBACK
GOBACK: STA SL              ; back to I, in the line of Y and X. (Between two statements S is empty, so SL is 0, and free for a moment)
        NOTE1
        LDA X
        STA [ENT0]
        LDA Y
        STA [ENT1]
        LDA SL
        STA X
        LDA #0
        STA SL
        LDA X
        JMP FETCH
; FIND looks for the line with the number T. It goes on at .slot FINDR,n,LDA r, without a carry if there is one.
; Y and X are its row, and C the one before. If there is none, the carry is on, and Y and X are the one that it would stand before. I is lost
.segment 5
FIND:   STA IH
        LDA #0
        STA C0
        STA C1
        LDA #1
        STA Z
FI1:    ROW Z,C1,C0
        LDA [4]
        STA X
        LDA [5]
        STA Y
        JNZ FI2
        LDA X
        JZ FINO
FI2:    ROW Z,Y,X
        .each n 0 1 2 3
        LDA [{n}]
        XOR T{n}
        JNZ FI3
        .end
FIEND:  STA Z               ; (A is 0, and XOR has put the carry off)
        JMX FINDR,IH
FINO:   LDA #15
        CLC
        ADC #1              ; the carry on, and A is 0
        JMP FIEND
FI3:    CLC
        .each n 0 1 2 3
        LDA T{n}
        SBC [{n}]
        .end
        JC FINO
        LDA X
        STA C0
        LDA Y
        STA C1
        JMP FI1

.any
; ---- IF and ON ------------------------------------------------------------------------------------------------------------------------------
.slot EVR,0,LDA [c]
        JMP IF
.any
IF:     .each n 0 1 2 3
        LDA T{n}
        JNZ IFYES
        .end
IFNO:   LDA C1              ; not true: is there an ELSE?
        JZ ENDLINE
        CLC
        ADC #7
        JNZ IFN1
        LDA C0
        CLC
        ADC #9
        JZ IFTHEN
IFN1:   LDA #5
        JMP ADV
.slot ADVR,5,LDA r
        JMP IFNO
IFYES:  IS 7,0,STATE        ; THEN is 90. Without one a statement may follow at once
IFTHEN: LDA #6
        JMP ADV
.slot ADVR,6,LDA r
        LDA C1
        CLC
        ADC #13
        JNZ STATE
        LDA #1              ; a number: GOTO
        JMP EVAL
.slot EVR,3,LDA [c]
        LDA C0              ; ON: GOTO is 84 and GOSUB 85. T counts down
        STA Y
        JMP ON1
.any
ON1:    DOWN T0
        JNZ ON2
        LDA Y
        CLC
        ADC #13
        JMP EVALNEXT        ; 1 or 2, as above
ON2:    LDA #7
        JMP ADV
.slot ADVR,7,LDA r
        JMP ON3
.slot ADVR,4,LDA r
        JMP ON3
ON3:    LDA C1              ; the list ends at the end of the line, or at ELSE, or at a :
        JZ DONE
        CLC
        ADC #8
        JC DONE
        ADC #5
        JNZ ON4
        LDA C0
        CLC
        ADC #6
        JC DONE
ON4:    IS 14,4,ON2
        JMP ON1

; ---- LET and FOR --------------------------------------------------------------------------------------------------------------------------------
; The name is on R now: see NAME. So is a FOR's until all of it has been read
.slot LVR,0,LDA [c]
        LDA #4
        JMP EQUALS
.slot LVR,1,LDA [c]
        LDA #5
        JMP EQUALS
.any
EQUALS: STA Y
        IS 13,3,ERRSN
        LDA Y
        JMP EVALNEXT
.slot EVR,4,LDA [c]
        LDA #0
        JMP ASSIGN
.slot EVR,5,LDA [c]
        LDA #1
        JMP ASSIGN
.slot ASR,0,LDA [c]
        JMP DROPR
.any
DROPR:  DOWNR
        JMP DONE
.slot ASR,1,LDA [c]
        JMP FOR1
.any
FOR1:   IS 7,15,ERRSN       ; TO is 91
        LDA #6
        JMP EVALNEXT
.slot EVR,6,LDA [c]
        JMP FOR2
.any
FOR2:   LDA T3              ; With the top bit turned over, a compare without signs is one with signs
        CLC
        ADC #8
        STA T3
        PUSH                ; the limit waits in row 010
        IS 7,14,FORONE      ; STEP is 92
        LDA #7
        JMP EVALNEXT
FORONE: TSET 0,0,0,1
        JMP FOR3
.slot EVR,7,LDA [c]
        JMP FOR3
FOR3:   LDA #4              ; 400 rows further
        JMP VROW
.segment 3
.slot ROWR,4,LDA r
        .each n 0 1 2 3
        LDA T{n}
        STA [L{n}]
        .end
        LDA IL
        STA [8]
        LDA IM
        STA [9]
        ROW Z,SH,SL         ; (VROW has made SL 0, so this is row 010)
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
        NOTE1
        LDA [ENT0]
        STA C0
        LDA [ENT1]
        STA C1
        LDA #2
        JMP VROW
.segment 3
.slot ROWR,2,LDA r
        .each n 0 1 2 3
        LDA T{n}
        STA [L{n}]
        .end
        LDA C0
        STA [8]
        LDA C1
        STA [9]
        LDA #8
        JMP VROW
.segment 3
.slot ROWR,8,LDA r
        LDA IH
        STA [7]
        JMP FOR4
.any
FOR4:   DOWNR
        LDA #1
        JMP FETCH           ; (C was needed for something else)

; NEXT. T is the variable's row, and R has it too
.slot LVR,2,LDA [c]
        JMP NEXT
.any
NEXT:   LDA T2
        CLC
        ADC #4
        STA T2
        ROW T2,T1,T0
        LDA [8]
        STA C0
        LDA [9]
        STA C1
        LDA T2
        CLC
        ADC #12
        STA T2
        ROW T2,T1,T0
        LDA [7]
        STA X
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
        ROW Z,SH,SL         ; where the loop begins waits in row 010
        LDA C0
        STA [0]
        LDA C1
        STA [1]
        LDA X
        STA [2]
        LDA #12
        JMP VROW
.segment 3
.slot ROWR,12,LDA r
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC [L{n}]
        STA T{n}
        .end
        LDA [7]
        STA C0              ; the step's sign
        LDA #2
        JMP ASSIGN
.slot ASR,2,LDA [c]
        LDA #10
        JMP VROW
.segment 3
.slot ROWR,10,LDA r
        LDA T3
        CLC
        ADC #8
        STA T3
        LDA C0
        CLC
        ADC #8
        JC NXDOWN
        .each n 0 1 2 3     ; up: over if the limit is less than T
        LDA [L{n}]
        SBC T{n}
        .end
        JC NXOVER
NXLOOP: LDA [8]
        STA X
        LDA [9]
        STA Y
        ROW Z,SH,SL
        LDA [0]
        STA IL
        LDA [1]
        STA IM
        LDA [2]
        STA IH
        DOWNR
        LDA #1
        JMP GOBACK
NXDOWN: CLC
        .each n 0 1 2 3
        LDA T{n}
        SBC [L{n}]
        .end
        JNC NXLOOP
NXOVER: DOWNR
        LDA #3
        JMP FETT
.slot ADVR2,3,LDA r
        JMP NXMORE
NXMORE: IS 14,4,DONE        ; NEXT J,I
        LDA #2
        JMP NAMENEXT
