; =================================================================================================================================
;  AFTER A RESET, THE TEXTS, AND THE ERROR REPORT
; =================================================================================================================================
.segment 7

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
.any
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
PROMPT: SAY PROMPTTEXT,9
.slot GOT,9,LDA [c]
        JMP EDSTART
TOOBIG: CHAR 15,3           ; ?: the program would be too long, or the line
        SEND 9
.slot SENT,9,LDA [c]
        JMP PROMPT
; Print the text at 1F00 and T1, T0. Then PRINT goes on at .slot GOT,A
SAYIT:  STA Y
        LDA #15
        STA T2
        LDA #1
        STA T3
        NOTE1
        LDA Y
        STA [DONE]
        LDA #0
        STA [SLASH]
        JMP PRINT

; ---- errors --------------------------------------------------------------------------------------------------------------------------------
; Z524: the error's letter, and how far the character that failed is from the program's first one, which is 0. A line without a number is
; behind the program's 00, and counts on from there. I is behind the character that failed.
.macro FAIL to lo            ; the letter: 4, 5 or 7 is its high nibble, and lo its low one
        LDA #lo
        JMP to
.endm
FULLS:  FAIL ERR5,3         ; S
EMPTYS: FAIL ERR7,3         ; s
FULLR:  FAIL ERR5,2         ; R
EMPTYR: FAIL ERR7,2         ; r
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
ERR:    STA RH              ; The stacks will be empty after this. So R can hold the letter meanwhile
        LDA X
        STA RL
        LDA IL              ; T = I - 2: the program begins at 0001
        CLC
        ADC #14
        STA T0
        LDA IM
        ADC #15
        STA T1
        LDA IH
        ADC #15
        STA T2
        LDA #0
        STA T3
        STA SL
        LDA #1
        STA SH
        LDA #5              ; Is there an event [0? It gets the character's address and the letter
        STA X
        ROW Z,Z,X
        UNSET ERRSHOW
        LOADI
        LDA #0
        STA [4]             ; (an error in the routine itself is shown)
        STA [5]
        STA [6]
        STEP3 T0,T1,T2
        LDA #1
        STA SL
        ROW Z,SH,SL
        .each n 0 1 2 3
        LDA T{n}
        STA [{n}]
        .end
        LDA RL
        STA T0
        LDA RH
        STA T1
        LDA #0
        STA T2
        LDA #2
        JMP CLEAN
ERRSHOW: CHAR 13,0
        SEND2 12
.slot SENT2,12,LDA [c]
        CHAR 10,0
        SEND2 13
.slot SENT2,13,LDA [c]
        LDA RL
        STA X
        LDA RH
        STA Y
        SEND2 15
.slot SENT2,15,LDA [c]
        LDA #8
        JMP NUM
.slot GOT,8,LDA [c]
        JMP ERREND
ERREND: LDA #0
        STA RL
        LDA #1
        STA RH
        JMP THEEND
