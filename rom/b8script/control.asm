; =================================================================================================================================
;  WORDS, BLOCKS AND SKIPPING
; =================================================================================================================================
.segment 3
SKIPPED = 15                ; page 3: where SKIP goes back to, by the nibble in Y

.macro CELL                 ; MAR goes to the word or variable whose letter is in X and Y: byte 1F00 and twice its code. X, Y and IH are lost
        LDA X
        CLC
        ADC X
        STA X
        LDA Y
        ADC Y
        STA Y
        LDA #7
        STA IH
        ROW IH,Y,X
.endm
; A to Z: the place to come back to goes on the return stack, and I becomes the word's address. A word that nobody has defined
; has the address 0000, and there is an 03: that is the error
WORD:   LDA [A0]
        STA X
        LDA [B0]
        STA Y
        PARKI
        UP2 RL,RH,FULLR
        CELL
        LDA [A3]
        STA IL
        LDA [B3]
        STA IM
        INM
        LDA [A3]
        STA IH
        JRL LOOK
        JMP NEXT
LOOK:   JMP POLLED          ; (console.asm: has somebody pressed Ctrl-C?)
; ]
RETURN: DOWN2 RL,RH,EMPTYR
        ROW Z,RH,RL
        LOADI
        JMP NEXT

; [ and what follows it: a capital is a word, a small letter a variable, a space pushes the address, and 0 to 3 is an event.
; Then over it all, to the ]
DEFINE: ROW IH,IM,IL
        LDA [A0]
        STA X
        LDA [B0]
        STA Y
        UP3 IL,IM,IH
        LDA Y
        CLC
        ADC #14
        JNC ERRW            ; below 20
        JZ DFSPACE
        CLC
        ADC #15
        JZ DFEVENT
        LDA IH              ; (CELL wants IH)
        STA Z
        CELL
        LDA IL
        STA [A3]
        LDA IM
        STA [B3]
        INM
        LDA Z
        STA [A3]
        STA IH
        LDA #0
        STA [B3]
        STA Z
DFSKIP: LDA #2
        STA Y
        JMP SKIP
.slot SKIPPED,2,LDA r
        JMP ERRN            ; it ended with a )
.slot SKIPPED,10,LDA r
        JMP NEXT
DFSPACE: LDA X
        JNZ ERRW
        LDA #2
        JMP PUSHI
DFEVENT: LDA X              ; its place is row 005 and on
        CLC
        ADC #12
        JC ERRW
        LDA X
        CLC
        ADC #5
        STA X
        ROW IH,IM,IL        ; a ] at once: nothing is to be run any more
        LDA [B0]
        CLC
        ADC #11
        JNZ DFE1
        LDA [A0]
        CLC
        ADC #3
        JNZ DFE1
        ROW Z,Z,X
        LDA #0
        STA [4]
        STA [5]
        STA [6]
        JMP DFSKIP
DFE1:   ROW Z,Z,X
        LDA IL
        STA [4]
        LDA IM
        STA [5]
        LDA IH
        STA [6]
        JMP DFSKIP
ERRW:   JMP ERRWHAT

; { and }: a number to the return stack, and back
.any
PARK:   ROW Z,RH,RL
        LDA T0
        STA [4]
        LDA T1
        STA [5]
        LDA T2
        STA [6]
        LDA T3
        STA [7]
        UP2 RL,RH,FULLR
        JMP DROP
UNPARK: PUSH
        DOWN2 RL,RH,EMPTYR
        ROW Z,RH,RL
        LDA [4]
        STA T0
        LDA [5]
        STA T1
        LDA [6]
        STA T2
        LDA [7]
        STA T3
        JMP NEXT

.segment 3
; ( ( flag -- ): true: the block's start goes on the return stack, and in. False: over it, and if a ( follows at once, into that one
.macro TAKEFLAG             ; take T from the stack. A is not 0 if T was not
        .each n 0 1 2 3
        LDA T{n}
        JNZ @true{n}
        .end
@true0:
@true1:
@true2:
@true3: STA X               ; the first nibble that is not 0, or else a 0
        POP
        LDA X
.endm
OPEN:   TAKEFLAG
        JNZ ENTER
        STA Y               ; (A is 0)
        JMP SKIP
.macro ISOPEN no            ; is there a ( at I? Then step over it
        ROW IH,IM,IL
        LDA [B0]
        CLC
        ADC #14
        JNZ no
        LDA [A0]
        CLC
        ADC #8
        JNZ no
        UP3 IL,IM,IH
.endm
.slot SKIPPED,8,LDA r
        JMP ERRN            ; it ended with a ]
.slot SKIPPED,9,LDA r
        JMP ERRN
.slot SKIPPED,0,LDA r
        JMP ORELSE
ORELSE: ISOPEN NEXT
        JMP ENTER
ENTER:  PARKI
        UP2 RL,RH,FULLR
        JMP NEXT

; ) ( flag -- ): true: back to the block's start. False: out of it, and over every ( ) that follows at once, for those are elses
CLOSE:  TAKEFLAG
        JNZ REPEAT
        DOWN2 RL,RH,EMPTYR
CL1:    ISOPEN NEXT
        LDA #1
        STA Y
        JMP SKIP
.slot SKIPPED,1,LDA r
        JMP CL1
REPEAT: BELOW RL,RH,15,EMPTYR
        LOADI
        JRL LOOK
        JMP NEXT

; \ ( flag -- ): true: out of the block, or the word. At a ) the next block follows if it is written directly after it
LEAVE:  .each n 0 1 2 3
        LDA T{n}
        JNZ LVTRUE
        .end
        JMP DROP
LVTRUE: POP
        LDA #3
        STA Y
        JMP SKIP
.slot SKIPPED,3,LDA r
        DOWN2 RL,RH,EMPTYR
        JMP ORELSE
.slot SKIPPED,11,LDA r
        JMP RETURN

; Go on to behind the ) or ] that closes what has just been opened. X counts what is opened on the way. Y says where to go then, and
; gets 8 more if it was a ]
SKIP:   NOTE3               ; if there is none, the error is here
        LDA IL
        STA [E0]
        LDA IM
        STA [E1]
        LDA IH
        STA [E2]
        LDA #0
        STA X
SK1:    ROW IH,IM,IL
        UP3 IL,IM,IH
        LDA [B0]
        JZ SKLOW
        CLC
        ADC #14
        JZ SK2              ; 20 to 2F
        CLC
        ADC #13
        JNZ SK1
        LDA [A0]            ; 50 to 5F
        CLC
        ADC #5
        JZ SKDOWN           ; 5B: [
        CLC
        ADC #14
        JNZ SK1             ; 5D: ]
        LDA X
        JNZ SKUP
        LDA Y
        CLC
        ADC #8
        STA Y
        JMX SKIPPED,Y
SK2:    LDA [A0]
        CLC
        ADC #8
        JZ SKDOWN           ; 28: (
        CLC
        ADC #15
        JZ SKROUND          ; 29: )
        CLC
        ADC #7
        JNZ SK1             ; 22: a text. A bracket in it is no bracket
SKTEXT: ROW IH,IM,IL
        UP3 IL,IM,IH
        LDA [B0]
        JZ SKTLOW
        CLC
        ADC #14
        JNZ SKTEXT
        LDA [A0]
        CLC
        ADC #14
        JZ SKQUOTE
        CLC
        ADC #3
        JNZ SKTEXT
        UP3 IL,IM,IH        ; a /: and whatever follows
        JMP SKTEXT
SKQUOTE: LDA Y              ; the quote that ends it
        CLC
        ADC #12
        JZ NEXT             ; 4: this text was all that we were to go over
        JMP SK1
SKDOWN: UP X                ; one level down
        JMP SK1
SKROUND: LDA X
        JNZ SKUP
        JMX SKIPPED,Y
SKUP:   DOWN X
        JMP SK1
SKTLOW: LDA [A0]
        JNZ SKTEXT
        JMP SKNONE
SKLOW:  LDA [A0]
        JNZ SK1
SKNONE: LDA Y               ; the program is at its end
        CLC
        ADC #13
        JZ THEEND           ; for a \ that is right
        CLC
        ADC #15
        JZ STOPEN
ERRN:   NOTE3
        LDA [E0]
        STA IL
        LDA [E1]
        STA IM
        LDA [E2]
        STA IH
        JMP ERRSKIP

; The quote: push the address of the text, and go on behind it
STRING: LDA #4
PUSHI:  STA Y               ; (an anonymous block comes here too, with a 2)
        PUSH
        LDA IL
        STA T0
        LDA IM
        STA T1
        LDA IH
        STA T2
        LDA #0
        STA T3
        LDA Y
        CLC
        ADC #12
        JZ SKTEXT
        JMP SKIP
STOPEN: LDA T0              ; the error is at the quote
        STA IL
        LDA T1
        STA IM
        LDA T2
        STA IH
        JMP ERRQ
