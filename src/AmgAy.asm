; AmgAy.asm: the Super Game Module's AY-3-8910 (AMG_CVSGM, 3.0; docs/plan-coleco.md, step 5).
; INCLUDEd from AmgSgm.asm; own sections. The spec, step for step: tools/ay_synth.py (class Ay),
; checked against MAME's own loop (AyRef) by tools/ay_compare.py.
;
; The chip as MAME 0.289 models it (src/devices/sound/ay8910.cpp, ay8910.h; type AY8910): a tick
; every 8 of its clocks, its clock the Z80's / 2 on the SGM, so a tick every 16 Z80 cycles (the
; SN76489's step: the same spans as AmgAhiChip).
;  - Tone n: 12-bit period P (R0-R5; 0 counts as 1); the output flips every P ticks.
;  - Noise: 5-bit period NP (R6; 0 as 1); a prescaler flips every NP ticks and the 17-bit
;    shift register steps on every second flip: bit 0 out, bit 0 xor bit 3 in at bit 16. Start: 1.
;    It steps whether or not a channel hears it.
;  - Mixer R7: bit n set = tone n off, bit n+3 set = noise off for channel n; a channel's
;    output is (tone OR tone off) AND (noise OR noise off): both off = always on.
;  - Volume R8-R10: bits 3-0 the level (0 = silent), bit 4 = the envelope's level instead.
;  - Envelope R11-R13: 16-bit period EP, a step every 2 x EP ticks (EP 0: every tick), 16
;    steps; R13 written: the shape restarts (MAME's set_shape: attack = bit 2 ? 15 : 0;
;    continue clear = hold with alternate = attack; step 15). At the end of 16 steps: hold
;    (alternate flips the attack once, then held), or go round again (alternate flips it).
;    The level is step XOR attack.
; Levels: MAME's AY8910 resistor table (RL 1000 ohm), less its level-0 offset, 0 to 8191 a channel
; (AmgAhiChip's SN76489 channel is 0 to 8191 too).
;
; Output (AyRender): N samples a frame, each the box average over its span (as AmgAhiChip and
; AmiMSX's PSX): a tone the fraction of the span it was high (4 or more flips a span: half), the
; noise the fraction of its bits that were 1, the envelope its level at the span's start. Writes
; (port $51) are logged with their line and applied at their sample (line -> sample as
; AmgAhiChip's AhiChipIdx). Unipolar: the callers take the mean off (a high-pass).

AY_LOGN	=1024		; writes a frame (4 bytes: line .w, register .b, byte .b)
AY_MAXN	=1024		; samples a frame, at most

TN_CNT	=0		; l ticks to the next flip, 24.8
TN_PER	=4		; l the period, 24.8
TN_OUT	=8		; l the output: 0 or -1
TN_SIZE	=12

	SECTION	AmgAyCode,CODE

; ---- Power ON and a state without the SGM: MAME's ay8910_reset_ym (registers 0-13 written 0, the
; shift register 1, deselected). Keeps every register.
AmgAyReset:
	MOVEM.L	D0/A0,-(SP)
	LEA	AyRegs,A0
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	LEA	AyState,A0
	MOVE.W	#(AyStateEnd-AyState)/2-1,D0
.c:	CLR.W	(A0)+
	DBF	D0,.c
	MOVE.B	#$FF,AmgAyLatch
	LEA	AyTn,A0
	MOVEQ	#3-1,D0
.p:	MOVE.L	#$100,TN_PER(A0)
	MOVE.L	#$100,TN_CNT(A0)
	LEA	TN_SIZE(A0),A0
	DBF	D0,.p
	MOVE.L	#1,AyNzRng
	MOVE.L	#$200,AyNzPer
	MOVE.L	#$200,AyNzCnt
	MOVE.L	#$200,AyEnPer
	MOVE.L	#$200,AyEnCnt
	MOVE.L	#AyLog,AyLogP
	SF	AyLogFull
	MOVEM.L	(SP)+,D0/A0
	RTS

; ---- a register into the model (the render, at the write's sample). D0.W = register, D1.B =
; byte. Uses D0-D1, A0.
AySet:
	AND.W	#$0F,D0
	CMP.W	#6,D0
	BCS.S	.tone
	BEQ.S	.noise
	CMP.W	#11,D0
	BCS.S	.x			; 7-10: read when the samples are made
	CMP.W	#13,D0
	BCS.S	.eper
	BEQ.S	.shape
.x:	RTS
.tone:	LSR.W	#1,D0			; the channel
	BRA	AyTnPer
.noise:	MOVEQ	#$1F,D0
	AND.B	AyRegs+6,D0
	BNE.S	.n1
	MOVEQ	#1,D0
.n1:	ADD.W	D0,D0			; a step every second prescaler flip
	LSL.L	#8,D0
	MOVE.L	D0,AyNzPer
	CMP.L	AyNzCnt,D0
	BCC.S	.n2
	MOVE.L	D0,AyNzCnt
.n2:	RTS
.eper:	MOVEQ	#0,D0
	MOVE.B	AyRegs+12,D0
	LSL.W	#8,D0
	MOVE.B	AyRegs+11,D0
	ADD.L	D0,D0			; 2 x EP ticks (MAME's m_step)
	BNE.S	.e1
	MOVEQ	#1,D0			; EP 0: every tick
.e1:	LSL.L	#8,D0
	MOVE.L	D0,AyEnPer
	CMP.L	AyEnCnt,D0
	BCC.S	.e2
	MOVE.L	D0,AyEnCnt
.e2:	RTS
.shape:	MOVE.B	AyRegs+13,D1		; MAME's set_shape (mask 15)
	MOVEQ	#0,D0
	BTST	#2,D1
	BEQ.S	.s1
	MOVEQ	#15,D0
.s1:	MOVE.B	D0,AyEnAtt
	BTST	#3,D1
	BNE.S	.s2
	ST	AyEnHold		; continue clear: hold, alternate = attack
	MOVE.B	D0,AyEnAlt
	BRA.S	.s3
.s2:	MOVEQ	#1,D0
	AND.B	D1,D0
	SNE	AyEnHold
	MOVEQ	#2,D0
	AND.B	D1,D0
	SNE	AyEnAlt
.s3:	MOVE.B	#15,AyEnStep
	SF	AyEnHolding
	RTS

; a tone's period from its registers. D0.W = the channel (0-2). Uses D0-D1, A0.
AyTnPer:
	LEA	AyRegs,A0
	MOVEQ	#$0F,D1
	AND.B	1(A0,D0.W*2),D1
	LSL.W	#8,D1
	MOVE.B	(A0,D0.W*2),D1
	TST.W	D1
	BNE.S	.p
	MOVEQ	#1,D1			; 0 counts as 1
.p:	LSL.L	#8,D1
	MULU.W	#TN_SIZE,D0
	LEA	AyTn,A0
	ADD.L	D0,A0
	MOVE.L	D1,TN_PER(A0)
	CMP.L	TN_CNT(A0),D1
	BCC.S	.x
	MOVE.L	D1,TN_CNT(A0)
.x:	RTS

; ---- line -> sample for the log entry at A4 (AmgAhiChip's AhiChipIdx with the AY's log).
; Out: AyNIdx. Uses D0-D1.
AyIdx:
	CMP.L	AyLogE,A4
	BCS.S	.e
	MOVE.L	#$7FFFFFFF,AyNIdx
	RTS
.e:	MOVE.W	(A4),D0
	SUB.W	AyLine0,D0
	MOVE.W	AmgFrmN,D1
	TST.W	D0
	BPL.S	.p
	ADD.W	D1,D0
	BPL.S	.p
	MOVEQ	#0,D0
.p:	CMP.W	D1,D0
	BCS.S	.m
	SUB.W	D1,D0
	CMP.W	D1,D0
	BCS.S	.m
	MOVEQ	#0,D0
.m:	MULU.W	AyN,D0
	DIVU.W	D1,D0
	AND.L	#$FFFF,D0
	MOVE.L	D0,AyNIdx
	RTS

; the log entry at A4 into the model, A4 on. Uses D0-D1, A0.
AyApply:
	MOVEQ	#0,D0
	MOVE.B	2(A4),D0
	MOVE.B	3(A4),D1
	ADDQ.L	#4,A4
	BSR	AySet
	BRA	AyIdx

; ---- AyN samples into AyBuf (words, 0 to 3 x 8191), D6 = the span (24.8 ticks a sample). The
; frame's log applied at its samples. Uses D0-D7/A0-A4.
AyRender:
	IFD	AMG_AYFAST
	JMP	AyRenderF		; 3.1: the same samples in runs (AmgAyFast.asm; the same 8 bytes)
	NOP
	ELSE
	MOVEQ	#0,D7
	MOVE.W	AyN,D7
	ENDC
	BEQ	.end
	MOVE.L	AyLogP,AyLogE
	LEA	AyLog,A4
	BSR	AyIdx
	LEA	AyBuf,A2
	CLR.L	AyCS
	SUBQ.W	#1,D7
.s:	MOVE.L	AyCS,D0
	CMP.L	AyNIdx,D0
	BCS.S	.r
	BSR	AyApply
	BRA.S	.s
; the envelope's level at the span's start, then its steps over the span
.r:	MOVEQ	#0,D0
	MOVE.B	AyEnStep,D0
	MOVE.B	AyEnAtt,D1
	EOR.B	D1,D0
	MOVE.W	(AyVolLut,PC,D0.W*2),D0
	MOVE.L	D0,AyEnLv
	TST.B	AyEnHolding
	BNE.S	.ed
	MOVE.L	AyEnCnt,D0
	SUB.L	D6,D0
	BGT.S	.es
.el:	ADD.L	AyEnPer,D0
	SUBQ.B	#1,AyEnStep
	BPL.S	.ek
	TST.B	AyEnHold
	BEQ.S	.ec
	TST.B	AyEnAlt			; the end, held
	BEQ.S	.eh
	EOR.B	#15,AyEnAtt
.eh:	ST	AyEnHolding
	CLR.B	AyEnStep
	BRA.S	.es
.ec:	TST.B	AyEnAlt			; round again
	BEQ.S	.ea
	EOR.B	#15,AyEnAtt
.ea:	MOVE.B	#15,AyEnStep
.ek:	TST.L	D0
	BLE.S	.el
.es:	MOVE.L	D0,AyEnCnt
; the noise: the fraction of the span its output was 1 (0-256)
.ed:	MOVE.L	AyNzCnt,D4
	MOVE.L	AyNzRng,D1
	MOVE.L	D6,D2
	MOVEQ	#0,D3
.nl:	CMP.L	D2,D4
	BHI.S	.np
	BTST	#0,D1
	BEQ.S	.n0
	ADD.L	D4,D3
.n0:	SUB.L	D4,D2
	MOVE.L	D1,D5
	LSR.L	#3,D5
	EOR.L	D1,D5
	LSR.L	#1,D1
	AND.L	#1,D5			; bit 0 xor bit 3
	SWAP	D5
	OR.L	D5,D1			; in at bit 16
	MOVE.L	AyNzPer,D4
	BRA.S	.nl
.np:	BTST	#0,D1
	BEQ.S	.n1
	ADD.L	D2,D3
.n1:	SUB.L	D2,D4
	MOVE.L	D4,AyNzCnt
	MOVE.L	D1,AyNzRng
	LSL.L	#8,D3
	DIVU.L	D6,D3
	MOVE.L	D3,AyNzF
; the three channels: the sum of (time on x level), then / span
	CLR.L	AySum
	LEA	AyTn,A0
	LEA	AyRegs+8,A3
	MOVEQ	#0,D2			; the channel
.ch:	MOVE.L	D2,AyCh
	MOVEQ	#$1F,D1
	AND.B	(A3)+,D1
	BCLR	#4,D1
	BEQ.S	.fx
	MOVE.L	AyEnLv,D1
	BRA.S	.lv
.fx:	MOVE.W	(AyVolLut,PC,D1.W*2),D1
.lv:	MOVE.L	D1,AyLvL
; the tone's box sum (D3: the time high, 0 .. span); its timer runs whether heard or not
	MOVE.L	TN_PER(A0),D1
	MOVE.L	D6,D2
	LSR.L	#2,D2
	CMP.L	D2,D1
	BLS.S	.tf			; 4 or more flips a span: half
	MOVEQ	#0,D3
	MOVE.L	TN_CNT(A0),D4
	MOVE.L	TN_OUT(A0),D5
	MOVE.L	D6,D2
.tl:	CMP.L	D2,D4
	BHI.S	.tp
	MOVE.L	D4,D1
	AND.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D4,D2
	NOT.L	D5
	MOVE.L	TN_PER(A0),D4
	BRA.S	.tl
.tp:	MOVE.L	D2,D1
	AND.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D2,D4
	MOVE.L	D4,TN_CNT(A0)
	MOVE.L	D5,TN_OUT(A0)
	BRA.S	.tz
.tf:	MOVE.L	D6,D3			; half the span; the phase moved on (one DIVUL)
	LSR.L	#1,D3
	MOVE.L	TN_CNT(A0),D4
	SUB.L	D6,D4
	BHI.S	.tn
	NEG.L	D4
	MOVE.L	D4,D2
	DIVUL.L	D1,D5:D2		; D2 = the flips after the first, D5 = what is left
	BTST	#0,D2
	BNE.S	.te
	NOT.L	TN_OUT(A0)
.te:	SUB.L	D5,D1
	MOVE.L	D1,D4
.tn:	MOVE.L	D4,TN_CNT(A0)
.tz:	MOVE.L	AyCh,D2
	MOVE.B	AyRegs+7,D1
	BTST	D2,D1
	BEQ.S	.ton
	MOVE.L	D6,D3			; tone off: on all the span
.ton:	ADDQ.W	#3,D2
	BTST	D2,D1
	BNE.S	.nof			; noise off for this channel
	MULU.L	AyNzF,D3
	LSR.L	#8,D3
.nof:	MULU.L	AyLvL,D3		; (the span about 3,700: fits)
	ADD.L	D3,AySum
	LEA	TN_SIZE(A0),A0
	MOVE.L	AyCh,D2
	ADDQ.W	#1,D2
	CMP.W	#3,D2
	BNE	.ch
	MOVE.L	AySum,D0
	DIVU.L	D6,D0
	MOVE.W	D0,(A2)+
	ADDQ.L	#1,AyCS
	DBF	D7,.s
AyRenderW	EQU	*
.w:	CMP.L	AyLogE,A4		; writes left (a line at the frame's very end)
	BCC.S	.lf
	BSR	AyApply
	BRA.S	.w
.lf:	TST.B	AyLogFull
	BEQ.S	.end
	MOVEQ	#0,D0			; the log ran out: every register as it is now
.rr:	CMP.W	#13,D0
	BEQ.S	.r13			; (not the shape: that restarts the envelope)
	MOVE.L	D0,AyCh
	LEA	AyRegs,A0
	MOVE.B	(A0,D0.W),D1
	BSR	AySet
	MOVE.L	AyCh,D0
.r13:	ADDQ.W	#1,D0
	CMP.W	#16,D0
	BNE.S	.rr
AyRenderE	EQU	*
.end:	MOVE.L	#AyLog,AyLogP
	SF	AyLogFull
	MOVE.W	Regs+CurLine,AyLine0
	RTS

; MAME's AY8910 levels (RL 1000 ohm), level 0's offset taken off, 15 = 8191 (tools/ay_synth.py)
AyVolLut:	DC.W	0,79,115,156,227,330,449,745,925,1550,2149,2858,3815,4839,6413,8191

	SECTION	AmgAyData,DATA
; the registers (ports $50 / $51 / $52 and the model), then the AY-3-8910's read-back masks
; (AmgSgmI52: 16 bytes on)
AyRegs:		DC.L	0,0,0,0
AyMask:		DC.B	$FF,$0F,$FF,$0F,$FF,$0F,$1F,$FF,$1F,$1F,$1F,$FF,$FF,$0F,$FF,$FF
; the state (the save state's CVSG chunk copies AyRegs to AyStateEnd)
AyState:
AyTn:		DCB.B	3*TN_SIZE,0
AyNzRng:	DC.L	1
AyNzPer:	DC.L	$200
AyNzCnt:	DC.L	$200
AyEnPer:	DC.L	$200
AyEnCnt:	DC.L	$200
AyEnStep:	DC.B	0
AyEnAtt:	DC.B	0
AyEnHold:	DC.B	0
AyEnAlt:	DC.B	0
AyEnHolding:	DC.B	0
AmgAyLatch:	DC.B	$FF	; port $50: the register; $10 or over: deselected
AmgAyUsed:	DC.B	0	; written since Power ON (the Paula stream only then)
		DC.B	0
AyStateEnd:
AyEnLv:		DC.L	0
AyLvL:		DC.L	0
AyNzF:		DC.L	0
AySum:		DC.L	0
AyCh:		DC.L	0
AyLogP:		DC.L	AyLog
AyLogE:		DC.L	0
AyNIdx:		DC.L	0
AyCS:		DC.L	0
AyN:		DC.W	0
AyLine0:	DC.W	0
AyLogFull:	DC.B	0
	EVEN
	SECTION	AmgAyBss,BSS
AyLog:		DS.L	AY_LOGN
AyLogEnd:
AyBuf:		DS.W	AY_MAXN
