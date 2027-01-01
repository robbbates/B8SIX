; =================================================================================================================================
;  AFTER A RESET
; =================================================================================================================================
; First the texts, and the interpreter's own short programs (HELPERS, in events.asm). They are written each time, for a program may have
; spoilt them. (This file comes before the others because they use the texts' names.)
.segment 7
SETUP:  LDA #0
        STA Z
        STA T0
        STA T1
        LDA #7
        STA IH
        ROW IH,T1,T0
.row 0
        .text A3 B3 ERRTEXT "^Err `"
        .text A3 B3 ATTEXT " @ `"
        .text A3 B3 DTEXT "^D:`"
        .text A3 B3 RTEXT "^R:`"
        .text A3 B3 CLSTEXT "~[H~[J`"
        .text A3 B3 EOLTEXT "~[K`"
        .text A3 B3 SHOWTEXT "~[?25h`"
        .text A3 B3 HIDETEXT "~[?25l`"
        .text A3 B3 PROMPTTEXT "^>`"
        LDA #14
        STA T1
        ROW IH,T1,T0
.row 224
        .text A0 B0 FETCHER ":,{1+,256*}+]"
        INM
        INM
        INM
        .text A0 B0 ADDER ":{@+:}!]"
        .each n 1 2 0
        LDA #{n}
        STA [A0]
        LDA #0
        STA [B0]
        INM
        .end
        ROW Z,Z,Z           ; 0000: a word that nobody has defined has this address, and here is an 03
        LDA #3
        STA [A0]
        LDA #0
        STA [B0]
        JMP WAKE
