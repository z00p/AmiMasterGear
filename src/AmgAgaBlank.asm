; AmgAgaBlank.asm: 2.2, AMG_AGABLANK - the AGA picture's lines with the display off (register 1
; bit 6 clear) are the backdrop colour, as on the console (Mesen's SmsVdp::Exec draws only the
; backdrop, register 7's colour from the sprite palette, while rendering is off) and as the RTG
; program (AmgRtg.asm, per line) and the AGA program's TMS9918 modes (Amg10.asm AmgTmsPal)
; already draw it. Showcase round, 7 Dec 2026 (docs/timing-research.md section 16): Sushi
; Nights (GG) builds its title with the display off (Mesen frames 291-315: black); v0.8's Game
; Gear palette (PonePaletaGG) never looked at the display bit, so the AGA program showed the
; half-built title with its wrong tiles (the "pink block"). v0.8's Master System palette did
; look at it, but once a frame and with black (CerosPal) for every colour: a frame that starts
; with the display off and switches it on in the picture was black all over (on the Game Gear,
; Sonic the Hedgehog's play does that every few frames, on at line 8-9, above the LCD's lines).
;
; Two parts:
; - PonePaletaMS (Main), mode 4, at the frame's start (MiraInterFin): its LEA VPAL,A0 becomes
;   a JMP here (same size). Display on: v0.8's path. Display off: a 32-entry palette of the
;   backdrop colour in the console's own format, then v0.8's conversion (PonPalA0 for the
;   Master System, PonePaletaGG for the Game Gear). The display bit is kept (AmgBlkOn).
; - VDPRuts entry 1 (Main's EsVDP, after the register is stored): the display bit changed in
;   the picture, before the draw (AMG_AGALINE's AmgAgaLn / AmgAgaDone), with Realtime Palette
;   Refresh on (PalCopy, prefs $1F): 32 entries into v0.8's raster palette log (TabRasRGB, as
;   OUTBEc logs a CRAM write: line, entry, colour), from the next line: the palette (on) or
;   the backdrop colour (off). ActCopperLine puts them in the copper list at that line.
; Not modelled: the switch inside a line (from the next line, as AMG_AGALINE's register 5),
; CRAM writes while the display is off (not logged, as v0.8: the backdrop entry keeps the
; colour the frame started with), and, with Realtime Palette Refresh off, the switch inside
; the picture (once a frame, as before).
; The AGA program only, with AMG_AGALINE (AMG_RTG draws the backdrop per line already).

	SECTION	AmgAgaBlank,CODE

; ---- PonePaletaMS's start (mode 4). D0-D2/A0-A1 free, as there; no stack.
AmgBlkPal:
	MOVEQ	#$40,D0
	AND.B	VDPRegs+1,D0
	MOVE.B	D0,AmgBlkOn
	BNE.S	.on
	LEA	AmgBlkBuf,A0
	BSR.S	AmgBlkFill
	LEA	AmgBlkBuf,A0
	TST.B	Regs+Consola
	BNE.S	.gg
	JMP	PonPalA0
.gg:	JMP	PonePaletaGG
.on:	LEA	VPAL,A0
	JMP	AmgBlkRet

; ---- 32 entries of the backdrop colour at A0 in the console's format: the Master System one
; byte an entry (sprite palette 16-31), the Game Gear one word. D0-D2/A0-A1 used.
AmgBlkFill:
	MOVEQ	#$0F,D0
	AND.B	VDPRegs+7,D0
	LEA	VPAL,A1
	MOVEQ	#32-1,D2
	TST.B	Regs+Consola
	BNE.S	.gg
	MOVE.B	16(A1,D0.W),D1
.ms:	MOVE.B	D1,(A0)+
	DBF	D2,.ms
	RTS
.gg:	MOVE.W	32(A1,D0.W*2),D1
.g:	MOVE.W	D1,(A0)+
	DBF	D2,.g
	RTS

; ---- VDPRuts entry 1 (D1.L = 1, D2 swapped as for every VDPRuts routine, D1 and A4 free;
; A3 = Regs; A7 is the Z80's page pointer: no stack, so no BSR here). Ends in AmgVdpR01 (or
; VDPx's work).
	CNOP	0,4
AmgBlkR1:
	MOVEQ	#$40,D1
	AND.B	VDPRegs+1,D1
	CMP.B	AmgBlkOn,D1
	BEQ	.done
	MOVE.B	D1,AmgBlkOn
	IFD	AMG_AGABKF
	BRA	.done			; test only: the frame-start part alone (speed check)
	ENDC
	TST.B	PalCopy(A3)
	BEQ	.done			; Realtime Palette Refresh off: once a frame, as v0.8
	TST.B	AmgAgaDone
	BNE	.done			; drawn already: the next frame's start decides
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgAgaLn,D1
	BCC	.done
	MOVEM.L	D0/D2-D3/A0-A1,AmgBlkRegs
	ADDQ.W	#1,D1			; from the next line
	MOVE.B	D1,D3
	MOVEQ	#$0F,D0
	AND.B	VDPRegs+7,D0
	ADD.W	#16,D0			; the backdrop: sprite palette entry 16 + register 7
	LEA	VPAL,A0
	MOVE.L	TabRasRGBcnt,A4
	MOVEQ	#0,D1
.e:	CMP.L	#TabRasRGB+(32*256*4)-4,A4
	BCC.S	.full			; as OUTBEc: the log's end holds
	MOVE.B	D3,(A4)+		; line
	MOVE.B	D1,(A4)+		; entry
	MOVE.W	D1,D2			; on: the palette as it is now
	TST.B	AmgBlkOn
	BNE.S	.c
	MOVE.W	D0,D2			; off: the backdrop colour
.c:	TST.B	Regs+Consola
	BNE.S	.gg
	MOVE.B	(A0,D2.W),D2
	AND.W	#$00FF,D2
	MOVE.W	D2,(A4)+		; Master System colour (byte)
	BRA.S	.n
.gg:	MOVE.W	(A0,D2.W*2),(A4)+	; Game Gear colour (word)
.n:	ADDQ.W	#1,D1
	CMP.W	#32,D1
	BCS.S	.e
.full:	MOVE.L	A4,TabRasRGBcnt
	MOVEM.L	AmgBlkRegs,D0/D2-D3/A0-A1
.done:
	IFD	AMG_VBLONCE
	JMP	AmgVdpR01
	ELSE
	SWAP	D2
	RTS
	ENDC

AmgBlkRegs:	DS.L	5
AmgBlkBuf:	DS.W	32
AmgBlkOn:	DC.B	$40
	CNOP	0,2
