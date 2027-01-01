; =================================================================================================================================
;  THE EDITOR'S COMMANDS
; =================================================================================================================================
; The program is lines, and each ends with a CR. The last one is followed by a 00. Lines have no numbers of their own: number 12 is the
; one that is 12th now. Here the stacks are at rest, and R is free for other things: it is empty when the next program runs.
.segment 6
CMDS  = 3                   ; page 3: the commands, by the key's low nibble in CODE
FOUND = 2                   ; page 2: where FINDLINE goes on, by RL

.macro TOTOP                ; I = 0001, the program's first character
        LDA #0
        STA IM
        STA IH
        LDA #1
        STA IL
.endm
; A command has been typed, and the cursor is going to a new line
.slot SENT2,7,LDA [c]
        CHAR 10,0
        SEND2 8
.slot SENT2,8,LDA [c]
        JMP PARSE

; A number at the beginning of the line goes into N. Y and X are where the text behind it begins. IH is 1 if there was a number
PARSE:  LDA #0
        STA X
        STA Y
        STA T0
        STA T1
        STA T2
        STA IH
        NOTE2
        LDA [CHANGE]
        JNZ PSEND           ; line N is being changed: this is all text
PS1:    ROW Z,Y,X
        LDA [B3]
        CLC
        ADC #13
        JNZ PSEND
        LDA [A3]
        CLC
        ADC #6
        JC PSEND
        LDA T0              ; T = T * 10 + the digit: twice T first
        CLC
        ADC T0
        STA T0
        STA RL
        LDA T1
        ADC T1
        STA T1
        STA RH
        LDA T2
        ADC T2
        STA T2
        STA T3
        .each twice 4 8
        LDA T0
        CLC
        ADC T0
        STA T0
        LDA T1
        ADC T1
        STA T1
        LDA T2
        ADC T2
        STA T2
        .end
        LDA T0              ; (the low nibble is 0 or 8 now, and the digit is added apart, so there are two carries)
        CLC
        ADC RL
        STA T0
        LDA T1
        ADC RH
        STA T1
        LDA T2
        ADC T3
        STA T2
        LDA T0
        CLC
        ADC [A3]
        STA T0
        LDA T1
        ADC #0
        STA T1
        LDA T2
        ADC #0
        STA T2
        LDA #1
        STA IH
        UP X
        JNC PS1
        UP Y
        JMP PS1
PSEND:  LDA IH
        JZ PSGO
        NOTE2
        LDA T0
        STA [N0]
        LDA T1
        STA [N1]
        LDA T2
        STA [N2]
        ROW Z,Y,X           ; one space belongs to the number
        LDA [A3]
        JNZ PSGO
        LDA [B3]
        CLC
        ADC #14
        JNZ PSGO
        UP X
        JNC PSGO
        UP Y
PSGO:   NOTE2
        LDA X
        STA [FROM0]
        LDA Y
        STA [FROM1]
        INM
        JMX CMDS,[CODE]
.slot CMDS,13,LDA [c]
        JMP ENTERED
.slot CMDS,5,LDA [c]
        LDA #1              ; Ctrl-E
        STA RL
        JMP FINDLINE
.slot CMDS,6,LDA [c]
        JMP LISTALL         ; Ctrl-F: only the lines that have the text
.slot CMDS,12,LDA [c]
        JMP LIST            ; Ctrl-L
.slot CMDS,1,LDA [c]
        JMP LIST            ; Ctrl-W: without numbers
.slot CMDS,2,LDA [c]
        TOTOP               ; Ctrl-R
        LDA #2
        STA T3
        JMP RDWAIT
.slot CMDS,7,LDA [c]
        LDA #1              ; Ctrl-G
        JMP CLEAR
.slot CMDS,14,LDA [c]
        TOTOP               ; Ctrl-N
        JMP READEND
READEND: ROW IH,IM,IL       ; the program ends here
        LDA #0
        STA [A0]
        STA [B0]
        JMP CLEAR           ; (A is 0: and then the prompt)

; ---- Enter --------------------------------------------------------------------------------------------------------------------------------
ENTERED: NOTE2
        LDA [CHANGE]
        JNZ EN2             ; the old line goes, and the new one comes
        ROW Z,Y,X
        LDA [A3]
        JNZ EN1
        LDA [B3]
        JNZ EN1
        LDA IH              ; nothing but a number: that line goes
        JZ PROMPT
EN2:    LDA #3
        STA RL
        JMP FINDLINE
EN1:    LDA IH
        JZ RUNLINE
EN3:    LDA #2              ; a number and a text: it goes in there
        STA RL
; I goes to the beginning of line N, or to the 00 if there are not so many
FINDLINE: NOTE2
        LDA [N0]
        STA T0
        LDA [N1]
        STA T1
        LDA [N2]
        STA T2
        TOTOP
        LDA T0
        JNZ FL1
        LDA T1
        JNZ FL1
        LDA T2
        JNZ FL1
        LDA #1              ; line 0 is line 1
        STA T0
        STA [N0]
FL1:    DOWN3 T0,T1,T2
        LDA T0
        JNZ FL2
        LDA T1
        JNZ FL2
        LDA T2
        JZ FLDONE
FL2:    ROW IH,IM,IL
        LDA [B0]
        JNZ FL3
        LDA [A0]
        JZ FLDONE
        CLC
        ADC #3
        JNZ FL3
        STEP3 IL,IM,IH
        JMP FL1
FL3:    STEP3 IL,IM,IH
        JMP FL2
FLDONE: JMX FOUND,RL

; The line at I goes away. RH, RL (and T3 on top) is where the next one begins, and everything from there on moves to I
.slot FOUND,3,LDA r
        JMP REMOVE
REMOVE: LDA IL
        STA RL
        LDA IM
        STA RH
        LDA IH
        STA T3
RM1:    ROW T3,RH,RL
        LDA [B0]
        JNZ RM2
        LDA [A0]
        JZ RMDONE           ; (there is no such line)
        CLC
        ADC #3
        JZ RM3
RM2:    STEP3 RL,RH,T3
        JMP RM1
RM3:    STEP3 RL,RH,T3
        ROW T3,RH,RL
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        ROW IH,IM,IL
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
        JNZ RM4
        LDA X
        JZ RMDONE
RM4:    STEP3 IL,IM,IH
        JMP RM3
RMDONE: NOTE2
        LDA [CHANGE]
        JNZ EN3
        JMP PROMPT

; The text at FROM becomes a line at I. First: how long is it, with its CR? That is how far the rest of the program has to move
.slot FOUND,2,LDA r
        JMP PUTIN
PUTIN:  NOTE2
        LDA [FROM0]
        STA X
        LDA [FROM1]
        STA Y
        LDA #1
        STA T0
        LDA #0
        STA T1
        STA T2
PI1:    ROW Z,Y,X
        LDA [A3]
        JNZ PI2
        LDA [B3]
        JZ PI3
PI2:    UP X
        JNC PI2A
        UP Y
PI2A:   UP T0
        JNC PI1
        UP T1
        JMP PI1
PI3:    LDA IL              ; T3, RH, RL: the program's 00
        STA RL
        LDA IM
        STA RH
        LDA IH
        STA T3
PI4:    ROW T3,RH,RL
        LDA [A0]
        JNZ PI5
        LDA [B0]
        JZ PI6
PI5:    STEP3 RL,RH,T3
        JMP PI4
PI6:    CLC                 ; T: where the 00 will be. Not at 07D0 or behind it
        LDA T0
        ADC RL
        STA T0
        LDA T1
        ADC RH
        STA T1
        LDA T2
        ADC T3
        STA T2
        CLC
        ADC #8
        JC TOOBIG
        ADC #1
        JNC PI7
        LDA T1
        CLC
        ADC #3
        JC TOOBIG
PI7:    ROW T3,RH,RL        ; move, from the end on
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        ROW T2,T1,T0
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
        LDA RL
        XOR IL
        JNZ PI8
        LDA RH
        XOR IM
        JNZ PI8
        LDA T3
        XOR IH
        JZ PI9
PI8:    DOWN3 RL,RH,T3
        DOWN3 T0,T1,T2
        JMP PI7
PI9:    NOTE2               ; and now the text
        LDA [FROM0]
        STA RL
        LDA [FROM1]
        STA RH
PI10:   ROW Z,RH,RL
        LDA [A3]
        STA X
        LDA [B3]
        STA Y
        ROW IH,IM,IL
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
        JNZ PI11
        LDA X
        JNZ PI11
        LDA #13
        STA [A0]
        NOTE2               ; the next Ctrl-E without a number takes the next line
        STEP3 [N0],[N1],[N2]
        JMP PROMPT
PI11:   STEP3 IL,IM,IH
        UP RL
        JNC PI10
        UP RH
        JMP PI10

; ---- Ctrl-E -------------------------------------------------------------------------------------------------------------------------------
.slot FOUND,1,LDA r
        JMP CHANGELINE
.segment 3
CHANGELINE: ROW IH,IM,IL
        LDA [A0]
        JNZ CH1
        LDA [B0]
        JZ PROMPT           ; there is no such line
CH1:    LDA #0
        STA RL
        STA RH
CH2:    ROW IH,IM,IL        ; the line goes where a line is typed
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        JNZ CH3
        LDA X
        CLC
        ADC #3
        JZ CH4
CH3:    ROW Z,RH,RL
        LDA X
        STA [A3]
        LDA Y
        STA [B3]
        STEP3 IL,IM,IH
        UP RL
        JNC CH2
        UP RH
        CLC
        ADC #8
        JNC CH2
        JMP TOOBIG
CH4:    ROW Z,RH,RL
        LDA #0
        STA [A3]
        STA [B3]
        NOTE2
        LDA #1
        STA [CHANGE]
        LDA #0
        STA CL
        STA CH
        LDA #15             ; its number, as a reminder
        JMP PUTN
.slot GOT,15,LDA [c]
        CHAR 0,2
        SEND2 6             ; and it, as with the key End
.segment 6
PUTN:   STA X               ; print N, and go on at this slot
        NOTE2
        LDA [N0]
        STA T0
        LDA [N1]
        STA T1
        LDA [N2]
        STA T2
        LDA #0
        STA T3
        LDA X
        JMP NUM

; ---- Ctrl-L, Ctrl-W and Ctrl-F ------------------------------------------------------------------------------------------------------------------
LIST:   LDA IH
        JZ LISTALL
        LDA #0
        STA RL
        JMP FINDLINE
LISTALL: NOTE2
        LDA #1
        STA [N0]
        STA RL              ; (any number but 15)
        LDA #0
        STA [N1]
        STA [N2]
        TOTOP
        JMP LS1
.slot FOUND,0,LDA r
        JMP LS1
LS1:    ROW IH,IM,IL        ; the next line
        LDA [A0]
        JNZ LS2
        LDA [B0]
        JZ PROMPT
LS2:    NOTE3
        LDA [CODE]
        CLC
        ADC #15
        JZ LS4              ; Ctrl-W
        CLC
        ADC #11
        JZ SEARCH           ; Ctrl-F
LS3:    LDA #14
        JMP PUTN
.slot GOT,14,LDA [c]
        CHAR 0,2
        SEND2 9
.slot SENT2,9,LDA [c]
        JMP LS4
LS4:    ROW IH,IM,IL
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        STEP3 IL,IM,IH
        LDA Y
        JNZ LS5
        LDA X
        CLC
        ADC #3
        JZ LS6
LS5:    SEND2 9
LS6:    SEND2 10
.slot SENT2,10,LDA [c]
        CHAR 10,0
        SEND2 11
.slot SENT2,11,LDA [c]
        JMP LSNEXT
LSNEXT: NOTE2
        STEP3 [N0],[N1],[N2]
        NOTE                ; a key holds the list, and another lets it go on. Ctrl-C ends it
        LDA [KEYED]
        JZ LS1
        LDA #0
        STA [KEYED]
        LDA [KY]
        JNZ LS7
        LDA [KX]
        CLC
        ADC #13
        JZ PROMPT
LS7:    LDA #7
        JMP ANYKEY
.slot GOT,7,LDA [c]
        JMP LS8
LS8:    LDA Y
        JNZ LS1
        LDA X
        CLC
        ADC #13
        JZ PROMPT
        JMP LS1

.segment 1
; Is the text at FROM in the line at I? T3, RH, RL go along the line, and from each character on it is compared. T2, T1 and T0 are
; the place in the line meanwhile
SEARCH: LDA IL
        STA RL
        LDA IM
        STA RH
        LDA IH
        STA T3
SE1:    NOTE2
        LDA [FROM0]
        STA X
        LDA [FROM1]
        STA Y
        LDA RL
        STA T0
        LDA RH
        STA T1
        LDA T3
        STA T2
SE2:    ROW Z,Y,X           ; the next character of what is looked for. None: the line has it all
        LDA [A3]
        JNZ SE3
        LDA [B3]
        JZ LS3
SE3:    ROW T2,T1,T0        ; (LDM leaves A alone, so A can take a nibble from one row to another)
        LDA [A0]
        ROW Z,Y,X
        CLC
        SBC [A3]
        JNZ SE5
        ROW T2,T1,T0
        LDA [B0]
        ROW Z,Y,X
        CLC
        SBC [B3]
        JNZ SE5
        STEP3 T0,T1,T2
        UP X
        JNC SE2
        UP Y
        JMP SE2
SE5:    ROW T3,RH,RL        ; not from here. Was this the line's CR? Then it isn't in this line
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        STEP3 RL,RH,T3
        LDA Y
        JNZ SE1
        LDA X
        CLC
        ADC #3
        JNZ SE1
        LDA RL
        STA IL
        LDA RH
        STA IM
        LDA T3
        STA IH
        NOTE2
        STEP3 [N0],[N1],[N2]
        JMP LS1

.segment 4
; ---- a line without a number ------------------------------------------------------------------------------------------------------------------
; It is run at once, from behind the program's 00. T comes back from the stack, where PROMPT has put it
RUNLINE: TOTOP
RU1:    ROW IH,IM,IL
        LDA [A0]
        JNZ RU2
        LDA [B0]
        JZ RU3
RU2:    STEP3 IL,IM,IH
        JMP RU1
RU3:    STEP3 IL,IM,IH
        LDA IL              ; I is where it will begin, and P where the next character goes
        STA RL
        LDA IM
        STA RH
        LDA IH
        STA T3
        LDA #0
        STA T0
        STA T1
RU4:    LDA T3              ; not at 07D0 and on
        CLC
        ADC #9
        JNC RU5
        LDA RH
        ADC #2
        JC TOOBIG
RU5:    ROW Z,T1,T0
        LDA [A3]
        STA X
        LDA [B3]
        STA Y
        ROW T3,RH,RL
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
        JNZ RU6
        LDA X
        JZ RU7
RU6:    STEP3 RL,RH,T3
        UP T0
        JNC RU4
        UP T1
        JMP RU4
RU7:    LDA #0
        STA RL
        LDA #1
        STA RH
        POP
        JMP NEXT
