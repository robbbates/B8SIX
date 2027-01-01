; =================================================================================================================================
;  THE LOOP THAT EVERYTHING COMES BACK TO
; =================================================================================================================================
.segment 0
DISP   = 1                  ; page 1: where a character's high nibble leads
PUNCT  = 2                  ; page 2: where the low nibble leads, for a space to /
DIGITS = 3                  ; page 3: the same for 0 to ?

.whole
.at 0                       ; reset comes here. The PC and CTL may wake up a cycle apart, so the first two bytes must be NOPs
        NOP
        NOP
        JMP SETUP

; Take the character at I, step over it, and go where its high nibble says
NEXT:   ROW IH,IM,IL
        LDA IL
        CLC
        ADC #1
        STA IL
        JC NXPAGE
NX2:    JMX DISP,[B0]
NXPAGE: LDA IM              ; once in 16 characters the carry goes on
        ADC #0
        STA IM
        LDA IH
        ADC #0
        STA IH
        JMP NX2

.slot DISP,0,LDA [c]        ; a 00 ends the program. Other control characters are nothing, but for three of our own: see HELPERS
        LDA [A0]
        JZ THEEND
        CLC
        ADC #3
        JZ NEXT             ; 0D, a new line
        CLC
        ADC #12
        JZ BACKBREAK        ; 01
        CLC
        ADC #15
        JZ BACKIDLE         ; 02
        CLC
        ADC #15
        JZ ERRU             ; 03
        JMP NEXT
.slot DISP,1,LDA [c]
        JMP NEXT
.slot DISP,2,LDA [c]        ; space to /
        JMX PUNCT,[A0]
.slot DISP,3,LDA [c]        ; 0 to ?
        JMX DIGITS,[A0]
.slot DISP,4,LDA [c]        ; @ and A to O
        LDA [A0]
        JZ FETCH
        JMP WORD
.slot DISP,5,LDA [c]        ; P to Z, and [ \ ] ^
        LDA [A0]
        CLC
        ADC #5              ; from 11 on it is no letter
        JNC WORD
        JZ DEFINE           ; 11: [
        CLC
        ADC #15
        JZ LEAVE            ; 12: \
        CLC
        ADC #15
        JZ RETURN           ; 13: ]
        CLC
        ADC #15
        JZ ADDTO            ; 14: ^
        JMP HEAP            ; 15: _
.slot DISP,6,LDA [c]        ; ` and a to o
        LDA [A0]
        JZ DROP             ; `: nothing in RAM can be run on this machine. It takes the address away
        JMP VAR
.slot DISP,7,LDA [c]        ; p to z, and { | } ~
        LDA [A0]
        CLC
        ADC #5
        JNC VAR
        JZ PARK             ; 11: {
        CLC
        ADC #15
        JZ OR               ; 12: |
        CLC
        ADC #15
        JZ UNPARK           ; 13: }
        CLC
        ADC #15
        JZ NEGATE           ; 14: ~
        JMP NEXT
.each n 8 9 10 11 12 13 14 15
.slot DISP,{n},LDA [c]
        JMP ERRX            ; 80 and more: nothing is that
.end

.slot PUNCT,0,LDA [c]
        JMP SPACE
SPACE:  JMP NEXT            ; (a JMP to NEXT from 200 would want its second byte at 001, and there is a NOP)
.slot PUNCT,1,LDA [c]
        JMP STORE
.slot PUNCT,2,LDA [c]
        JMP STRING
.slot PUNCT,3,LDA [c]
        JMP NUMBER
.slot PUNCT,4,LDA [c]
        JMP TEXT
.slot PUNCT,5,LDA [c]
        JMP SWAP
.slot PUNCT,6,LDA [c]
        JMP BITAND
.slot PUNCT,7,LDA [c]
        JMP LETTER
.slot PUNCT,8,LDA [c]
        JMP OPEN
.slot PUNCT,9,LDA [c]
        JMP CLOSE
.slot PUNCT,10,LDA [c]
        JMP TIMES
.slot PUNCT,11,LDA [c]
        JMP PLUS
.slot PUNCT,12,LDA [c]
        JMP BYTE
.slot PUNCT,13,LDA [c]
        JMP MINUS
.slot PUNCT,14,LDA [c]
        JMP PUTBYTE
.slot PUNCT,15,LDA [c]
        JMP DIVIDE

.each n 1 2 3 4 5 6 7 8 9
.slot DIGITS,{n},LDA [c]
        JMP DIGIT
.end
.slot DIGITS,10,LDA [c]
        JMP DUP
.slot DIGITS,11,LDA [c]
        JMP DROP
.slot DIGITS,12,LDA [c]
        JMP LESS
.slot DIGITS,13,LDA [c]
        JMP EQUAL
.slot DIGITS,14,LDA [c]
        JMP GREATER
.slot DIGITS,15,LDA [c]
        JMP KEY

; ---- numbers and variables ----------------------------------------------------------------------------------------------------------
; 0 to 9: the whole number, as far as there are digits. MAR is on the first one
.slot DIGITS,0,LDA [c]
DIGIT:  LDA [A0]
        STA X
        PUSH
        LDA X
        STA T0
        LDA #0
        STA T1
        STA T2
        STA T3
DG1:    ROW IH,IM,IL        ; is the next character a digit too?
        LDA [B0]
        CLC
        ADC #13
        JNZ NEXT
        LDA [A0]
        CLC
        ADC #6
        JC NEXT             ; : ; < = > ?
        LDA [A0]
        STA X
        UP3 IL,IM,IH
        ROW Z,SH,SL         ; T = T * 10 + X. The free row above the stack holds T * 2
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        STA [{n}]
        .end
        .each twice 4 8
        CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        .end
        .end
        LDA X               ; The digit: the low nibble of T * 2 is even, so it can't be added there without a carry. It goes through all four
        CLC
        .each n 0 1 2 3
        ADC [{n}]
        STA [{n}]
        LDA #0
        .end
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC T{n}
        STA T{n}
        .end
        JMP DG1

; a to z: the address of the variable. It is 1F00 and twice the letter's code. MAR is on the letter
VAR:    LDA [A0]
        STA X
        LDA [B0]
        STA Y
        PUSH
        LDA X
        CLC
        ADC X
        STA T0
        LDA Y
        ADC Y
        STA T1
        LDA #15
        STA T2
        LDA #1
        STA T3
        JMP NEXT

; ---- the stack ------------------------------------------------------------------------------------------------------------------------
DUP:    PUSH
        JMP NEXT
DROP:   POP
        JMP NEXT
SWAP:   BELOW SL,SH,15,EMPTYS
        .each n 0 1 2 3
        LDA [{n}]
        STA X
        LDA T{n}
        STA [{n}]
        LDA X
        STA T{n}
        .end
        JMP NEXT

; ---- sums: ( a b -- answer ). b is T, and a is at MAR after UNDER ---------------------------------------------------------------------------
PLUS:   UNDER
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        ADC T{n}
        STA T{n}
        .end
        JMP NEXT
MINUS:  UNDER
        CLC
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        STA T{n}
        .end
        JMP NEXT
NEGATE: NEG4 T0,T1,T2,T3
        JMP NEXT
BITAND: UNDER
        .each n 0 1 2 3
        LDA [{n}]
        AND T{n}
        STA T{n}
        .end
        JMP NEXT
.any
OR:     UNDER               ; there is no OR. The bits in both, and the bits in just one: together they are it
        .each n 0 1 2 3
        LDA [{n}]
        AND T{n}
        STA X
        LDA [{n}]
        XOR T{n}            ; (XOR clears the carry)
        ADC X               ; no bit is in both, so nothing carries
        STA T{n}
        .end
        JMP NEXT

.segment 0
; ---- compares: -1 for yes, 0 for no ------------------------------------------------------------------------------------------------------
EQUAL:  UNDER
        .each n 0 1 2 3
        LDA [{n}]
        XOR T{n}
        JNZ NO
        .end
YES:    LDA #15
        JMP FILL
NO:     LDA #0
FILL:   STA T0
        STA T1
        STA T2
        STA T3
        JMP NEXT
; Numbers have a sign. With the top bit of both turned over, 8000 is the smallest and 7FFF the biggest, and a borrow tells which is less
.macro TURN
        UNDER
        LDA T3
        CLC
        ADC #8
        STA T3
        LDA [3]
        CLC
        ADC #8
        STA [3]
        CLC
.endm
LESS:   TURN
        .each n 0 1 2 3
        LDA [{n}]
        SBC T{n}
        .end
        JC YES
        JMP NO
GREATER: TURN
        .each n 0 1 2 3
        LDA T{n}
        SBC [{n}]
        .end
        JC YES
        JMP NO
