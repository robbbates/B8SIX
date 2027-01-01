; =================================================================================================================================
;  MEMORY: @ ! ^ , . _ `
; =================================================================================================================================
; An address is a byte's. T2, T1 and T0 are its row, and T3 and the top bit of T2 say which pair of columns (PART, in names.asm).
;
; A number in memory is two bytes, in two rows that follow each other, and INM takes MAR to the second. INM can't carry into MAR's top
; bit, so at the end of 1K the number would be torn apart. That can only be when the address ends with FF. Then the two bytes are done
; one by one, the slow way.
.segment 1
.macro ATEDGE slow          ; go to slow if T ends with FF. Six cycles
        LDA T0
        AND T1
        CLC
        ADC #1
        JC slow
.endm

; @ ( address -- n )
FETCH:  ATEDGE FSLOW
        ROW T2,T1,T0
        PART F0,F1,F2,F3
.each r 0 1 2 3
F{r}:   LDA [A{r}]
        STA T0
        LDA [B{r}]
        STA T1
        INM
        LDA [A{r}]
        STA T2
        LDA [B{r}]
        STA T3
        JMP NEXT
.end
; A helper: the interpreter does this command with others. Its text is at 07E0, and the one for ^ at 07F0. See HELPERS in events.asm
FSLOW:  LDA #14
        JMP HELP
ADSLOW: LDA #15
HELP:   STA Y
        PARKI
        UP2 RL,RH,FULLR
        LDA #0
        STA IL
        LDA Y
        STA IM
        LDA #7
        STA IH
        JMP NEXT

; , ( address -- byte )
BYTE:   GETT
        LDA X
        STA T0
        LDA Y
        STA T1
        LDA #0
        STA T2
        STA T3
        JMP NEXT

; ! ( n address -- ). MAR can't be on n and on the address at once, so n has to wait in registers. X, Y and Z are three. (Z is lent: it is
; 0 again before the next ROW that wants it.) The fourth is T0: as soon as MAR is on the row, T0 has done its work, and A can hold
; the nibble until then, for LDM doesn't touch A.
.macro TAKE
        LDA [0]
        STA X
        LDA [1]
        STA Y
        LDA [2]
        STA Z
        LDA [3]
        ROW T2,T1,T0
        STA T0
.endm
STORE:  UNDER
        ATEDGE SSLOW
        TAKE
        PARTO S0,S1,S2,S3
.each r 0 1 2 3
S{r}:   LDA X
        STA [A{r}]
        LDA Y
        STA [B{r}]
        INM
        LDA Z
        STA [A{r}]
        LDA T0
        STA [B{r}]
        JMP STEND
.end
STEND:  LDA #0
        STA Z
        JMP DROP
SSLOW:  LDA [0]
        STA X
        LDA [1]
        STA Y
        ROW T2,T1,T0
        PARTO SS0,SS1,SS2,SS3
.each r 0 1 2 3
SS{r}:  LDA X
        STA [A{r}]
        LDA Y
        STA [B{r}]
        JMP SSHIGH
.end
SSHIGH: TUP
        ROW Z,SH,SL         ; (n is still there, just above the stack)
        LDA [2]
        STA X
        LDA [3]
        STA Y
        JMP PUT

; . ( byte address -- )
PUTBYTE: UNDER
        LDA [0]
        STA X
        LDA [1]
        STA Y
PUT:    ROW T2,T1,T0
        PARTO P0,P1,P2,P3
.each r 0 1 2 3
P{r}:   LDA X
        STA [A{r}]
        LDA Y
        STA [B{r}]
        JMP DROP
.end

; ^ ( n address -- new ): add n to the number there, and leave the sum
ADDTO:  ATEDGE ADSLOW
        UNDER
        TAKE
        PARTO AD0,AD1,AD2,AD3
.each r 0 1 2 3
AD{r}:  CLC                 ; the low byte. Nothing up to the high one touches the carry
        LDA X
        ADC [A{r}]
        STA [A{r}]
        STA X
        LDA Y
        ADC [B{r}]
        STA [B{r}]
        STA T1
        INM
        LDA Z
        ADC [A{r}]
        STA [A{r}]
        STA T2
        LDA T0
        ADC [B{r}]
        STA [B{r}]
        JMP ADEND
.end
ADEND:  STA T3
        LDA X
        STA T0
        LDA #0
        STA Z
        JMP NEXT
; _ ( n -- address ): the heap's top, and then it moves by n. It has to stay from 0800 to 17FE
HEAP:   NOTE3
        CLC
        .each n 0 1 2 3
        LDA T{n}            ; T = the new top
        ADC [H{n}]
        STA T{n}
        .end
        JNZ HP1             ; the top nibble: 0 wants the next one to be 8 or more, and 1 wants the address below 17FF
        LDA T2
        CLC
        ADC #8
        JNC ERRHEAP
        JMP HPGOOD
HP1:    CLC
        ADC #15
        JNZ ERRHEAP
        LDA T2
        CLC
        ADC #8
        JC ERRHEAP
        ADC #1              ; 7 and 8 and 1
        JNZ HPGOOD
        ATEDGE ERRHEAP
HPGOOD: .each n 0 1 2 3
        LDA [H{n}]
        STA X
        LDA T{n}
        STA [H{n}]
        LDA X
        STA T{n}
        .end
        JMP NEXT
ERRHEAP: JMP ERRH

; ` ( address -- address ): the hex digits that follow go to memory, two to a byte, and the address of the
; next byte is left. Nothing in RAM can be run on this machine, so a ` with no digits after it just takes the address away
.macro HEXAT none          ; X = the value of the hex digit at I, or go to none
        ROW IH,IM,IL
        LDA [A0]
        STA X
        LDA [B0]
        CLC
        ADC #13
        JZ @digit           ; 30 to 3F
        CLC
        ADC #15
        JZ @letter          ; 40 to 4F
        CLC
        ADC #14
        JNZ none            ; 60 to 6F
@letter: LDA X
        JZ none
        CLC
        ADC #9              ; A is 1, and has to be 10
        JC none
        STA X
        JMP @ok
@digit: LDA X
        CLC
        ADC #6
        JC none
@ok:
.endm
SEEN  = SLASH               ; (nothing is being printed now.) 0: no digit yet. 1: a first one is in Y. 2: a whole byte has been stored
GRAVE:  LDA #0
        NOTE1
        STA [SEEN]
GR1:    HEXAT GREND
        UP3 IL,IM,IH
        NOTE1
        LDA [SEEN]
        CLC
        ADC #15
        JZ GR2
        LDA #1
        STA [SEEN]
        LDA X
        STA Y
        JMP GR1
GR2:    LDA #2
        STA [SEEN]
        ROW T2,T1,T0
        PARTO GR0P,GR1P,GR2P,GR3P
.each r 0 1 2 3
GR{r}P: LDA X
        STA [A{r}]
        LDA Y
        STA [B{r}]
        JMP GR3
.end
GR3:    TUP
        JMP GR1
GREND:  NOTE1
        LDA [SEEN]
        JZ DROP
        JMP NEXT
OUTSIDE: LDA #0             ; the address of a store is 2000 or more
        STA Z
        JMP ERRO
