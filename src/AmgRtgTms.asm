; AmiMasterGear 2.1: the VDP's TMS9918 modes (register 0 bit 2, M4, clear) on RTG.
;
; The same modes the AGA program draws (Amg10.asm, AMG_TMSMODES): text (M1) and Graphic II (M3)
; with the TMS sprites, in the VDP's fixed colours (AmgTmsByte below = AmgTmsRGB's SMS colour
; bytes). Here they are drawn a line at a time, as the VDP does, into AmgRtgIdx as TMS colour
; numbers 0-15, then through AmgRtgTmsLut (screen format; entry 0 = the backdrop, register 7's
; low nibble) into the frame. Graphic I, multicolour and the undocumented mixes take the mode 4
; path, as they do on AGA. The status bits (fifth sprite, collision) stay AmgTmsStatus's, once
; a frame from PonePaletaMS, as on AGA.
;
; Mode 4 pays one JMP-not-taken test a line (AmgRtgLine).

	IFND	AMG_TMSMODES
	FAIL	"AMG_RTGTMS needs AMG_TMSMODES (AmgTmsWhich, AmgTmsDbl)"
	ENDC

	SECTION	AmgRtgTmsC,CODE

; ---- from AmgRtgLine (JMP) when M4 is clear: D7.W = the line, A6 = VDPRegs. Every register
; but D7 used; returns to AmgRtgLine's caller.
AmgRtgTms:
	JSR	AmgTmsWhich		; 1 text, 2 Graphic II, 0 anything else
	TST.B	D0
	BNE.S	.ours
	JMP	AmgRtgLineM4		; as mode 4, as the AGA program does
.ours:	MOVE.B	D0,D6
	LEA	AmgRtgTmsLut,A4
	MOVEQ	#15,D0			; entry 0 = the backdrop (0 itself is black, as 1)
	AND.B	7(A6),D0
	BNE.S	.bd
	MOVEQ	#1,D0
.bd:	MOVE.W	(A4,D0.W*2),(A4)
	BTST	#6,1(A6)		; display off: all backdrop
	BEQ	.blank
	CMP.W	#192,D7			; (the TMS modes have 192 lines)
	BCC	.blank
	LEA	VRAM,A0
	LEA	AmgRtgIdx,A1
	IFD	AMG_TMSG1
	JMP	AmgColRtgMode		; 3.0: Graphic I and multicolour too (AmgColeco.asm; 6 + 10 bytes)
	NOP
	NOP
	NOP
	NOP
	NOP
AmgRtgTmsTxB	EQU	*
	ELSE
	CMP.B	#1,D6
	BEQ.S	.text
	BSR	AmgRtgTmsG2
	BSR	AmgRtgTmsSpr
	BRA.S	.conv
	ENDC
.text:	BSR	AmgRtgTmsTx		; text mode has no sprites
	IFD	AMG_TMSG1
AmgRtgTmsCvB	EQU	*
	ENDC
.conv:	BSR	.dst
	LEA	AmgRtgIdx,A1
	LEA	AmgRtgTmsLut,A4
	MOVEQ	#256/8-1,D1
	TST.B	Regs+Consola
	BEQ.S	.cv
	LEA	48(A1),A1		; Game Gear: columns 48-207, as in mode 4
	LEA	48*2(A5),A5
	MOVEQ	#160/8-1,D1
.cv:	MOVEQ	#0,D0
.c8:
	REPT	8
	MOVE.B	(A1)+,D0
	MOVE.W	(A4,D0.W*2),(A5)+
	ENDR
	DBF	D1,.c8
	RTS
.blank:	MOVE.W	(A4),D0
	BSR	.dst
	MOVE.W	D0,D1
	SWAP	D0
	MOVE.W	D1,D0
	MOVEQ	#256/8-1,D1
.f:	MOVE.L	D0,(A5)+
	MOVE.L	D0,(A5)+
	MOVE.L	D0,(A5)+
	MOVE.L	D0,(A5)+
	DBF	D1,.f
	RTS
.dst:	LEA	AmgRtgFB,A5		; A5 = the line in the frame
	MOVEQ	#0,D2
	MOVE.W	D7,D2
	LSL.L	#8,D2
	ADD.L	D2,D2
	ADD.L	D2,A5
	RTS

; ---- text mode, line D7: 40 characters of 6 pixels (the top six bits of each pattern row) in
; register 7's high nibble on its low one (= the backdrop, colour number 0), with 8 pixels of
; backdrop either side. A0 = VRAM, A1 = AmgRtgIdx, A6 = VDPRegs. D7 kept.
AmgRtgTmsTx:
	MOVEQ	#0,D0			; name table: register 2 x $400
	MOVE.B	2(A6),D0
	AND.B	#$0F,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.W	D7,D1
	LSR.W	#3,D1
	MULU	#40,D1
	ADD.W	D1,D0
	LEA	(A0,D0.W),A2		; this row's names
	MOVEQ	#0,D2			; pattern generator: register 4 x $800, + the line in the cell
	MOVE.B	4(A6),D2
	AND.B	#$07,D2
	LSL.W	#8,D2
	LSL.W	#3,D2
	MOVEQ	#7,D1
	AND.W	D7,D1
	ADD.W	D1,D2
	LEA	(A0,D2.W),A3
	MOVE.B	7(A6),D3		; the text colour (0: the backdrop)
	LSR.B	#4,D3
	CLR.L	(A1)+			; left border
	CLR.L	(A1)+
	MOVEQ	#40-1,D4
.ch:	MOVEQ	#0,D0
	MOVE.B	(A2)+,D0
	MOVE.B	(A3,D0.W*8),D0
	REPT	6
	ADD.B	D0,D0
	SCS	D1
	AND.B	D3,D1
	MOVE.B	D1,(A1)+
	ENDR
	DBF	D4,.ch
	CLR.L	(A1)+			; right border
	CLR.L	(A1)+
	RTS

; ---- Graphic II, line D7: 32 cells of 8 pixels; the screen in thirds, each with its own 256
; patterns and colour rows (one colour byte a pattern row: high nibble for set bits, low for
; clear), the table addresses masked by registers 3 and 4 as in AmgTmsG2. A0 = VRAM,
; A1 = AmgRtgIdx, A6 = VDPRegs. D7 kept; A0 and A6 changed.
AmgRtgTmsG2:
	MOVEQ	#7,D2			; the line in the cell
	AND.W	D7,D2
	MOVEQ	#0,D0			; pattern base ($0000 or $2000) and the mask on the third
	MOVE.B	4(A6),D0
	MOVE.W	D0,D3
	AND.W	#$04,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	AND.W	#$03,D3
	LSL.W	#8,D3
	LSL.W	#3,D3
	OR.W	#$07FF,D3		; D3 = pattern mask
	ADD.W	D2,D0
	LEA	(A0,D0.W),A3		; A3 = VRAM + pattern base + line
	MOVEQ	#0,D0			; colour base ($0000 or $2000) and the mask on pattern and third
	MOVE.B	3(A6),D0
	MOVE.W	D0,D5
	AND.W	#$80,D0
	LSL.W	#6,D0
	AND.W	#$7F,D5
	LSL.W	#6,D5
	OR.W	#$003F,D5		; D5 = colour mask
	ADD.W	D2,D0
	LEA	(A0,D0.W),A4		; A4 = VRAM + colour base + line
	MOVEQ	#0,D0			; name table: register 2 x $400, + this row
	MOVE.B	2(A6),D0
	AND.B	#$0F,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.W	D7,D1
	LSR.W	#3,D1
	LSL.W	#5,D1
	ADD.W	D1,D0
	LEA	(A0,D0.W),A2		; A2 = this row's names
	MOVE.W	D7,D6			; the third's first pattern x 8
	LSR.W	#6,D6
	LSL.W	#8,D6
	LSL.W	#3,D6
	LEA	AmgRtgTmsExp,A0
	LEA	AmgRtgTmsXY,A5
	MOVEQ	#32-1,D1
.cell:	MOVEQ	#0,D0
	MOVE.B	(A2)+,D0
	LSL.W	#3,D0
	ADD.W	D6,D0			; (third x 256 + name) x 8
	MOVE.W	D0,D2
	AND.W	D3,D0
	AND.W	D5,D2
	MOVEQ	#0,D4
	MOVE.B	(A3,D0.W),D4		; the pattern row
	MOVEQ	#0,D0
	MOVE.B	(A4,D2.W),D0		; its colours
	LEA	(A0,D4.W*8),A6		; the row as 8 bytes of 0 or $FF
	MOVE.L	(A6)+,D2		; pixel = ((row AND (fore EOR back)) EOR back
	AND.L	(A5,D0.W*8),D2
	MOVE.L	4(A5,D0.W*8),D4
	EOR.L	D4,D2
	MOVE.L	D2,(A1)+
	MOVE.L	(A6),D2
	AND.L	(A5,D0.W*8),D2
	EOR.L	D4,D2
	MOVE.L	D2,(A1)+
	DBF	D1,.cell
	RTS

; ---- the TMS sprites on line D7 over AmgRtgIdx: the table at register 5 x $80, ended by
; Y = $D0; a sprite's top line is Y+1 (Y from $E1 up is above the top); X less 32 with the
; early clock bit (colour byte bit 7); 8x8 or 16x16 (register 1 bit 1; a 16x16 uses pattern
; AND $FC, its right half 16 bytes on), magnified to double (bit 0); one colour each, 0 not
; drawn; only the first four on the line in table order are shown (colour 0 ones count too)
; and the lower number is in front. Patterns at register 6 x $800. D7 kept.
AmgRtgTmsSpr:
	MOVE.W	D7,-(SP)
	LEA	VDPRegs,A6
	LEA	VRAM,A0
	LEA	AmgRtgIdx,A1
	MOVEQ	#$7F,D0
	AND.B	5(A6),D0
	LSL.W	#7,D0
	LEA	(A0,D0.W),A2		; A2 = the sprite table
	MOVEQ	#8,D5			; D5 = pattern rows and pixels
	BTST	#1,1(A6)
	BEQ.S	.s8
	MOVEQ	#16,D5
.s8:	MOVE.W	D5,D4			; D4 = lines and pixels on the screen
	BTST	#0,1(A6)
	BEQ.S	.m1
	ADD.W	D4,D4
.m1:	LEA	AmgRtgTmsHit,A3		; the ones on this line: table entry, row
	MOVEQ	#0,D3
	MOVEQ	#32-1,D1
.find:	MOVEQ	#0,D0
	MOVE.B	(A2),D0
	CMP.B	#$D0,D0
	BEQ.S	.found
	ADDQ.W	#1,D0
	CMP.W	#$E1,D0
	BCS.S	.top
	SUB.W	#256,D0
.top:	MOVE.W	D7,D2
	SUB.W	D0,D2			; its row on this line
	BMI.S	.fn
	CMP.W	D4,D2
	BCC.S	.fn
	MOVE.L	A2,(A3)+
	MOVE.W	D2,(A3)+
	ADDQ.W	#1,D3
	CMP.W	#4,D3
	BEQ.S	.found
.fn:	ADDQ.W	#4,A2
	DBF	D1,.find
.found:	MOVEQ	#$07,D6			; D6 = the pattern base
	AND.B	6(A6),D6
	LSL.W	#8,D6
	LSL.W	#3,D6
	SUBQ.W	#1,D3			; last found first: the lower numbers drawn over it
	BMI	.x
.spr:	MOVE.W	-(A3),D2		; row
	MOVE.L	-(A3),A2		; table entry
	MOVEQ	#$0F,D1
	AND.B	3(A2),D1		; D1 = colour
	BEQ	.next
	BTST	#0,1(A6)
	BEQ.S	.r1
	LSR.W	#1,D2			; magnified: each pattern row twice
.r1:	MOVEQ	#0,D0
	MOVE.B	2(A2),D0
	CMP.W	#16,D5
	BNE.S	.p8
	AND.B	#$FC,D0
.p8:	LSL.W	#3,D0
	ADD.W	D6,D0
	ADD.W	D2,D0
	LEA	(A0,D0.W),A4
	MOVEQ	#0,D2
	MOVE.B	(A4),D2
	LSL.W	#8,D2
	CMP.W	#16,D5
	BNE.S	.b8
	MOVE.B	16(A4),D2		; right half of a 16x16
.b8:	BTST	#0,1(A6)
	BNE.S	.mag
	SWAP	D2			; the pixels from bit 31 down
	BRA.S	.px0
.mag:	MOVEQ	#0,D0			; magnified: each pixel twice
	MOVE.B	D2,D0
	LSR.W	#8,D2
	LEA	AmgTmsDbl,A4
	MOVE.W	(A4,D2.W*2),D2
	SWAP	D2
	MOVE.W	(A4,D0.W*2),D2
.px0:	MOVEQ	#0,D0
	MOVE.B	1(A2),D0		; X
	TST.B	3(A2)
	BPL.S	.ec
	SUB.W	#32,D0			; early clock
.ec:	MOVE.W	D4,D7
	SUBQ.W	#1,D7
.px:	ADD.L	D2,D2
	BCC.S	.pn
	CMP.W	#256,D0			; (unsigned: left of the screen too)
	BCC.S	.pn
	MOVE.B	D1,(A1,D0.W)
.pn:	ADDQ.W	#1,D0
	DBF	D7,.px
.next:	DBF	D3,.spr
.x:	MOVE.W	(SP)+,D7
	RTS

; ---- from AmgRtgLuts, OS alive: the 16 TMS colours in the screen's format (AmgRtgLutMS).
AmgRtgTmsLuts:
	IFD	AMG_COLECO
	JMP	AmgColRtgLuts		; 3.0: the ColecoVision's own colours, or the line below (6 bytes)
AmgRtgTmsLuB	EQU	*
	ELSE
	LEA	AmgTmsByte,A0
	ENDC
	LEA	AmgRtgLutMS,A1
	LEA	AmgRtgTmsLut,A2
	MOVEQ	#16-1,D1
.c:	MOVEQ	#0,D0
	MOVE.B	(A0)+,D0
	MOVE.W	(A1,D0.W*2),(A2)+
	DBF	D1,.c
	RTS

	SECTION	AmgRtgTmsD,DATA

; the VDP's TMS colours as SMS colour bytes (--BBGGRR): the AGA program's AmgTmsRGB
AmgTmsByte:
	DC.B	$00,$00,$08,$0C,$10,$30,$01,$3C,$02,$03,$05,$0F,$04,$33,$15,$3F
	CNOP	0,4
; a pattern byte as 8 bytes of 0 or $FF, the leftmost pixel (bit 7) first
AmgRtgTmsExp:
AmgRtgTmsN	SET	0
	REPT	256
	DC.B	((AmgRtgTmsN>>7)&1)*$FF,((AmgRtgTmsN>>6)&1)*$FF,((AmgRtgTmsN>>5)&1)*$FF,((AmgRtgTmsN>>4)&1)*$FF
	DC.B	((AmgRtgTmsN>>3)&1)*$FF,((AmgRtgTmsN>>2)&1)*$FF,((AmgRtgTmsN>>1)&1)*$FF,(AmgRtgTmsN&1)*$FF
AmgRtgTmsN	SET	AmgRtgTmsN+1
	ENDR
; a colour byte (fore in the high nibble, back in the low) as two longs: fore EOR back, and
; back, in every byte
AmgRtgTmsXY:
AmgRtgTmsN	SET	0
	REPT	256
	DC.L	(((AmgRtgTmsN>>4)^AmgRtgTmsN)&15)*$01010101,(AmgRtgTmsN&15)*$01010101
AmgRtgTmsN	SET	AmgRtgTmsN+1
	ENDR

	SECTION	AmgRtgTmsB,BSS
AmgRtgTmsLut:	DS.W	16		; the TMS colours now, screen format (0 = the backdrop)
AmgRtgTmsHit:	DS.W	3*4		; up to four sprites on the line: table entry, row
