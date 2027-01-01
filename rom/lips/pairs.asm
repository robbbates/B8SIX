; =================================================================================================================================
;  PAIRS, AND THE COLLECTOR
; =================================================================================================================================
; LDA #n, JMP NEXT: T becomes the first thing of the list U, and U the rest. It goes on at .slot NXR,n,LDA r. From () both are (). What is no list is an
; error. NEXTN doesn't look. Y is lost
.segment 1
NEXT:   STA Y
        LDA U2
        JZ NXNONE
        LDA U3
        CLC
        ADC #15
        JNZ NXBAD
        JMP NX1
NEXTN:  STA Y
NX1:    ROW U2,U1,U0
        CARRYOF U2
        JC NX2A
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        .each a 4,U0 5,U1 6,U2 7,U3
        GET {a}
        .end
        JMX NXR,Y
NX2A:   .each a 8,T0 9,T1 10,T2 11,T3 12,U0 13,U1 14,U2 15,U3
        GET {a}
        .end
        JMX NXR,Y
NXNONE: LDA U3              ; the top nibble of an address is 0. So this is () or a built-in, and either is the end of a list. But it may also be a small number
        CLC
        ADC #14
        JC NXBAD
        TNONE
        STA U0
        STA U1
        STA U3
        JMX NXR,Y
NXBAD:  UTOT
        JMP ERRL
; The same once more, for the reader and the printer, for NEXT has only 16 places to go on at. This one doesn't look: .slot NX2,n,LDA r
.segment 4
NEXT2:  STA Y
        ROW U2,U1,U0
        CARRYOF U2
        JC NXB
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        .each a 4,U0 5,U1 6,U2 7,U3
        GET {a}
        .end
        JMX NX2,Y
NXB:    .each a 8,T0 9,T1 10,T2 11,T3 12,U0 13,U1 14,U2 15,U3
        GET {a}
        .end
        JMX NX2,Y

; LDA #n, JMP CONS: T becomes a new pair (T : U). It goes on at .slot COR,n,LDA [c]. U, X and Y are lost
.segment 1
CONS:   NOTE1
        STA [CRET]
        KEEP U0,9           ; U has to wait, for it is needed for the address
        KEEP U1,10
        KEEP U2,11
        KEEP U3,12
        LDA #0
        JMP NEWPAIR
.slot NPR,0,LDA r
        JMP CO1
CO1:    ROW U2,U1,U0
        CARRYOF U2
        JC CO2
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        NOTE1
        .each a 9,T0 10,T1 11,T2 12,T3
        GET {a}
        .end
        ROW U2,U1,U0
        .each a T0,4 T1,5 T2,6 T3,7
        KEEP {a}
        .end
        JMP CO3
CO2:    .each a T0,8 T1,9 T2,10 T3,11
        KEEP {a}
        .end
        NOTE1
        .each a 9,T0 10,T1 11,T2 12,T3
        GET {a}
        .end
        ROW U2,U1,U0
        .each a T0,12 T1,13 T2,14 T3,15
        KEEP {a}
        .end
CO3:    COPY U0,T0
        COPY U1,T1
        COPY U2,T2
        SET T3,1
        NOTE1
        LDA #0              ; (so that the collector doesn't keep it)
        STA [CDR3]
        JMX COR,[CRET]

; LDA #n, JMP NEWPAIR: U becomes the address of a pair that is in nobody's use. It goes on at .slot NPR,n,LDA r. T stays. X and Y are lost.
; There is no list of free pairs. P goes down through all addresses, from FFE to 300, and takes the next one that has no mark. Nobody has to tidy up after
; the collector, for that happens here, a pair at a time. At the end of the addresses it is the collector's turn.
;
; The marks are in rows 000 to 0FF: the low two nibbles of the address say which row, and the top one which bit of columns 0 to 2
NEWPAIR: STA Y
NP1:    NOTE1
        LDA [P0]
        CLC
        ADC #15
        STA [P0]
        STA U0
        LDA [P1]
        ADC #15
        STA [P1]
        STA U1
        LDA [P2]
        ADC #15
        STA [P2]
        STA U2
; The collector comes here too, with Y = 15, to put a mark on U's pair. If there is one already, both go to USED
MARK:   ROW Z,U1,U0
        JMX MRK,U2
.macro MARKSLOT n mask where
.slot MRK,n,LDA r
        LDA #mask
        JMP where
.endm
.each a 3,1,MC0 4,2,MC0 5,4,MC0 6,8,MC0 7,1,MC1 11,4,MC1 12,8,MC1 13,1,MC2 14,2,MC2 15,4,MC2
        MARKSLOT {a}
.end
.each n 0 1 9               ; no pairs are there. (Only the collector can get here: with the address 0, or with something that is no list)
.slot MRK,{n},LDA r
        JMP USED
.end
.slot MRK,8,LDA r
        LDA U1              ; 800 to 80F are notes
        JZ NPNOTE
        LDA #2
        JMP MC1
.slot MRK,10,LDA r
        JMP NPROWS
.slot MRK,2,LDA r
        JMP NPEND
.macro MARKCOL c
        STA X
        LDA [c]
        AND X
        JNZ USED
        LDA X
        CLC
        ADC [c]
        STA [c]
        JMX NPR,Y
.endm
MC0:    MARKCOL 0
MC1:    MARKCOL 1
MC2:    MARKCOL 2
.macro COLLECTS no          ; is it the collector who asks? If not, go to no
        LDA Y
        CLC
        ADC #1
        JNC no
        JMP GCPOP
.endm
USED:   COLLECTS NP1
NPROWS: COLLECTS NR1        ; AFF: the next ones are at 8FE, for 900 to AFF are rows that wait
NR1:    NOTE1
        SET [P2],8
        JMP NP1
NPNOTE: COLLECTS NN1        ; 80F: go on at 7FE. (7FF is the registers)
NN1:    NOTE2
        LDA [PASTE]
        JNZ ERRM            ; the text that Ctrl-R has brought is down there
        NOTE1
        LDA #15
        STA [P0]
        STA [P1]
        LDA #7
        STA [P2]
        JMP NP1
NPEND:  COLLECTS COLLECT

; ---- THE COLLECTOR -----------------------------------------------------------------------------------------------------------------------------------
; All pairs that can still be reached from somewhere get a mark. The others are free.
; Where can one come from? From the sixteen lists of names, from each row that waits, and from the two values that CONS has in its hands. So those
; two go into rows too, and then there are only rows to look at: 000 to 00F, and 100 to the last one. E is the row.
;
; From each address it goes down the first half of each pair, and the second half goes into a free row behind the last one, until it comes back.
; What if there is no free row? Then the second half is left out, and OVER says so. In the end all pairs are looked through for one that has a mark and a
; child that has none. Each time round, at least that child gets its mark, or else nothing was left out. So it comes to an end, and it
; can't forget anything: it only takes longer. That happens when more than 200 or so lists are in each other's first halves.
.segment 3
COLLECT: UPS                ; the row that the program is busy with stays, and is looked at like the others
        FRAME
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        KEEP Y,11
        KEEP E0,12
        KEEP E1,13
        KEEP E2,14
        SET [15],ITEMC
        UPS
        NOTE1
        .each a 9,T0 10,T1 11,T2 12,T3
        GET {a}
        .end
        FRAME
        .each n 0 1 2 3
        KEEP T{n},{n}
        .end
        SET [15],ITEMC
        UPS
        LDA #0              ; all marks go
        STA U0
        STA U1
GC1:    ROW Z,U1,U0
        LDA #0
        STA [0]
        STA [1]
        STA [2]
        UP U0
        JNC GC1
        UP U1
        JNC GC1
        NOTE1               ; P begins again: FFF is the registers
        LDA #15
        STA [P0]
        STA [P1]
        STA [P2]
        INM
        INM
        LDA #0
        STA [OVER]
        INM
        STA [CNT0]
        STA [CNT1]
        STA [CNT2]
        STA E0
        STA E1
        STA E2
; A row. The names' lists have just the address at 3-5. Otherwise the row's kind says how many it has. GCFIELD takes the one with the number in A, and
; all those below it
GCROW:  COPY E0,U0
        COPY E1,U1
        COPY E2,U2
        JZ GCFIELD          ; (A is 0)
        ROW U2,U1,U0
        LDA [15]
        CLC
        ADC #1
        JC GCARG            ; 15
        ADC #2
        JC GCVAL            ; 13 and 14
        LDA #1
        JMP GCFIELD
GCVAL:  LDA #5
        JMP GCFIELD
GCARG:  LDA #4
GCFIELD: STA T0
        FRAME               ; the lowest row of those that the collector needs: a 7 where others have a kind. When it comes back to that, this address is done
        STA [0]
        SET [3],7
        UPS
        COPY E0,U0
        COPY E1,U1
        COPY E2,U2
        ROW U2,U1,U0
        JMX GFL,T0
.macro GCSLOT n a b c
.slot GFL,n,LDA r
        GET a,U0
        GET b,U1
        GET c,U2
        JMP GCPAIR
.endm
.each a 0,3,4,5 1,0,1,2 2,6,7,8 3,9,10,11 4,12,13,14
        GCSLOT {a}
.end
.slot GFL,5,LDA r
        .each a 0,U0 1,U1 2,U2 3,U3
        GET {a}
        .end
        JMP GCGO
GCPAIR: JZ GCPOP           ; (A is U2, and 0 is the end of a list)
        SET U3,1
; U is a value. If it is a pair without a mark, it gets one, and then it goes on with its two halves
GCGO:   LDA U3
        JZ GCPOP
        CLC
        ADC #8
        JC GCPOP            ; a number
        ADC #1
        JZ GCBACK           ; 7
        SET Y,15
        JMP MARK
.slot NPR,15,LDA r
        JMP GCNEW
GCNEW:  NOTE4
        LDA [CNT0]
        CLC
        ADC #1
        STA [CNT0]
        LDA [CNT1]
        ADC #0
        STA [CNT1]
        LDA [CNT2]
        ADC #0
        STA [CNT2]
GCKIDS: LDA #14
        JMP NEXTN
.slot NXR,14,LDA r
        JMP GC2
GC2:    LDA U3
        JZ GC3
        LDA SH
        CLC
        ADC #13
        JZ GCOVER           ; row 300 is a pair
        FRAME
        .each n 0 1 2 3
        KEEP U{n},{n}
        .end
        UPS
GC3:    TTOU
        JMP GCGO
GCOVER: NOTE3
        SET [OVER],1
        JMP GC3
GCPOP:  DOWNS
        FRAME
        .each n 0 1 2 3
        GET {n},U{n}
        .end
        JMP GCGO
GCBACK: LDA U0              ; one address is done, and this was its number
        JZ GCNEXT
        CLC
        ADC #11
        JZ GCNEXT           ; 5
        JC GCLOOK           ; 6: see below
        ADC #4              ; the one below
        JMP GCFIELD
GCNEXT: STEP3 E0,E1,E2
        JNZ GC4             ; (A is E2)
        LDA E1
        JZ GCROW
        SET E1,0            ; 010: on to 100
        SET E2,1
        JMP GCROW
GC4:    XOR SH
        JNZ GCROW
        LDA E1
        XOR SM
        JNZ GCROW
        LDA E0
        XOR SL
        JNZ GCROW
; Was something left out?
GCDONE: NOTE3
        LDA [OVER]
        JNZ GCAGAIN
        INM
        LDA [CNT1]          ; less than about 80 pairs are free: then it would come back here all the time
        CLC
        ADC #6
        LDA [CNT2]
        ADC #5
        JC ERRM
        DOWN3 SL,SM,SH
        DOWN3 SL,SM,SH
        FRAME
        .each n 0 1 2 3
        GET {n},T{n}
        .end
        GET 11,Y
        GET 12,E0
        GET 13,E1
        GET 14,E2
        DOWN3 SL,SM,SH
        JMP NP1
; Look through all pairs from 300 on. E is the address
GCAGAIN: SET [OVER],0
        STA E0
        STA E1
        SET E2,3
GCTEST: COPY E0,U0
        COPY E1,U1
        COPY E2,U2
        ROW Z,U1,U0
        JMX TST,U2
.macro TSTSLOT n c r
.slot TST,n,LDA r
        LDA [c]
        JMP r
.endm
.each a 3,0,ROR1 4,0,ROR2 5,0,ROR3 6,0,ROR4 7,1,ROR1 8,1,ROR2 11,1,ROR3 12,1,ROR4 13,2,ROR1 14,2,ROR2 15,2,ROR3
        TSTSLOT {a}
.end
.slot TST,9,LDA r
        JMP GCLOOK
.slot TST,10,LDA r
        JMP GCLOOK
ROR4:   ROR
ROR3:   ROR
ROR2:   ROR
ROR1:   ROR
        JNC GCLOOK
        FRAME               ; it has a mark: then look at its two halves once more
        SET [0],6
        SET [3],7
        UPS
        JMP GCKIDS
GCLOOK: STEP3 E0,E1,E2
        JC GCDONE
        JMP GCTEST
