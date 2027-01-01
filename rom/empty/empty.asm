; What is in every ROM bank that nobody has filled yet. It says so, and stops.
;
; It is the shortest program here that does anything, so it is a good one to read first. docs/instruction-set.md has the instructions. It
; needs no RAM but its registers, and so it harms nothing that another ROM bank has left there.
;
; A program can't read its own ROM. So the text below is no text: each character is a small piece of code that puts it into X and Y.
; HI and LO count the characters, and JMX goes to the piece with that number: first by HI, to one of three pages, and then by LO.
LO    = 0           ; which character of the page
HI    = 1           ; which page: 1 to 3
COUNT = 2           ; which bit of it
X     = 3           ; the character, the low nibble and the high one
Y     = 7

PAGES = 0           ; the page with one place for each HI
TEXT1 = 1           ; and the pages with the characters, 16 in each
TEXT2 = 2
TEXT3 = 3

.macro WAIT n               ; do nothing for 4n + 1 cycles. A and the carry are lost
        LDA #n
@more:  CLC
        ADC #15             ; (that takes 1 away, in four bits)
        JNZ @more
.endm
.macro CARRY                ; the carry on
        LDA #15
        CLC
        ADC #1
.endm

.segment 0
.at 0
        NOP                 ; (after a reset two of the chips may begin a cycle apart)
        NOP
        JMP START
.whole
START:  LDA #0
        STA LO
        LDA #1
        STA HI
        CARRY               ; the line has to be high for a while, so that the terminal sees where the first character begins
        OUT
        .each n 1 2 3 4 5 6 7 8
        WAIT 15
        .end
NEXT:   JMX PAGES,HI
.slot PAGES,1,LDA r
        JMX TEXT1,LO
.slot PAGES,2,LDA r
        JMX TEXT2,LO
.slot PAGES,3,LDA r
        JMX TEXT3,LO

; The character in X and Y goes out: a 0, its eight bits with the lowest first, and a 1. OUT puts the carry on the line, and there it stays.
; From one OUT to the next it has to be 48 cycles: that makes 38,400 bits in a second.
.whole
SEND:   LDA #6              ; ten turns: 6 to 15
        STA COUNT
        CLC                 ; the 0 that a character begins with
BIT:    OUT                 ; ---- 48 cycles from here to here
        WAIT 7              ;      29 of them
        NOP
        LDA COUNT
        CLC
        ADC #1
        STA COUNT
        JC SENT             ; that was the last turn
        CARRY               ; a 1 comes in behind the eight bits, and is the tenth to go out
        LDA Y               ; the character one place to the right. Its lowest bit falls into the carry
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JMP BIT
SENT:   LDA LO              ; on to the next character
        CLC
        ADC #1
        STA LO
        LDA HI
        ADC #0
        STA HI
        JMP NEXT

; The text. A piece doesn't jump to SEND itself, but to a jump at the beginning of its own page. Why? The second byte of a jump stands in the
; page that it goes to. 47 jumps to SEND would put theirs all over SEND's page, and then SEND had no room there.
.at 263
OUT1:   JMP SEND
.at 519
OUT2:   JMP SEND
.at 775
OUT3:   JMP SEND
.macro PUT page out n low high
.slot page,n,LDA r
        LDA #low
        STA X
        LDA #high
        STA Y
        JMP out
.endm
        PUT TEXT1,OUT1,0,13,0            ; CR
        PUT TEXT1,OUT1,1,10,0            ; LF
        PUT TEXT1,OUT1,2,5,4             ; E
        PUT TEXT1,OUT1,3,13,6            ; m
        PUT TEXT1,OUT1,4,0,7             ; p
        PUT TEXT1,OUT1,5,4,7             ; t
        PUT TEXT1,OUT1,6,9,7             ; y
        PUT TEXT1,OUT1,7,0,2             ; a gap
        PUT TEXT1,OUT1,8,2,5             ; R
        PUT TEXT1,OUT1,9,15,4            ; O
        PUT TEXT1,OUT1,10,13,4           ; M
        PUT TEXT1,OUT1,11,0,2            ; a gap
        PUT TEXT1,OUT1,12,2,6            ; b
        PUT TEXT1,OUT1,13,1,6            ; a
        PUT TEXT1,OUT1,14,14,6           ; n
        PUT TEXT1,OUT1,15,11,6           ; k
        PUT TEXT2,OUT2,0,14,2            ; .
        PUT TEXT2,OUT2,1,0,2             ; a gap
        PUT TEXT2,OUT2,2,13,4            ; M
        PUT TEXT2,OUT2,3,15,6            ; o
        PUT TEXT2,OUT2,4,6,7             ; v
        PUT TEXT2,OUT2,5,5,6             ; e
        PUT TEXT2,OUT2,6,0,2             ; a gap
        PUT TEXT2,OUT2,7,4,7             ; t
        PUT TEXT2,OUT2,8,8,6             ; h
        PUT TEXT2,OUT2,9,5,6             ; e
        PUT TEXT2,OUT2,10,0,2            ; a gap
        PUT TEXT2,OUT2,11,4,7            ; t
        PUT TEXT2,OUT2,12,15,6           ; o
        PUT TEXT2,OUT2,13,7,6            ; g
        PUT TEXT2,OUT2,14,7,6            ; g
        PUT TEXT2,OUT2,15,12,6           ; l
        PUT TEXT3,OUT3,0,5,6             ; e
        PUT TEXT3,OUT3,1,3,7             ; s
        PUT TEXT3,OUT3,2,12,2            ; ,
        PUT TEXT3,OUT3,3,0,2             ; a gap
        PUT TEXT3,OUT3,4,4,7             ; t
        PUT TEXT3,OUT3,5,8,6             ; h
        PUT TEXT3,OUT3,6,5,6             ; e
        PUT TEXT3,OUT3,7,14,6            ; n
        PUT TEXT3,OUT3,8,0,2             ; a gap
        PUT TEXT3,OUT3,9,2,5             ; R
        PUT TEXT3,OUT3,10,5,4            ; E
        PUT TEXT3,OUT3,11,3,5            ; S
        PUT TEXT3,OUT3,12,5,4            ; E
        PUT TEXT3,OUT3,13,4,5            ; T
.slot TEXT3,14,LDA r      ; the end. It stays here until RESET
STOP:   JMP STOP
