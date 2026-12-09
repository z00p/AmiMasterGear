; AmgBorder2.asm: 2.2, border round 2 and the drawer follow-ups (the owner, 8 Dec 2026, after test
; builds 131 / 132: "RTG should also show a border on master system if that is technically
; feasible", and accuracy first; docs/timing-research.md section 19). Five switches, each on its
; own, each part in a hunk of its own after AmgStates (so nothing else moves):
;
;  AMG_RTGBORDER  (the RTG program) With Black Border off, the RTG screen round the Master System
;                 picture is the backdrop colour (register 7's low nibble, sprite palette), as
;                 on a TV and as the AGA program with AMG_AGALCOL: the whole rest of the screen
;                 mode, at every scale, size, scanline style and mode. Per line: each picture
;                 line's left and right strips take the backdrop the line was drawn with, the
;                 band above the picture the first line's, the band below the last line's (the
;                 TV's border lines next to them; a change made in the bottom border's own lines,
;                 after the picture, is not modelled). With scanlines on the border has them
;                 too, on the picture's line grid (Hard: the line's own value; Blended: the line
;                 and the line below, as AmgRtgCopyS). The Game Gear stays black (its LCD shows
;                 nothing outside the window), and Black Border on is black as before.
;                 Cost: AmgRtgLine keeps each line's border colour (a word; AmgRtgBdLn, for its
;                 LEA + BSR AmgRtgPal); after the frame's copy into a page (AmgRtgBdCp, for the
;                 SF AmgRtgFull at the end of AmgRtgCopy and AmgRtgCopyS) the colours are compared
;                 with what that page shows (226 words a page) and only the strips and bands
;                 whose colour changed are written. A screen cleared by AmgRtgLayout (Power ON,
;                 a new height) counts as black. A game whose backdrop stays put costs the
;                 compare only; Space Harrier's horizon (the same line each frame, a line lower
;                 every 4th frame) rewrites a few lines' strips; a whole-screen fade the whole
;                 border at each step.
;
;  AMG_AGABDLINE  (the AGA program, needs AMG_AGALCOL) With Black Border off, the border's colour
;                 (bank 0 COLOR00) follows the backdrop inside the picture: where a line's raster
;                 palette writes (v0.8's log, TabRasRGB, put in the copper list by ActCopperLine,
;                 with AMG_AGABLANK's display-off lines) hold the backdrop's entry (16 + register
;                 7's low nibble), COLOR00 of bank 0 gets that colour too on that line: BPLCON3 bank
;                 0, COLOR00, BPLCON3 back to bank 1 (the picture's, AMG_AGALCOL), three copper
;                 moves, only where the colour differs from what COLOR00 already holds in that
;                 frame (and never into the options list's last 64 bytes; Juan's lists have no
;                 end check of their own). Space Harrier's side borders (and its left column, which is border on
;                 AGA) turn green with the ground at the horizon. The frame's first colour is
;                 still AMG_AGALCOL's (once a frame, from the palette list). Site: ActCopperLine's
;                 AcCoRutRGBfin (Main): SUBQ + MOVE.L (8 bytes) become JSR AmgAgaBdLn + NOP. The border
;                 lines above the picture take the frame's first colour from the vertical blank
;                 (they kept the frame before's last one: the copper's COLOR00 comes at line $31):
;                 Inter's ADDQ.W #1,IntFpsConta (6 bytes) becomes JSR AmgAgaBdVb. Not
;                 modelled: a register 7 change inside the picture (the frame's value is used).
;
;  AMG_BBONCE     (both programs, needs AMG_BBOFF and AMG_FRAME) A prefs file saved before 2.2
;                 (no "V" at $12B: 2.1 and older, where Black Border on was the default, so the
;                 saved value is almost never a choice) loads with Black Border off, once: the
;                 marker is set as before, so the next Save Prefs keeps the user's choice. A 2.2
;                 file (the marker) is always obeyed. Site: AmgFrmPrefsUp's CLR.W (AmgFrame.asm).
;
;  AMG_STFIRST    (both programs, needs AMG_STATES; AmgStates.asm) The save state drawer: States
;                 first, then an existing Frozen drawer, then the program's (2.1 never saved into
;                 Frozen: Juan's name was at $202). A drawer of the user's own is kept as before.
;
;  AMG_BATDRW     (both programs, needs AMG_STATES and AMG_DRAWERS) The other requester with
;                 the $x02 slip: SavTags' InitialDrawer is prefs $300, Juan's "Battery" sits at $302,
;                 so it opened in the current directory. That requester is Project > Save VRAM's
;                 (Screen, Sprites, RAM / VRAM as Binary); battery files never use it (ReadBatt /
;                 SaveBatt / Auto-load take FileNomSav, the cartridge's own path with ".sav"), so
;                 .sav files stay next to the cartridge. At start-up, as AmgStDrw: $300 empty
;                 (Juan's default) -> "Battery" when that drawer exists, else PROGDIR:; any other
;                 name as AMG_DRAWERS (that drawer, else PROGDIR:). Site: AmgDrawers' JSR AmgStDrw
;                 becomes JSR AmgBatDrw (which calls it first).

	IFD	AMG_BBONCE
	IFND	AMG_BBOFF
	FAIL	"AMG_BBONCE needs AMG_BBOFF"
	ENDC
	IFND	AMG_FRAME
	FAIL	"AMG_BBONCE needs AMG_FRAME (the prefs marker)"
	ENDC
	ENDC
	IFD	AMG_STFIRST
	IFND	AMG_STATES
	FAIL	"AMG_STFIRST needs AMG_STATES"
	ENDC
	ENDC
	IFD	AMG_BATDRW
	IFND	AMG_STATES
	FAIL	"AMG_BATDRW needs AMG_STATES (its site)"
	ENDC
	ENDC
	IFD	AMG_AGABDLINE
	IFND	AMG_AGALCOL
	FAIL	"AMG_AGABDLINE needs AMG_AGALCOL"
	ENDC
	ENDC

	IFD	AMG_RTGBD
AMGRB_N	= 224+2			; a page: each picture line's sides, then the top and bottom bands

	SECTION	AmgRtgBdCode,CODE

; ---- AmgRtgLine's start (JSR, for LEA VDPRegs,A6 + BSR AmgRtgPal): the line's colours, then its
; border colour into AmgRtgBdL (screen format; 0 = black). D7.W = the line, kept. A6 = VDPRegs on
; return; D0-D2/A0-A2 used (as AmgRtgPal). AmgRtgLine runs on AmgRtgStk.
AmgRtgBdLn:
	LEA	VDPRegs,A6
	JSR	AmgRtgPal
	MOVEQ	#0,D0
	TST.B	Regs+Consola		; Game Gear: no border on its LCD
	BNE.S	.put
	TST.B	DirPrefs+$09		; Black Border on
	BNE.S	.put
	MOVEQ	#15,D2
	AND.B	7(A6),D2
	IFD	AMG_RTGTMS
	BTST	#2,(A6)			; M4: the sprite palette's entry
	BNE.S	.m4
	JSR	AmgTmsWhich		; a TMS9918 mode AmgRtgTms draws: its colour (D0/D1)
	TST.B	D0
	BEQ.S	.m4
	TST.W	D2			; (colour 0 is black, as AmgRtgTms)
	BNE.S	.t
	MOVEQ	#1,D2
.t:	LEA	AmgRtgTmsLut,A0
	MOVE.W	(A0,D2.W*2),D0
	BRA.S	.put
	ENDC
.m4:	LEA	AmgRtgP16+32,A0
	MOVE.W	(A0,D2.W*2),D0
.put:	LEA	AmgRtgBdL,A0
	MOVE.W	D0,(A0,D7.W*2)
	RTS

; ---- the screen's geometry into AmgRtgBdTop / Left / Rx / Rw / Nr / Ls. D0-D2 used.
AmgRtgBdGeo:
	MOVE.L	AmgRtgOrg,D0		; the picture's top left: row and column
	SUB.L	AmgRtgMem,D0
	MOVE.L	AmgRtgBpr,D2
	DIVUL.L	D2,D1:D0
	MOVE.W	D0,AmgRtgBdTop
	LSR.L	#1,D1
	MOVE.W	D1,AmgRtgBdLeft
	MOVE.W	AmgRtgPW,D0		; the right strip: from the picture's right edge
	MULU	AmgRtgScale,D0
	ADD.W	D1,D0
	MOVE.W	D0,AmgRtgBdRx
	NEG.W	D0
	ADD.W	AmgRtgScrW,D0
	MOVE.W	D0,AmgRtgBdRw
	MOVE.W	AmgRtgScale,D0		; a line's rows in its own colour (the rest: scanline rows)
	IFD	AMG_RTGSCAN
	TST.B	AmgRtgScanOn
	BEQ.S	.ns
	MOVE.W	AmgRtgScNr,D0
.ns:
	ENDC
	MOVE.W	D0,AmgRtgBdNr
	MOVE.L	D2,D0			; bytes in a picture line's rows
	MULU	AmgRtgScale,D0
	MOVE.L	D0,AmgRtgBdLs
	RTS

; ---- AmgRtgCopy's and AmgRtgCopyS's end (JMP, for SF AmgRtgFull): the border of the page just
; copied into, where its colour changed. OS frozen. Every register used; returns to their caller.
AmgRtgBdCp:
	LEA	AmgRtgBdP,A4		; what this page shows
	MOVE.L	AmgRtgMem,A3		; its top left
	IFD	AMG_RTGDBUF
	TST.B	AmgRtgDbl
	BEQ.S	.p0
	TST.B	AmgRtgPg
	BEQ.S	.p0
	LEA	AMGRB_N*2(A4),A4
	ADD.L	AmgRtgPgOff,A3
.p0:
	ENDC
	IFND	AMGRB_T_FULL		; (tests: the whole border every frame, for its cost)
	TST.B	AmgRtgFull		; cleared by AmgRtgLayout: all black
	BEQ.S	.nf
	ENDC
	MOVE.L	A4,A0
	MOVE.W	#AMGRB_N/2-1,D0
.z:	CLR.L	(A0)+
	DBF	D0,.z
	SF	AmgRtgFull
.nf:	BSR	AmgRtgBdGeo
	LEA	AmgRtgBdL,A5		; the frame's colours, from the first line shown
	MOVE.W	AmgRtgPT,D0
	ADD.W	D0,D0
	ADD.W	D0,A5
	MOVEQ	#0,D0
	MOVE.W	AmgRtgBdTop,D0
	MULU.L	AmgRtgBpr,D0
	MOVE.L	A3,A2			; A2 = the line's first row
	ADD.L	D0,A2
	MOVEQ	#0,D7			; the line
.ln:	MOVE.W	(A5,D7.W*2),D4		; its colour
	MOVE.W	D4,D5			; and the line below's (the last: its own)
	MOVE.W	AmgRtgPH,D0
	SUBQ.W	#1,D0
	CMP.W	D0,D7
	BCC.S	.l1
	MOVE.W	2(A5,D7.W*2),D5
	IFD	AMG_RTGSCAN
	TST.B	AmgRtgScanOn		; Blended: a change below redraws the scanline rows
	BEQ.S	.l1
	TST.B	AmgRtgScBl
	BEQ.S	.l1
	CMP.W	2(A4,D7.W*2),D5
	BNE.S	.chg
	ENDC
.l1:	CMP.W	(A4,D7.W*2),D4
	BEQ.S	.nx
.chg:	MOVE.W	D4,(A4,D7.W*2)
	BSR	AmgRtgBdCols
	MOVE.L	A2,A1
	MOVEQ	#0,D2			; the row in the line
.rw:	MOVE.L	AmgRtgBdCf,D1
	CMP.W	AmgRtgBdNr,D2
	BCS.S	.up
	MOVE.L	AmgRtgBdCs,D1
.up:	BSR	AmgRtgBdSides
	ADD.L	AmgRtgBpr,A1
	ADDQ.W	#1,D2
	CMP.W	AmgRtgScale,D2
	BCS.S	.rw
.nx:	ADD.L	AmgRtgBdLs,A2
	ADDQ.W	#1,D7
	CMP.W	AmgRtgPH,D7
	BCS	.ln
; the band below the picture (A2 = its first row): the last line's colour
	MOVE.W	AmgRtgPH,D0
	MOVE.W	-2(A5,D0.W*2),D4
	CMP.W	(AMGRB_N-1)*2(A4),D4
	BEQ.S	.top
	MOVE.W	D4,(AMGRB_N-1)*2(A4)
	MOVE.W	D4,D5
	BSR	AmgRtgBdCols
	MOVE.W	AmgRtgPH,D7		; rows: the screen's less the picture's last row
	MULU	AmgRtgScale,D7
	ADD.W	AmgRtgBdTop,D7
	NEG.W	D7
	ADD.W	AmgRtgScrH,D7
	BLE.S	.top
	MOVE.L	A2,A1
	MOVEQ	#0,D2			; the row in its (virtual) line
.br:	BSR	.band
	ADD.L	AmgRtgBpr,A1
	ADDQ.W	#1,D2
	CMP.W	AmgRtgScale,D2
	BCS.S	.bk
	MOVEQ	#0,D2
.bk:	SUBQ.W	#1,D7
	BNE.S	.br
; the band above: the first line's colour, its rows on the picture's line grid upwards
.top:	MOVE.W	(A5),D4
	CMP.W	(AMGRB_N-2)*2(A4),D4
	BEQ.S	.x
	MOVE.W	D4,(AMGRB_N-2)*2(A4)
	MOVE.W	D4,D5
	BSR	AmgRtgBdCols
	MOVE.W	AmgRtgBdTop,D7
	BEQ.S	.x
	MOVEQ	#0,D0
	MOVE.W	D7,D0
	SUBQ.L	#1,D0
	MULU.L	AmgRtgBpr,D0
	MOVE.L	A3,A1
	ADD.L	D0,A1			; the row just above the picture
	MOVE.W	AmgRtgScale,D2
	SUBQ.W	#1,D2
.tr:	BSR	.band
	SUB.L	AmgRtgBpr,A1
	SUBQ.W	#1,D2
	BPL.S	.tk
	MOVE.W	AmgRtgScale,D2
	SUBQ.W	#1,D2
.tk:	SUBQ.W	#1,D7
	BNE.S	.tr
.x:	RTS
.band:	MOVE.L	AmgRtgBdCf,D1		; a whole row, A1, row D2 of its line
	CMP.W	AmgRtgBdNr,D2
	BCS.S	.bu
	MOVE.L	AmgRtgBdCs,D1
.bu:	MOVE.L	A1,A0
	MOVE.W	AmgRtgScrW,D0
	BRA.S	AmgRtgBdFill

; D4.W = a colour, D5.W = the colour of the line below -> AmgRtgBdCf (it, twice) and AmgRtgBdCs
; (its scanline rows, twice, as AmgRtgScRow makes them). D0/A0 used.
AmgRtgBdCols:
	MOVE.W	D4,D0
	SWAP	D0
	MOVE.W	D4,D0
	MOVE.L	D0,AmgRtgBdCf
	MOVE.L	D0,AmgRtgBdCs
	IFD	AMG_RTGSCAN
	TST.B	AmgRtgScanOn
	BEQ.S	.x
	LEA	AmgRtgScT+65536*2,A0
	MOVE.L	(A0,D4.W*4),D0
	TST.B	AmgRtgScBl
	BEQ.S	.s
	ADD.L	(A0,D5.W*4),D0		; Blended: h(line) + h(the line below)
	TST.B	AmgRtgScRol
	BEQ.S	.s
	ROL.W	#8,D0			; PC byte order: the sum's bytes swapped back
	SWAP	D0
	ROL.W	#8,D0
.s:	MOVE.L	D0,AmgRtgBdCs
.x:
	ENDC
	RTS

; A1 = a screen row, D1.L = the colour twice: the row's left and right strips. D0/A0 used.
AmgRtgBdSides:
	MOVE.L	A1,A0
	MOVE.W	AmgRtgBdLeft,D0
	BSR.S	AmgRtgBdFill
	MOVE.W	AmgRtgBdRx,D0
	LEA	(A1,D0.W*2),A0
	MOVE.W	AmgRtgBdRw,D0
; A0 = the first pixel, D0.W = pixels, D1.L = the colour twice. D0/A0 used.
AmgRtgBdFill:
	TST.W	D0
	BLE.S	.x
	MOVE.L	D2,-(SP)
	MOVE.L	A0,D2
	BTST	#1,D2			; a word first, then longs
	BEQ.S	.al
	MOVE.W	D1,(A0)+
	SUBQ.W	#1,D0
.al:	MOVE.W	D0,D2
	LSR.W	#4,D0
	BRA.S	.e16
.l16:	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
.e16:	DBF	D0,.l16
	MOVE.W	D2,D0
	AND.W	#15,D0
	LSR.W	#1,D0			; C: an odd pixel at the end
	SCS	D2
	BRA.S	.e2
.l2:	MOVE.L	D1,(A0)+
.e2:	DBF	D0,.l2
	TST.B	D2
	BEQ.S	.r
	MOVE.W	D1,(A0)+
.r:	MOVE.L	(SP)+,D2
.x:	RTS

	IFD	AMG_BDTEST
	IFD	AUTOTEST
; ---- test builds (AutoTest's stops, after AmgRtgAuto; registers kept): the shown page's border,
; "@B <screen w> <h> <top> <left> <scale> <lines> <width>", then for each picture line whose
; values differ from the line above "@B <line> <left upper> <left lower> <right upper> <right
; lower> <the picture's first pixel> <side pixels unlike their row's end pixel>" (the line's first
; and last row; hex words), then "@B T <rows> <the lowest row> <the top row> <pixels unlike their
; row's first>" and "@B U ..." (below: its first row and last row).
AmgRtgBdDump:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	TST.B	AmgRtgOn
	BEQ	.x
	BSR	AmgRtgBdGeo
	MOVE.L	AmgRtgMem,A3
	IFD	AMG_RTGDBUF
	TST.B	AmgRtgLastPg
	BEQ.S	.q0
	ADD.L	AmgRtgPgOff,A3
.q0:
	ENDC
	MOVE.L	AmgRtgBpr,D6
	LEA	AmgRtgTxt,A1
	MOVE.B	#"@",(A1)+
	MOVE.B	#"B",(A1)+
	MOVE.W	AmgRtgScrW,D0
	BSR	.hx
	MOVE.W	AmgRtgScrH,D0
	BSR	.hx
	MOVE.W	AmgRtgBdTop,D0
	BSR	.hx
	MOVE.W	AmgRtgBdLeft,D0
	BSR	.hx
	MOVE.W	AmgRtgScale,D0
	BSR	.hx
	MOVE.W	AmgRtgPH,D0
	BSR	.hx
	MOVE.W	AmgRtgPW,D0
	BSR	.hx
	BSR	.put
	MOVEQ	#0,D0
	MOVE.W	AmgRtgBdTop,D0
	MULU.L	D6,D0
	MOVE.L	A3,A2
	ADD.L	D0,A2			; A2 = the line's first row
	LEA	AmgRtgBdPrev,A5
	MOVEQ	#0,D7
.ln:	LEA	AmgRtgBdCur,A4
	MOVE.W	(A2),(A4)		; left upper
	MOVEQ	#0,D0
	MOVE.W	AmgRtgScale,D0
	SUBQ.W	#1,D0
	MULU.L	D6,D0
	MOVE.W	(A2,D0.L),2(A4)		; left lower
	MOVE.W	AmgRtgScrW,D1
	SUBQ.W	#1,D1
	ADD.W	D1,D1
	MOVE.L	A2,A0
	ADD.W	D1,A0
	MOVE.W	(A0),4(A4)		; right upper
	MOVE.W	(A0,D0.L),6(A4)		; right lower
	MOVE.W	AmgRtgBdLeft,D1
	MOVE.W	(A2,D1.W*2),8(A4)	; the picture's first pixel
	MOVEQ	#0,D3			; side pixels unlike their row's end
	MOVE.L	A2,A0
	MOVE.W	AmgRtgScale,D5
	SUBQ.W	#1,D5
.r:	MOVE.W	(A0),D1			; left strip
	MOVE.W	AmgRtgBdLeft,D2
	MOVE.L	A0,A6
	BRA.S	.le
.lc:	CMP.W	(A6)+,D1
	BEQ.S	.le
	ADDQ.W	#1,D3
.le:	DBF	D2,.lc
	MOVE.W	AmgRtgScrW,D2		; right strip
	SUBQ.W	#1,D2
	MOVE.W	(A0,D2.W*2),D1
	MOVE.W	AmgRtgBdRx,D2
	LEA	(A0,D2.W*2),A6
	MOVE.W	AmgRtgBdRw,D2
	BRA.S	.re
.rc:	CMP.W	(A6)+,D1
	BEQ.S	.re
	ADDQ.W	#1,D3
.re:	DBF	D2,.rc
	ADD.L	D6,A0
	DBF	D5,.r
	MOVE.W	D3,10(A4)
	TST.W	D7			; the first line always
	BEQ.S	.pr
	MOVEQ	#6-1,D0			; the same as the line above: nothing printed
	MOVE.L	A4,A0
	MOVE.L	A5,A6
.cm:	CMPM.W	(A0)+,(A6)+
	DBNE	D0,.cm
	BEQ.S	.nx
.pr:	MOVE.L	(A4),(A5)
	MOVE.L	4(A4),4(A5)
	MOVE.L	8(A4),8(A5)
	LEA	AmgRtgTxt,A1
	MOVE.B	#"@",(A1)+
	MOVE.B	#"B",(A1)+
	MOVE.W	D7,D0
	BSR	.hx
	MOVEQ	#6-1,D4
	MOVE.L	A4,A6
.pv:	MOVE.W	(A6)+,D0
	BSR	.hx
	DBF	D4,.pv
	BSR	.put
.nx:	ADD.L	AmgRtgBdLs,A2
	ADDQ.W	#1,D7
	CMP.W	AmgRtgPH,D7
	BCS	.ln
	MOVE.W	AmgRtgBdTop,D4		; the band above: rows 0 .. top-1
	MOVE.L	A3,A2
	MOVEQ	#"T",D5
	BSR	.band
	MOVE.W	AmgRtgPH,D4		; the band below
	MULU	AmgRtgScale,D4
	ADD.W	AmgRtgBdTop,D4
	MOVEQ	#0,D0
	MOVE.W	D4,D0
	MULU.L	D6,D0
	MOVE.L	A3,A2
	ADD.L	D0,A2
	NEG.W	D4
	ADD.W	AmgRtgScrH,D4
	MOVEQ	#"U",D5
	BSR	.band
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
; D4.W rows from A2, D5 the letter
.band:	LEA	AmgRtgTxt,A1
	MOVE.B	#"@",(A1)+
	MOVE.B	#"B",(A1)+
	MOVE.B	#" ",(A1)+
	MOVE.B	D5,(A1)+
	MOVE.W	D4,D0
	BSR	.hx
	TST.W	D4
	BEQ.S	.bp
	MOVE.W	(A2),D0			; its first row's colour
	MOVE.L	A2,A0
	MOVEQ	#0,D3
	MOVE.W	D4,D5
	SUBQ.W	#1,D5
.br:	MOVE.W	(A0),D1
	MOVE.L	A0,A6
	MOVE.W	AmgRtgScrW,D2
	BRA.S	.be
.bc:	CMP.W	(A6)+,D1
	BEQ.S	.be
	ADDQ.W	#1,D3
.be:	DBF	D2,.bc
	MOVE.W	D1,D7			; (the last row's colour)
	ADD.L	D6,A0
	DBF	D5,.br
	BSR.S	.hx			; the first row
	MOVE.W	D7,D0
	BSR.S	.hx			; the last row
	MOVE.W	D3,D0
	BSR.S	.hx
.bp:	BSR.S	.put
	RTS
.hx:	MOVE.B	#" ",(A1)+		; D0.W in hex
	MOVEQ	#4-1,D2
.hn:	ROL.W	#4,D0
	MOVEQ	#15,D1
	AND.W	D0,D1
	MOVE.B	.dig(PC,D1.W),(A1)+
	DBF	D2,.hn
	RTS
.put:	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AmgRtgTxt,A0
	JMP	AutoPuts
.dig:	DC.B	"0123456789ABCDEF"
	EVEN
	ENDC
	ENDC

	SECTION	AmgRtgBdBss,BSS
AmgRtgBdL:	DS.W	224		; the frame's border colour per picture line
AmgRtgBdP:	DS.W	AMGRB_N*2	; what each page shows: the lines' sides, the top band, the bottom
AmgRtgBdCf:	DS.L	1		; a colour twice
AmgRtgBdCs:	DS.L	1		; its scanline rows' colour twice
AmgRtgBdLs:	DS.L	1		; bytes in a picture line's rows
AmgRtgBdTop:	DS.W	1		; the picture's first row
AmgRtgBdLeft:	DS.W	1		; its first column (the left strip's width)
AmgRtgBdRx:	DS.W	1		; the right strip's first column
AmgRtgBdRw:	DS.W	1		; its width
AmgRtgBdNr:	DS.W	1		; a line's rows in its own colour
	IFD	AMG_BDTEST
AmgRtgBdCur:	DS.W	6
AmgRtgBdPrev:	DS.W	6
	ENDC
	ENDC

	IFD	AMG_AGABL
	SECTION	AmgAgaBdCode,CODE

; ---- ActCopperLine's AcCoRutRGBfin (JSR, for SUBQ.W #1,A0 + MOVE.L A0,TabRasRGBcnt): A0 one past
; the first entry that is not this line's, A3 = the copper options list after this line's colour
; writes, D7 = the line. When one of the line's raster palette writes is the backdrop's entry and
; the border shows it (Master System, Black Border off), bank 0's COLOR00 gets the colour too (the
; last such write's), when it differs from what COLOR00 already holds this frame and the options
; list has room. D1/D2/A1 used (free there); A7 is ActCopperLine's stack (Juan's AcCoRut pushes
; on it too).
AmgAgaBdLn:
	SUBQ.W	#1,A0
	MOVE.L	TabRasRGBcnt,A1		; this line's first entry
	MOVE.L	A0,TabRasRGBcnt
	CMP.L	#TabRasRGB,A1		; the log's first entry (ActCopperLine starts there each frame):
	BNE.S	.fr			; the frame's first line with colour writes
	MOVE.W	#-1,AmgAgaBdC		; nothing written into COLOR00 yet this frame
.fr:
	TST.B	Regs+Consola		; Game Gear: its border stays black (AMG_GGBORDER)
	BNE	.x
	BTST	#5,BpCon3+3		; BRDRBLNK (Black Border): the border blank
	BNE	.x
	MOVEQ	#$0F,D2
	AND.B	VDPRegs+7,D2
	OR.B	#$10,D2			; the backdrop's entry
	MOVEQ	#0,D1
.s:	CMP.L	A0,A1
	BCC.S	.f
	CMP.B	1(A1),D2
	BNE.S	.n
	MOVE.W	2(A1),D1
	BSET	#31,D1
.n:	ADDQ.L	#4,A1
	BRA.S	.s
.f:	TST.L	D1
	BPL.S	.x
	MOVE.W	D1,D2			; the colour as AcCoRutRGB converts it
	MOVEQ	#0,D1
	BFINS	D2,D1{20:2}		; R
	LSR.B	#2,D2
	BFINS	D2,D1{24:2}		; G
	LSR.B	#2,D2
	BFINS	D2,D1{28:2}		; B
	IFD	AMG_PALFULL
	MOVE.W	D1,D2
	LSR.W	#2,D2
	OR.W	D2,D1
	ENDC
	CMP.W	AmgAgaBdC,D1		; COLOR00 has it already (an earlier line of this frame)
	BEQ.S	.x
	MOVE.L	A3,D2			; room in the options list (Juan's lines after this one too)
	SUB.L	CopperOptsDos,D2
	CMP.L	#AMGBL_ROOM,D2
	BCC.S	.x
	MOVE.W	D1,AmgAgaBdC
	MOVE.W	BpCon3+2,D2
	AND.W	#$1FFF,D2
	MOVE.W	#$0106,(A3)+		; BPLCON3 bank 0
	MOVE.W	D2,(A3)+
	MOVE.W	#$0180,(A3)+		; COLOR00: the border
	MOVE.W	D1,(A3)+
	OR.W	#$2000,D2
	MOVE.W	#$0106,(A3)+		; BPLCON3 bank 1 again (the picture's colour writes)
	MOVE.W	D2,(A3)+
.x:	RTS
AmgAgaBdC:	DC.W	-1		; the colour written into COLOR00 this frame (-1: none)
	IFD	AMG_M224		; an options list (Main's CopperOpts0 / 1) less 64 bytes: three
AMGBL_ROOM	= 1216*8*2-64		; moves of ours, then the line's return and Juan's next lines
	ELSE
AMGBL_ROOM	= 1024*8*2-64
	ENDC

; ---- Inter's vertical blank path (JSR, for ADDQ.W #1,IntFpsConta; level 3, SR $2700, the
; supervisor stack): the same, then bank 0's COLOR00 = the coming frame's backdrop (BkBor's colour,
; which PoneSystem / AmgLcol set in the copper interrupt before). The copper writes it only at the
; show-fps strip (line $31), so the border lines above kept the last colour of the frame before:
; with the per-line colours above that is the bottom's (Space Harrier: green over the sky). On a
; TV the top border shows the backdrop the frame starts with. Every register kept.
AmgAgaBdVb:
	ADDQ.W	#1,IntFpsConta
	TST.B	Regs+Consola		; Game Gear: black (AMG_GGBORDER)
	BNE.S	.x
	CMP.W	#$0180,BkBor		; Black Border off (AmgLcol's COLOR00 write)
	BNE.S	.x
	MOVE.L	D0,-(SP)
	MOVE.W	BpCon3+2,D0
	BTST	#5,D0			; BRDRBLNK
	BNE.S	.p
	AND.W	#$1FFF,D0
	MOVE.W	D0,$DFF106		; BPLCON3 bank 0
	MOVE.W	BkBor+2,$DFF180		; COLOR00
	OR.W	#$2000,D0
	MOVE.W	D0,$DFF106		; bank 1, as the frame before left it
.p:	MOVE.L	(SP)+,D0
.x:	RTS
	ENDC

	IFD	AMG_BBONCE
	SECTION	AmgBbOnceCode,CODE
; ---- AmgFrmPrefsUp, a file without 2.2's marker (JSR, for CLR.W DirPrefs+$128): V.Lines Auto as
; before, and Black Border off.
AmgBbOnce:
	CLR.W	DirPrefs+$128
	CLR.B	DirPrefs+$09
	RTS
	ENDC

	IFD	AMG_BATDRW
	SECTION	AmgBatDrwCode,CODE
; ---- AmgDrawers (JSR, for JSR AmgStDrw): the save state drawer, then the Save VRAM requester's
; (prefs $300). OS alive. Keeps every register.
AmgBatDrw:
	JSR	AmgStDrw
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	MOVE.L	_DosBase,A6
	LEA	DirPrefs+$300,A2
	TST.B	(A2)
	BNE.S	.own
	LEA	AmgBatNm(PC),A0		; Juan's default (at $302): "Battery", when it is there
	JSR	AmgStLock
	BNE.S	.cp
	BRA.S	.pd
.own:	MOVE.L	A2,A0			; a drawer of the user's own: as AMG_DRAWERS
	JSR	AmgStLock
	BNE.S	.x
.pd:	LEA	AmgBatPd(PC),A0
.cp:	MOVE.B	(A0)+,(A2)+
	BNE.S	.cp
.x:	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS
AmgBatNm:	DC.B	"Battery",0
AmgBatPd:	DC.B	"PROGDIR:",0
	CNOP	0,4
	ENDC
