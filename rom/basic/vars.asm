; =================================================================================================================================
;  NAMES, ARRAYS, AND PUTTING A VALUE SOMEWHERE
; =================================================================================================================================
; LDA #n, JMP NAME: the name that begins at C is looked up. It goes on at .slot LVR,n,LDA [c]. Then T is the row that its value is in, TYPE
; says whether it is a string, and a row of R has it as well: 4-6 the row, and 7 is n. NAMENEXT begins behind C. n = 3 is DIM
.any
NAMENEXT: STA X
        ROW Z,RH,RL
        LDA X
        STA [7]
        ADV2 9
.slot ADVR2,9,LDA r
        JMP NAME2
.any
NAME:   STA X
        ROW Z,RH,RL
        LDA X
        STA [7]
NAME2:  LDA C1              ; 4 or 5
        CLC
        ADC #12
        JNC ERRSN
        CLC
        ADC #14
        JC ERRSN
        ADC #4              ; (it is the nibble less 6 now) 2 or 3
        STA T2
        LDA C0
        STA T1
        LDA #15
        STA T0
        LDA #0
        STA Y               ; its TYPE
        ADV2 4
.slot ADVR2,4,LDA r
        JMP NAME3
.any
NAME3:  LDA C1              ; a digit?
        CLC
        ADC #13
        JNZ NAME4
        LDA C0
        CLC
        ADC #6
        JC NAME4
        LDA C0
        STA T0
        ADV2 5
.slot ADVR2,5,LDA r
        JMP NAME4
NAME4:  IS 14,12,NAME6      ; $
        LDA #1
        STA Y
        LDA T0              ; 15, no digit, becomes 14. 0 to 3 become 10 to 13
        CLC
        ADC #1
        JZ NAME5
        ADC #11
        JC ERRSN            ; (4 and more)
        ADC #14             ; (12 to 15 become 10 to 13)
        JMP NAME5A
NAME5:  LDA #14
NAME5A: STA T0
        ADV2 6
.slot ADVR2,6,LDA r
        JMP NAME6
NAME6:  IS 14,8,NAMEEND     ; (
        ROW Z,RH,RL         ; an array. Its name waits on R
        LDA T0
        STA [4]
        LDA T1
        STA [5]
        LDA T2
        STA [6]
        LDA [7]
        STA X
        UP2 RL,RH,ERROM
        LDA X
        CLC
        ADC #13
        JZ NAMEDIM
        ROW T2,T1,T0
        LDA [6]
        JNZ NAMEIDX
        NOTE3               ; no DIM has made this array. So it gets 11 * 11 elements now: that is good for A(10) and for A(10,10)
        LDA [4]
        STA C0
        LDA [5]
        STA C1
        LDA [6]
        STA Y
        LDA C0              ; 7A rows: 121, and the first one
        CLC
        ADC #10
        STA [4]
        LDA C1
        ADC #7
        STA [5]
        LDA Y
        ADC #0
        STA [6]
        CLC
        ADC #9
        JC ERROM            ; (not in 700 and on, for the last row there is the registers)
        ROW T2,T1,T0
        LDA #11
        STA [8]
        LDA #0
        STA [9]
        LDA C0
        STA [4]
        LDA C1
        STA [5]
        LDA Y
        STA [6]
        STA T2
        ROW T2,C1,C0
        LDA #9
        STA [0]
        LDA #7
        STA [1]
        LDA #0
        STA [2]
        STA [3]
NAMEIDX: LDA #8
        JMP EVALNEXT
NAMEDIM: LDA #10
        JMP EVALNEXT
.any
NAMEEND: NOTE
        LDA Y
        STA [TYPE]
        ROW Z,RH,RL
        LDA T0
        STA [4]
        LDA T1
        STA [5]
        LDA T2
        STA [6]
        LDA Y
        STA [8]             ; (see ASSIGN)
        UP2 RL,RH,ERROM
        JMP NAMEBACK
.segment 3
NAMEBACK: JMX LVR,[7]
.slot LVR,3,LDA [c]
        JMP ERRSN           ; DIM without a bracket

; ---- arrays ---------------------------------------------------------------------------------------------------------------------------------
; The variable's row has where its array is: 4-6. And in 9 and 8 how long a row of it is, if it has two dimensions: A(i,j) is number
; i * that + j. At the array's own place 0-3 say how many elements it has, and the first one is behind that
.slot EVR,8,LDA [c]
        JMP INDEX1
.any
INDEX1: IS 14,4,INDEXONE
        PUSH                ; i, and a comma
        BELOW RL,RH,15,ERROM
        LDA [4]
        STA T0
        LDA [5]
        STA T1
        LDA [6]
        STA T2
        ROW T2,T1,T0
        LDA #0
        STA T2
        STA T3
        LDA [8]
        STA T0
        LDA [9]
        STA T1
        LDA #1
        JMP MULDIV
.slot MULR,1,LDA [c]
        JMP INDEX2
.any
INDEX2: LDA #9
PUSHEV: STA X               ; T goes on S, and the next expression is looked at. A as for EVALNEXT
        PUSH
        LDA X
        JMP EVALNEXT
INDEXONE: LDA #0
        STA X
        LDA #9
        JMP PUSHX
PUSHX:  STA Y               ; X goes on S, and then it goes on with what is at 9 or 11
        ROW Z,SH,SL
        LDA X
        STA [0]
        LDA #0
        STA [1]
        STA [2]
        STA [3]
        UP2 SL,SH,ERROM
        LDA Y
        CLC
        ADC #7
        JZ INDEX3
        JMP DIM3
.slot EVR,9,LDA [c]
        JMP INDEX3
.any
INDEX3: IS 14,7,ERRSN       ; )
        UNDER
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC [{n}]
        STA T{n}
        .end
        DOWNR
        LDA [4]
        STA X
        LDA [5]
        STA Y
        LDA [6]
        STA Z
        ROW Z,Y,X
        LDA [4]
        STA C0
        LDA [5]
        STA C1
        LDA [6]
        STA Z
        LDA #0
        STA Y
        LDA X               ; digits 10 to 14 are strings
        CLC
        ADC #6
        JNC INDEX4
        CLC
        ADC #11
        JZ INDEX4
        LDA #1
        STA Y
INDEX4: ROW Z,C1,C0
        CLC
        .each n 0 1 2 3
        LDA T{n}
        SBC [{n}]
        .end
        JNC ERRBS
        LDA T0              ; (the carry is on, and steps over the first row)
        ADC C0
        STA T0
        LDA T1
        ADC C1
        STA T1
        LDA T2
        ADC Z
        STA T2
        LDA #0
        STA Z
        ADV2 7
.slot ADVR2,7,LDA r
        JMP NAMEEND

; DIM: EVAL brings the greatest index
.slot EVR,10,LDA [c]
        JMP DIM1
.any
DIM1:   IS 14,4,DIMONE
        TUP
        LDA #11
        JMP PUSHEV
DIMONE: LDA #1
        STA X
        LDA #11
        JMP PUSHX
.slot EVR,11,LDA [c]
        JMP DIM3
.any
DIM3:   IS 14,7,ERRSN
        TUP
        BELOW RL,RH,15,ERROM
        LDA [4]
        STA X
        LDA [5]
        STA Y
        LDA [6]
        STA Z
        ROW Z,Y,X
        LDA T0
        STA [8]
        LDA T1
        STA [9]
        LDA #0
        STA Z
        LDA #2
        JMP MULDIV
.slot MULR,2,LDA [c]
        JMP DIM4
.any
DIM4:   NOTE3               ; the next free row. (Here S is empty, and C is a bracket, so SL and C are free)
        LDA [4]
        STA X
        LDA [5]
        STA Y
        LDA [6]
        STA SL
        DOWNR
        LDA [4]
        STA C0
        LDA [5]
        STA C1
        LDA [6]
        STA Z
        ROW Z,C1,C0
        LDA X
        STA [4]
        LDA Y
        STA [5]
        LDA SL
        STA [6]
        STA Z
        ROW Z,Y,X
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        LDA #15             ; the carry on
        CLC
        ADC #1
        LDA T0
        ADC X
        STA T0
        LDA T1
        ADC Y
        STA T1
        LDA T2
        ADC Z
        STA T2
        LDA #0
        STA Z
        STA SL
        LDA T3
        ADC #0
        JNZ ERROM
        LDA T1              ; not at 7F0 or behind it
        CLC
        ADC #1
        LDA T2
        ADC #8
        JC ERROM
        NOTE3
        LDA T0
        STA [4]
        LDA T1
        STA [5]
        LDA T2
        STA [6]
        ADV2 8
.slot ADVR2,8,LDA r
        JMP DIM5
DIM5:   IS 14,4,DONE
        LDA #3
        JMP NAMENEXT

; ---- a value is put away ----------------------------------------------------------------------------------------------------------------------
; LDA #n, JMP VROW: MAR goes n rows of 100 behind the variable that is on R. It goes on at .slot ROWR,n,LDA r. An n of 8 more is the same
; row: MAR doesn't see that bit. Only between two statements, for it borrows SL
.segment 3
VROW:   STA SL
        BELOW RL,RH,15,ERROM
        LDA [6]
        CLC
        ADC SL
        STA Z
        LDA [4]
        STA X
        LDA [5]
        STA Y
        ROW Z,Y,X
        LDA SL
        STA X
        LDA #0
        STA Z
        STA SL
        JMX ROWR,X
; LDA #n, JMP ASSIGN: T goes into the variable that is on R. It stays on R. It goes on at .slot ASR,n,LDA [c]
ASSIGN: STA X
        NOTE
        LDA X
        STA [ARET]
        LDA [TYPE]
        STA SL              ; (S is empty here)
        BELOW RL,RH,15,ERROM
        LDA [8]
        XOR SL
        JNZ ERRTM
        LDA SL
        JZ AS1
        LDA #0
AS0:    STA SH              ; a string: SH is 0 for a moment
        STA T0
AS1:    LDA #0
        JMP VROW
.slot ROWR,0,LDA r
        LDA SH
        JZ ASSTR
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        NOTE
        LDA [TYPE]
        CLC
        ADC #15
        JZ AS0              ; that was only the string's place. Now the string itself
ASEND:  NOTE
        JMX ASR,[ARET]
; A string is copied. T2 and T1 are where it is. The variable says where it is to go, and if it doesn't yet, 32 characters are given away
ASSTR:  LDA [0]
        STA X
        LDA [3]
        JNZ ASCOPY
        JMP ASNEW
.any
ASNEW:  NOTE3
        LDA [STR1]
        CLC
        ADC #2
        STA [STR1]
        STA T0
        LDA [STR2]
        ADC #0
        STA [STR2]
        STA T3
        CLC
        ADC #9              ; (not in 700 and on: the last one would reach into the registers)
        JC ERROM
        LDA #1
        STA SH
        JMP AS1
.any
ASCOPY: STA Z
AC1:    ROW T2,T1,T0
        LDA [A2]
        STA Y
        LDA [B2]
        STA SL
        ROW Z,X,T0
        LDA Y
        STA [A2]
        LDA SL
        STA [B2]
        JNZ AC2
        LDA Y
        JZ AC3
AC2:    UP T0
        JNC AC1
        UP T1
        UP X
        JMP AC1
AC3:    STA Z               ; (0)
        STA SL
        LDA #1
        STA SH
        JMP ASEND
