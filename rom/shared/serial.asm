; THE SERIAL LINE. There is no UART.
;
; A bit is 48 cycles: 38,400 a second at 1.8432 MHz. A character is a 0, eight bits with the lowest first, and a 1. OUT puts the carry on
; the line, and it stays there until the next OUT. All that is left is to count cycles. That is why EMIT and GETKEY are .whole: a JMP
; that the assembler puts in would take two.
;
;     SEND n          the character in X and Y goes out. The program goes on at  .slot SENT,n,LDA [c]
;     SEND2 n         the same, for 16 more:                                     .slot SENT2,n,LDA [c]
;     LISTEN n        the next GETKEY goes on at                                 .slot GOT,n,LDA [c]
;     JMP GETKEY      as soon as JRL or JRH has found the line low. The character is in X and Y then
;     JMP KEYWAIT     wait for one, however long it takes
;     JMP LATE        JRL has found the line low, but nobody knows for how long: see there
;
; It all has to be in one segment, together with the jumps that find the line low. The ROM that uses it sets SENT, SENT2 and GOT, pages
; of that segment, and has a label RESUME: what it was waiting for was no character, so wait again.
;
; Row 000, in the columns of the stacks:
R0    = 0           ; what comes in while a character goes out: the last eight bits that were seen
R1    = 1
KX    = 2           ; a key that came at such a time, and waits
KY    = 3
BACK  = 4           ; where EMIT and GETKEY go on
COUNT = 5
KEYED = 6           ; not 0: a key waits
MORE  = 7           ; where EMIT goes on, if BACK is 15
.macro SEND back            ; (LDM leaves A alone, so the nibble stays in A until MAR is on row 000)
        LDA #back
        JMP EMITTO
.endm
.macro SEND2 back
        LDA #back
        JMP EMITTO2
.endm
.macro LISTEN back
        LDA #back
        NOTE
        STA [BACK]
.endm
EMITTO2: NOTE
        STA [MORE]
        LDA #15
        STA [BACK]
        JMP EMIT
.slot SENT,15,LDA [c]
        JMX SENT2,[MORE]

; A character goes out, and one may come in meanwhile: with every bit that we send we look at RX once. That is as good as looking at any
; other time in the bit, as long as it is the same every time.
; How the one that comes in is taken down: R1 and R0 are the last eight bits that were seen. They begin as eight 1s, and as long as nobody
; sends, more 1s come in at the top, and 1s fall out at the bottom. The first 0 to fall out is the 0 that a character begins with. And so
; the eight bits after it, which are the character, are just what R1 and R0 hold.
; X, Y and A are lost
.whole
EMITTO: NOTE
        STA [BACK]
EMIT:   LDA #15
        STA [R0]
        STA [R1]
        LDA #6              ; ten turns: 6 to 15
        STA [COUNT]
        CLC                 ; the 0 that a character starts with
EM1:    OUT                 ; ---- 48 cycles from here to here
        JRH EMH
        LDA #0
        JMP EM2
EMH:    LDA #15
        NOP
        NOP
EM2:    ROR
        LDA [R1]
        ROR
        STA [R1]
        LDA [R0]
        ROR
        STA [R0]
        JNC EMGOT
        WAIT 2              ; (as long as EMGOT takes)
        NOP
        NOP
EM3:    LDA [COUNT]
        CLC
        ADC #1
        STA [COUNT]
        JC EM4
        NOP
        NOP
        NOP
        NOP
        NOP
        LDA #15             ; the carry on: a 1 follows the eight bits in, and is the tenth to go out
        CLC
        ADC #1
        LDA Y               ; the character one place to the right. Its lowest bit falls into the carry
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JMP EM1
EMGOT:  LDA [R0]            ; a key has come in. It waits until somebody asks for it
        STA [KX]
        LDA [R1]
        STA [KY]
        LDA #1
        STA [KEYED]
        LDA #15
        STA [R0]
        STA [R1]
        JMP EM3
EM4:    LDA [R0]            ; the last turn is over. Is there a 0 among the eight bits? Then somebody is still sending
        STA X
        LDA [R1]
        AND X
        CLC
        ADC #1
        JC EMDONE
        LDA #15             ; one turn more, then, and a 1 for it in the carry
        STA [COUNT]
        CLC
        ADC #1
        NOP
        NOP
        JMP EM1
EMDONE: LDA [KY]            ; Every key is below 80. If this one is not, we came in when its first 0 was over, and it is not what was sent
        CLC
        ADC #8
        JNC EMD2
        LDA #0
        STA [KEYED]
EMD2:   JMX SENT,[BACK]

; A character comes in. The line has just gone low. MAR is on row 000.
; 8 goes into Y, so that a 1 falls out after the eighth bit has been taken in: that is the count.
.whole
LATE:   LDA #8              ; see below. From the JRL to here it has to be 12 cycles, and then it looks again 48 after that
        STA Y
        LDA #0
        STA X
        WAIT 7
        JMP GK1
.whole
GETKEY: LDA #8
        STA Y
        LDA #0
        STA X
        WAIT 15             ; to the middle of the first bit
GK1:    LDA #0
        JRL GK2
        LDA #15
GK2:    ROR                 ; the bit is in the carry
        LDA Y
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JC GK3
        WAIT 8
        JMP GK1
GK3:    WAIT 9
        JRL QUIET           ; no 1 at the end: it was no character
        JMX GOT,[BACK]
KEYWAIT: JRH KEYWAIT
        JMP GETKEY
; Wait until the line has been high for longer than a character takes
QUIET:  LDA #0
        STA X
QU1:    WAIT 6
        JRL QUIET
        UP X
        JNC QU1
        JMP RESUME
; LATE: a program that computes looks at the line now and then. If it is low, that may be the 0 at the start, and then the eight bits that
; follow are a key. But it may be any other 0. Then 1s have come in at the end, and the "key" is 80 or more: see BROKEN in keys.asm.
