; AmgFznCon.asm: 3.1, AMG_FZNCON - Load State and the console. INCLUDEd at AmgColeco.asm's end.
;
; 3.0 took the console at Power ON only (AmgColOn). Load State also turns Continue on, so a state can
; be the first thing played: Insert a ColecoVision cartridge, Load State, Continue ran the
; ColecoVision's registers on a Master System (no BIOS, no ports). And a state of the other
; console was loaded over the game without a word.
; Now Load State looks at the whole file first (AmgFznChk): it must reach its "FIN!" inside the
; buffer (a cut-off file ran on through memory), its console must be the System row's, and a state
; with the Super Game Module switched on needs ColecoSGM = 1. If not, a message, and nothing is
; changed. If it is fine, the next Continue is for the state's console (AmgFznPick): AmgColOn,
; the BIOS and the AY's stream as Power ON has them.
; Sites, all the same size: LFznBuc's CMP.L #"Gfzn",(A1)+ (Menu), AmgColPick's MOVE.B of the row,
; AmgColFznLoad's test of AmgColOn (the row back to ColecoVision whatever was on before).

	SECTION	AmgFznConCode,CODE

; A1 = the state's second long (its tag eaten here, as CMP.L #"Gfzn",(A1)+). Out: Z set: go on.
; Z clear: not a state (Juan's message). Another reason: the message here, then to FznSalir.
AmgFznChk:
	CMP.L	#"Gfzn",(A1)+
	BEQ.S	.id
	RTS
.id:	MOVEM.L	D0-D4/A0-A2,-(SP)
	LEA	8(A1),A0		; the first chunk
	MOVE.L	DirFrozen,A2
	ADD.L	#SizeFrozen-8,A2
	MOVEQ	#0,D3			; a ColecoVision chunk in it
	MOVEQ	#0,D4			; the Super Game Module on in it
.c:	LEA	tFzcCut,A1
	CMP.L	A2,A0
	BHI	.err
	MOVE.L	(A0),D0
	BEQ	.err			; (the buffer is cleared: past the file's end)
	CMP.L	#"FIN!",D0
	BEQ.S	.fin
	CMP.L	#"CVRM",D0
	BNE.S	.c1
	MOVEQ	#1,D3
.c1:	CMP.L	#"CVSG",D0
	BNE.S	.c2
	MOVE.B	8+1(A0),D4		; $53's and $7F's switches
	OR.B	8+2(A0),D4
.c2:	MOVEQ	#0,D0
	MOVE.W	6(A0),D0		; (Juan's FznSkip)
	LEA	8(A0,D0.L),A0
	BRA.S	.c
.fin:	LEA	MainMenuPunts,A0	; the System row: a ColecoVision?
	MOVE.W	#GD_EmuType,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	LEA	tFzcCon,A1
	CMP.W	#2,D0
	SEQ	D0
	NEG.B	D0
	CMP.B	D3,D0
	BNE	.err
	IFD	AMG_CVSGM
	TST.B	D4
	BEQ.S	.ok
	JSR	AmgColCfg		; (once: Insert did it already)
	JSR	AmgSgmCfg
	LEA	tFzcSgm,A1
	TST.B	AmgSgmOn
	BEQ	.err
	ENDC
.ok:	ADDQ.B	#1,D3			; 1 = a Sega state, 2 = a ColecoVision one
	MOVE.B	D3,AmgFzcOn
	MOVEM.L	(SP)+,D0-D4/A0-A2
	CMP.B	D0,D0			; Z set
	RTS
.err:	MOVE.L	A1,A0
	JSR	ImpError
	MOVEM.L	(SP)+,D0-D4/A0-A2
	ADDQ.L	#4,SP
	JMP	FznSalir

; AmgColPick's first instruction (D7 = 0 Power ON, -1 Continue): the row kept, then, for the first
; Continue after a Load State, the state's console. Keeps every register.
AmgFznPick:
	MOVE.B	DirPrefs+$16,AmgColRow
	TST.L	D7
	BEQ.S	.x
	CMP.B	#1,AmgFzcOn
	BCS.S	.x
	SHI	AmgColOn
	BLS.S	.x
	JSR	AmgColLoad
	BNE.S	.b
	JSR	AmgColNoBios
	JSR	AmgColStub
.b:	IFD	AMG_CVSGM
	MOVEM.L	D0/A0,-(SP)		; the AY written in the state: its stream runs
	LEA	AyRegs,A0
	MOVEQ	#14-1,D0
.a:	TST.B	(A0)+
	BNE.S	.ay
	DBF	D0,.a
	BRA.S	.an
.ay:	ST	AmgAyUsed
.an:	MOVEM.L	(SP)+,D0/A0
	ENDC
.x:	CLR.B	AmgFzcOn
	RTS

tFzcCut:	DC.B	"  Save state is incomplete!   ",0
tFzcCon:	DC.B	"  State of another console!   ",0
tFzcSgm:	DC.B	"  State needs ColecoSGM = 1!  ",0
AmgFzcOn:	DC.B	0
	CNOP	0,4
