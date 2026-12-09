; AmgRtgHsl.asm: 2.2, AMG_RTGHSL - the RTG program's horizontal scroll as the console latches it
; (the owner, 6 Dec 2026, "Start the BTTF traces"; docs/timing-research.md section 15).
;
; The console takes a line's horizontal scroll (register 8) once, before the line is drawn: Mesen
; 2 latches it at cycle 313 of the line before (SmsVdp::ProcessScanlineEvents), just before the
; line counter steps (316), where AMG's lines start. So a line shows the value register 8 had at
; its start; a write during the line shows from the next one. AmgRtg.asm draws each line as it
; ends, from the registers as they are then, so a write in the line showed on that line already.
; Back to the Future Part III in play: the line interrupt writes the sand's scroll during line 111,
; the last line of the horse's body tiles (rows 104-111), and that line was drawn scrolled: the
; horse's back legs shifted sideways where the white track meets the sand. The AGA program logs
; the write for the next line (Main's VDP8: CurLine + 1) and was right.
;
; Register 8 writes go through AmgRtgR8 (Main's VDPRuts entry 8, set where Main picks VDP8 or VDPx
; for Real Time Scroll): the first write in a line keeps the value from before it with the line's
; number. The line drawn with that number takes the kept value (AmgRtgHGet, from AmgRtgBg), every
; other line register 8 as it is. The line number is cleared at the frame's start (AmgRtgHFr, from
; AmgRtgFrame0, which latches the vertical scroll there as before). A write in the last two Z80
; cycles of a line (the console's cycles 313-315) would really show a line later: not modelled.
; Save states: a state loaded in the middle of a frame starts without a kept value (that frame's
; lines take register 8 as it is). The AGA program does not change.
;
; Layout: Juan's sites change only immediates (the two MOVE.L #...,VDPRuts+$20), AmgRtg.asm's two
; sites keep their size (a JSR for MOVEQ + MOVE.B, a JSR + 2 NOPs for a MOVE.B abs,abs), and this
; is the program's last hunk, so every other hunk keeps its size and address.

	IFND	AMG_RTG
	FAIL	"AMG_RTGHSL is the RTG program's (AMG_RTG)"
	ENDC

	SECTION	AmgRtgHslCode,CODE

; ---- VDPRuts entry 8 with Real Time Scroll on (Main's VDP8 next) / off (VDPx's work next). D1 and
; A4 free, D2's low byte the value (swapped back by the routine), A3 = Regs; no stack (A7 is the
; Z80's page pointer).
	CNOP	0,4
AmgRtgR8:
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgRtgHWl,D1
	BEQ.S	.same
	MOVE.W	D1,AmgRtgHWl		; the line's first write: the value from before it, kept
	MOVE.B	AmgRtgHCur,AmgRtgHOld
.same:	MOVE.B	D2,AmgRtgHCur
	JMP	VDP8

	CNOP	0,4
AmgRtgR8x:
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgRtgHWl,D1
	BEQ.S	.same
	MOVE.W	D1,AmgRtgHWl
	MOVE.B	AmgRtgHCur,AmgRtgHOld
.same:	MOVE.B	D2,AmgRtgHCur
	SWAP	D2			; VDPx
	RTS

; ---- AmgRtgBg: D6.L = the horizontal scroll of line D7 (A6 = VDPRegs).
AmgRtgHGet:
	MOVEQ	#0,D6
	CMP.W	AmgRtgHWl,D7
	BEQ.S	.old
	MOVE.B	8(A6),D6
	RTS
.old:	MOVE.B	AmgRtgHOld,D6		; written in this line: the value at its start
	RTS

; ---- AmgRtgFrame0 at the frame's start: the vertical scroll latched (as before), no line kept.
AmgRtgHFr:
	MOVE.B	VDPRegs+9,AmgRtgVS
	MOVE.W	#-1,AmgRtgHWl
	MOVE.B	VDPRegs+8,AmgRtgHCur
	IFD	AMG_RTGRP
	MOVE.B	VDPRegs+6,AmgRtgS0	; AMG_RTGR6: register 6 as it is, nothing pending
	MOVE.W	#$7FFF,AmgRtgSFa
	MOVE.W	#$7FFF,AmgRtgSFb
	ENDC
	RTS

	CNOP	0,4
AmgRtgHWl:	DC.W	-1		; the line of the latest register 8 write this frame
AmgRtgHCur:	DC.B	0		; register 8's latest value
AmgRtgHOld:	DC.B	0		; its value at the start of line AmgRtgHWl

	IFD	AMG_RTGRP
; ---- AMG_RTGR6 (the owner, 7 Dec 2026, "yes fix the small RTG arrow issue"; docs/timing-research.md
; section 15): the sprite pattern base (register 6 bit 2) as the console fetches it. The VDP
; fetches a line's sprite patterns in cycles 264-325 of the line before (Mesen 2, SmsVdp), AMG's
; cycles ~193-234 of it, with register 6 as it is then. So a write in line L shows from line L+1
; when it comes before AMG cycle 193 (AMGRP_LATE or more Z80 cycles left, as AMG_AGAR6), else from
; L+2. AmgRtg.asm draws line L as it ends, from register 6 as it is then: Back to the Future Part
; III's title writes it at the end of line 68, so lines 68 and 69 (the arrow's last two rows)
; took the new patterns; the console takes them from line 70.
; Writes go through AmgRtgR6 (Main's VDPRuts entry 6, the RTG program's): the value is kept with
; the line it shows from (two pending: A, then B from a later line); the sprite pass's pattern
; base test is AmgRtgSBt (a JSR for AmgRtgSpr's BTST #2,6(A6), the flags as that BTST's). At the
; frame's start (AmgRtgHFr) register 6 as it is, nothing pending. Not modelled: a write late in a
; frame's last line shows from line 0 (the console: line 1); TMS9918 modes (AmgRtgTms.asm) as
; before. The AGA program does not change (AMG_AGAR6 there).

AMGRP_LATE = 45			; (A3) at the OUT's start: 228 - 193 + 10, as AmgAgaLine.asm's

; ---- VDPRuts entry 6 (D1 and A4 free, D2's low byte the value, swapped back here; A3 = Regs;
; no stack: A7 is the Z80's page pointer). VDPRegs+6 holds the new value.
	CNOP	0,4
AmgRtgR6:
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgRtgSFa,D1		; pending from this line or before: every line before it is
	BLT.S	.f			; drawn, so it is the base now
	MOVE.B	AmgRtgSVa,AmgRtgS0
	MOVE.W	AmgRtgSFb,AmgRtgSFa
	MOVE.B	AmgRtgSVb,AmgRtgSVa
	MOVE.W	#$7FFF,AmgRtgSFb
	CMP.W	AmgRtgSFa,D1
	BLT.S	.f
	MOVE.B	AmgRtgSVa,AmgRtgS0
	MOVE.W	#$7FFF,AmgRtgSFa
.f:	ADDQ.W	#1,D1			; the next line's patterns not fetched yet
	CMP.W	#AMGRP_LATE,(A3)	; the line's Z80 cycles left at the OUT
	BGT.S	.e
	ADDQ.W	#1,D1			; fetched already: from the line after
.e:	CMP.W	AmgRtgSFa,D1
	BEQ.S	.a			; A shows from the same line: A's value
	CMP.W	#$7FFF,AmgRtgSFa
	BNE.S	.b
	MOVE.W	D1,AmgRtgSFa
.a:	MOVE.B	VDPRegs+6,AmgRtgSVa
	SWAP	D2
	RTS
.b:	MOVE.W	D1,AmgRtgSFb		; A from the line before: B (from the same line as B, if any)
	MOVE.B	VDPRegs+6,AmgRtgSVb
	SWAP	D2
	RTS

; ---- AmgRtgSpr's pattern base: Z clear = patterns from $2000 for line D7 (as BTST #2,6(A6));
; every register kept, only the flags set (RTS keeps them).
AmgRtgSBt:
	CMP.W	AmgRtgSFb,D7
	BGE.S	.b
	CMP.W	AmgRtgSFa,D7
	BGE.S	.a
	BTST	#2,AmgRtgS0
	RTS
.a:	BTST	#2,AmgRtgSVa
	RTS
.b:	BTST	#2,AmgRtgSVb
	RTS

	CNOP	0,4
AmgRtgSFa:	DC.W	$7FFF		; pending A: the line its value shows from ($7FFF none)
AmgRtgSFb:	DC.W	$7FFF		; pending B, from a later line than A
AmgRtgSVa:	DC.B	0
AmgRtgSVb:	DC.B	0
AmgRtgS0:	DC.B	0		; register 6 for the lines before A
	CNOP	0,2
	ENDC
