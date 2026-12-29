; AmgZtime.asm: AMG_ZTIME (3.2): the Z80 cycles v0.8 had wrong (docs/review31.md, 3, 4, 11-13).
;
;  LDIR LDDR CPIR CPDR INIR INDR OTIR OTDR   21 cycles a round, 16 for the last. v0.8: LDIR / LDDR
;               1 a byte, CPIR / CPDR 16 in all, the I/O ones 16 a byte.
;  EX (SP),HL   19 (v0.8: 4)          RRD, RLD   18 (12): in Main and the hooks' own copies
;  An interrupt taken   13 (7): in Main (InterRun)
;
; A repeat is what it is on the Z80: one round, then PC goes back to the ED while there is more to
; do. The rounds that start in what is left of the line are done in one go here; when the line is
; used up the handler ends with PC on the instruction, so the line loop runs, an interrupt comes
; between two rounds with that PC on the stack, and the rest goes on in the next line (v0.8 did it
; all at once, and the lines went by afterwards). Between two rounds P/V is on and Z off, as in the
; middle of a real one; at the end the flags are v0.8's, but P/V after a CPIR / CPDR that finds its
; byte in the last round: off (BC is 0).
;
; Main's own code for each of these is a JMP here, padded to v0.8's size, so nothing in Main moves;
; its labels stay, so the hooks that look for them (AmgStack, the ColecoVision's RAM mirror) work as
; before. The mirror's own LDIR, LDDR, INIR and INDR (AmgColeco.asm) end through AmgZtRep / AmgZtMore.
;
; At entry: A5 behind the two opcode bytes; D1, D2 (low byte) and A4 free, D1's upper word 0.

	SECTION	AmgZtimeCode,CODE

; more to do: a round's 21 cycles, and the instruction again
	CNOP	0,4
AmgZtRep:
	OR.B	#$02,D3			; P/V on: BC is not 0
	AmgZtBack
	Otra	21
; the same with the cycles charged and the line used up
	CNOP	0,4
AmgZtMore:
	AmgZtBack
	MOVE.B	(A5)+,D2
	JMP	MiraInter

; Juan's loops from here on: a byte at a time, a new pointer at each 256 bytes
	CNOP	0,4
AmgZtLDIR:
	AmgZtLd
	MOVE.L	A0,-(SP)
	CogePag	D4,A0
	CogePagE D6,A4
AmgZtLIB:	MOVE.B	(A0)+,(A4)+
	ADDQ.B	#1,D4
	BCS.S	AmgZtLIS
AmgZtLID:	ADDQ.B	#1,D6
	DBCS	D5,AmgZtLIB
	CMPI.W	#-1,D5
	BEQ.S	AmgZtLIX
	ADDI.W	#$100,D6
	CogePagE D6,A4
	DBF	D5,AmgZtLIB
AmgZtLIX:	MOVE.L	(SP)+,A0
	MOVE.W	AmgZtBC(PC),D5
	BNE.S	AmgZtRepS
	AND.B	#$FD,D3			; P/V off
	Otra	16
AmgZtLIS:	ADDI.W	#$100,D4
	CogePag	D4,A0
	BRA.S	AmgZtLID
AmgZtRepS:
	BRA.W	AmgZtRep

	CNOP	0,4
AmgZtLDDR:
	AmgZtLd
	MOVE.L	A0,-(SP)
	CogePag	D4,A0
	ADDQ.W	#1,A0
	CogePagE D6,A4
	ADDQ.W	#1,A4
AmgZtLDB:	MOVE.B	-(A0),-(A4)
	SUBQ.B	#1,D4
	BCS.S	AmgZtLDS
AmgZtLDD:	SUBQ.B	#1,D6
	DBCS	D5,AmgZtLDB
	CMPI.W	#-1,D5
	BEQ.S	AmgZtLDX
	SUBI.W	#$100,D6
	CogePagE D6,A4
	ADDQ.W	#1,A4
	DBF	D5,AmgZtLDB
AmgZtLDX:	MOVE.L	(SP)+,A0
	MOVE.W	AmgZtBC(PC),D5
	BNE.S	AmgZtRepS
	AND.B	#$FD,D3
	Otra	16
AmgZtLDS:	SUBI.W	#$100,D4
	CogePag	D4,A0
	ADDQ.W	#1,A0
	BRA.S	AmgZtLDD

; CPIR / CPDR: \1 ADDQ / SUBQ
AmgZtCp	MACRO
AmgZtCpb\1:	CogePag	D4,A4
	\1.W	#1,D4
	CMP.B	(A4),D7
	BEQ.S	AmgZtCpf\1
	SUBQ.W	#1,D5
	BEQ.S	AmgZtCpn\1
	SUB.W	#21,(A3)
	BPL.S	AmgZtCpb\1
	AND.B	#$FB,D3			; Z off, P/V on
	OR.B	#$02,D3
	BRA	AmgZtMore
AmgZtCpn\1:	AND.B	#$F9,D3			; not found: both off
	Otra	16
AmgZtCpf\1:	OR.B	#$06,D3			; found: Z, and P/V unless that was the last
	SUBQ.W	#1,D5
	BNE.S	AmgZtCpg\1
	AND.B	#$FD,D3
AmgZtCpg\1:	Otra	16
	ENDM

	CNOP	0,4
AmgZtCPIR:	AmgZtCp	ADDQ
	CNOP	0,4
AmgZtCPDR:	AmgZtCp	SUBQ

AmgZtOt	MACRO				; \1 ADDQ / SUBQ
AmgZtOtb\1:	MOVE.B	D5,D2
	CogePag	D4,A4
	MOVE.B	(A4),D1
	JSR	([Outs-$400,D2.W*4])
	\1.W	#1,D4
	AmgZtIo	AmgZtOtb\1
	ENDM

	CNOP	0,4
AmgZtOTIR:	AmgZtOt	ADDQ
	CNOP	0,4
AmgZtOTDR:	AmgZtOt	SUBQ

AmgZtIn	MACRO				; \1 ADDQ / SUBQ
AmgZtInb\1:	MOVE.B	D5,D2
	JSR	([Ins-$400,D2.W*4])
	MOVE.B	D1,D2
	CogePagE D4,A4
	MOVE.B	D2,(A4)
	\1.W	#1,D4
	AmgZtIo	AmgZtInb\1
	ENDM

	CNOP	0,4
AmgZtINIR:	AmgZtIn	ADDQ
	CNOP	0,4
AmgZtINDR:	AmgZtIn	SUBQ

	CNOP	0,4
AmgZtEXSPHL:
	MOVE.W	(A6),D1			; (Juan's)
	ROR.W	#8,D1
	EXG.L	D4,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A6)
	Otra	19

; the same with SP in ROM (AmgStack.asm): HL's old value lost
	CNOP	0,4
AmgZtSrEXSPHL:
	MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	D4,D1
	Otra	19

AmgZtBC:	DC.W	0		; LDIR / LDDR: BC after this line's rounds
	CNOP	0,4
