; =================================================================================================================================
;  AFTER A RESET, AND THE ERRORS
; =================================================================================================================================
; The words, in the order of their numbers: 80 and on are statements, 90 to 97
; stand in the middle of one, and 98 and on are functions
.segment 7
SETUP:  LDA #0
        STA Z
        STA T0
        STA T1
        LDA #7
        STA IH
SET1:   ROW IH,T1,T0        ; most of the high nibbles are 4: so the letters cost less
        LDA #4
        STA [B1]
        UP T0
        JNC SET1
        UP T1
        JNC SET1
        ROW IH,T1,T0
        .words A1 B1 4 "PRINT INPUT LET IF GOTO GOSUB RETURN FOR NEXT END REM LIST RUN NEW DIM ON"
        .words A1 B1 4 "THEN TO STEP TAB AND OR STOP ELSE RND ABS INT CHR$ INKEY LEN ASC LEFT$"
        .words A1 B1 4 "DATA RANDOMIZE READ RESTORE MID$"
        LDA #0
        STA [B1]            ; the end of the list
        NOTE
        STA [KEYED]         ; no key waits
        STA [A2]            ; the empty string
        STA [B2]
        JMP NEW

; The program is forgotten
.any
NEW:    LDA #0
        JMP NEWPROG
NEWPROG: STA C1
        LDA #0
        STA X
        STA Y
        ENTROW Y,X
        STA [4]
        STA [5]
        NOTE1
        LDA #0
        STA [LAST0]
        STA [LAST1]
        STA [END0]
        STA [END1]
        LDA #1
        STA [END2]
        LDA C1
        JNZ PROMPT          ; (Ctrl-R)
        JMP CLEAR
; The variables, the arrays and the strings are forgotten: rows 200 to 7EF, columns 0 to 7. A: 0 is for the prompt, and 1 runs the program
.any
CLEAR:  STA C0
        LDA #0
        STA T0
        STA T1
        LDA #2
        STA T2
CLR1:   ROW T2,T1,T0
        LDA #0
        .each n 0 1 2 3 4 5 6 7
        STA [{n}]
        .end
        UP T0
        JNC CLR1
        UP T1
        LDA T2
        ADC #0
        STA T2
        CLC
        ADC #9
        JNZ CLR1
        LDA T1
        CLC
        ADC #1
        JNC CLR1
        NOTE3
        LDA #0
        STA [4]
        STA [5]
        LDA #4
        STA [6]
        LDA #14             ; (the first one is at 200: see ASNEW)
        STA [STR1]
        LDA #1
        STA [STR2]
        ROW5
        LDA #0
        STA [PASTE]
        STA [TMP]
        JMP RESTORE
; Ready for the next line
PROMPTNL: LDA #6
        JMP NEWLINE
.slot NLR,6,LDA [c]
        JMP PROMPT
.any
PROMPT: LDA #0
REST:   STA C0
        LDA #0              ; the stacks are empty, and no line runs
        STA SL
        STA RL
        STA X
        STA Y
        NOTE1
        STA [MODE]
        STA [ENT0]
        STA [ENT1]
        LDA #1
        STA SH
        STA RH
        LDA C0
        JNZ NEXTLINE        ; the first line
        ROW5
        LDA [PASTE]
        JNZ PULL
        NOTE1
        LDA [COL0]
        JNZ PROMPTNL
        LDA [COL1]
        JNZ PROMPTNL
        CHAR 14,3           ; >
        SEND2 5
.segment 2
.slot SENT2,5,LDA [c]
        LDA #0
        JMP EDIT

; ---- errors ------------------------------------------------------------------------------------------------------------------------------------
; Two letters, and the line's number if it has one
.any
.macro FAIL a b hi            ; the first letter is 5a or 4a, and the second one 4b
        LDA #a
        STA T0
        LDA #b
        JMP hi
.endm
ERRSN:  FAIL 3,14,ERR5      ; something here is no BASIC
ERRUL:  FAIL 5,12,ERR5      ; there is no such line
FULLS:                      ; (PUSH and UNDER go to these two. The second can't happen)
EMPTYS:
ERROM:  FAIL 15,13,ERR4     ; out of memory
ERRTM:  FAIL 4,13,ERR5      ; a string, a number and a fraction can't stand for each other
ERRRG:  FAIL 2,7,ERR5       ; RETURN without GOSUB
ERROD:  FAIL 15,4,ERR4      ; no more DATA
ERRBS:  FAIL 3,9,ERR5       ; SI, subscript: there is no such element
ERRZ:   FAIL 10,4,ERR5      ; ZD: a division by zero
BREAK:  LDA #0
        NOTE
        STA [KEYED]
        FAIL 14,3,ERR5      ; ^C
ERR4:   STA T2
        LDA #4
        JMP ERR45
ERR5:   STA T2
        LDA #5
ERR45:  STA T1
        LDA #4
ERR:    STA T3
        LDA #0
        STA Z               ; (it may have been in use)
        LDA #7
        JMP NEWLINE
.slot NLR,7,LDA [c]
        LDA T0
        STA X
        LDA T1
        STA Y
        PUT2 6
.segment 2
.slot SENT2,6,LDA [c]
        LDA T2
        STA X
        LDA T3
        STA Y
        PUT2 7
.slot SENT2,7,LDA [c]
        JMP ERR1
.any
ERR1:   NOTE1
        LDA [ENT0]
        JNZ ERR2
        LDA [ENT1]
        JZ ERREND
ERR2:   SPACE2 11
.segment 2
.slot SENT2,11,LDA [c]
        LDA #0              ; R and S may be anything now, and NUM wants an empty S
        STA SL
        LDA #1
        STA SH
        LDA #2
        JMP LINENUM
.slot NUMR,2,LDA [c]
        JMP ERREND
.any
ERREND: ROW5                ; not in the middle of Ctrl-R's lines: then the rest is forgotten, and there is a program up to here
        LDA [PASTE]
        JZ PROMPT
        LDA #0
        JMP CLEAR
