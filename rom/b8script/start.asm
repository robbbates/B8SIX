; =================================================================================================================================
;  AFTER A RESET, THE TEXTS, AND THE ERROR REPORT
; =================================================================================================================================
.segment 7
STEPS = 3                   ; page 3: where it goes on after a text, a number or a character of the report

; The program is still there after a reset, but not after the power was off. RAM wakes up with anything in it, so four nibbles that
; only we would put there tell the two apart: note row 004
WAKE:   INM                 ; (from row 000)
        INM
        INM
        INM
        LDA [0]
        CLC
        ADC #5
        JNZ COLD
        LDA [1]
        CLC
        ADC #8
        JNZ COLD
        LDA [2]
        CLC
        ADC #11
        JNZ COLD
        LDA [3]
        CLC
        ADC #13
        JZ WARM
COLD:   LDA #11
        STA [0]
        LDA #8
        STA [1]
        LDA #5
        STA [2]
        LDA #3
        STA [3]
        NOTE                ; nothing that was typed last, and no program
        LDA #0
        STA [A3]
        STA [B3]
        INM
        STA [A0]
        STA [B0]
        LDA #0
        JMP CLEAR
WARM:   LDA #0              ; the stacks are empty
        STA SL
        LDA #1
        STA SH
        JMP STOP

; Everything that a program leaves behind is forgotten: the words, the variables, the events, the heap and the stacks.
; A: 0 is for the prompt, and 1 runs the program
.segment 6
CLEAR:  STA X
        LDA #7
        STA IH
        LDA #8              ; 1F80 to 1FFF, but not the last row: there are two registers in it
        STA IM
        LDA #0
        STA IL
CLR1:   ROW IH,IM,IL        ; the words and the variables
        LDA #0
        STA [A3]
        STA [B3]
        UP IL
        JNC CLR1
        UP IM
        CLC
        ADC #1              ; F0 to F5 are left: x, y and z
        JNC CLR1
        ROW IH,IM,IL
        LDA #0
        .each n 0 1 2 3 4 5
        STA [A3]
        STA [B3]
        INM
        .end
        LDA #5              ; the events
        STA Y
        ROW Z,Z,Y
        LDA #0
        .each n 0 1 2 3
        STA [4]
        STA [5]
        STA [6]
        INM
        .end
        STA SL              ; the stacks, and T
        STA RL
        STA T0
        STA T1
        STA T2
        STA T3
        STA IM
        STA IH
        LDA #1
        STA IL
        STA SH
        STA RH
        NOTE3               ; the heap's top: 0800
        LDA #0
        STA [H0]
        STA [H1]
        STA [H3]
        LDA #8
        STA [H2]
        ROW Z,Z,Z           ; its first two cells: the limit, 17FF, and what this is: a checked build of version 1.0
        LDA #15
        STA [A1]
        STA [B1]
        INM
        LDA #7
        STA [A1]
        LDA #1
        STA [B1]
        INM
        STA [A1]
        LDA #0
        STA [B1]
        INM
        STA [A1]
        STA [B1]
        LDA X
        JZ STOP
        JMP NEXT

.segment 7
; The editor's turn. T goes to the stack, so that the next line finds it there
STOP:   ROW Z,SH,SL
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        UP2 SL,SH,PROMPT
PROMPT: SAY PROMPTTEXT,1
.slot STEPS,1,LDA [c]
        JMP EDSTART
TOOBIG: SAY ERRTEXT,2       ; the program would be too long. That is the only error without a letter

.slot STEPS,2,LDA [c]
        JMP PROMPT
.slot STEPS,0,LDA [c]
        JMP EDIT

; ---- what is printed here comes back to STEPS, by the nibble in STEPN ---------------------------------------------------------------------
.macro NUMT step            ; print T, and go on at step
        LDA #step
        JMP NUMTHEN
.endm
.macro CHART lo hi step     ; print a character, and go on at step
        CHAR lo,hi
        LDA #step
        JMP CHARTHEN
.endm
.macro NOTE9 r              ; MAR on row 009, by way of a register that is free. A is lost
        LDA #9
        STA r
        ROW Z,Z,r
.endm
NUMTHEN: STA Y
        NOTE9 X
        LDA Y
        STA [STEPN]
        LDA #8
        JMP NUM
CHARTHEN: NOTE
        .each n 1 2 3 4 5 6 7 8 9
        INM
        .end
        STA [STEPN]
        SEND2 15
SAYIT:  STA Y               ; print the text at 1F00 and T1, T0. Go on at step A
        NOTE9 X
        LDA Y
        STA [STEPN]
        LDA #15
        STA T2
        LDA #1
        STA T3
        NOTE1
        LDA #9
        STA [DONE]
        LDA #0
        STA [SLASH]
        JMP PRINT
STEP:   NOTE9 X
        JMX STEPS,[STEPN]
.segment 2
.slot GOT,9,LDA [c]
        JMP STEP
.slot GOT,8,LDA [c]
        JMP STEP
.slot SENT2,15,LDA [c]
        JMP STEP
.segment 7

; ---- errors --------------------------------------------------------------------------------------------------------------------------------
;     Err Z @ 4,16        the letter, the line, and the column
;     D:3: 1 2 42         how many numbers were on the data stack, and the last eight
;     R:1                 and how many on the return stack
; I is behind the character that failed.
.macro FAIL to lo            ; the letter: 4, 5 or 7 is its high nibble, and lo its low one
        LDA #lo
        JMP to
.endm
FULLS:  LDA #15             ; (so many that the report's own numbers have no place. The last ones make way)
        STA SH
        LDA #0
        STA SL
        FAIL ERR5,3         ; S
EMPTYS: LDA #0
        STA SL
        LDA #1
        STA SH
        FAIL ERR7,3         ; s
FULLR:  FAIL ERR5,2         ; R
EMPTYR: LDA #0
        STA RL
        LDA #1
        STA RH
        FAIL ERR7,2         ; r
ERRQ:   FAIL ERR5,1
ERRWHAT: FAIL ERR5,7        ; W
ERRX:   FAIL ERR5,8
ERRZ:   FAIL ERR5,10
ERRU:   DOWN2 RL,RH,EMPTYR  ; the word was called from there
        ROW Z,RH,RL
        LOADI
        LDA #5
ERR5:   STA X
        LDA #5
        JMP ERR
ERR7:   STA X
        LDA #7
        JMP ERR
ERRH:   FAIL ERR4,8
ERRO:   FAIL ERR4,15
ERRSKIP: FAIL ERR4,14       ; N
ERRB:   LDA #2
ERR4:   STA X
        LDA #4
ERR:    STA Y
        NOTE3
        LDA IL
        CLC
        ADC #15
        STA [E0]
        LDA IM
        ADC #15
        STA [E1]
        LDA IH
        ADC #15
        STA [E2]
        .each n 4 5 6 7 8 9
        INM
        .end
        LDA X
        STA [LET0]
        LDA Y
        STA [LET1]
        LDA RL
        STA [RDEEP0]
        LDA RH
        STA [RDEEP1]
        ROW Z,SH,SL         ; T goes to the others
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        UP2 SL,SH,RP1
RP1:    SAY ERRTEXT,3           ; Err
.slot STEPS,3,LDA [c]
        LDA [LET0]
        STA X
        LDA [LET1]
        STA Y
        LDA #4
        JMP CHARTHEN
.slot STEPS,4,LDA [c]
        SAY ATTEXT,5           ; @
; Count the lines and the columns up to the place. A 00 on the way is the program's end, and what follows that is line 0
.slot STEPS,5,LDA [c]
        JMP LCOUNT
.segment 2
LCOUNT: LDA #0
        STA IM
        STA IH
        STA T1
        STA T2
        STA T3
        STA Y
        STA RL
        LDA #1
        STA IL
        STA T0              ; T is the line
        STA X               ; RL, Y and X the column
LC1:    NOTE3
        LDA IL
        CLC
        SBC [E0]
        JNZ LC2
        LDA IM
        SBC [E1]
        JNZ LC2
        LDA IH
        SBC [E2]
        JZ LC5
LC2:    ROW IH,IM,IL
        STEP3 IL,IM,IH
        LDA [B0]
        JNZ LC4
        LDA [A0]
        JZ LC3
        CLC
        ADC #3
        JNZ LC4
        STEP3 T0,T1,T2
LCNEW:  LDA #1
        STA X
        LDA #0
        STA Y
        STA RL
        JMP LC1
LC3:    STA T0
        STA T1
        STA T2
        JMP LCNEW
LC4:    STEP3 X,Y,RL
        JMP LC1
LC5:    LDA #10
        STA RH
        ROW Z,Z,RH
        LDA X
        STA [0]
        LDA Y
        STA [1]
        LDA RL
        STA [2]
        LDA T0              ; Ctrl-E will take this line, if it is one
        JNZ LC6
        LDA T1
        JNZ LC6
        LDA T2
        JZ LC7
LC6:    NOTE2
        LDA T0
        STA [N0]
        LDA T1
        STA [N1]
        LDA T2
        STA [N2]
LC7:    NUMT 6
.segment 7
.slot STEPS,6,LDA [c]
        CHART 12,2,7
.slot STEPS,7,LDA [c]
        LDA #10
        STA X
        ROW Z,Z,X
        LDA [0]
        STA T0
        LDA [1]
        STA T1
        LDA [2]
        STA T2
        LDA #0
        STA T3
        NUMT 8
.slot STEPS,8,LDA [c]
        SAY DTEXT,9           ; D:
.macro TDEPTH lo hi         ; T = a stack's place less 010 or 011
        LDA lo
        CLC
        ADC #15
        STA T0
        LDA hi
        ADC #14
        STA T1
        LDA #0
        STA T2
        STA T3
.endm
.slot STEPS,9,LDA [c]
        TDEPTH SL,SH
        NUMT 10
.slot STEPS,10,LDA [c]
        CHART 10,3,11
.slot STEPS,11,LDA [c]
        LDA #1              ; the first that is shown is row 011, or the eighth from the top
        STA RL
        STA RH
        TDEPTH SL,SH
        LDA T0
        CLC
        ADC #7
        LDA T1
        ADC #0
        JZ VALUES           ; 8 or fewer
        LDA SL
        CLC
        ADC #8
        STA RL
        LDA SH
        ADC #15
        STA RH
.slot STEPS,12,LDA [c]
VALUES: LDA RL
        XOR SL
        JNZ VA1
        LDA RH
        XOR SH
        JNZ VA1
        SAY RTEXT,14          ; R:
VA1:    CHART 0,2,13
.slot STEPS,13,LDA [c]
        ROW Z,RH,RL
        .each n 0 1 2 3
        LDA [{n}]
        STA T{n}
        .end
        UP2 RL,RH,VA2
VA2:    NUMT 12
.slot STEPS,14,LDA [c]
        LDA [RDEEP0]
        STA T0
        LDA [RDEEP1]
        CLC
        ADC #15
        STA T1
        LDA #0
        STA T2
        STA T3
        NUMT 15
.slot STEPS,15,LDA [c]
        LDA #0
        STA SL
        STA RL
        LDA #1
        STA SH
        STA RH
        JMP THEEND
