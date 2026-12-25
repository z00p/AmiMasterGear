; AmgIdle.asm: 3.1, AMG_IDLE - the loops a game waits for its interrupt in, without going round them.
; INCLUDEd at AmgColeco.asm's end; the entries of JR, JR Z, JR NZ, JP, JP Z and JP NZ in Instr
; are these handlers. (Any game, any console: nothing here knows a title.)
;
; Most games end their frame's work in a loop that reads a byte of RAM until the interrupt
; routine changes it (BIT 0,(HL) / JR Z; LD A,(nn) / OR A / JR Z; JR to itself ...), and the 68k spent
; 20 to 90% of the Z80's time going round it. Nothing changes between two rounds, so the rounds
; that fit in the line can be taken off the line's cycles in one go:
;  - the branch is taken, backwards, at most 9 bytes (JR: 10);
;  - every instruction from its target to the branch only reads memory and writes A, F, B, C, D,
;    E, H, L, IX, IY (IdLen's list: loads, AND/OR/XOR/CP/ADD/SUB, BIT; no I/O, no stack, no LD
;    A,R), and there is no other branch in it;
;  - at two visits to the branch in the same line all those registers and the flags are the same,
;    and the cycles between them are just the round's own (the instructions' and the branch's; any
;    other way from the branch to itself has more in it). No interrupt comes inside a line, so the
;    next round does the same again.
; Then the line's cycles left become their remainder: exactly where 3.0 gets round by round. The
; last, part round runs as ever over the line's end; if the next visit comes one round's cycles
; after the last (with the new line's added), no interrupt or anything else came between, and
; the new line's rounds go the same way. If not, it is proved again. A JR or JP to itself needs no
; proof.
; IDMAGIC (seen), IDPROVED: put where MiraInter193 saves D2 each frame, so the same line a frame later is not
; taken for the same line. A count below 0 (an interrupt to look at after EI) is left alone.

IDMAGIC	=$49444C45
IDPROVED =$49444C50

; On a ColecoVision a game may wait for the VDP's frame flag instead: IN A,(status) and a test of
; bit 7, often through the BIOS (CALL $1FDC). A status read clears its flags and works out the
; fifth sprite of the lines so far, so inside a line the second read, and every one after it,
; gives the same and changes nothing (but AMG's bit 5 of Estado, which turns over at each: kept).
; AmgIdPolL follows such a loop from its start back to its branch: only the calls, jumps, stores of
; A in RAM and tests of A it knows, every branch in it certain while bit 7 is 0. Then, with bit 7 0
; now (only a line's end sets it), all the line's whole rounds but the last are taken off at once
; with one read; the last one runs as ever and leaves A, F, the store and the stack as 3.0. When
; just one round went by since the last visit (its cycles say so: no NMI) and the last read would
; give what A holds, those are as they should be already, and the last one goes too. Looked at again each frame (IDPOLL goes where IDMAGIC does) and when its bytes or the BIOS's page change.
IDPOLL	=$49444C56

	SECTION	AmgIdleCode,CODE

; A5 = the branch's target (in range), A4 = the branch, \1 = its cycles, \2 = a name. To \2G: on,
; with D1's high word and D2's as handlers want them.
IDCAND:	MACRO
	CMP.L	IdBr,A4
	BNE	\2New
	MOVEQ	#0,D1
	MOVE.W	(A3),D1
	BMI	\2G
	MOVE.W	IdCnt,D2		; the cycles since the last visit
	SUB.W	D1,D2
	CMP.L	#IDPROVED,Bufer+8(A3)	; proved in the line before, and just a round's since then,
	BNE.S	\2U			; the line's end between? Then nothing came between, and it goes on
	ADD.W	AmgHPer,D2
	CMP.W	IdRnd,D2
	BNE.S	\2U
	MOVE.W	CurLine(A3),D2
	CMP.W	#256,D2			; (a typed V.Lines: line 255 has a length of its own)
	BEQ.S	\2U
	SUBQ.W	#1,D2
	CMP.W	IdLine,D2
	BNE.S	\2U
	ADDQ.W	#1,IdLine
	BRA	\2Go
\2New:	CMP.L	A4,A5
	BEQ	\2Self
	IFD	AMG_COLECO
	CMP.L	IdPolB(PC),A4
	BEQ	\2Pol
\2Npo:
	ENDC
	MOVEQ	#0,D1
	TST.W	(A3)
	BMI	\2G
	BRA	\2S0a
\2U:	CMP.L	IdPC,A5			; (a JP may have another target now)
	BNE	\2Rec
	MOVE.W	CurLine(A3),D2
	CMP.W	IdLine,D2
	BNE	\2Rec
	CMP.L	#IDMAGIC,Bufer+8(A3)
	BNE	\2Rec
	MOVE.W	IdCnt,D2		; just one round's?
	SUB.W	D1,D2
	CMP.W	IdRnd,D2
	BNE	\2Rec
	TST.B	IdGen
	BEQ.S	\2Same
	CMP.B	IdF,D3
	BNE	\2Mis
	CMP.B	IdA,D7
	BNE	\2Mis
	CMP.W	IdHL,D4
	BNE	\2Mis
	CMP.W	IdBC,D5
	BNE	\2Mis
	CMP.W	IdDE,D6
	BNE	\2Mis
	MOVE.W	A0,D2
	CMP.W	IdIX,D2
	BNE	\2Mis
	MOVE.W	A1,D2
	CMP.W	IdIY,D2
	BNE	\2Mis
\2Same:	SF	IdMis
	MOVE.B	D3,IdF
	MOVE.L	#IDPROVED,Bufer+8(A3)
\2Go:	MOVE.W	D1,IdCnt
	MOVE.W	IdRnd,D2
	CMP.W	D2,D1
	BCS.S	\2Gx			; no whole round left
	MOVE.B	IdF,D3			; (the 68k X that Juan's flags keep: the count's borrow at a line's end)
	DIVU.W	D2,D1
	CLR.W	D1
	SWAP	D1			; what is left after the whole rounds
	MOVE.W	D1,(A3)
	MOVE.W	D1,IdCnt
\2Gx:	MOVE.W	#$0100,D2
	BRA	\2G
\2Self:	MOVEQ	#0,D1			; to itself: \1 cycles a round
	MOVE.W	(A3),D1
	BMI	\2G
	DIVU.W	#\1,D1
	CLR.W	D1
	SWAP	D1
	MOVE.W	D1,(A3)
	BRA	\2G
\2Mis:	ADDQ.B	#1,IdMis		; its rounds change something (ADD A,B / JR NZ): after a few, no
	CMP.B	#4,IdMis		; more looking
	BCS	\2Rec
	SF	IdMis
	MOVE.W	#$0100,D2
	BRA	\2B
; the first visit in this line: is it such a loop, and the registers now
\2Rec:	MOVE.W	#$0100,D2
	CMP.L	IdPC,A5			; (the same bytes as when they were looked at: still one)
	BNE.S	\2S0
	MOVE.L	(A5),D1
	CMP.L	IdCode,D1
	BNE.S	\2S0
	MOVE.L	4(A5),D1
	CMP.L	IdCode+4,D1
	BNE.S	\2S0
	MOVE.L	8(A5),D1
	CMP.L	IdCode+8,D1
	BEQ	\2R
	BRA.S	\2S0
\2S0a:	MOVE.W	#$0100,D2
\2S0:	ADDQ.L	#\3,A4
	CMP.L	IdBad+4(PC),A4		; the one before that: the two change places (one in the other's
	BNE.S	\2S0n			; rounds)
	MOVE.L	IdBad(PC),IdBad+4
	MOVE.L	A4,IdBad
	CLR.L	IdBr
	MOVEQ	#0,D1
	BRA	\2G
\2S0n:	SUBQ.L	#\3,A4
	MOVE.L	A5,IdPC
	MOVE.L	A4,IdBr
	CLR.B	IdGen
	SF	IdMis
	MOVE.W	#\1,IdRnd
\2S:	MOVE.B	(A5),D2
	MOVEQ	#0,D1
	MOVE.B	(IdLen-$100.L,D2.W),D1
	BEQ	\2B
	OR.B	D1,IdGen
	AND.B	#$1F,D1
	SWAP	D1
	MOVE.B	(IdCyc-$100.L,D2.W),D1
	ADD.W	D1,IdRnd
	CLR.W	D1
	SWAP	D1
	CMP.B	#IDL_CB,D1
	BCS	\2S1
	BEQ	\2SC
	MOVE.B	1(A5),D1		; DD, FD: LD IX,nn; BIT b,(IX+d); LD r,(IX+d)
	CMP.B	#$21,D1
	BEQ.S	\2SI
	CMP.B	#$CB,D1
	BEQ.S	\2SX
	CMP.B	#$76,D1
	BEQ	\2B
	AND.B	#$C7,D1
	CMP.B	#$46,D1
	BNE	\2B
	OR.B	#$20,IdGen
	ADD.W	#19,IdRnd
	MOVEQ	#3,D1
	BRA	\2S1
\2SI:	OR.B	#$20,IdGen
	ADD.W	#14,IdRnd
	MOVEQ	#4,D1
	BRA	\2S1
\2SX:	MOVE.B	3(A5),D1
	AND.B	#$C0,D1
	CMP.B	#$40,D1
	BNE	\2B
	ADD.W	#20,IdRnd
\2S4:	MOVEQ	#4,D1
	BRA	\2S1
\2SC:	MOVE.B	1(A5),D1		; CB: BIT only
	AND.B	#$C0,D1
	CMP.B	#$40,D1
	BNE	\2B
	MOVEQ	#7,D1
	AND.B	1(A5),D1
	SUBQ.B	#6,D1
	BNE.S	\2S8
	ADDQ.W	#4,IdRnd		; (HL)
\2S8:	ADDQ.W	#8,IdRnd
	MOVEQ	#2,D1
\2S1:	ADD.L	D1,A5
	CMP.L	A4,A5
	BCS	\2S
	IFD	AMG_COLECO
	BNE	\2SQ
	ELSE
	BNE	\2B
	ENDC
	MOVE.L	IdPC,A5
	MOVE.L	(A5),IdCode
	MOVE.L	4(A5),IdCode+4
	MOVE.L	8(A5),IdCode+8
	AND.B	#$20,IdGen		; are the registers to be compared? Not when it only writes A and F
	BNE.S	\2R			; and starts with a load of A, or is one BIT: whatever they were, a
	MOVE.B	(A5),D2			; whole round gives them the same as the next
	BTST	#6,(IdLen-$100.L,D2.W)
	BNE.S	\2R
	ADDQ.W	#2,A5			; one BIT's end (CB: 2 bytes, DD CB / FD CB: 4)
	CMP.B	#$CB,D2
	BEQ.S	\2SB
	ADDQ.W	#2,A5
	OR.B	#$20,D2
	CMP.B	#$FD,D2
	BNE.S	\2SG
\2SB:	CMP.L	A4,A5
\2SG:	SNE	IdGen
	MOVE.L	IdPC,A5
\2R:	MOVEQ	#0,D1
	TST.B	IdGen
	BEQ.S	\2RS
	MOVE.B	D3,IdF
	MOVE.B	D7,IdA
	MOVE.W	D4,IdHL
	MOVE.W	D5,IdBC
	MOVE.W	D6,IdDE
	MOVE.W	A0,IdIX
	MOVE.W	A1,IdIY
\2RS:	MOVE.W	(A3),IdCnt
	MOVE.W	CurLine(A3),IdLine
	MOVE.L	#IDMAGIC,Bufer+8(A3)
	BRA	\2G
	IFD	AMG_COLECO
; a wait on the VDP's status
\2Pol:	CMP.L	#IDPOLL,Bufer+8(A3)
	BNE	\2Npo
	CMP.L	IdPolT(PC),A5
	BNE	\2Npo
	MOVE.L	IdPolP(PC),D1
	CMP.L	PagRead(A3),D1
	BNE	\2Npo
	MOVE.L	(A5),D1
	CMP.L	IdPolC(PC),D1
	BNE	\2Npo
	MOVE.L	4(A5),D1
	CMP.L	IdPolC+4(PC),D1
	BNE	\2Npo
\2PG:	MOVEQ	#0,D1
	MOVE.W	(A3),D1
	BMI	\2PX
	MOVE.W	IdPolCn,D2		; just one round since the last visit?
	SUB.W	D1,D2
	MOVE.W	CurLine(A3),A4
	CMP.W	IdPolLn,A4
	BEQ.S	\2Ps
	SUBQ.W	#1,A4			; (over the line's end)
	CMP.W	IdPolLn,A4
	BNE	\2Pu
	CMP.W	#255,A4
	BEQ	\2Pu
	ADD.W	AmgHPer,D2
\2Ps:	CMP.W	IdPolR(PC),D2
	BNE	\2Pu
	DIVU.W	IdPolR(PC),D1		; yes: the rounds left in the line
	TST.W	D1
	BEQ	\2Pr
	TST.B	Estado(A3)
	BMI	\2Pr			; the flag is there: the next round sees it
	CMP.W	#1,D1
	BEQ.S	\2P1
	MOVE.W	D1,IdPolJ
	JSR	AmgColInBF
	MOVE.B	IdPolM(PC),D1		; what the last one would read, as A has it: all of them
	AND.B	AmgVdp5N,D1
	CMP.B	D7,D1
	BEQ.S	\2Pa
	SUBQ.W	#1,IdPolJ		; else all but the last
	BRA.S	\2Pt
\2Pa:	AND.B	IdPolX(PC),D3		; (the 68k X that Juan's AND and OR leave: 0 but after a line's end)
\2Pt:	MOVE.W	IdPolJ,D1
	BTST	#0,D1
	BNE.S	\2Po
	BCHG	#5,Estado(A3)
\2Po:	MULU.W	IdPolR(PC),D1
	SUB.W	D1,(A3)
	BRA.S	\2Pr
\2P1:	TST.B	AmgVdpSpr		; one: only if the status has nothing new
	BNE.S	\2Pr
	MOVE.W	CurLine(A3),D1
	CMP.W	#192,D1
	BCC.S	\2P2
	CMP.W	AmgSt5L,D1
	BNE.S	\2Pr
\2P2:	MOVE.B	IdPolM(PC),D1
	AND.B	AmgVdp5N,D1
	CMP.B	D7,D1
	BNE.S	\2Pr
	SF	IOBF(A3)		; (the read's)
	SF	AmgColNmiLv
	BCHG	#5,Estado(A3)
	AND.B	IdPolX(PC),D3
	MOVE.W	IdPolR(PC),D1
	SUB.W	D1,(A3)
	BRA.S	\2Pr
\2Pu:	DIVU.W	IdPolR(PC),D1		; no: all the whole rounds but the last
	SUBQ.W	#1,D1
	BLE.S	\2Pr
	TST.B	Estado(A3)
	BMI.S	\2Pr
	MOVE.W	D1,IdPolJ
	JSR	AmgColInBF
	BRA.S	\2Pt
\2Pr:	MOVE.W	(A3),IdPolCn
	MOVE.W	CurLine(A3),IdPolLn
\2PX:	MOVE.W	#$0100,D2
	MOVEQ	#0,D1
	BRA	\2G
\2SQ:	CMP.B	#IDL_POLL,D1
	BNE.S	\2B
	JSR	AmgIdPolL
	BEQ.S	\2B
	MOVE.L	IdPC,A5
	CLR.L	IdBr
	BRA	\2PG
	ENDC
\2B:	MOVE.L	IdPC,A5			; not one: not looked at again next time round
	ADDQ.L	#\3,A4
	MOVE.L	IdBad(PC),IdBad+4
	MOVE.L	A4,IdBad
	CLR.L	IdBr
	MOVEQ	#0,D1
\2G:	Otra	\1
	ENDM

; Otra with the opcode in D2 already (A5 past it)
IDOTRA:	MACRO
	SUB.W	#\1,(A3)
	BMI.S	\@Buc
	JMP	([A3,D2.W*8])
\@Buc:	JMP	(MiraInter-Regs.W,A3)
	CNOP	0,4
	ENDM

; JR (\1 = its name): MJR 12, with the look at a short way back
IDJR:	MACRO
	MOVE.B	(A5)+,D1
	BEQ	\1Z
	CMP.B	#-12,D1			; -12 to -2: the target at most 10 bytes before the branch
	BCC.S	\1C
	EXT.W	D1
	ADD.W	D1,A5
	Otra	12
\1Z:	CheckB	D1
	EXT.W	D1
	ADD.W	D1,A5
	Otra	12
\1D:	EXT.W	D1
	ADD.W	D1,A5
	Otra	12
\1C:	CMP.L	IdBad(PC),A5		; looked at already: not one (BIT / JR / DEC / JR NZ)
	BEQ.S	\1D
	EXT.W	D1
	ADD.W	D1,A5
	MOVE.B	(A5)+,D2
	TST.B	(IdLen-$100.L,D2.W)	; a waiting loop's first instruction? (DEC C / JR NZ,
	BGT.S	\1T			; OUTI / JR NZ ... are not)
	IDOTRA	12
\1T:	SUBQ.L	#1,A5
	NEG.W	D1
	LEA	-2(A5,D1.W),A4
	IDCAND	12,\1K,2
	ENDM

; JP (\1 = its name): MJP 10
IDJP:	MACRO
	MOVE.L	A5,A4
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ	\1Z
	ROR.W	#8,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	SUB.L	A5,A4
	CMP.W	#10,A4			; 1 to 10: the target at most 9 bytes before the branch
	BLS.S	\1C
	Otra	10
\1Z:	CheckW	D1
	ROR.W	#8,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	10
\1D:	Otra	10
\1C:	ADD.L	A5,A4
	CMP.L	IdBad(PC),A4
	BEQ.S	\1D
	MOVE.B	(A5)+,D2
	TST.B	(IdLen-$100.L,D2.W)
	BGT.S	\1T
	IDOTRA	10
\1T:	SUBQ.L	#1,A5
	SUBQ.L	#1,A4
	IDCAND	10,\1K,1
	ENDM

	CNOP	0,4
IdBad:	DC.L	0,0		; past the branch (JP: its opcode) of the last two that were none (here for (PC))
	IFD	AMG_COLECO
IdPolB:	DC.L	0			; the wait on the VDP's status: its branch,
IdPolT:	DC.L	0			; its start,
IdPolP:	DC.L	0			; PagRead's first page then (the BIOS or the SGM's RAM),
IdPolC:	DC.L	0,0			; its first bytes,
IdPolR:	DC.W	0			; a round's cycles,
IdPolM:	DC.B	$FF			; the status's bits that stay in A,
IdPolX:	DC.B	$FF			; and Juan's flags that do (BIT keeps the X bit there was)
	ENDC
	CNOP	0,8
IdJRNZ:	MOVE.W	D3,CCR
	BNE.S	IdJRNZt
	ADDQ.W	#1,A5
	Otra	7
IdJRNZt:
	IDJR	IdA1
	CNOP	0,8
IdJRZ:	MOVE.W	D3,CCR
	BEQ.S	IdJRZt
	ADDQ.W	#1,A5
	Otra	7
IdJRZt:
	IDJR	IdA2
	CNOP	0,8
IdJPNZ:	MOVE.W	D3,CCR
	BNE.S	IdJPNZt
	ADDQ.W	#2,A5
	Otra	10
IdJPNZt:
	IDJP	IdA3
	CNOP	0,8
IdJPZ:	MOVE.W	D3,CCR
	BEQ.S	IdJPZt
	ADDQ.W	#2,A5
	Otra	10
IdJPZt:
	IDJP	IdA4
	CNOP	0,8
IdJRNC:	MOVE.W	D3,CCR
	BCC.S	IdJRNCt
	ADDQ.W	#1,A5
	Otra	7
IdJRNCt:
	IDJR	IdA7
	CNOP	0,8
IdJRC:	MOVE.W	D3,CCR
	BCS.S	IdJRCt
	ADDQ.W	#1,A5
	Otra	7
IdJRCt:
	IDJR	IdA8
	CNOP	0,8
IdJPNC:	MOVE.W	D3,CCR
	BCC.S	IdJPNCt
	ADDQ.W	#2,A5
	Otra	10
IdJPNCt:
	IDJP	IdA9
	CNOP	0,8
IdJPC:	MOVE.W	D3,CCR
	BCS.S	IdJPCt
	ADDQ.W	#2,A5
	Otra	10
IdJPCt:
	IDJP	IdA10
	CNOP	0,8
IdJPP:	MOVE.W	D3,CCR
	BPL.S	IdJPPt
	ADDQ.W	#2,A5
	Otra	10
IdJPPt:
	IDJP	IdA11
	CNOP	0,8
IdJPM:	MOVE.W	D3,CCR
	BMI.S	IdJPMt
	ADDQ.W	#2,A5
	Otra	10
IdJPMt:
	IDJP	IdA12
	CNOP	0,8
IdJR:	IDJR	IdA5
	CNOP	0,8
IdJP:	IDJP	IdA6

	IFD	AMG_COLECO
; is the loop from IdPC to its branch A4 a wait on the VDP's status? NE: yes, IdPol* set. JSR from a
; handler (4(A7) = the PC's page), nothing deeper. D1 used.
IDP_Z	=1			; what is sure while bit 7 is 0: Z is on,
IDP_P	=2			; S is off
AmgIdPolL:
	TST.B	AmgColOn
	BEQ	.no0
	MOVEM.L	D0/D2-D7/A0-A2/A4,IdPolS
	CLR.L	IdPolB
	MOVE.W	#$FFFF,IdPolM		; (and IdPolX)
	MOVE.W	#-1,IdPolLn
	MOVE.L	IdPC,A0
	MOVE.W	A0,D0			; in the cartridge, and in one page
	SUB.W	4(A7),D0
	CMP.W	#$8000,D0
	BCS	.no
	MOVE.W	A4,D7
	SUB.W	4(A7),D7
	EOR.W	D0,D7
	AND.W	#$E000,D7
	BNE	.no
	MOVEQ	#0,D2			; what its branch needs
	MOVEQ	#12,D6			; D6 = a round's cycles
	MOVE.B	(A4),D1
	CMP.B	#$18,D1			; JR
	BEQ.S	.go
	MOVEQ	#IDP_Z,D2
	CMP.B	#$28,D1			; JR Z
	BEQ.S	.go
	MOVEQ	#10,D6
	CMP.B	#$CA,D1			; JP Z
	BEQ.S	.go
	MOVEQ	#IDP_P,D2
	CMP.B	#$F2,D1			; JP P
	BEQ.S	.go
	MOVEQ	#0,D2
	CMP.B	#$C3,D1			; JP
	BNE	.no
.go:	MOVEQ	#0,D3			; what is sure now
	MOVEQ	#0,D4			; bit 0: A = the status (AND something), 1: stored since
	MOVEQ	#12,D5			; instructions at most
	SUB.L	A1,A1			; the way back from a CALL
.n:	CMP.L	A4,A0
	BNE.S	.i
	MOVE.L	A1,D1
	BNE	.no
	BTST	#0,D4
	BEQ	.no
	NOT.B	D3
	AND.B	D3,D2
	BNE	.no
	MOVE.L	A4,IdPolB
	MOVE.L	IdPC,A0
	MOVE.L	A0,IdPolT
	MOVE.L	(A0),IdPolC
	MOVE.L	4(A0),IdPolC+4
	MOVE.L	PagRead(A3),IdPolP
	MOVE.W	D6,IdPolR
	MOVE.L	#IDPOLL,Bufer+8(A3)
	MOVEM.L	IdPolS,D0/D2-D7/A0-A2/A4
	MOVEQ	#1,D1
	RTS
.i:	SUBQ.W	#1,D5
	BMI	.no
	MOVEQ	#0,D1
	MOVE.B	(A0)+,D1
	CMP.B	#$DB,D1
	BEQ.S	.in
	CMP.B	#$CD,D1
	BEQ.S	.call
	CMP.B	#$C3,D1
	BEQ.S	.jp
	CMP.B	#$C9,D1
	BEQ	.ret
	BTST	#0,D4			; (the tests and stores: of the status)
	BEQ	.no
	CMP.B	#$32,D1
	BEQ	.sta
	CMP.B	#$CB,D1
	BEQ	.bit
	CMP.B	#$B7,D1
	BEQ	.or
	CMP.B	#$A7,D1
	BEQ	.or
	CMP.B	#$E6,D1
	BEQ	.and
	CMP.B	#$20,D1
	BNE	.no
	BTST	#0,D3			; JR NZ on the way: not taken when Z is sure
	BEQ	.no
	ADDQ.L	#1,A0
	ADDQ.W	#7,D6
	BRA	.n
.in:	TST.B	D4			; (one read a round)
	BNE	.no
	MOVE.B	(A0)+,D1		; IN A,($A1-$BF odd)
	AND.B	#$E1,D1
	CMP.B	#$A1,D1
	BNE	.no
	MOVEQ	#1,D4
	MOVEQ	#0,D3
	ADD.W	#11,D6
	BRA	.n
.call:	MOVE.L	A1,D1
	BNE	.no
	LEA	2(A0),A1
	ADDQ.W	#7,D6
.jp:	ADD.W	#10,D6
	MOVEQ	#0,D1
	MOVE.B	1(A0),D1
	LSL.W	#8,D1
	MOVE.B	(A0),D1
	CMP.W	#$2000,D1
	BCS.S	.bios
	CMP.W	#$8000,D1
	BCS	.no
	TST.B	AmgCmgOn		; (a MegaCart: the bank there may change)
	BNE	.no
	BRA.S	.pg
.bios:	CMP.L	#AmgColBios,PagRead(A3)
	BNE	.no
.pg:	MOVE.W	D1,D0
	AND.W	#$1FFF,D0
	CMP.W	#$1FF0,D0		; not across a page's end
	BCC	.no
	MOVE.W	D1,D0
	ROL.W	#3,D0
	AND.W	#7,D0
	MOVE.L	(PagRead,A3,D0.W*4),A0
	ADD.L	D1,A0
	BRA	.n
.ret:	MOVE.L	A1,D1
	BEQ	.no
	MOVE.L	A1,A0
	SUB.L	A1,A1
	ADD.W	#10,D6
	BRA	.n
.sta:	MOVE.B	1(A0),D1		; LD (nn),A in the RAM
	CMP.B	#$60,D1
	BCS.S	.no
	CMP.B	#$80,D1
	BCC.S	.no
	ADDQ.L	#2,A0
	BSET	#1,D4
	ADD.W	#13,D6
	BRA	.n
.bit:	CMP.B	#$7F,(A0)+		; BIT 7,A
	BNE.S	.no
	MOVEQ	#IDP_Z,D3
	ADDQ.W	#8,D6
	BRA	.n
.or:	MOVEQ	#IDP_P,D3		; OR A, AND A
	MOVE.B	#$EF,IdPolX
	ADDQ.W	#4,D6
	BRA	.n
.and:	BTST	#1,D4			; AND n (not after a store: what was stored would have to be
	BNE.S	.no			; looked at too)
	MOVE.B	(A0),D1
	AND.B	D1,IdPolM
	MOVE.B	#$EF,IdPolX
	MOVEQ	#IDP_P,D3
	ADDQ.W	#7,D6
	CMP.B	#$80,(A0)+
	BNE	.n
	MOVEQ	#IDP_P+IDP_Z,D3
	BRA	.n
.no:	MOVEM.L	IdPolS,D0/D2-D7/A0-A2/A4
.no0:	MOVEQ	#0,D1
	RTS
	ENDC

; an instruction's length if it only reads memory and writes the registers compared; 0 = no. Bits:
;  7  not as a loop's first (DEC A / JR NZ is a delay)
;  6  loads A
;  5  writes more than A and F, or uses the C flag: the registers have to be compared
; IDL_CB and IDL_IX: by the next byte. 16 for JR and JP, which may be a loop to itself (elsewhere
; they stop the look: longer than the way to the branch).
; IDL_POLL: only as the start of a wait on the VDP's status (AmgIdPolL).
	IFD	AMG_COLECO
IDL_POLL =$1D
	ELSE
IDL_POLL =0
	ENDC
IDL_CB	=$1E
IDL_IX	=$1F
IdLen:	DC.B	$01,$23,0,0,0,0,$22,0, 0,0,$41,0,0,0,$22,0	; 00 NOP, LD BC,nn, LD B,n; LD A,(BC), LD C,n
	DC.B	0,$23,0,0,0,0,$22,0, $10,0,$41,0,0,0,$22,0	; 10 JR
	DC.B	$10,$23,0,0,0,0,$22,0, $10,0,$23,0,0,0,$22,0	; 20 LD HL,nn, LD H,n; LD HL,(nn), LD L,n
	DC.B	$10,0,0,0,0,0,0,0, $10,0,$43,0,$81,$81,$42,0	; 30 LD A,(nn), INC A, DEC A, LD A,n
	DCB.B	$30,$21						; 40-6F LD r,r and LD r,(HL)
	DCB.B	8,0						; 70-77 LD (HL),r, HALT
	DCB.B	7,$41						; 78-7E LD A,r and LD A,(HL)
	DCB.B	1,$01						; 7F LD A,A
	DCB.B	8,$01						; 80 ADD
	DCB.B	8,$21						; 88 ADC
	DCB.B	8,$01						; 90 SUB
	DCB.B	8,$21						; 98 SBC
	DCB.B	$20,$01						; A0-BF AND XOR OR CP
	DC.B	0,0,$10,$10,0,0,$02,0, 0,0,$10,IDL_CB,0,IDL_POLL,$22,0	; C0 ADD A,n, ADC A,n
	DC.B	0,0,$10,0,0,0,$02,0, 0,0,$10,IDL_POLL,0,IDL_IX,$22,0	; D0 SUB n, SBC A,n
	DC.B	0,0,0,0,0,0,$02,0, 0,0,0,0,0,0,$02,0		; E0 AND n, XOR n
	DC.B	0,0,$10,0,0,0,$02,0, 0,0,$10,0,0,IDL_IX,$02,0	; F0 OR n, CP n

; its cycles, as the handlers take them (0: DD, FD and CB add theirs in the look)
IdCyc:	DC.B	4,10,0,0,0,0,7,0, 0,0,7,0,0,0,7,0		; 00
	DC.B	0,10,0,0,0,0,7,0, 0,0,7,0,0,0,7,0		; 10
	DC.B	0,10,0,0,0,0,7,0, 0,0,16,0,0,0,7,0		; 20
	DC.B	0,0,0,0,0,0,0,0, 0,0,13,0,4,4,7,0		; 30
IdCycN	SET	$40
	REPT	128						; 40-BF: 4, from (HL) 7
	DC.B	4+3*((IdCycN&7)=6)*((IdCycN&7)=6)
IdCycN	SET	IdCycN+1
	ENDR
	DC.B	0,0,0,0,0,0,7,0, 0,0,0,0,0,0,7,0		; C0
	DC.B	0,0,0,0,0,0,7,0, 0,0,0,0,0,0,7,0		; D0
	DC.B	0,0,0,0,0,0,7,0, 0,0,0,0,0,0,7,0		; E0
	DC.B	0,0,0,0,0,0,7,0, 0,0,0,0,0,0,7,0		; F0

	SECTION	AmgIdleBss,BSS
IdPC:	DS.L	1		; the loop looked at (its first byte)
IdBr:	DS.L	1		; its branch
IdCode:	DS.L	3		; its bytes, and the branch
IdCnt:	DS.W	1		; at the last visit: the line's cycles left,
IdLine:	DS.W	1		; the line,
IdRnd:	DS.W	1		; (a round's cycles: the instructions' and the branch's)
IdHL:	DS.W	1		; and the registers
IdBC:	DS.W	1
IdDE:	DS.W	1
IdIX:	DS.W	1
IdIY:	DS.W	1
IdF:	DS.B	1
IdA:	DS.B	1
	IFD	AMG_COLECO
IdPolS:	DS.L	11
IdPolJ:	DS.W	1		; the rounds taken off
IdPolCn: DS.W	1		; the line's count and the line at the last visit
IdPolLn: DS.W	1
	ENDC
IdGen:	DS.B	1		; the registers have to be compared
IdMis:	DS.B	1		; rounds in a row that changed something
	CNOP	0,4
