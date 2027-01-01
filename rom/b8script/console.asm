; =================================================================================================================================
;  THE CONSOLE: $ # ' ?
; =================================================================================================================================
.segment 2

; ' ( code -- )
LETTER: LDA T0
        STA X
        LDA T1
        STA Y
        SEND 2
.slot SENT,2,LDA [c]
        JMP PRINTED
; After everything that prints: is there a Ctrl-C among the keys that came in meanwhile?
.any
PRINTED: POP
        NOTE
        LDA [KEYED]
        JZ NEXT
        LDA [KY]
        JNZ NEXT
        LDA [KX]
        CLC
        ADC #13
        JNZ NEXT
        LDA #0
        STA [KEYED]
        JMP BREAK

.segment 2
; $ ( address -- ): a text up to its quote. After a / the next character is special
TEXT:   NOTE1
        LDA #5
        STA [DONE]
        LDA #0
        STA [SLASH]
PRINT:  GETT
        TUP
        NOTE1
        LDA [SLASH]
        JNZ PRSPEC
PRPLAIN: LDA Y
        JZ PRLOW
        CLC
        ADC #14
        JNZ PROUT
        LDA X
        CLC
        ADC #14
        JZ PREND            ; 22: the quote
        CLC
        ADC #3
        JNZ PROUT
        LDA #1              ; 2F: /
        STA [SLASH]
        JMP PRINT
PROUT:  SEND 1
.slot SENT,1,LDA [c]
        JMP PRINT
PREND:  JMX GOT,[DONE]
.slot GOT,5,LDA [c]
        JMP PRINTED
PRLOW:  LDA X
        JZ PRQ              ; 00: there is no quote
        CLC
        ADC #3
        JNZ PROUT
        LDA #2              ; the end of a line in the program is a CR alone, and has to print as a new line. But a program may have put a
        STA [SLASH]         ; CR and an LF into a text itself. So an LF that follows is stepped over
PRLINE: CHAR 13,0
        SEND 3
.slot SENT,3,LDA [c]
        CHAR 10,0
        JMP PROUT
PRQ:    JMP ERRQ
PRSPEC: CLC
        ADC #15
        JZ PRESC
        LDA #0              ; 2: after a CR
        STA [SLASH]
        LDA Y
        JNZ PRPLAIN
        LDA X
        CLC
        ADC #6
        JZ PRINT
        JMP PRPLAIN
PRESC:  STA [SLASH]         ; 1: after a /. (A is 0)
        LDA Y
        CLC
        ADC #12
        JNC PRSEMI          ; below 40
        STA Y               ; (without its bit 6, which is what 40 to 5F want. And 7F)
        ADC #13             ; (the carry is on, so that is 14)
        JNC PROUT
        JZ PR60
        CLC
        ADC #15
        JNZ PROUT
        LDA X               ; 70 to 7F
        CLC
        ADC #5
        JNC PRVAR
        JZ PRCLS            ; {
        CLC
        ADC #15
        JZ PRSHOW           ; |
        CLC
        ADC #15
        JZ PREOL            ; }
        CLC
        ADC #15
        JZ PRPLACE          ; ~
        JMP PROUT
PRSEMI: CLC                 ; /; is a new line
        ADC #1              ; 3 and 12 and 1
        JNC PROUT
        LDA X
        CLC
        ADC #5
        JZ PRLINE
        JMP PROUT
.any
PR60:   LDA X
        JNZ PRVAR
        LDA #HIDETEXT0
        STA X
        LDA #HIDETEXT1
        JMP PRINNER
PRCLS:  LDA #CLSTEXT0
        STA X
        LDA #CLSTEXT1
        JMP PRINNER
PREOL:  LDA #EOLTEXT0
        STA X
        LDA #EOLTEXT1
        JMP PRINNER
PRSHOW: LDA #SHOWTEXT0
        STA X
        LDA #SHOWTEXT1
PRINNER: STA Y              ; print another text in the middle of this one
        PUSH
        LDA X
        STA T0
        LDA Y
        STA T1
        LDA #15
        STA T2
        LDA #1
        STA T3
        NOTE1
        LDA #6
        STA [DONE]
        JMP PRINT
.segment 2
.slot GOT,6,LDA [c]
        LDA #5
        STA [DONE]
        POP
        JMP PRINT
; a to z: that variable's number. X is its low nibble, and Y its high one less 4
.any
PRVAR:  PUSH
        LDA X
        CLC
        ADC X
        STA X
        LDA Y
        ADC Y
        CLC
        ADC #8
        STA Y
        LDA #7
        STA T2
        ROW T2,Y,X
        LDA [A3]
        STA T0
        LDA [B3]
        STA T1
        INM
        LDA [A3]
        STA T2
        LDA [B3]
        STA T3
        LDA #11
        JMP NUM
.segment 2
.slot GOT,11,LDA [c]
        POP
        JMP PRINT
; ~ ( row column -- ): ESC [ row+1 ; column+1 H. The address of the text changes places with the row, so that POP brings first the column
; and then the address
.any
PRPLACE: BELOW SL,SH,14,EMPTYS
        .each n 0 1 2 3
        LDA [{n}]
        STA X
        LDA T{n}
        STA [{n}]
        LDA X
        STA T{n}
        .end
        CHAR 11,1
        SEND 4
.segment 2
.slot SENT,4,LDA [c]
        CHAR 11,5
        SEND 5
.slot SENT,5,LDA [c]
        TUP
        LDA #12
        JMP NUM
.slot GOT,12,LDA [c]
        CHAR 11,3
        SEND 6
.slot SENT,6,LDA [c]
        POP
        TUP
        LDA #13
        JMP NUM
.slot GOT,13,LDA [c]
        POP
        CHAR 8,4
        JMP PROUT

; # ( n -- ): as a decimal number. NUM prints T for everybody: A says where to go on. X, Y and T are lost.
; The digits come out last one first, so they wait on the data stack, above an F
.any
NUMBER: LDA #5
NUM:    STA X
        NOTE1
        LDA X
        STA [AFTER]
        LDA T3
        CLC
        ADC #8
        JNC NM1
        CHAR 13,2           ; -
        SEND 7
.segment 2
.slot SENT,7,LDA [c]
        JMP NUMMINUS
.any
NUMMINUS: NEG4 T0,T1,T2,T3
NM1:    ROW Z,SH,SL
        LDA #15
        STA [0]
        UP2 SL,SH,FULLS
NM2:    LDA #0              ; T / 10, a bit at a time. X is what is left over, and never more than 19
        STA X
        STA Y               ; 16 turns. But four zeros at the top only bring out zeros
NMSKIP: LDA T3
        JNZ NM3
        LDA T2
        STA T3
        LDA T1
        STA T2
        LDA T0
        STA T1
        LDA #0
        STA T0
        LDA Y
        CLC
        ADC #4
        STA Y
        JNC NMSKIP
        JMP NM5
NM3:    CLC
        .each n 0 1 2 3
        LDA T{n}
        ADC T{n}
        STA T{n}
        .end
        LDA X
        ADC X
        STA X
        JC NMTAKE           ; 16 or more
        CLC
        ADC #6
        JC NMTOOK           ; 10 or more, and this is already 10 less
        JMP NM4
NMTAKE: CLC
        ADC #6
NMTOOK: STA X
        UP T0               ; (T0 has just been doubled, so this can't carry)
NM4:    UP Y
        JNC NM3
NM5:    ROW Z,SH,SL
        LDA X
        STA [0]
        UP2 SL,SH,FULLS
        .each n 0 1 2 3
        LDA T{n}
        JNZ NM2
        .end
NM6:    UNDER
        LDA [0]
        STA X
        CLC
        ADC #1
        JC NMEND            ; the F
        LDA #3
        STA Y
        SEND 8
NMEND:  NOTE1
        JMP NUMBACK
.segment 2
.slot SENT,8,LDA [c]
        JMP NM6
NUMBACK: JMX GOT,[AFTER]

; ---- ? ----------------------------------------------------------------------------------------------------------------------------------
; n? above 0: wait up to n ms for a key   ( n -- key rest ), or ( n -- 0 0 )
; 0?: wait for a key                      ( 0 -- key )
; n? below 0: read a line                 ( n -- address )
KEY:    LDA T3
        CLC
        ADC #8
        JC ASKLINE
        NOTE
        LDA [KEYED]
        JNZ KEYHAVE
        .each n 0 1 2 3
        LDA T{n}
        JNZ KEYMS
        .end
KEYFOR: LISTEN 0            ; 0?: 19 ms, and then the idle event gets its turn. If there is none, it comes back here at once
        LDA #0
        JMP LOOKLONG
KEYHAVE: LDA #0
        STA [KEYED]
        LDA [KX]
        STA X
        LDA [KY]
        STA Y
        JMP KEYGOT
KEYMS:  LISTEN 0
MS0:    LDA #1              ; 15 times round this is a thousandth of a second
        STA X
MS1:    LDA #0
MS2:    JRL MSKEY
        NOP
        CLC
        ADC #15
        JNZ MS2
        UP X
        JNC MS1
        JRL MSKEY
        CLC                 ; T = T - 1. Adding F to each nibble takes 1 from it, or nothing if the one before carried
        .each n 0 1 2 3
        LDA T{n}
        ADC #15
        STA T{n}
        .end
        .each n 0 1 2 3
        LDA T{n}
        JNZ MS0
        .end
        JMP DUP             ; the time is over: 0 0
MSKEY:  JMP GETKEY          ; (a JRL has to stay in its 256 bytes, and GETKEY's are full)
RESUME: LDA [BACK]          ; it was no character
        JNZ RES1
        .each n 0 1 2 3
        LDA T{n}
        JNZ MS0
        .end
        JMP KEYFOR
RES1:   CLC
        ADC #15
        JZ NEXT             ; a program that looked
        JMP KEYWAIT
.slot GOT,0,LDA [c]
        JMP KEYGOT
.any
KEYGOT: LDA Y
        JZ KEYCTRL
        CLC                 ; 80 and more: we began to look when a character was half over
        ADC #8
        JNC KEYIN
        NOTE
        JMP RESUME
KEYCTRL:
        LDA X
        CLC
        ADC #13
        JNZ KEYIN
        DOWN3 IL,IM,IH      ; Ctrl-C. If the program goes on after that, the ? is done again
        JMP BREAK
.any
KEYIN:  .each n 0 1 2 3
        LDA T{n}
        JNZ KEYREST
        .end
        LDA X               ; 0?
        STA T0
        LDA Y
        STA T1
        JMP NEXT
KEYREST: ROW Z,SH,SL        ; n?: the key goes under the time that was left
        LDA X
        STA [0]
        LDA Y
        STA [1]
        LDA #0
        STA [2]
        STA [3]
        UP2 SL,SH,FULLS
        JMP NEXT

.segment 2
; A program that computes has found the line low, at a word or at a ). See LATE in serial.asm. This looks at what came of it
POLLED: LISTEN 1
        JMP LATE
.slot GOT,1,LDA [c]
        JMP LOOKED
.any
LOOKED: LDA Y
        JZ LTCTRL
        CLC
        ADC #8
        JC LTPART
LTKEEP: NOTE                ; a whole key. It waits for the next ?
        LDA X
        STA [KX]
        LDA Y
        STA [KY]
        LDA #1
        STA [KEYED]
        JMP NEXT
LTCTRL: LDA X
        CLC
        ADC #13
        JNZ LTKEEP
        JMP BREAK
; Only its last bits. Ctrl-C ends with six 0s, and no other key does. So it was one if here are at least four, and 1s above them: F0, E0,
; C0 or 80
LTPART: LDA X
        JNZ NEXT
        LDA Y
        CLC
        ADC #1
        JZ BREAK
        CLC
        ADC #1
        JZ BREAK
        CLC
        ADC #2
        JZ BREAK
        CLC
        ADC #4
        JZ BREAK
        JMP NEXT
.segment 2

; ---- keys for the editor ------------------------------------------------------------------------------------------------------------------
; LDA #n and then JMP ANYKEY: a key that has come already, or else the next one. It goes on at .slot GOT,n
ANYKEY: NOTE
        STA [BACK]
        LDA [KEYED]
        JZ KEYWAIT
        LDA #0
        STA [KEYED]
        LDA [KX]
        STA X
        LDA [KY]
        STA Y
        JMX GOT,[BACK]
.slot GOT,2,LDA [c]
        LDA X               ; Is it an ESC, 1B? That has to be found out at once: see below
        CLC
        ADC #5
        JNZ EDKEY
        LDA Y
        CLC
        ADC #15
        JNZ EDKEY
; ESC. The arrow keys send it, and then [ and a letter, all without a gap. If nothing comes for 5 ms it was the key Esc
ESCAPE: LISTEN 3
        LDA #12
; Look for a key for 1.2 ms, as many times as A is below 16. MAR is on row 000. If none comes: Esc is the key Esc, and 0? has waited
LOOKLONG: STA [COUNT]
        LDA #0
        STA X
        STA Y
ESC1:   JRL ESCKEY          ; 8 cycles, 16 times 16 times
        UP X
        JNC ESC1
        UP Y
        JNC ESC1
        UP [COUNT]
        JNC ESC1
        LDA [BACK]
        JNZ ERASE
        JMP IDLE
ESCKEY: JMP GETKEY
.slot GOT,3,LDA [c]
        LDA Y               ; [ is 5B. Some terminals send an O, 4F
        CLC
        ADC #12
        JNC ERASE
ESC2:   LISTEN 4
        JMP KEYWAIT
.slot GOT,4,LDA [c]
        LDA Y
        CLC
        ADC #13
        JNZ ARROW
        LDA X               ; a digit: a ~ will follow it
        STA T3
        JMP ESC2

; It looks at the line by itself, so it can be in another segment
.any
; ---- Ctrl-R -------------------------------------------------------------------------------------------------------------------------------
; The program comes in at full speed, and there is nothing between two characters but the last bit of one, a 1. So this doesn't wait for
; the middle of that bit, as GETKEY does. From the middle of the eighth bit it has 72 cycles until the next 0.
; I is where the character goes. T3: 1 after a CR, 2 after a CR and an LF, and 0 otherwise
.whole
RDNEXT: WAIT 3              ; (the eighth bit has to be over, for it is a 0. With this, a sender may be some percent slower than we are)
RDWAIT: JRH RDWAIT
        LDA #8
        STA Y
        LDA #0
        STA X
        WAIT 15
        NOP
RD1:    JRH RDH             ; ---- 48 cycles from here to here, as in GETKEY
        LDA #0
        JMP RD2
RDH:    LDA #15
        NOP
        NOP
RD2:    ROR
        LDA Y
        ROR
        STA Y
        LDA X
        ROR
        STA X
        JC RDGOT
        WAIT 7
        NOP
        NOP
        NOP
        JMP RD1
RDGOT:  LDA Y
        JZ RDCTRL
        CLC
        ADC #15
        JZ RD10
RDPLAIN: LDA #0
        STA T3
RDPUT:  ROW IH,IM,IL
        LDA X
        STA [A0]
        LDA Y
        STA [B0]
        UP3 IL,IM,IH
        LDA IH              ; is it at 07D0?
        CLC
        ADC #9
        JNC RDNEXT
        LDA IM
        ADC #2              ; (and the carry: it is 13 that carries)
        JC TOOBIG
        JMP RDNEXT
RDCTRL: LDA X
        CLC
        ADC #3
        JZ RDCR
        CLC
        ADC #3              ; an LF is 10
        JZ RDLF
        LDA X
        JNZ RDPLAIN
        JMP RDREST
RDCR:   LDA #1
        STA T3
        JMP RDPUT
RDLF:   LDA T3
        CLC
        ADC #15
        JZ RDLF2            ; the CR before it was the new line
        LDA #13
        STA X
        LDA #2
        STA T3
        JMP RDPUT
RDLF2:  LDA #2
        STA T3
RDREST: WAIT 2              ; (nothing was stored, so this was quicker)
        JMP RDNEXT
RD10:   LDA X
        CLC
        ADC #6
        JNZ RDPLAIN
        LDA T3              ; 1A, Ctrl-Z. The last line gets its end, too
        JNZ READEND
        ROW IH,IM,IL
        LDA #13
        STA [A0]
        LDA #0
        STA [B0]
        UP3 IL,IM,IH
        JMP READEND
