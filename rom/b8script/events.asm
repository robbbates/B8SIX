; =================================================================================================================================
;  EVENTS, AND THE BREAK KEY
; =================================================================================================================================
; HELPERS: a few characters of B8Script that the ROM writes to 07E0 when it starts. The interpreter runs them, as it runs any program:
;     07E0    :,{1+,256*}+]   @, for a number that stands across the end of 1K
;     07F0    :{@+:}!]    ^, for a number that stands across the end of 1K
;     07F8    01          where [1 comes back to
;     07F9    02          where [3 comes back to
;     07FA    00          where [0 and [2 come back to: the program ends
;     0000    03          where a word points that nobody has defined: see WORD
; The routine of event n is in note row 005 + n, columns 4 to 6. 0 is none.
.any
.macro ROW6                 ; event 1
        LDA #6
        STA X
        ROW Z,Z,X
.endm
.macro ROW8                 ; event 3
        LDA #8
        STA X
        ROW Z,Z,X
.endm
.macro UNSET no             ; go to no if there is none
        LDA [4]
        JNZ @set
        LDA [5]
        JNZ @set
        LDA [6]
        JZ no
@set:
.endm
BREAK:  ROW6                ; Ctrl-C. The program would go on at I
        UNSET BROKEN
        LDA #8
        JMP EVENT
BROKEN: STEP3 IL,IM,IH      ; (the error's place is the character at I, and not the one before it)
        LDA #5              ; (the break key is no error for [0. The program ends, so nobody will miss it)
        STA X
        ROW Z,Z,X
        LDA #0
        STA [4]
        STA [5]
        STA [6]
        JMP ERRB
IDLE:   ROW8                ; 0? waits
        UNSET KEYFOR
        DOWN3 IL,IM,IH      ; (the ? is done again after it)
        LDA #9
; Two go on the return stack: where the program is, and where the routine comes back to. The event is unset meanwhile: its address waits
; in columns 0 to 2 of its row
EVENT:  STA Y               ; 07F8 or 07F9. X is the event's row
        PARKI
        UP2 RL,RH,FULLR
        ROW Z,Z,X
        LOADI
        LDA IL
        STA [0]
        LDA IM
        STA [1]
        LDA IH
        STA [2]
        LDA #0
        STA [4]
        STA [5]
        STA [6]
        ROW Z,RH,RL
        LDA Y
        STA [4]
        LDA #15
        STA [5]
        LDA #7
        STA [6]
        UP2 RL,RH,FULLR
        JMP NEXT
.any
BACKIDLE: LDA #8
        JMP BACKTO
BACKBREAK: LDA #6
BACKTO: STA X               ; the event's row: it is set again
        ROW Z,Z,X
        LDA [0]
        STA [4]
        LDA [1]
        STA [5]
        LDA [2]
        STA [6]
        DOWN2 RL,RH,EMPTYR  ; and the program goes on
        ROW Z,RH,RL
        LOADI
        LDA X
        CLC
        ADC #8
        JC NEXT             ; the idle event
        .each n 0 1 2 3
        LDA T{n}
        JNZ DROP            ; it goes on
        .end
        JMP THEEND

; The end of a program, whatever ended it. Is there an event [2? Then it runs, on empty stacks, and comes back here
.any
THEEND: SET X,7
        ROW Z,Z,X
        UNSET STOP
        LOADI
        LDA #0
        STA [4]
        STA [5]
        STA [6]
        ROW6
        LDA #0
        STA [4]
        STA [5]
        STA [6]
; A routine runs on empty stacks, but for the way back: 07FA
        LDA #0
CLEAN:  STA Y               ; (A: where S is to be. [0 wants two numbers on the stack)
        LDA #0
        STA SL
        LDA #1
        STA SH
        STA RH
        STA RL
        ROW Z,SH,SL         ; row 010, the first of both
        LDA #10
        STA [4]
        LDA #15
        STA [5]
        LDA #7
        STA [6]
        LDA Y
        STA SL
        JMP NEXT
