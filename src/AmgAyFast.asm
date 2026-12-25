; AmgAyFast.asm: 3.1, AMG_AYFAST - AyRender (AmgAy.asm) with the same samples and the same state
; afterwards, worked out in runs instead of sample by sample. INCLUDEd after AmgSgm.asm.
;
; 3.0 goes through the envelope, the noise and three tones for every sample: three MULU.L and
; two DIVU.L each, about 260 times a frame. But a tone flips only every few samples (440 Hz: every
; 17), and between flips every channel is on or off for the whole of a sample's span D6. So:
;  - Between two register writes (the log) a channel is one of: silent (level 0), steady (tone off
;    in the mixer, or a tone so high that the box average is half: AyRender's .tf), or live.
;  - A run is the samples until the first live tone, heard noise or heard envelope has an event
;    (its count runs out inside the span): all the same value, the sum of the levels that are on
;    (the exact quotient of 3.0's sum / D6: every term is a multiple of D6).
;  - The sample with the event is worked out as 3.0 does, only for the channels that need it.
;  - What nobody hears (silent tones, noise with no channel, the envelope) only has its state moved
;    on, in one step for the whole stretch: a count and flips from one DIVU, the noise's shift
;    register 14 steps at a time.
; Site (same size): AyRender's first two instructions.

FC_CNT	=0		; l the tone's count and
FC_OUT	=4		; l output (copies while live)
FC_PER	=8		; l
FC_L	=12		; l the level (0: silent)
FC_D	=16		; l a steady channel's time on in a span (D6 or D6 / 2)
FC_K	=20		; w live: samples before the one it flips in
FC_LIVE	=22		; b
FC_NZ	=23		; b the noise gates it
FC_ENV	=24		; b its level is the envelope's
FC_TN	=28		; l its tone (AyTn)
FC_SIZE	=32

	SECTION	AmgAyFastCode,CODE

; D6 = the span, D0-D7/A0-A4 free (as AyRender)
	CNOP	0,4
AyRenderF:
	MOVE.W	AyN,D7
	BNE.S	.go
	JMP	AyRenderE
.go:	MOVEM.L	A5-A6,-(SP)
	MOVE.L	AyLogP,AyLogE
	LEA	AyLog,A4
	JSR	AyIdx
	LEA	AyBuf,A2
	CLR.L	AyCS
; a stretch with the same registers
.seg:	MOVE.L	AyCS,D0
	CMP.L	AyNIdx,D0
	BCS.S	.s1
	JSR	AyApply
	BRA.S	.seg
.s1:	MOVEQ	#0,D7
	MOVE.W	AyN,D7
	CMP.L	AyNIdx,D7
	BLS.S	.s2
	MOVE.L	AyNIdx,D7
.s2:	MOVE.L	D7,AyCS			; where it ends
	SUB.L	D0,D7			; D7 = its samples
	MOVE.W	D7,AyFLen
; the channels
	LEA	AyFCh,A0
	LEA	AyTn,A1
	LEA	AyRegs+8,A3
	MOVE.B	AyRegs+7,D3
	CLR.W	AyFNz			; (and AyFEn)
	MOVEQ	#3-1,D2
.c:	MOVE.L	A1,FC_TN(A0)
	CLR.W	FC_LIVE(A0)		; (and FC_NZ)
	CLR.B	FC_ENV(A0)
	MOVEQ	#0,D0
	MOVEQ	#$1F,D1
	AND.B	(A3)+,D1
	BCLR	#4,D1
	BEQ.S	.c1
	ST	FC_ENV(A0)
	ST	AyFEn
	BRA.S	.c2
.c1:	MOVE.W	(AyVolLut.L,D1.W*2),D0
.c2:	MOVE.L	D0,FC_L(A0)
	MOVE.L	D0,D4
	OR.B	FC_ENV(A0),D4
	TST.L	D4
	BEQ.S	.cn			; silent
	BTST	#3,D3
	BNE.S	.c3
	ST	FC_NZ(A0)
	ST	AyFNz
.c3:	MOVE.L	D6,FC_D(A0)
	BTST	#0,D3
	BNE.S	.cn			; tone off: on all the span
	MOVE.L	D6,D1
	LSR.L	#1,D1
	MOVE.L	D1,FC_D(A0)
	LSR.L	#1,D1
	MOVE.L	TN_PER(A1),D0
	CMP.L	D1,D0
	BLS.S	.cn			; 4 or more flips a span: half
	MOVE.L	D0,FC_PER(A0)
	ST	FC_LIVE(A0)
	MOVE.L	TN_OUT(A1),FC_OUT(A0)
	MOVE.L	TN_CNT(A1),D0
	MOVE.L	D0,FC_CNT(A0)
	SUBQ.L	#1,D0
	DIVU.W	D6,D0
	MOVE.W	D0,FC_K(A0)
.cn:	LSR.B	#1,D3
	LEA	FC_SIZE(A0),A0
	LEA	TN_SIZE(A1),A1
	DBF	D2,.c
	TST.B	AyEnHolding		; a held envelope is one more level
	BEQ.S	.eh
	SF	AyFEn
	BSR	AyFEnv
.eh:	TST.B	AyFEn
	BEQ.S	.nh
	BSR	AyFEnv
	MOVE.L	AyEnCnt,D0
	SUBQ.L	#1,D0
	BSR	AyFDiv
	MOVE.W	D0,AyFKE
.nh:	TST.B	AyFNz
	BEQ.S	.run
	MOVE.L	AyNzCnt,D0
	SUBQ.L	#1,D0
	BSR	AyFDiv
	MOVE.W	D0,AyFKN
; ---- D7 samples left: how many before the first event
.run:	MOVE.W	D7,D5
	TST.B	AyFNz
	BEQ.S	.r1
	CMP.W	AyFKN,D5
	BLS.S	.r1
	MOVE.W	AyFKN,D5
.r1:	TST.B	AyFEn
	BEQ.S	.r2
	CMP.W	AyFKE,D5
	BLS.S	.r2
	MOVE.W	AyFKE,D5
.r2:	LEA	AyFCh,A0
	MOVEQ	#3-1,D2
.rk:	TST.B	FC_LIVE(A0)
	BEQ.S	.rk1
	CMP.W	FC_K(A0),D5
	BLS.S	.rk1
	MOVE.W	FC_K(A0),D5
.rk1:	LEA	FC_SIZE(A0),A0
	DBF	D2,.rk
	TST.W	D5
	BEQ	.event
; D5 samples the same: D3 = the levels on, D4 = the parts of steady tones (their box is half)
	MOVEQ	#0,D3
	MOVEQ	#0,D4
	MOVE.W	D5,D1
	MULU.W	D6,D1			; the time they take
	LEA	AyFCh,A0
	MOVEQ	#3-1,D2
.f:	MOVE.L	FC_L(A0),D0
	TST.B	FC_LIVE(A0)
	BEQ.S	.fs
	SUB.L	D1,FC_CNT(A0)
	SUB.W	D5,FC_K(A0)
	AND.L	FC_OUT(A0),D0
.fs:	TST.L	D0
	BEQ.S	.fn
	TST.B	FC_NZ(A0)
	BEQ.S	.f1
	BTST	#0,AyNzRng+3
	BEQ.S	.fn			; the noise is 0
.f1:	TST.B	FC_LIVE(A0)
	BNE.S	.ff
	CMP.L	FC_D(A0),D6
	BEQ.S	.ff
	MULU.W	FC_D+2(A0),D0
	ADD.L	D0,D4
	BRA.S	.fn
.ff:	ADD.L	D0,D3
.fn:	LEA	FC_SIZE(A0),A0
	DBF	D2,.f
	TST.L	D4
	BEQ.S	.fq
	DIVU.W	D6,D4
	ADD.W	D4,D3
.fq:	TST.B	AyFNz
	BEQ.S	.fz
	SUB.L	D1,AyNzCnt
	SUB.W	D5,AyFKN
.fz:	TST.B	AyFEn
	BEQ.S	.fe
	SUB.L	D1,AyEnCnt
	SUB.W	D5,AyFKE
.fe:	SUB.W	D5,D7
	MOVE.W	D3,D0
	SWAP	D3
	MOVE.W	D0,D3
	LSR.W	#1,D5			; the run's words, two at a time
	BCC.S	.w2
	MOVE.W	D3,(A2)+
.w2:	TST.W	D5
	BEQ.S	.wd
	SUBQ.W	#1,D5
.w:	MOVE.L	D3,(A2)+
	DBF	D5,.w
.wd:	TST.W	D7
	BEQ	.stend
; ---- the sample an event is in
.event:
	TST.B	AyFNz			; the noise: the fraction of the span its output was 1 (0-256)
	BEQ	.vn
	SUBQ.W	#1,AyFKN
	BCS.S	.vz
	SUB.L	D6,AyNzCnt		; no step in it
	MOVEQ	#0,D3
	BTST	#0,AyNzRng+3
	BEQ.S	.vz1
	MOVE.W	#256,D3
.vz1:	MOVE.L	D3,AyNzF
	BRA	.vn
.vz:	MOVE.L	AyNzCnt,D4
	MOVE.L	AyNzRng,D1
	MOVE.L	AyNzPer,D5		; many steps a span (R6 0 to 2): their bits are all in the
	CMP.L	#$400,D5		; register already, so counted in one go
	BHI.S	.no
	MOVE.L	D6,D2
	SUB.L	D4,D2
	DIVU.W	D5,D2			; the whole periods after the first step (rest: the last one's part)
	CMP.W	#8,D2
	BHI.S	.no
	MOVEQ	#0,D3
	BTST	#0,D1
	BEQ.S	.n2
	MOVE.L	D4,D3
.n2:	MOVE.W	D2,D0
	MOVE.L	D1,D4
	LSR.L	#1,D4
	MOVEQ	#-1,D5
	LSL.L	D0,D5
	NOT.L	D5
	AND.L	D5,D4
	MOVEQ	#0,D5
	MOVE.B	(AyFPop.L,D4.W),D5
	MULU.W	AyNzPer+2,D5
	ADD.L	D5,D3
	CLR.W	D2
	SWAP	D2			; the last part
	ADDQ.W	#1,D0			; the steps
	BTST	D0,D1
	BEQ.S	.n3
	ADD.L	D2,D3
.n3:	MOVE.L	D1,D5			; the bits that come in: bit 0 xor bit 3 of each step
	LSR.L	#3,D5
	EOR.L	D1,D5
	LSR.L	D0,D1
	MOVEQ	#17,D4
	SUB.W	D0,D4
	LSL.L	D4,D5
	AND.L	#$1FFFF,D5
	OR.L	D5,D1
	MOVE.L	AyNzPer,D4
	SUB.L	D2,D4
	BRA.S	.nq
.no:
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
.nq:	MOVE.L	D4,AyNzCnt
	MOVE.L	D1,AyNzRng
	MOVEQ	#0,D0
	CMP.L	D6,D4			; the next step in the next sample: no division
	BLS.S	.nk
	MOVE.L	D4,D0
	SUBQ.L	#1,D0
	BSR	AyFDiv
.nk:	MOVE.W	D0,AyFKN
	LSL.L	#8,D3
	DIVU.W	D6,D3			; (0 to 256)
	CLR.W	AyNzF
	MOVE.W	D3,AyNzF+2
.vn:	LEA	AyFCh,A0
	MOVEQ	#0,D3			; the sum, times the span where a part is not whole
	MOVEQ	#0,D4
	MOVE.L	A2,A5
	SUB.L	A6,A6			; A6 = the whole levels, D4 = the parts
	MOVEQ	#3-1,D2
.v:	MOVE.L	FC_L(A0),D0
	TST.B	FC_LIVE(A0)
	BNE.S	.vl
	TST.L	D0
	BEQ	.vx
	MOVE.L	FC_D(A0),D3
	BRA.S	.vm
.vl:	SUBQ.W	#1,FC_K(A0)
	BCS.S	.vf
	SUB.L	D6,FC_CNT(A0)		; no flip in it
	MOVE.L	D6,D3
	AND.L	FC_OUT(A0),D3
	BRA.S	.vm
.vf:	MOVEM.L	D2/D4,-(SP)		; the time high, 0 .. span
	MOVEQ	#0,D3
	MOVE.L	FC_CNT(A0),D4
	MOVE.L	FC_OUT(A0),D5
	MOVE.L	D6,D2
.tl:	CMP.L	D2,D4
	BHI.S	.tp
	MOVE.L	D4,D1
	AND.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D4,D2
	NOT.L	D5
	MOVE.L	FC_PER(A0),D4
	BRA.S	.tl
.tp:	MOVE.L	D2,D1
	AND.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D2,D4
	MOVE.L	D4,FC_CNT(A0)
	MOVE.L	D5,FC_OUT(A0)
	SUBQ.L	#1,D4
	CMP.L	D6,D4
	BCC.S	.td
	CLR.W	FC_K(A0)
	BRA.S	.tk
.td:	DIVU.W	D6,D4
	MOVE.W	D4,FC_K(A0)
.tk:
	MOVEM.L	(SP)+,D2/D4
.vm:	TST.B	FC_NZ(A0)
	BEQ.S	.vp
	MULU.W	AyNzF+2,D3
	LSR.L	#8,D3
.vp:	TST.L	D3
	BEQ.S	.vx
	CMP.L	D3,D6
	BEQ.S	.vw
	MULU.W	D3,D0			; (a level and a time: words)
	ADD.L	D0,D4
	BRA.S	.vx
.vw:	ADD.L	D0,A6
.vx:	LEA	FC_SIZE(A0),A0
	DBF	D2,.v
	TST.L	D4
	BEQ.S	.vq
	DIVU.W	D6,D4			; (at most the three levels' sum: 3 x 8191)
.vq:	ADD.W	A6,D4
	MOVE.W	D4,(A2)+
	TST.B	AyFEn			; the envelope's step after its level (the span's start) is used
	BEQ.S	.ve
	SUBQ.W	#1,AyFKE
	BCS.S	.vs
	SUB.L	D6,AyEnCnt
	BRA.S	.ve
.vs:	BSR	AyFEnStep
	BSR	AyFEnv
	TST.B	AyEnHolding
	BEQ.S	.vk
	SF	AyFEn			; held from here on
	ST	AyFEnD
	BRA.S	.ve
.vk:	MOVE.L	AyEnCnt,D0
	SUBQ.L	#1,D0
	BSR	AyFDiv
	MOVE.W	D0,AyFKE
.ve:	SUBQ.W	#1,D7
	BEQ.S	.stend
	TST.B	AyFNz			; the noise steps in the next one too: no run
	BEQ	.run
	TST.W	AyFKN
	BEQ	.event
	BRA	.run
; ---- the stretch's end: the live tones' state back, the rest moved on
.stend:	MOVEQ	#0,D5
	MOVE.W	AyFLen,D5
	MULU.W	D6,D5			; its time
	LEA	AyFCh,A0
	MOVEQ	#3-1,D2
.z:	MOVE.L	FC_TN(A0),A1
	TST.B	FC_LIVE(A0)
	BEQ.S	.zs
	MOVE.L	FC_CNT(A0),TN_CNT(A1)
	MOVE.L	FC_OUT(A0),TN_OUT(A1)
	BRA.S	.zn
.zs:	MOVE.L	D5,D0
	SUB.L	TN_CNT(A1),D0
	BCC.S	.zf
	NEG.L	D0
	MOVE.L	D0,TN_CNT(A1)		; no flip
	BRA.S	.zn
.zf:	MOVE.L	TN_PER(A1),D1
	DIVUL.L	D1,D3:D0		; D0 = the flips after the first, D3 = what is left
	SUB.L	D3,D1
	MOVE.L	D1,TN_CNT(A1)
	BTST	#0,D0
	BNE.S	.zn
	NOT.L	TN_OUT(A1)
.zn:	LEA	FC_SIZE(A0),A0
	DBF	D2,.z
	TST.B	AyFNz
	BNE.S	.ze
	MOVE.L	D5,D0			; the noise nobody heard
	SUB.L	AyNzCnt,D0
	BCC.S	.zg
	NEG.L	D0
	MOVE.L	D0,AyNzCnt
	BRA.S	.ze
.zg:	MOVE.L	AyNzPer,D1
	DIVUL.L	D1,D3:D0
	SUB.L	D3,D1
	MOVE.L	D1,AyNzCnt
	ADDQ.L	#1,D0			; D0 = its steps
	MOVE.L	AyNzRng,D1
.j:	MOVEQ	#14,D2			; up to 14 at once: bit 0 xor bit 3 of each comes from bits
	CMP.L	D2,D0			; that are there already
	BCC.S	.j1
	MOVE.L	D0,D2
	BEQ.S	.jx
.j1:	SUB.L	D2,D0
	MOVE.L	D1,D3
	LSR.L	#3,D3
	EOR.L	D1,D3
	MOVEQ	#-1,D4
	LSL.L	D2,D4
	NOT.L	D4
	AND.L	D4,D3			; the new bits, the first the lowest
	LSR.L	D2,D1
	MOVEQ	#17,D4
	SUB.L	D2,D4
	LSL.L	D4,D3
	OR.L	D3,D1
	BRA.S	.j
.jx:	MOVE.L	D1,AyNzRng
.ze:	TST.B	AyFEn			; the envelope: heard (its state is up to date), held, or
	BNE	.zx			; moved on step by step, each at its sample as 3.0
	TST.B	AyFEnD
	BNE	.zh
	MOVE.W	AyFLen,D7
	TST.B	AyEnHolding
	BNE	.zx
	TST.B	AyEnHold
	BEQ	.zc
.zl:	TST.B	AyEnHolding
	BNE	.zx
	MOVE.L	AyEnCnt,D0
	SUBQ.L	#1,D0
	BSR	AyFDiv			; samples before the one with a step
	CMP.W	D7,D0
	BCS.S	.zy
	MOVE.W	D7,D0
	MULU.W	D6,D0
	SUB.L	D0,AyEnCnt
	BRA.S	.zx
.zy:	SUB.W	D0,D7
	MULU.W	D6,D0
	SUB.L	D0,AyEnCnt
	BSR	AyFEnStep
	SUBQ.W	#1,D7
	BNE.S	.zl
	BRA.S	.zx
.zc:	MOVE.L	D5,D0
	BSR	AyFEnRnd
	BRA.S	.zx
.zh:	SF	AyFEnD
.zx:	MOVE.W	AyN,D0
	EXT.L	D0
	CMP.L	AyCS,D0
	BHI	.seg
	MOVEM.L	(SP)+,A5-A6
	JMP	AyRenderW		; the writes left, as 3.0

; D0.L / D6 -> D0.W, at most 32767 (a long period: longer than any stretch); below 0 -> 0 (the
; envelope's count stays at 0 or less when it is held, and a new shape goes on from there).
AyFDiv:
	TST.L	D0
	BMI.S	.neg
	DIVU.W	D6,D0
	BVS.S	.big
	TST.W	D0
	BMI.S	.big
	RTS
.big:	MOVE.W	#32767,D0
	RTS
.neg:	MOVEQ	#0,D0
	RTS

; the envelope's level into the channels that use it. Uses D0-D2/A0.
AyFEnv:
	MOVEQ	#0,D0
	MOVE.B	AyEnStep,D0
	MOVE.B	AyEnAtt,D1
	EOR.B	D1,D0
	MOVE.W	(AyVolLut.L,D0.W*2),D0
	LEA	AyFCh,A0
	MOVEQ	#3-1,D2
.l:	TST.B	FC_ENV(A0)
	BEQ.S	.n
	MOVE.L	D0,FC_L(A0)
.n:	LEA	FC_SIZE(A0),A0
	DBF	D2,.l
	RTS

; the envelope goes round for ever (R13 never written, EP 0: 14 steps a sample): D0.L ticks (24.8)
; of it, every step in one DIVU. Uses D0-D3.
AyFEnRnd:
	SUB.L	AyEnCnt,D0
	BGE.S	.d
	NEG.L	D0
	MOVE.L	D0,AyEnCnt		; no step
	RTS
.d:	MOVE.L	AyEnPer,D1
	DIVUL.L	D1,D3:D0
	SUB.L	D3,D1
	MOVE.L	D1,AyEnCnt
	ADDQ.L	#1,D0			; the steps
	MOVEQ	#0,D1
	MOVE.B	AyEnStep,D1
	SUB.L	D0,D1
	MOVEQ	#15,D2
	MOVE.L	D2,D3
	SUB.L	D1,D3			; bit 4: an odd number of times round
	AND.L	D2,D1
	MOVE.B	D1,AyEnStep
	TST.B	AyEnAlt
	BEQ.S	.r
	BTST	#4,D3
	BEQ.S	.r
	EOR.B	D2,AyEnAtt
.r:	RTS

; the envelope over one span with a step in it (AyRender's). Uses D0.
AyFEnStep:
	TST.B	AyEnHold
	BNE.S	.lp
	CMP.L	AyEnPer,D6		; more than one step: at once
	BLS.S	.lp
	MOVEM.L	D1-D3,-(SP)
	MOVE.L	D6,D0
	BSR.S	AyFEnRnd
	MOVEM.L	(SP)+,D1-D3
	RTS
.lp:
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
	RTS

; ---- AmgSgmPaula's mix loop: the AY's samples (A0) and the SN76489's noise, high-passed, to
; bytes (A1). D7 = samples - 1, D6 = the span. 3.0 works the noise out sample by sample
; (AmgSgmNz: a MULU.L and a DIVU.L each). Its register shifts only every few samples, and when it is
; silent only its state has to be right at the end.
AmgSgmMixF:
	MOVE.L	AmgSgmDc,A3		; the high-pass's state
	SUB.L	A2,A2			; A2 = the noise's value while it does not shift
	MOVE.L	#$7FFFFFFF,D5		; D5 = its count
	TST.L	AmgSgmNzL
	BEQ	.quiet
	MOVE.L	AmgSgmNzK,D5
	BTST	#0,AmgSgmNzR+1
	BEQ.S	.mx
	MOVE.L	AmgSgmNzL,A2
.mx:	MOVE.L	A2,D3
	CMP.L	D6,D5
	BLS.S	.sh
	SUB.L	D6,D5
.m1:	MOVEQ	#0,D0
	MOVE.W	(A0)+,D0
	ADD.L	D3,D0
	MOVE.L	A3,D1			; (AmgSgmHp)
	ASR.L	#8,D1
	SUB.L	D1,D0
	ADD.L	D0,A3
	ASR.L	#6,D0
	CMP.L	#127,D0
	BLE.S	.c1
	MOVEQ	#127,D0
.c1:	CMP.L	#-128,D0
	BGE.S	.c2
	MOVEQ	#-128,D0
.c2:	MOVE.B	D0,(A1)+
	DBF	D7,.mx
	TST.L	AmgSgmNzL
	BEQ.S	.x
	MOVE.L	D5,AmgSgmNzK
.x:	MOVE.L	A3,AmgSgmDc
	JMP	AmgSgmMixE
.sh:	MOVE.L	D5,AmgSgmNzK		; it shifts in this sample: as 3.0
	JSR	AmgSgmNz		; D3 (uses D1-D5)
	MOVE.L	AmgSgmNzK,D5
	SUB.L	A2,A2
	BTST	#0,AmgSgmNzR+1
	BEQ.S	.m1
	MOVE.L	AmgSgmNzL,A2
	BRA.S	.m1
; silent: the whole block's shifts now, 14 at a time (each new bit is bit 0, white: xor bit 1, of
; the bits there already)
.quiet:	MOVE.L	D7,D0
	ADDQ.W	#1,D0
	MULU.W	D6,D0
	MOVE.L	AmgSgmNzK,D1
	SUB.L	D1,D0
	BCC.S	.q1
	NEG.L	D0
	MOVE.L	D0,AmgSgmNzK
	BRA	.mx
.q1:	MOVE.L	AmgSgmNzP,D1
	DIVUL.L	D1,D3:D0
	SUB.L	D3,D1
	MOVE.L	D1,AmgSgmNzK
	ADDQ.L	#1,D0			; the shifts
	MOVEQ	#0,D1
	MOVE.W	AmgSgmNzR,D1
.q:	MOVEQ	#14,D2
	CMP.L	D2,D0
	BCC.S	.q2
	MOVE.L	D0,D2
	BEQ.S	.qx
.q2:	SUB.L	D2,D0
	MOVE.L	D1,D3
	BTST	#2,AmgSgmNzC
	BEQ.S	.qp
	LSR.L	#1,D3
	EOR.L	D1,D3
.qp:	MOVEQ	#-1,D4
	LSL.L	D2,D4
	NOT.L	D4
	AND.L	D4,D3
	LSR.L	D2,D1
	MOVEQ	#15,D4
	SUB.L	D2,D4
	LSL.L	D4,D3
	OR.L	D3,D1
	BRA.S	.q
.qx:	MOVE.W	D1,AmgSgmNzR
	BRA	.mx

; how many bits are set in a byte
AyFPop:
BITC	SET	0
	REPT	256
	DC.B	(BITC&1)+((BITC>>1)&1)+((BITC>>2)&1)+((BITC>>3)&1)+((BITC>>4)&1)+((BITC>>5)&1)+((BITC>>6)&1)+((BITC>>7)&1)
BITC	SET	BITC+1
	ENDR

	SECTION	AmgAyFastBss,BSS
AyFCh:		DS.B	3*FC_SIZE
AyFLen:		DS.W	1		; the stretch's samples
AyFKN:		DS.W	1		; samples before the noise's next step,
AyFKE:		DS.W	1		; and the envelope's
AyFNz:		DS.B	1		; the noise is heard
AyFEn:		DS.B	1		; the envelope is heard and runs
AyFEnD:		DS.B	1		; it stopped (held) in this stretch
	CNOP	0,4
