; AmgOutEnd.asm: AMG_OUTEND (after 3.2): the line a write to register 8 (horizontal scroll) belongs to.
;
; The Z80 writes a port in the last cycles of its OUT: 11 cycles after the start of OUT (n),A, 12 of
; OUT (C),r, 16 of OUTI and OUTD. AMG's handlers write first and count afterwards, so an OUT that goes
; over the end of a line changed the scroll a line early. The console takes a line's scroll
; AMGOE_LATCH Z80 cycles before the line starts (tools/unit_outend.py): a write that ends later than
; that shows from the line after. Gunstar Heroes' stage select waits for a line and writes right at its
; start: the last line of a room took the next strip's scroll in some frames (docs/ioend.md).
;
; AGA: VDP8's log (the line it shows from in D1). RTG: AmgRtgHsl.asm's kept value, for two lines
; instead of one: a write in line L can belong to L+1, after another one in L.
; Not covered: the last line of a frame (line 0 takes register 8 as it is), register 9 (once a frame on
; the console), the colours and registers 1, 5 and 6, which stay as in 3.2.
;
; VDPRuts convention: D1.L = the register, D2's low byte the value (swapped back by the routine),
; D1 and A4 free, A3 = Regs, no stack. A5 behind the OUT: -2(A5) is $D3 for OUT (n),A, else $ED.

	SECTION	AmgOutEndCode,CODE

AMGOE_LATCH = 2

; D1.W = the line the write belongs to: CurLine, or the next one
AmgOeLine	MACRO
	MOVE.W	(A3),D1
	CMP.W	#16+AMGOE_LATCH,D1
	BGT.S	\@n
	TST.W	D1			; (after EI: AmgIrqFrc's $4000)
	BMI.S	\@n
	CMP.W	#11+AMGOE_LATCH,D1
	BLE.S	\@l
	CMP.B	#$ED,-2(A5)
	BNE.S	\@n
	CMP.W	#12+AMGOE_LATCH,D1
	BLE.S	\@l
	CMP.B	#$A0,-1(A5)		; OUTI, OUTD, OTIR, OTDR
	BCS.S	\@n
\@l:	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	BRA.S	\@x
\@n:	MOVE.W	CurLine(A3),D1
\@x:
	ENDM

	IFND	AMG_RTG
	CNOP	0,4
AmgOeR8:
	AmgOeLine
	ADDQ.W	#1,D1
	JMP	VDP8+6			; (its MOVE.W CurLine(A3),D1 and ADDQ.W #1,D1 done here)
	ELSE

AmgOeKeep	MACRO
	AmgOeLine
	CMP.W	AmgOeB,D1
	BEQ.S	\@s
	MOVE.L	AmgOeB,AmgOeA		; the line's first write: the value from before it, kept
	MOVE.W	D1,AmgOeB
	MOVE.B	AmgRtgHCur,AmgOeB+2
\@s:	MOVE.B	D2,AmgRtgHCur
	ENDM

	CNOP	0,4
AmgOeR8:
	AmgOeKeep
	JMP	VDP8
	CNOP	0,4
AmgOeR8x:
	AmgOeKeep
	SWAP	D2			; VDPx
	RTS

; ---- AmgRtgBg: D6.L = the horizontal scroll of line D7 (A6 = VDPRegs), for AmgRtgHGet
AmgOeGet:
	MOVEQ	#0,D6
	CMP.W	AmgOeA,D7
	BLE.S	.a
	CMP.W	AmgOeB,D7
	BLE.S	.b
	MOVE.B	8(A6),D6
	RTS
.a:	MOVE.B	AmgOeA+2,D6
	RTS
.b:	MOVE.B	AmgOeB+2,D6
	RTS

; ---- the frame's start: no line kept, then AmgRtgHFr
AmgOeFr:
	MOVE.L	#$FFFF0000,AmgOeA
	MOVE.L	#$FFFF0000,AmgOeB
	JMP	AmgRtgHFr

	CNOP	0,4
AmgOeA:	DC.L	$FFFF0000		; the last but one line written to: line, value before it
AmgOeB:	DC.L	$FFFF0000		; the last one
	ENDC
