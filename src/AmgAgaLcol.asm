; AmgAgaLcol.asm: 2.2, AMG_AGALCOL - on AGA screens, the Master System's masked left column
; (register 0 bit 5) and the border are the backdrop colour (register 7, sprite palette), as on
; the console on a TV. Follow-up round, 7 Dec 2026 (docs/timing-research.md section 17, the owner's
; pick of option (b)): Power Strike II, Phantasy Star and Alex Kidd in Shinobi World show the
; backdrop there in Mesen (blue, green, light blue), the AGA program black (Black Border, the
; default) or the SMS palette's entry 0 (Black Border off). v0.8's PoneSystem moves the display
; window's start (DIWSTRT) on by 8 pixels when the bit is set, so the column is the Amiga border,
; COLOR00, which v0.8's palette list also writes as the SMS palette's entry 0. RTG draws the
; backdrop there (AmgRtg.asm).
;
; How: the picture's colours move up a bank. BPLCON4's bitplane XOR (BPLAM) $20 makes the five
; planes' 0-31 into colours 32-63, the hardware sprites (the SMS sprites, attached pairs) take
; 48-63 (ESPRM / OSPRM 3, v0.8 16-31), and the picture's BPLCON3 (BpCon3 in the copper list)
; selects bank 1 for the colour writes after it, so v0.8's palette list (Color0) and every per-line
; palette write (ActCopperLine's raster log, AMG_AGABLANK's lines) land in 32-63 unchanged.
; COLOR00 of bank 0 is then only the border (the column included): the show-fps strip's first
; colour write (BkBor, before the picture's BPLCON3, bank 0) becomes COLOR00 = the backdrop,
; taken once a frame from the palette list (entry 16 + register 7's low nibble, already in Amiga
; RGB; in the TMS9918 modes AmgTmsPal puts the backdrop there too).
; Black Border (prefs $09: BPLCON3's BRDRBLNK, v0.8, on by default) blanks the whole border, the
; column included: black as before (the column cannot differ from the border here).
; The Game Gear is left as v0.8 (its LCD has no border: COLOR00 = the palette's entry 0 as before);
; with AMG_GGBORDER (2.2, 8 Dec 2026) its border is black whatever Black Border.
;
; Site: PoneSystem's start (Main, once a frame in the copper interrupt, VDPEmul: every register
; saved there, the normal stack): TST.B Regs+Consola(PC) + BNE.S (6 bytes) become JMP AmgLcol.
; Not modelled: a backdrop change inside the picture (register 7, or a CRAM write to the backdrop
; entry with Realtime Palette Refresh: the border and column keep the colour taken at the frame).
; The AGA program only (AMG_RTG draws the column and border itself).

	SECTION	AmgAgaLcol,CODE

AmgLcol:
	TST.B	Regs+Consola
	BNE.S	.gg
	MOVE.W	#$2033,BpCon3+6		; BPLCON4: planes XOR $20 (32-63), sprites 48-63
	MOVE.W	BpCon3+2,D0
	AND.W	#$1FFF,D0
	OR.W	#$2000,D0		; BPLCON3 bank 1 for the picture's colour writes
	MOVE.W	D0,BpCon3+2
	BTST	#5,D0			; BRDRBLNK (Black Border): COLOR00 0 as v0.8
	BNE.S	.blk
	MOVE.W	#$0180,BkBor		; bank 0 COLOR00 (v0.8: $01A0, a spare COLOR16 write)
	MOVEQ	#$0F,D0
	AND.B	VDPRegs+7,D0
	MOVE.W	(Color0+2+16*4,D0.W*4),BkBor+2	; the backdrop, from the palette list
.blk:	JMP	AmgLcolMS		; v0.8's Master System path (the left column's window)
.gg:	MOVE.W	#$0011,BpCon3+6		; v0.8's
	AND.W	#$1FFF,BpCon3+2
	IFD	AMG_GGBORDER		; 2.2: the LCD shows nothing outside its window: the border black
	OR.W	#$0020,BpCon3+2		; whatever Black Border (BRDRBLNK, and COLOR00 0 from the
	MOVE.W	#$0180,BkBor		; strip on: Black Border on's set-up); same size as v0.8's
	NOP
	ELSE
	BTST	#5,BpCon3+3
	BNE.S	.x
	MOVE.W	#$01A0,BkBor		; v0.8's
	ENDC
.x:	CLR.W	BkBor+2
	RTS				; (v0.8's PoneSystemGG: RTS)
