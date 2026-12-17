; AmgAhiChip.asm: stage 2 of the RTG AHI program's sound (AMG_AHICHIP, with AMG_AHI): the SN76489
; itself, modelled as Mesen 2 models it (Core/SMS/SmsPsg.cpp), in place of stage 1's copy of the
; Paula program. INCLUDEd at the end of AmgAhi.asm; own sections.
;
; The chip: a step every 16 Z80 cycles (the console's clock / 16). Each tone flips its output
; (0 / 1) every N steps (N = 0 counts as 1); the noise's timer runs at 16, 32 or 64 steps or tone
; 2's N (control bits 1-0 = 3), and its 16-bit shift register shifts every second time the timer
; runs out: white noise feeds back bits 0 and 3, periodic noise bit 0 only; a write to the noise
; control sets the register to $8000; the output is bit 0. Each channel is its output x the
; chip's volume (2 dB steps, Mesen's table, 15 = off). Game Gear stereo: port $06, bit n = channel
; n on the right, bit n+4 on the left; the Master System plays every channel on both sides.
;
; Timing: every write to the chip's ports during a frame goes into a log with its line (the port
; handlers are swapped in for the visit, see AhiChipPorts; they log and then run the Paula
; program's own handler, so PSG_Tab stays right for the fallback). At TocaPSG the frame's N output
; samples are made from the frame's chip time (lines x cycles a line / 16 steps), the writes
; applied at their place in it (line -> sample). If the log fills up, the rest of the frame's
; writes take effect at the frame's end (from PSG_Tab).
;
; Output: each sample is the box average of each channel over the sample's span (band-limited to
; first order), then Mesen's output filter, a one-pole high-pass of the same time constant as
; blip_buf's (bass shift 9 at 96 kHz: y -= y / 256 a sample at 48 kHz, about 30 Hz). Mesen's
; 16-bit scale: four channels at full volume are 32764, so nothing clips and there is no gain.
;
; Z80 path rule: AhiPsgOut and AhiPanOut are called by Juan's core (JSR, A7 = Restas); they use
; no stack and keep every register but the flags.

CH_CNT	=0		; l steps to the next flip, 24.8
CH_PER	=4		; l the period, 24.8 (taken when the flip comes, as the chip's timer)
CH_OUT	=8		; l the output: 0 or -1 (a mask)
CH_VOL	=12		; l the output's level (AhiVolLut)
CH_N	=16		; w the tone's 10-bit N
CH_LV	=18		; b the 4-bit volume
CH_SIZE	=20

AHI_LOGN	=2048	; log entries a frame (4 bytes: line .w, byte, 0 = PSG / 1 = Game Gear stereo)

	SECTION	AmgAhiChipCode,CODE

; ---- Main's Z80A at Power ON (not Continue or Load Frozen), for JSR AmgPortMirror, the task's
; stack: Game Gear stereo as the console's reset sets it ($FF: every channel both sides).
AhiChipPower:
	ST	AhiPan
	JMP	AmgPortMirror

; ---- AhiStart (the visit's first sound frame, frozen): the chip from PSG_Tab, the log, the ports.
; Uses D0-D3/A0-A1.
AhiChipInit:
	LEA	AhiCh,A0
	MOVEQ	#4-1,D3
.v:	CLR.L	CH_OUT(A0)
	LEA	CH_SIZE(A0),A0
	DBF	D3,.v
	MOVE.W	#$8000,AhiNzLfsr
	SF	AhiNzPh
	BSR	AhiChipSync
	LEA	AhiCh,A0
	MOVEQ	#4-1,D3
.c:	MOVE.L	CH_PER(A0),CH_CNT(A0)
	LEA	CH_SIZE(A0),A0
	DBF	D3,.c
	MOVE.B	AmgPsgLatch,AhiLatch
	MOVE.B	#$FF,AhiPanNow
	TST.B	Regs+Consola
	BEQ.S	.sms
	MOVE.B	AhiPan,AhiPanNow
.sms:	MOVE.L	#AhiLog,AhiLogP
	SF	AhiLogFull
	MOVE.W	Regs+CurLine,AhiLine0
	BRA	AhiChipPorts

; the tones' N and volumes and the noise control from PSG_Tab (the shift register left as it is).
; Uses D0-D3/A0-A1.
AhiChipSync:
	LEA	AhiCh,A0
	LEA	PSG_Tab,A1
	MOVEQ	#3-1,D3
.t:	MOVE.W	(A1),D2
	AND.W	#$3FF,D2
	MOVE.W	D2,CH_N(A0)
	BSR	AhiPerOf
	MOVE.L	D2,CH_PER(A0)
	MOVEQ	#$0F,D0
	AND.B	2(A1),D0
	BSR	AhiVolSet
	ADDQ.L	#4,A1
	LEA	CH_SIZE(A0),A0
	DBF	D3,.t
	MOVEQ	#$0F,D0			; the noise: A1 = PSG_Tab+12
	AND.B	2(A1),D0
	BSR	AhiVolSet
	MOVEQ	#7,D0
	AND.B	(A1),D0
	MOVE.B	D0,AhiNzCtl
	BSR	AhiNzTapSet
	BRA	AhiNzRate

; D2.w = N -> D2.l = the period, 24.8 (N = 0 as 1). Keeps the rest.
AhiPerOf:
	AND.L	#$3FF,D2
	BNE.S	.n
	MOVEQ	#1,D2
.n:	LSL.L	#8,D2
	RTS

; A0 = the channel, D0 = the 4-bit volume. Uses D0.
AhiVolSet:
	MOVE.B	D0,CH_LV(A0)
	AND.W	#$0F,D0
	MOVE.W	(AhiVolLut,PC,D0.W*2),D0
	AND.L	#$FFFF,D0
	MOVE.L	D0,CH_VOL(A0)
	RTS

; the white / periodic feedback from AhiNzCtl. Uses D0.
AhiNzTapSet:
	MOVEQ	#0,D0
	BTST	#2,AhiNzCtl
	BEQ.S	.p
	MOVEQ	#1,D0
.p:	MOVE.W	D0,AhiNzTap
	RTS

; the noise timer's period from AhiNzCtl and tone 2. Uses D0/D2.
AhiNzRate:
	MOVEQ	#3,D0
	AND.B	AhiNzCtl,D0
	CMP.B	#3,D0
	BEQ.S	.t2
	MOVEQ	#$10,D2
	LSL.L	D0,D2
	LSL.L	#8,D2
	BRA.S	.s
.t2:	MOVE.L	AhiCh+2*CH_SIZE+CH_PER,D2
.s:	MOVE.L	D2,AhiCh+3*CH_SIZE+CH_PER
	RTS

; ---- the port handlers in for the visit: every OUT7F (the PSG, $40-$7F) becomes AhiPsgOut; on
; the Game Gear port $06 becomes AhiPanOut. Uses D0/A0.
AhiChipPorts:
	LEA	Outs,A0
	MOVE.W	#256-1,D0
.p:	CMP.L	#OUT7F,(A0)
	BNE.S	.n
	MOVE.L	#AhiPsgOut,(A0)
.n:	ADDQ.L	#4,A0
	DBF	D0,.p
	TST.B	Regs+Consola
	BEQ.S	.x
	TST.B	AhiPanOn
	BNE.S	.x
	MOVE.L	Outs+(6*4),AhiOut6
	MOVE.L	#AhiPanOut,Outs+(6*4)
	ST	AhiPanOn
.x:	RTS

; ---- AhiLeave and the fallback: the ports as they were. Uses D0/A0.
AhiChipOff:
	LEA	Outs,A0
	MOVE.W	#256-1,D0
.p:	CMP.L	#AhiPsgOut,(A0)
	BNE.S	.n
	MOVE.L	#OUT7F,(A0)
.n:	ADDQ.L	#4,A0
	DBF	D0,.p
	TST.B	AhiPanOn
	BEQ.S	.x
	MOVE.L	AhiOut6,Outs+(6*4)
	SF	AhiPanOn
.x:	RTS

; ---- Z80 path (Juan's JSR, A7 = Restas, A3 = Regs, D1 = the byte): no stack, registers kept.
AhiPsgOut:
	MOVE.L	A0,AhiLogA0
	MOVE.L	AhiLogP,A0
	CMP.L	#AhiLogEnd,A0
	BCC.S	.f
	MOVE.W	CurLine(A3),(A0)+
	MOVE.B	D1,(A0)+
	SF	(A0)+
	MOVE.L	A0,AhiLogP
	MOVE.L	AhiLogA0,A0
	JMP	AmgPsgOut		; PSG_Tab as ever (the Paula fallback, frozen states)
.f:	ST	AhiLogFull
	MOVE.L	AhiLogA0,A0
	JMP	AmgPsgOut

AhiPanOut:
	MOVE.B	D1,AhiPan
	MOVE.L	A0,AhiLogA0
	MOVE.L	AhiLogP,A0
	CMP.L	#AhiLogEnd,A0
	BCC.S	.f
	MOVE.W	CurLine(A3),(A0)+
	MOVE.B	D1,(A0)+
	MOVE.B	#1,(A0)+
	MOVE.L	A0,AhiLogP
	MOVE.L	AhiLogA0,A0
	JMP	([AhiOut6])
.f:	ST	AhiLogFull
	MOVE.L	AhiLogA0,A0
	JMP	([AhiOut6])

; ---- a byte to the chip (Mesen's SmsPsg::Write), D1 = the byte. Uses D0/D2/A1.
AhiPsgByte:
	TST.B	D1
	BPL.S	.d
	MOVE.B	D1,D0
	LSR.B	#4,D0
	AND.B	#7,D0
	MOVE.B	D0,AhiLatch
.d:	MOVEQ	#0,D0
	MOVE.B	AhiLatch,D0
	MOVE.L	D0,D2
	LSR.W	#1,D2
	MULU.W	#CH_SIZE,D2
	LEA	AhiCh,A1
	ADD.L	D2,A1
	BTST	#0,D0
	BNE.S	.vol
	CMP.B	#6,D0
	BEQ.S	.nzc
	MOVE.W	CH_N(A1),D2		; a tone's N
	TST.B	D1
	BPL.S	.hi
	AND.W	#$3F0,D2
	MOVEQ	#$0F,D0
	AND.B	D1,D0
	OR.W	D0,D2
	BRA.S	.setn
.hi:	AND.W	#$00F,D2
	MOVEQ	#$3F,D0
	AND.B	D1,D0
	LSL.W	#4,D0
	OR.W	D0,D2
.setn:	MOVE.W	D2,CH_N(A1)
	BSR	AhiPerOf
	MOVE.L	D2,CH_PER(A1)
	CMP.L	#AhiCh+2*CH_SIZE,A1
	BNE.S	.x
	MOVEQ	#3,D0			; tone 2 clocks the noise at rate 3
	AND.B	AhiNzCtl,D0
	CMP.B	#3,D0
	BNE.S	.x
	MOVE.L	D2,AhiCh+3*CH_SIZE+CH_PER
.x:	RTS
.vol:	MOVE.L	A0,-(SP)
	MOVE.L	A1,A0
	MOVEQ	#$0F,D0
	AND.B	D1,D0
	BSR	AhiVolSet
	MOVE.L	(SP)+,A0
	RTS
.nzc:	MOVEQ	#7,D0
	AND.B	D1,D0
	MOVE.B	D0,AhiNzCtl
	MOVE.W	#$8000,AhiNzLfsr	; the chip restarts its shift register
	BSR	AhiNzTapSet
	BRA	AhiNzRate

; ---- the log entry at A4 applied, A4 to the next, AhiNIdx = its sample (or none). Uses D0-D2/A1.
AhiChipWrite:
	MOVE.B	2(A4),D1
	TST.B	3(A4)
	BNE.S	.pan
	BSR	AhiPsgByte
	BRA.S	.adv
.pan:	MOVE.B	D1,AhiPanNow
.adv:	ADDQ.L	#4,A4
; AhiNIdx for the entry at A4: (line - AhiLine0) mod lines, x N / lines
AhiChipIdx:
	CMP.L	AhiLogE,A4
	BCS.S	.e
	MOVE.L	#$7FFFFFFF,AhiNIdx
	RTS
.e:	MOVE.W	(A4),D0
	SUB.W	AhiLine0,D0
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
.m:	MULU.W	AhiN,D0
	DIVU.W	D1,D0
	AND.L	#$FFFF,D0
	MOVE.L	D0,AhiNIdx
	RTS

; ---- the noise's shift register, one step (the timer's every second flip) -> D5 the output mask.
; Uses D1/D4.
AHINZ	MACRO
	BCHG	#0,AhiNzPh
	BNE.S	.k\@			; the timer's second flip: no shift
	MOVE.W	AhiNzLfsr,D1
	MOVE.W	D1,D4
	LSR.W	#3,D4
	AND.W	AhiNzTap,D4
	EOR.W	D1,D4			; bit 0: the new bit
	LSR.W	#1,D1
	ROR.W	#1,D4
	AND.W	#$8000,D4
	OR.W	D4,D1
	MOVE.W	D1,AhiNzLfsr
	MOVEQ	#0,D5
	BTST	#0,D1
	BEQ.S	.k\@
	MOVEQ	#-1,D5
.k\@:
	ENDM

	IFD	AMG_COLECO
; 3.0: the TI chip's noise (the ColecoVision's): 15 bits, bit 0 xor bit 1 (white) in at bit 14.
; AhiNzLfsr holds it one bit up (bits 15-1), so that it starts at $8000 as Sega's does and
; AhiChipInit and AhiPsgByte stay as they are.
AHINZT	MACRO
	BCHG	#0,AhiNzPh
	BNE.S	.k\@			; the timer's second flip: no shift
	MOVE.W	AhiNzLfsr,D1
	LSR.W	#1,D1			; the register itself
	MOVE.W	D1,D4
	LSR.W	#1,D4
	AND.W	AhiNzTap,D4
	EOR.W	D1,D4			; bit 0: the new bit
	LSR.W	#1,D1
	ROR.W	#2,D4
	AND.W	#$4000,D4
	OR.W	D4,D1
	MOVEQ	#0,D5
	BTST	#0,D1
	BEQ.S	.s\@
	MOVEQ	#-1,D5
.s\@:	ADD.W	D1,D1
	MOVE.W	D1,AhiNzLfsr
.k\@:
	ENDM
	ENDC

; ---- one channel's box sum over the span, x its level -> D3. A0 = the channel, D6 = the span.
; Uses D1-D5. NOISE: the shift register steps every second flip of the timer. A channel at volume
; 15 (off) still runs its timer (and the noise its shift register), as the chip does, so it comes
; back on at the chip's own phase; only its sum and the multiply are left out (D3 = 0). A silent
; tone takes its flips in one go (the span less the count, over the period: one DIVUL when it
; flips at all); a silent noise channel runs the loop without the sums.
AHICH	MACRO
	MOVEQ	#0,D3
	TST.L	CH_VOL(A0)
	BEQ	.q\@			; silent: the timing only
	MOVE.L	CH_CNT(A0),D4
	MOVE.L	CH_OUT(A0),D5
	MOVE.L	D6,D2
.l\@:	CMP.L	D2,D4
	BHI.S	.p\@			; no flip in what is left of the span
	MOVE.L	D4,D1
	AND.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D4,D2
	IFC	"\1","NOISE"
	IFC	"\2","T"
	AHINZT
	ELSE
	AHINZ
	ENDC
	ELSE
	NOT.L	D5
	ENDC
	MOVE.L	CH_PER(A0),D4
	BRA.S	.l\@
.p\@:	MOVE.L	D2,D1
	AND.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D2,D4
	MOVE.L	D4,CH_CNT(A0)
	MOVE.L	D5,CH_OUT(A0)
	MULU.L	CH_VOL(A0),D3
	BRA	.z\@
	IFC	"\1","NOISE"
.q\@:	MOVE.L	CH_CNT(A0),D4
	MOVE.L	CH_OUT(A0),D5
	MOVE.L	D6,D2
.m\@:	CMP.L	D2,D4
	BHI.S	.n\@
	SUB.L	D4,D2
	IFC	"\2","T"
	AHINZT
	ELSE
	AHINZ
	ENDC
	MOVE.L	CH_PER(A0),D4
	BRA.S	.m\@
.n\@:	SUB.L	D2,D4
	MOVE.L	D4,CH_CNT(A0)
	MOVE.L	D5,CH_OUT(A0)
	ELSE
.q\@:	MOVE.L	CH_CNT(A0),D4
	SUB.L	D6,D4			; the count less the span
	BHI.S	.n\@			; no flip in the span
	NEG.L	D4			; r: the span left after the first flip
	MOVE.L	CH_PER(A0),D1
	DIVUL.L	D1,D2:D4		; D4 = the flips after the first, D2 = what is left of r
	BTST	#0,D4
	BNE.S	.e\@			; an even number of flips in all: the output as it was
	NOT.L	CH_OUT(A0)
.e\@:	SUB.L	D2,D1
	MOVE.L	D1,D4			; the period less what is left
.n\@:	MOVE.L	D4,CH_CNT(A0)
	ENDC
.z\@:
	ENDM

; the high-pass (Mesen's blip_buf): D0 = in -> out, clamped; \1 = the state (256 x the mean).
; Uses D1-D2.
AHIHP	MACRO
	MOVE.L	\1,D1
	MOVE.L	D1,D2
	ASR.L	#8,D2
	SUB.L	D2,D0
	ADD.L	D0,D1
	MOVE.L	D1,\1
	CMP.L	#32767,D0
	BLE.S	.a\@
	MOVE.L	#32767,D0
.a\@:	CMP.L	#-32768,D0
	BGE.S	.b\@
	MOVE.L	#-32768,D0
.b\@:
	ENDM

; ---- AhiN samples into AhiBuf from the frame's log. Uses D0-D7/A0-A5.
	IFD	AMG_COLECO
; the render as a macro, for 3.0's copy with the TI chip's noise (AmgColeco.asm's last hunk):
; \1 the noise (S: Sega's; T: the TI chip's; not empty: vasm 2.0f loops on an empty first
; argument passed on to AHICH), \2 the call (BSR here, JSR from there)
AHIRENDER	MACRO
	MOVEQ	#0,D7
	MOVE.W	AhiN,D7
	BEQ	.end
	IFD	AMG_SOUNDMENU
	MOVE.L	AhiSpanFix,D6		; the AGA display: the chip's own clock a sample (AmgSndMenu.asm),
	BNE.S	.fix			; as the Amiga's frame is not the console's
	ENDC
	TST.B	AmgFrmAuto		; the frame's Z80 cycles
	BEQ.S	.typ
	MOVE.W	AmgFrmN,D0
	MULU.W	AmgHPer,D0
	BRA.S	.cy
.typ:	MOVE.L	#255*HPeriod,D0		; a typed V.Lines: line 255 lasts VLines
	MOVEQ	#0,D1
	MOVE.W	Regs+VLines,D1
	ADD.L	D1,D0
.cy:	LSL.L	#4,D0			; / 16 steps, x 256
	DIVU.L	D7,D0
	MOVE.L	D0,D6			; the span, 24.8 steps
	IFD	AMG_SOUNDMENU
.fix:
	ENDC
	MOVE.L	AhiLogP,AhiLogE
	LEA	AhiLog,A4
	\2	AhiChipIdx
	LEA	AhiBuf,A3
	CLR.L	AhiCS
	SUBQ.W	#1,D7
.s:	MOVE.L	AhiCS,D0
	CMP.L	AhiNIdx,D0
	BCS.S	.r
	\2	AhiChipWrite
	BRA.S	.s
.r:	LEA	AhiCh+3*CH_SIZE,A0
	AHICH	NOISE,\1
	MOVEQ	#0,D0			; left
	SUB.L	A5,A5			; right
	SWAP	D7			; the pan in D7's high word (the count in the low)
	MOVE.B	AhiPanNow,D7
	SWAP	D7
	BTST	#16+3,D7
	BEQ.S	.n1
	ADD.L	D3,A5
.n1:	BTST	#16+7,D7
	BEQ.S	.n2
	ADD.L	D3,D0
.n2:	LEA	AhiCh,A0
	AHICH	TONE
	BTST	#16+0,D7
	BEQ.S	.a1
	ADD.L	D3,A5
.a1:	BTST	#16+4,D7
	BEQ.S	.a2
	ADD.L	D3,D0
.a2:	LEA	CH_SIZE(A0),A0
	AHICH	TONE
	BTST	#16+1,D7
	BEQ.S	.b1
	ADD.L	D3,A5
.b1:	BTST	#16+5,D7
	BEQ.S	.b2
	ADD.L	D3,D0
.b2:	LEA	CH_SIZE(A0),A0
	AHICH	TONE
	BTST	#16+2,D7
	BEQ.S	.c1
	ADD.L	D3,A5
.c1:	BTST	#16+6,D7
	BEQ.S	.c2
	ADD.L	D3,D0
.c2:	DIVS.L	D6,D0
	AHIHP	AhiDcL
	MOVE.W	D0,(A3)+
	MOVE.L	A5,D0
	DIVS.L	D6,D0
	AHIHP	AhiDcR
	MOVE.W	D0,(A3)+
	ADDQ.L	#1,AhiCS
	DBF	D7,.s
.w:	CMP.L	AhiLogE,A4		; writes left (a line at the frame's very end)
	BCC.S	.lf
	\2	AhiChipWrite
	BRA.S	.w
.lf:	TST.B	AhiLogFull
	BEQ.S	.end
	\2	AhiChipSync		; the log ran out: the frame's last writes from PSG_Tab
	MOVE.B	AmgPsgLatch,AhiLatch
	TST.B	Regs+Consola
	BEQ.S	.end
	MOVE.B	AhiPan,AhiPanNow
.end:	MOVE.L	#AhiLog,AhiLogP
	SF	AhiLogFull
	MOVE.W	Regs+CurLine,AhiLine0
	RTS
	ENDM
	ENDC

AhiChipRender:
	IFD	AMG_COLECO
	AHIRENDER	S,BSR
	ELSE
	MOVEQ	#0,D7
	MOVE.W	AhiN,D7
	BEQ	.end
	IFD	AMG_SOUNDMENU
	MOVE.L	AhiSpanFix,D6		; the AGA display: the chip's own clock a sample (AmgSndMenu.asm),
	BNE.S	.fix			; as the Amiga's frame is not the console's
	ENDC
	TST.B	AmgFrmAuto		; the frame's Z80 cycles
	BEQ.S	.typ
	MOVE.W	AmgFrmN,D0
	MULU.W	AmgHPer,D0
	BRA.S	.cy
.typ:	MOVE.L	#255*HPeriod,D0		; a typed V.Lines: line 255 lasts VLines
	MOVEQ	#0,D1
	MOVE.W	Regs+VLines,D1
	ADD.L	D1,D0
.cy:	LSL.L	#4,D0			; / 16 steps, x 256
	DIVU.L	D7,D0
	MOVE.L	D0,D6			; the span, 24.8 steps
	IFD	AMG_SOUNDMENU
.fix:
	ENDC
	MOVE.L	AhiLogP,AhiLogE
	LEA	AhiLog,A4
	BSR	AhiChipIdx
	LEA	AhiBuf,A3
	CLR.L	AhiCS
	SUBQ.W	#1,D7
.s:	MOVE.L	AhiCS,D0
	CMP.L	AhiNIdx,D0
	BCS.S	.r
	BSR	AhiChipWrite
	BRA.S	.s
.r:	LEA	AhiCh+3*CH_SIZE,A0
	AHICH	NOISE
	MOVEQ	#0,D0			; left
	SUB.L	A5,A5			; right
	SWAP	D7			; the pan in D7's high word (the count in the low)
	MOVE.B	AhiPanNow,D7
	SWAP	D7
	BTST	#16+3,D7
	BEQ.S	.n1
	ADD.L	D3,A5
.n1:	BTST	#16+7,D7
	BEQ.S	.n2
	ADD.L	D3,D0
.n2:	LEA	AhiCh,A0
	AHICH	TONE
	BTST	#16+0,D7
	BEQ.S	.a1
	ADD.L	D3,A5
.a1:	BTST	#16+4,D7
	BEQ.S	.a2
	ADD.L	D3,D0
.a2:	LEA	CH_SIZE(A0),A0
	AHICH	TONE
	BTST	#16+1,D7
	BEQ.S	.b1
	ADD.L	D3,A5
.b1:	BTST	#16+5,D7
	BEQ.S	.b2
	ADD.L	D3,D0
.b2:	LEA	CH_SIZE(A0),A0
	AHICH	TONE
	BTST	#16+2,D7
	BEQ.S	.c1
	ADD.L	D3,A5
.c1:	BTST	#16+6,D7
	BEQ.S	.c2
	ADD.L	D3,D0
.c2:	DIVS.L	D6,D0
	AHIHP	AhiDcL
	MOVE.W	D0,(A3)+
	MOVE.L	A5,D0
	DIVS.L	D6,D0
	AHIHP	AhiDcR
	MOVE.W	D0,(A3)+
	ADDQ.L	#1,AhiCS
	DBF	D7,.s
.w:	CMP.L	AhiLogE,A4		; writes left (a line at the frame's very end)
	BCC.S	.lf
	BSR	AhiChipWrite
	BRA.S	.w
.lf:	TST.B	AhiLogFull
	BEQ.S	.end
	BSR	AhiChipSync		; the log ran out: the frame's last writes from PSG_Tab
	MOVE.B	AmgPsgLatch,AhiLatch
	TST.B	Regs+Consola
	BEQ.S	.end
	MOVE.B	AhiPan,AhiPanNow
.end:	MOVE.L	#AhiLog,AhiLogP
	SF	AhiLogFull
	MOVE.W	Regs+CurLine,AhiLine0
	RTS
	ENDC

; Mesen's volume table (SmsPsg.h): 2 dB steps, 15 = off
AhiVolLut:	DC.W	8191,6507,5168,4105,3261,2590,2058,1642,1298,1031,819,651,517,410,326,0

	SECTION	AmgAhiChipData,DATA
AhiPan:		DC.B	$FF		; Game Gear stereo, the latest (kept from visit to visit)
AhiPanOn:	DC.B	0		; port $06 is ours
	CNOP	0,4

	SECTION	AmgAhiChipBss,BSS
AhiCh:		DS.B	4*CH_SIZE
AhiLogP:	DS.L	1
AhiLogE:	DS.L	1
AhiLogA0:	DS.L	1
AhiNIdx:	DS.L	1
AhiCS:		DS.L	1
AhiOut6:	DS.L	1
AhiDcL:		DS.L	1
AhiDcR:		DS.L	1
AhiNzLfsr:	DS.W	1
AhiNzTap:	DS.W	1
AhiLine0:	DS.W	1
AhiNzCtl:	DS.B	1
AhiNzPh:	DS.B	1
AhiLatch:	DS.B	1
AhiPanNow:	DS.B	1
AhiLogFull:	DS.B	1
		DS.B	1
AhiLog:		DS.L	AHI_LOGN
AhiLogEnd:
