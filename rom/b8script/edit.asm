; =================================================================================================================================
;  THE LINE THAT IS BEING TYPED
; =================================================================================================================================
; It is at 1800, in columns A3 and B3 of rows 000 to 07F, and a 00 is its end. IM and IL are the cursor. T1 and T0 are P, another place in the
; line. What is changed in the middle of the line has to be printed again up to its end, and then the cursor goes back.
; For a ? in a program, I waits on the return stack, and the ?'s number on the data stack.
.segment 5
CL = 4                      ; (IL and IM)
CH = 5
CTRL = 23                   ; page 3: the keys Ctrl-@ to Ctrl-O, by their number

; n? ( -n -- address )
ASKLINE: PARKI
        UP2 RL,RH,FULLR
        PUSH
        NEG4 T0,T1,T2,T3
        LDA T3              ; not more than 127
        JNZ AK1
        LDA T2
        JNZ AK1
        LDA T1
        CLC
        ADC #8
        JNC AK2
AK1:    LDA #15
        STA T0
        LDA #7
        STA T1
AK2:    NOTE1
        LDA #1
        STA [ASKED]
        INM
        JMP EDLIMIT
; The prompt has been printed: the editor wants a line
EDSTART: NOTE1
        LDA #0
        STA [ASKED]
        INM
        LDA #0
        STA [CHANGE]
        LDA #15
        STA T0
        LDA #7
        STA T1
EDLIMIT: LDA T0
        STA [LIMIT0]
        LDA T1
        STA [LIMIT1]
        LDA #0
        STA CL
        STA CH
        ROW Z,Z,Z           ; what was typed before is still there. Only its first character has to go, and is kept: see RECALL
        LDA [A3]
        STA X
        LDA [B3]
        STA Y
        LDA #0
        STA [A3]
        STA [B3]
        LDA X
        JNZ EDFIRST
        LDA Y
        JZ EDIT
EDFIRST: LDA #9
        STA T0
        ROW Z,Z,T0
        LDA X
        STA [FIRST0]
        LDA Y
        STA [FIRST1]
EDIT:   LDA #2
        JMP ANYKEY

EDKEY:  LDA Y
        CLC
        ADC #8
        JC EDIT             ; 80 and more: we began to look when a character was half over
        LDA Y
        JZ EDCTRL
        CLC
        ADC #15
        JZ ED10
        CLC
        ADC #10
        JNZ EDPUT
        LDA X
        CLC
        ADC #1
        JZ BACKSP           ; 7F. Many terminals send it for the backspace key
        JMP EDPUT
ED10:   LDA X               ; 10 to 1F
        CLC
        ADC #14
        JZ EDREAD           ; Ctrl-R
        CLC
        ADC #11
        JZ EDWRITE          ; Ctrl-W
        JMP EDIT
EDREAD: LDA #2
        JMP COMMAND
EDWRITE: LDA #1
        JMP COMMAND
EDCTRL: JMX CTRL,X
.each n 0 2 4 6 9 10 15
.slot CTRL,{n},LDA r
        JMP EDIT
.end
.slot CTRL,1,LDA r          ; Ctrl-A
        JMP HOME
.slot CTRL,3,LDA r          ; Ctrl-C
        JMP CANCEL
.slot CTRL,5,LDA r          ; Ctrl-E
        LDA #5
        JMP COMMAND
.slot CTRL,7,LDA r          ; Ctrl-G
        LDA #7
        JMP COMMAND
.slot CTRL,8,LDA r          ; the backspace key
        JMP BACKSP
.slot CTRL,11,LDA r         ; Ctrl-K
        JMP KILL
.slot CTRL,12,LDA r         ; Ctrl-L
        LDA #12
        JMP COMMAND
.slot CTRL,13,LDA r         ; Enter
        JMP ENTERKEY
.slot CTRL,14,LDA r         ; Ctrl-N
        LDA #14
        JMP COMMAND

; A command of the editor, by its number in A. In a program's line there are none
COMMAND: STA X
        NOTE1
        LDA [ASKED]
        JNZ EDIT
        INM
        INM
        LDA X
        STA [CODE]
        CHAR 13,0
        SEND2 7             ; (program.asm)

; A character goes in at the cursor. First: is there room?
EDPUT:  LDA #0
        STA T0
        STA T1
PU1:    ROW Z,T1,T0
        LDA [A3]
        JNZ PU2
        LDA [B3]
        JZ PU3
PU2:    UP T0
        JNC PU1
        UP T1
        JMP PU1
PU3:    NOTE2
        LDA T0
        CLC
        SBC [LIMIT0]
        LDA T1
        SBC [LIMIT1]
        JC PU4
        CHAR 7,0            ; a beep
        SEND2 5
PU4:    LDA CL
        STA T0
        LDA CH
        STA T1
; X and Y go in at P, and what was there is the next to go in, until that is the 00
PU5:    ROW Z,T1,T0
        LDA [A3]
        STA T2
        LDA [B3]
        STA T3
        LDA X
        STA [A3]
        LDA Y
        STA [B3]
        JNZ PU6
        LDA X
        JNZ PU6
        UP CL
        JNC TOCURSOR
        UP CH
        JMP TOCURSOR
PU6:    SEND2 0
.slot SENT2,0,LDA [c]
        JMP PU7
PU7:    LDA T2
        STA X
        LDA T3
        STA Y
        UP T0
        JNC PU5
        UP T1
        JMP PU5
; The terminal's cursor is at P. Bring it back to ours
TOCURSOR: LDA T0
        XOR CL
        JNZ TC1
        LDA T1
        XOR CH
        JZ EDIT
TC1:    LDA T0
        CLC
        ADC #15
        STA T0
        LDA T1
        ADC #15
        STA T1
        CHAR 8,0
        SEND2 1
.slot SENT2,1,LDA [c]
        JMP TOCURSOR

; The character before the cursor goes away
.macro CURSORLEFT none      ; go to none if the cursor is at the beginning
        LDA CL
        JNZ @ok
        LDA CH
        JZ none
@ok:    LDA CL
        CLC
        ADC #15
        STA CL
        LDA CH
        ADC #15
        STA CH
.endm
BACKSP: CURSORLEFT EDIT
        CHAR 8,0
        SEND2 4
.slot SENT2,4,LDA [c]
        JMP TAKEOUT
; And the one under it. All that follow move one to the left
TAKEOUT: LDA CL
        STA T0
        LDA CH
        STA T1
        ROW Z,T1,T0
        LDA [A3]
        JNZ TO1
        LDA [B3]
        JZ EDIT
TO1:    ROW Z,T1,T0
        INM
        LDA [A3]
        STA X
        LDA [B3]
        STA Y
        ROW Z,T1,T0
        LDA X
        STA [A3]
        LDA Y
        STA [B3]
        JNZ TO2
        LDA X
        JNZ TO2
        CHAR 0,2            ; a space where the last one was
        SEND2 3
TO2:    SEND2 2
.slot SENT2,2,LDA [c]
        JMP TO3
TO3:    UP T0
        JNC TO1
        UP T1
        JMP TO1
.slot SENT2,3,LDA [c]
        JMP TO4
TO4:    UP T0
        JNC TOCURSOR
        UP T1
        JMP TOCURSOR

; What follows ESC [
ARROW:  CLC                 ; A is its high nibble less 3: 1 for 40 to 4F, and 4 for 70 to 7F
        ADC #15
        JNZ AR7
        LDA X
        CLC
        ADC #15
        JZ RECALL           ; A: up
        CLC
        ADC #15
        JZ ERASE            ; B: down
        CLC
        ADC #15
        JZ RIGHT            ; C
        CLC
        ADC #15
        JZ LEFT             ; D
        CLC
        ADC #14
        JZ TOEND            ; F: the key End
        CLC
        ADC #14
        JZ HOME             ; H
        JMP EDIT
AR7:    LDA T3              ; ~: what was the digit?
        CLC
        ADC #15
        JZ HOME             ; 1
        CLC
        ADC #14
        JZ TAKEOUT          ; 3: the key Delete
        CLC
        ADC #15
        JZ TOEND            ; 4
        JMP EDIT
LEFT:   CURSORLEFT EDIT
        CHAR 8,0
        SEND2 5
.slot SENT2,5,LDA [c]
        JMP EDIT
.macro CURSORRIGHT none     ; the character under the cursor comes into X and Y, and the cursor moves on. Go to none if there is no more
        ROW Z,CH,CL
        LDA [A3]
        STA X
        LDA [B3]
        STA Y
        JNZ @ok
        LDA X
        JZ none
@ok:    UP CL
        JNC @done
        UP CH
@done:
.endm
RIGHT:  CURSORRIGHT EDIT
        SEND2 5
TOEND:  CURSORRIGHT EDIT
        SEND2 6
.slot SENT2,6,LDA [c]
        JMP TOEND
HOME:   LDA CL
        STA T0
        LDA CH
        STA T1
        LDA #0
        STA CL
        STA CH
        JMP TOCURSOR
; Ctrl-K: everything from the cursor on goes away. Esc: everything
ERASE:  LDA CL
        JNZ ER1
        LDA CH
        JZ KILL
ER1:    CURSORLEFT EDIT
        CHAR 8,0
        SEND2 14
.slot SENT2,14,LDA [c]
        JMP ERASE
KILL:   ROW Z,CH,CL
        LDA #0
        STA [A3]
        STA [B3]
        SAY EOLTEXT,10          ; ESC [K
.slot GOT,10,LDA [c]
        JMP EDIT
; The up arrow: the line that was typed last, if nothing has been typed yet. It is still there, but for its first character
.any
RECALL: LDA CL
        JNZ EDIT
        LDA CH
        JNZ EDIT
        ROW Z,Z,Z
        LDA [A3]
        JNZ EDIT
        LDA [B3]
        JNZ EDIT
        LDA #9
        STA T0
        ROW Z,Z,T0
        LDA [FIRST0]
        STA X
        LDA [FIRST1]
        STA Y
        ROW Z,Z,Z
        LDA X
        STA [A3]
        LDA Y
        STA [B3]
        JMP TOEND

.segment 5
; Enter. For a program: a CR goes at the end of the line, and the address is 1800
ENTERKEY: NOTE1
        LDA [ASKED]
        JNZ EK1
        LDA #13
        JMP COMMAND
EK1:    ROW Z,CH,CL         ; the end of the line
        LDA [A3]
        JNZ EK2
        LDA [B3]
        JZ EK3
EK2:    UP CL
        JNC EK1
        UP CH
        JMP EK1
EK3:    LDA #13
        STA [A3]
        INM
        LDA #0
        STA [A3]
        STA [B3]
        JMP EKEND           ; (the cursor stays where it is: the program decides about a new line)
.any
EKEND:  DOWN2 SL,SH,EMPTYS  ; the ?'s number has been used
        LDA #0
        STA T0
        STA T1
        LDA #8
        STA T2
        LDA #1
        STA T3
        JMP RETURN          ; (I comes back from the return stack, just as after a word)
; Ctrl-C. For a program it is the break key, and the ? will be done again if the program goes on
CANCEL: NOTE1
        LDA [ASKED]
        JZ PROMPT
        POP
        DOWN2 RL,RH,EMPTYR
        ROW Z,RH,RL
        LOADI
        DOWN3 IL,IM,IH
        JMP BREAK
