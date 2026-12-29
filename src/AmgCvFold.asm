; AmgCvFold.asm: 3.1, AMG_CVMRF2 - RST n, PUSH AF and EX (SP) on a ColecoVision, whole in the RAM mirror's
; hook, as 3.0 has PUSH rr and CALL (AMG_CVMRFOLD, AmgColeco.asm). 3.0 wrote the eight copies there,
; then went through Juan's handler, which did the push once more.
; SP's low byte below 2 is done here too (a main loop with SP at the top of the RAM, $7400, RSTs
; from there all the time): SP stays in the RAM's page, so only A6 is set again.
; Anything else out of the ordinary (SP or SP - 2 outside the RAM, a word across two 1K cells)
; goes 3.0's way: AmgMr_RSTn / AmgMr_PUSHAF.
; Site: AmgMrList's entries (same size).

	SECTION	AmgCvFoldCode,CODE

; D1.W = SP - 2's place in a 1K cell, or to \1
AmgMfSp:	MACRO
	MOVE.W	D0,D1
	SUBQ.W	#2,D1
	CMP.W	#$6000,D1
	BCS	\1
	CMP.W	#$7FFE,D1		; (SP = $8000 is in the cartridge: 3.0's way)
	BCC	\1
	AND.W	#$03FF,D1
	CMP.W	#$03FF,D1
	BEQ	\1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	ENDM
; D1.W (low byte first) into the eight copies
AmgMf8:	MACRO
	MOVE.W	D1,(A4)
	MOVE.W	D1,$0400(A4)
	MOVE.W	D1,$0800(A4)
	MOVE.W	D1,$0C00(A4)
	MOVE.W	D1,$1000(A4)
	MOVE.W	D1,$1400(A4)
	MOVE.W	D1,$1800(A4)
	MOVE.W	D1,$1C00(A4)
	SUBQ.W	#2,D0			; SP, and A6 on its copy
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	MOVE.L	PagRead+(3*4)(A3),A6
	ADD.L	D1,A6
	ENDM

AmgMfRS:	MACRO			; \1 RSTn, \2 its address (Juan's MRST n,11)
	CNOP	0,4
AmgMf_\1:
	AmgMfSp	AmgMo_\1
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	ROR.W	#8,D1
	AmgMf8
	LEA	Restas(A3),A7
	MOVE.L	PagRead(A3),A4
	LEA	\2(A4),A5
	Otra	11
AmgMo_\1:	JMP	AmgMr_\1
	ENDM
	AmgMfRS	RST0,$00
	AmgMfRS	RST8,$08
	AmgMfRS	RST10,$10
	AmgMfRS	RST18,$18
	AmgMfRS	RST20,$20
	AmgMfRS	RST28,$28
	AmgMfRS	RST30,$30
	AmgMfRS	RST38,$38

	CNOP	0,4
AmgMf_PUSHAF:				; Juan's MPUSH AF,11
	BFEXTU	D0{23:8},D1		; (his DAA note, by the SP before the push. Not in D2: its upper
	MOVE.B	ANA(A3),Flags_DAA(A3,D1.W*4)	; word is the VDP's first address byte)
	AmgMfSp	AmgMo_PUSHAF
	MOVE.B	Flags_Push(A3,D3.W*4),D1
	LSL.W	#8,D1
	MOVE.B	D7,D1
	AmgMf8
	Otra	11
AmgMo_PUSHAF:	JMP	AmgMr_PUSHAF

; EX (SP),HL / IX / IY: 3.0 wrote both bytes to the seven copies through AmgMrWR, then Juan's
; handler did it. \1 its name, \2 the register, \3 the cycles Juan's handler takes.
AmgMfEX:	MACRO
	CNOP	0,4
AmgMf_\1:
	MOVE.W	D0,D1
	CMP.W	#$6000,D1
	BCS.S	AmgMo_\1
	CMP.W	#$7FFE,D1
	BCC.S	AmgMo_\1
	AND.W	#$03FF,D1
	CMP.W	#$03FF,D1
	BEQ.S	AmgMo_\1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.W	(A4),D1			; (as Juan's EXSPHL)
	ROR.W	#8,D1
	EXG.L	\2,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	MOVE.W	D1,$0400(A4)
	MOVE.W	D1,$0800(A4)
	MOVE.W	D1,$0C00(A4)
	MOVE.W	D1,$1000(A4)
	MOVE.W	D1,$1400(A4)
	MOVE.W	D1,$1800(A4)
	MOVE.W	D1,$1C00(A4)
	IFGT	\3-19
	MOVEQ	#0,D1			; (IX, IY: his too)
	ENDC
	Otra	\3
AmgMo_\1:	JMP	AmgMr_\1
	ENDM
	IFD	AMG_ZTIME
	AmgMfEX	EXSPHL,D4,19		; (AmgZtime.asm)
	ELSE
	AmgMfEX	EXSPHL,D4,4
	ENDC
	AmgMfEX	EXSPMIX,A0,23
	AmgMfEX	EXSPMIY,A1,23
