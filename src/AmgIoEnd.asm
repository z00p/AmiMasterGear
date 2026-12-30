; AmgIoEnd.asm: AMG_IOEND (after 3.2): when a port is read, and how HALT ends (docs/ioend.md).
;
; The Z80 reads a port in the last cycles of its IN: 11 cycles after the start of IN A,(n), 12 of
; IN r,(C). AMG's handlers read first and count afterwards, so an IN that goes over the end of a
; line still saw the old line. Here the V counter (IN7E) and the VDP's status (INBF) are those at the
; instruction's end: the next line's when it ends there. A status read takes a flag that comes in that
; moment with it, as on the console: the flag is not set again when the line starts (InterVer;
; the line counter is set past it), so its interrupt does not come. (ColecoVision: /NMI had its
; edge, so the NMI comes.)
;
; HALT: the Z80 waits in steps of 4 cycles. v0.8 ended the line at once, up to 4 cycles early. (In
; Main; after EI with a flag held the count is AmgIrqFrcH's own.)
;
; At entry (Juan's port JSR): A7 on a Restas entry (no stack), D1 and A4 free, D1's upper word 0;
; A5 behind the IN: -2(A5) is $DB for IN A,(n), $ED for the others.

	SECTION	AmgIoEndCode,CODE

; does the IN end in the next line? \1: no. D1 used
AmgIeLate	MACRO
	MOVE.W	(A3),D1
	CMP.W	#11,D1
	BGT.S	\1
	TST.W	D1			; (after EI: AmgIrqFrc's $4000)
	BMI.S	\1
	CMP.W	#11,D1
	BNE.S	\@l
	CMP.B	#$ED,-2(A5)		; 12 cycles
	BNE.S	\1
\@l:
	ENDM

	CNOP	0,4
AmgIeIN7E:
	AmgIeLate	AmgIeVn
	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	CMP.W	AmgFrmN,D1
	BCS.S	AmgIeVv
	MOVEQ	#0,D1
	BRA.S	AmgIeVv
AmgIeVn:
	MOVE.W	CurLine(A3),D1
AmgIeVv:
	MOVE.B	([AmgVPtr],D1.W),D1
	RTS

	CNOP	0,4
AmgIeINBF:
	SF	IOBF(A3)		; (Juan's)
	AmgIeLate	AmgIeSn
	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	CMP.W	AmgFrmN,D1
	BCC.S	AmgIeSn			; (line 0's line flag, with register 10 at 0: not looked at)
	TST.B	AmgM224On
	BEQ.S	AmgIeSb
	SUB.W	#32,D1
AmgIeSb:
	CMP.W	#193,D1			; the line the frame flag comes on
	BGT.S	AmgIeSn
	BEQ.S	AmgIeSv
	TST.B	HorLine(A3)		; the line counter runs out there?
	BNE.S	AmgIeSn
	MOVE.B	VDPRegs+$A,D1		; yes: this read takes the flag. The counter as after its reload
	ADDQ.B	#1,D1			; when the line starts: no flag there, no interrupt
	BEQ.S	AmgIeSn			; (register 10 at $FF: left as it is)
	MOVE.B	D1,HorLine(A3)
AmgIeSn:
	MOVE.B	Estado(A3),D1		; (Juan's)
	JMP	INBFGo
AmgIeSv:
	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	MOVE.W	D1,AmgIeLn
	MOVE.B	Estado(A3),D1
	OR.B	#$80,D1
	JMP	INBFGo

; ---- InterVer: the frame flag, unless the read that ended here had it
	CNOP	0,4
AmgIeVer:
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgIeLn,D1
	BEQ.S	AmgIeVt
	BSET	#7,Estado(A3)
	JMP	InterVerGo
AmgIeVt:
	MOVE.W	#-1,AmgIeLn
	IFD	AMG_COLECO
	TST.B	AmgColOn
	BEQ.S	AmgIeVx
	BTST	#5,VDPRegs+1
	BEQ.S	AmgIeVx
	MOVE.W	AmgHPer,D1
	ADD.W	D1,(A3)
	JMP	AmgColNmi
AmgIeVx:
	ENDC
	JMP	InterVerGo

AmgIeLn:	DC.W	-1		; the line whose frame flag a status read has taken already
	CNOP	0,4
