; AmgAgaLine.asm: 2.2, AMG_AGALINE - the AGA picture from the VDP as it is at the end of the
; visible lines, and the sprites from the sprite table each line used (the owner, 4 Dec 2026, "Do it
; for 2.2": Gunstar Heroes on the AGA program; docs/timing-research.md section 14).
;
; The console draws every line from the VDP as it is at that line. v0.8's AGA program draws the
; whole frame at one moment, from the name table, patterns and sprite table in VRAM and register
; 5 (the sprite table's place) as they are then. Two things here bring that moment and the sprite
; table closer to the console's:
;
; 1. The moment. v0.8 draws on line 193 (the frame flag's line). On a Game Gear only lines 24-167
;    (40-183 at 224 lines) reach the LCD, and on the Master System the picture ends with line 191
;    (223); a game may already write the NEXT frame's patterns and sprite table in the lines in
;    between (Gunstar Heroes blanks the display at line 168 and uploads its next frame's sprite
;    patterns and table in lines 168-192). The frame is now drawn at the start of the first line
;    after the visible ones: 168 (184) on the Game Gear, 192 (224) on the Master System. All of
;    v0.8's frame step moves there (Emula1Frame: background, sprites, copper list, the Amiga-side
;    wait and copy, the sound registers, the fps figure; and the test builds' AutoFrame); the Z80
;    side does not move: the frame flag, the menu key's exit and the line after it stay on line
;    193 (225). Speed Fast's hold on line 192 comes after the draw (the draw is done once).
;
; 2. The sprite table. Register 5 written in the picture with a new value starts a segment on the
;    next line (as the scroll writes in Main's raster table, logged at CurLine + 1); each segment's
;    sprites are drawn into the sprite buffer only on its own lines, from its own table (Gunstar
;    Heroes in play: the status bar's table at $1F00 at the top, the player's and the enemies' at
;    $3F00 from line 100 or 124 down, the split moving with the scene). A value written
;    after the draw is the next frame's first. With one segment (no change in the picture, every
;    game but Gunstar Heroes in the 115-game baseline, bar one frame of Flight of Pigarus with the
;    display off) v0.8's sprite pass runs as before, so the
;    cost is one compare per register 5 write and one test a frame. Registers 6 (pattern base) and
;    1 (size, zoom) are not followed per line: in the baseline register 6 is written in the
;    picture in one frame of two games (Land of Illusion GG; Flight of Pigarus, display off)
;    (Back to the Future Part III's title, outside the baseline, does it every frame: AMG_AGAR6
;    below follows it), register 1's size bits only with the display off or switched on by the same write
;    (one frame at a screen change; Mesen sweep, docs/timing-research.md section 14), which this
;    frame-at-once picture does not follow anyway. Not modelled either: the 8-sprites-a-line
;    limit (v0.8 draws all of them), register 1's display on/off per line (stage 2b).
;
; Not in the RTG program (AMG_RTG): it draws every line as it ends (AmgRtg.asm), and its AGA
; fallback keeps v0.8's frame, so its program does not change.
; Layout: Juan's sites change only immediates or a branch for a NOP of the same size (EscribeSpr's
; start, VDPRuts entry 5, EsContinue's call to AmgFrameSet; Amg10's AmgM224Set's call to
; AmgFrameTab), and this is the program's last hunk, so every other hunk keeps its size and
; address (the 68030's caches make the speed depend on them; see AmgStack.asm).
; Save states: the segments are not saved; a state loaded in the middle of a frame starts with one
; segment (register 5 as loaded), so at most that frame's sprites above the load point use it.

; AMG_AGAR6 (2.2, the owner 6 Dec 2026, "Start the BTTF traces"; docs/timing-research.md section 15):
; register 6 (the sprite patterns at $0000 or $2000) followed per line as well, each segment
; drawing its sprites from its own patterns. Back to the Future Part III's title takes the
; arrow beside BACK from $0000 (register 6 $FB, lines 0-69) and the PART lettering from $2000
; ($FF, written by its line interrupt in line 68); one value for the frame drew the arrow from
; the wrong patterns. The line a new value starts on is the console's: the VDP fetches the
; patterns of a line's sprites in the line before it, from its cycle 264 (MacDonald; Mesen 2
; SmsVdp::LoadSpriteTilesSms, cycles 264-325). AMG's line starts where the console's line
; counter steps (its cycle 316 of the line before), so that fetch is 193 Z80 cycles into AMG's
; line: a write that lands before it shows from the next line, a later one from the line after
; (BTTF's: line 70, as Mesen). The write lands at the end of its OUT, ~10 cycles after the
; count is read: AMGAP_LATE. Register 5 then also goes through AmgAgaPut (a segment may start
; two lines on, so a register 5 write in the same line goes in before it); its line stays the
; next one, as AMG_AGALINE has it. The RTG program does not change.
AMGAP_LATE	= 45			; (A3) at the OUT's start: 228 - 193 + 10
	IFD	AMG_AGAR6
	IFND	AMG_AGALINE
	FAIL	"AMG_AGAR6 needs AMG_AGALINE"
	ENDC
	ENDC

	IFND	AMG_FRAME
	FAIL	"AMG_AGALINE needs AMG_FRAME (the line table)"
	ENDC
	IFND	AMG_TMSMODES
	FAIL	"AMG_AGALINE needs AMG_TMSMODES (EscribeSpr's hook)"
	ENDC

AMGAL_MAX	= 32			; segments a frame (more: the last one takes the later values)

	SECTION	AmgAgaLineCode,CODE

; ---- Main's EsContinue (Power ON, Continue, Load Frozen) instead of AmgFrameSet: the frame, then
; the draw line and one segment from the registers as they are. All registers kept.
AmgAgaSet:
	JSR	AmgFrameSet
	BSR.S	AmgAgaPatch
	SF	AmgAgaDone
	BRA	AmgAgaSeg1

; ---- Amg10's AmgM224Set instead of AmgFrameTab (the height changed). All registers kept.
AmgAgaTab:
	JSR	AmgFrameTab
;	(on into AmgAgaPatch)

; ---- JumpCurLine: the draw on the first line after the visible ones (AmgAgaGo, then the line's
; own entry), the frame flag's line without the draw (AmgAgaVbl). AmgFrameTab has just made the
; entries from line 192 on; lines 168 and 184 are put back to a picture line first. All
; registers kept.
AmgAgaPatch:
	MOVEM.L	D0/A0,-(SP)
	LEA	JumpCurLine,A0
	MOVE.L	#MiraInterBuc,168*4(A0)
	MOVE.L	#MiraInterBuc,184*4(A0)
	MOVE.W	#192,D0			; Master System: the picture's lines end at 192 (224)
	TST.B	AmgM224On
	BEQ.S	.h
	MOVE.W	#224,D0
.h:	MOVE.L	#AmgAgaVbl,4(A0,D0.W*4)	; 193 (225): MiraInter193's place
	TST.B	Regs+Consola
	BEQ.S	.ms
	MOVE.W	AmgGgLine,D0		; Game Gear: the LCD's last line + 1, 168 (184)
	ADD.W	#144,D0
.ms:	MOVE.W	D0,AmgAgaLn
	MOVE.L	(A0,D0.W*4),AmgAgaNext
	MOVE.L	#AmgAgaGo,(A0,D0.W*4)
	MOVEM.L	(SP)+,D0/A0
	RTS

; ---- The draw line's entry (from MiraInter, D1 = CurLine): v0.8's frame step as MiraInter193
; makes it, once a frame, then the line's own entry.
	CNOP	0,4
AmgAgaGo:
	TST.B	AmgAgaDone		; Speed Fast holds line 192: drawn once
	BNE.S	.on
	ST	AmgAgaDone
	MOVEM.L	D0-D7/A0-A7,Bufer(A3)
	LEA	BufBasura,A7
	JSR	Emula1Frame
	IFD	AUTOTEST
	JSR	AutoFrame
	ENDC
	BSR.S	AmgAgaSeg1		; the next frame starts with the registers as they are now
	LEA	Regs,A3
	MOVEM.L	Bufer(A3),D0-D7/A0-A7
.on:	JMP	([AmgAgaNext])

; ---- MiraInter193's place (the frame flag's line): its menu key check, then InterVer.
	CNOP	0,4
AmgAgaVbl:
	SF	AmgAgaDone
	TST.B	SalirMenu(A3)		; Mira si hay que Salir (ESC)
	BEQ.S	.v
	JMP	InterSalir
.v:	JMP	InterVer

; ---- One segment, register 5 as it is now. All registers kept.
AmgAgaSeg1:
	MOVE.W	#1,AmgAgaN
	CLR.W	AmgAgaSeg
	MOVE.B	VDPRegs+5,AmgAgaSeg+2
	MOVE.B	VDPRegs+5,AmgAgaCur5
	IFD	AMG_AGAR6
	MOVE.B	VDPRegs+6,AmgAgaSeg+3	; and register 6
	MOVE.B	VDPRegs+6,AmgAgaCur6
	ENDC
	RTS

; ---- VDPRuts entry 5 (Main's EsVDP, after the register is stored; D1.L = 5, D2 swapped as for
; every VDPRuts routine, D1 and A4 free). A new value in the picture starts a segment on the next
; line; after the draw it is the next frame's first.
	CNOP	0,4
AmgAgaR5:
	MOVE.B	VDPRegs+5,D1
	CMP.B	AmgAgaCur5,D1
	BNE.S	.chg
	SWAP	D2
	RTS
.chg:	MOVE.B	D1,AmgAgaCur5
	TST.B	AmgAgaDone
	BNE.S	.next
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgAgaLn,D1
	BCC.S	.next
	ADDQ.W	#1,D1			; from the next line
	IFD	AMG_AGAR6
	MOVEM.L	D0/D3-D4/A0-A1,AmgAgaRegs	; (A7 is the Z80's page pointer, no stack here)
	MOVEQ	#2,D0
	MOVE.B	AmgAgaCur5,D3
	MOVE.L	#AmgAgaBack,AmgAgaRet
	BRA	AmgAgaPut
	ENDC
	MOVE.W	AmgAgaN,A4
	ADD.W	A4,A4
	ADD.W	A4,A4
	ADD.L	#AmgAgaSeg-4,A4		; the last segment
	CMP.W	(A4),D1
	BEQ.S	.same			; it starts on this line too: its value changes
	CMP.W	#AMGAL_MAX,AmgAgaN
	BCC.S	.same			; full: the last one takes it
	ADDQ.W	#1,AmgAgaN
	ADDQ.W	#4,A4
	MOVE.W	D1,(A4)
.same:	MOVE.B	AmgAgaCur5,2(A4)
	SWAP	D2
	RTS
.next:	MOVE.B	AmgAgaCur5,AmgAgaSeg+2		; drawn already: from the next frame's first line
	SWAP	D2
	RTS

	IFD	AMG_AGAR6
; ---- VDPRuts entry 6 (as entry 5 above). A new value in the picture starts a segment on the
; next line when it lands before the next line's sprite pattern fetch, else on the line after.
	CNOP	0,4
AmgAgaR6:
	MOVE.B	VDPRegs+6,D1
	CMP.B	AmgAgaCur6,D1
	BNE.S	.chg
	SWAP	D2
	RTS
.chg:	MOVE.B	D1,AmgAgaCur6
	TST.B	AmgAgaDone
	BNE.S	.next
	MOVE.W	CurLine(A3),D1
	CMP.W	AmgAgaLn,D1
	BCC.S	.next
	MOVEM.L	D0/D3-D4/A0-A1,AmgAgaRegs
	ADDQ.W	#1,D1			; the next line's patterns not fetched yet
	CMP.W	#AMGAP_LATE,(A3)	; the line's Z80 cycles left at the OUT
	BGT.S	.early
	ADDQ.W	#1,D1			; fetched already: from the line after
.early:	MOVEQ	#3,D0
	MOVE.B	AmgAgaCur6,D3
	MOVE.L	#AmgAgaBack,AmgAgaRet
	BRA.S	AmgAgaPut
.next:	MOVE.B	AmgAgaCur6,AmgAgaSeg+3		; drawn already: from the next frame's first line
	SWAP	D2
	RTS

; ---- Register byte D0.W (2 = register 5, 3 = register 6) of the segments = D3.B from line D1.W
; on (at most the draw line). The segments stay in line order: a later segment's value changes
; too (a write that shows from line s holds for every line after it); the one that covers line
; s takes it when it starts there, else a new one starts at s (full: the covering one takes it).
; Back through AmgAgaRet. D0/D1/D3/D4/A0/A1/A4 used.
AmgAgaPut:
	CMP.W	AmgAgaLn,D1
	BLS.S	.s
	MOVE.W	AmgAgaLn,D1
.s:	LEA	AmgAgaSeg,A0
	MOVE.W	AmgAgaN,D4
	LEA	-4(A0,D4.W*4),A4	; the last segment
.find:	CMP.W	(A4),D1
	BCC.S	.found			; (segment 0 starts on line 0)
	MOVE.B	D3,(A4,D0.W)
	SUBQ.L	#4,A4
	BRA.S	.find
.found:	BEQ.S	.set
	CMP.W	#AMGAL_MAX,D4
	BCC.S	.set
	LEA	(A0,D4.W*4),A0		; past the last
	LEA	4(A4),A1		; the new one's place: the ones from there up by one
.mv:	CMP.L	A1,A0
	BLS.S	.put
	MOVE.L	-4(A0),(A0)
	SUBQ.L	#4,A0
	BRA.S	.mv
.put:	MOVE.L	(A4),(A1)		; the covering one's values, from line s
	MOVE.W	D1,(A1)
	MOVE.B	D3,(A1,D0.W)
	ADDQ.W	#1,AmgAgaN
	JMP	([AmgAgaRet])
.set:	MOVE.B	D3,(A4,D0.W)
	JMP	([AmgAgaRet])

; AmgAgaR5 / AmgAgaR6 after AmgAgaPut
AmgAgaBack:
	MOVEM.L	AmgAgaRegs,D0/D3-D4/A0-A1
	SWAP	D2
	RTS
	ENDC

; ---- EscribeSpr's start (Main, IFD AMG_AGAL): TMS modes to AmgTmsSpr as before; one segment to
; v0.8's mode 4 pass (AmgTmsS1); more to the pass per segment.
	CNOP	0,4
AmgAgaSpr:
	BTST	#2,VDPRegs+0
	BNE.S	.m4
	JMP	AmgTmsSpr
.m4:	CMP.W	#1,AmgAgaN
	BHI.S	AmgAgaSegs
	JMP	AmgTmsS1

; v0.8's mode 4 sprite pass (EscribeSpr), once per segment: the same sprites, order, masks and
; buffer, each sprite's rows limited to the segment's lines (buffer row = line + 15, as v0.8:
; sprite Y = $FF starts on line 0, row 15; PrintSprChip copies from row 15).
AmgAgaSegs:
	MOVE.L	#$00FE000F,D7		; 8x16: tile bit 0 clear, 16 rows
	BTST	#1,VDPRegs+1
	BNE.S	.s16
	MOVE.L	#$00FF0007,D7
.s16:	MOVEQ	#8,D6			; register 0 bit 3: sprites 8 to the left
	BTST	#3,VDPRegs+0
	BNE.S	.r8
	MOVEQ	#0,D6
.r8:	LEA	VRAM,A0			; patterns: register 6 bit 2
	BTST	#2,VDPRegs+6
	BEQ.S	.p0
	ADD.W	#$2000,A0
.p0:	LEA	PantSprFast,A2
	MOVE.L	#AmgAgaSeg,AmgAgaSp
	MOVE.W	AmgAgaN,AmgAgaSc
.seg:	MOVE.L	AmgAgaSp,A1
	MOVE.W	(A1),D5			; rows: first = line + 15, end (high word) = next line + 15
	ADD.W	#15,D5
	SWAP	D5
	MOVE.W	AmgAgaLn,D5
	CMP.W	#1,AmgAgaSc
	BEQ.S	.last
	MOVE.W	4(A1),D5
.last:	ADD.W	#15,D5
	SWAP	D5
	IFD	AMG_AGAR6
	LEA	VRAM,A0			; the segment's patterns: its register 6, bit 2
	BTST	#2,3(A1)
	BEQ.S	.q0
	ADD.W	#$2000,A0
.q0:
	ENDC
	MOVEQ	#0,D0
	MOVE.B	2(A1),D0		; the segment's register 5: the table at (value << 7) & $3F00
	LSL.W	#7,D0
	AND.W	#$3F00,D0
	LEA	VRAM,A4
	ADD.W	D0,A4
	MOVEQ	#64,D3			; sprites in the table: 64 at 224 lines, else up to Y = $D0
	TST.B	AmgM224On
	BNE.S	.cnt
	MOVEQ	#0,D3
.d0:	CMP.B	#$D0,(A4,D3.W)
	BEQ.S	.cnt
	ADDQ.W	#1,D3
	CMP.W	#64,D3
	BCS.S	.d0
.cnt:	TST.B	DirPrefs+$1C		; Sprites Priorities: last to first, each masking those under it
	BEQ.S	.nopri
	SUBQ.W	#1,D3
	BMI.S	.nxt
.pl:	BSR.S	AmgAgaRows
	BMI.S	.pn
	BSR	AmgAgaPutP
.pn:	DBF	D3,.pl
	BRA.S	.nxt
.nopri:	MOVE.W	D3,D4			; first to last, ORed
	BEQ.S	.nxt
	MOVE.W	D3,AmgAgaNs
	MOVEQ	#0,D3
.nl:	BSR.S	AmgAgaRows
	BMI.S	.nn
	BSR	AmgAgaPutN
.nn:	ADDQ.W	#1,D3
	CMP.W	AmgAgaNs,D3
	BCS.S	.nl
.nxt:	ADDQ.L	#4,AmgAgaSp
	SUBQ.W	#1,AmgAgaSc
	BNE	.seg
	RTS

; Sprite D3 of the table at A4 against the segment's rows (D5: end high, first low). Drawn: D0 =
; its first row, D4 = the first row drawn, D1 = rows drawn - 1, A5 = its X / tile pair, N clear.
; Not drawn: N set. As v0.8, a sprite is drawn when Y + 16 (byte) is below AmgSprLim.
AmgAgaRows:
	MOVEQ	#0,D0
	MOVE.B	(A4,D3.W),D0
	ADD.B	#16,D0
	CMP.W	AmgSprLim,D0
	BCC.S	.no
	MOVE.W	D0,D4
	CMP.W	D5,D4			; first drawn = max(first row, segment's first)
	BCC.S	.f
	MOVE.W	D5,D4
.f:	SWAP	D5
	MOVE.W	D0,D1
	ADD.W	D7,D1
	ADDQ.W	#1,D1			; end = min(first row + height, segment's end)
	CMP.W	D5,D1
	BLS.S	.e
	MOVE.W	D5,D1
.e:	SWAP	D5
	SUB.W	D4,D1
	BLE.S	.no
	SUBQ.W	#1,D1
	LEA	$80(A4,D3.W*2),A5
	TST.W	D3			; N clear (D3 is 0-63)
	RTS
.no:	MOVEQ	#-1,D1
	RTS

; The parts both passes share (v0.8's, from HAZLOb / hazlo): the rows marked for PrintSprChip
; (all of the sprite's, as v0.8), A1 = the first row drawn's place in the buffer, A3 = its pattern
; row, A6 = the shift table, D2 = rows - 1, D0 = 0. D4 = the first row drawn, D0 = the sprite's.
AmgAgaSet1:
	MOVE.W	D1,AmgAgaRw
	LEA	TabBorSprA,A6
	ADD.W	D0,A6
	MOVEQ	#0,D1
	MOVE.B	(A5),D1			; X
	SUB.B	D6,D1
	LEA	TabClrSpr,A1
	MOVE.L	(A1,D1.W*4),D2
	ROR.L	#3,D1
	CMP.W	#8-1,D7
	BEQ.S	.b8
	OR.L	D2,TabBorSprBuc(A6)
	OR.L	D2,(A6)+
	OR.L	D2,TabBorSprBuc(A6)
	OR.L	D2,(A6)+
.b8:	OR.L	D2,TabBorSprBuc(A6)
	OR.L	D2,(A6)+
	OR.L	D2,TabBorSprBuc(A6)
	OR.L	D2,(A6)+
	MOVE.W	D4,D2
	MULU	#36,D2
	ADD.W	D1,D2
	LEA	(A2,D2.L),A1
	MOVEQ	#0,D2
	MOVE.B	1(A5),D2		; tile
	SWAP	D7
	AND.W	D7,D2
	SWAP	D7
	LSL.W	#3,D2
	LEA	(A0,D2.W*4),A3
	MOVE.W	D4,D2
	SUB.W	D0,D2			; rows above the segment
	LEA	(A3,D2.W*4),A3
	CLR.W	D1
	ROL.L	#3,D1
	LSL.W	#6,D1
	LEA	(TablaGfxSpr.L,D1.W*8),A6
	MOVEQ	#0,D0
	MOVE.W	AmgAgaRw,D2
	RTS

; Sprites Priorities (v0.8's SBUC1b): each row masks what is under it.
	CNOP	0,4
AmgAgaPutP:
	BSR.S	AmgAgaSet1
.r:	MOVEQ	#0,D4
	MOVE.B	(A3),D4
	OR.B	1(A3),D4
	OR.B	2(A3),D4
	OR.B	3(A3),D4
	MOVE.W	(A6,D4.L*2),D4
	NOT.W	D4
	MOVE.B	(A3)+,D0
	MOVE.W	(A6,D0.L*2),D1
	AND.W	D4,(A1)
	OR.W	D1,(A1)
	MOVE.B	(A3)+,D0
	MOVE.W	(A6,D0.L*2),D1
	AND.W	D4,(36*256*1)(A1)
	OR.W	D1,(36*256*1)(A1)
	MOVE.B	(A3)+,D0
	MOVE.W	(A6,D0.L*2),D1
	AND.W	D4,(36*256*2)(A1)
	OR.W	D1,(36*256*2)(A1)
	MOVE.B	(A3)+,D0
	MOVE.W	(A6,D0.L*2),D1
	AND.W	D4,(36*256*3)(A1)
	OR.W	D1,(36*256*3)(A1)
	ADD.W	#36,A1
	DBF	D2,.r
	RTS

; No priorities (v0.8's SBUC1): ORed.
	CNOP	0,4
AmgAgaPutN:
	BSR	AmgAgaSet1
.r:	MOVE.B	(A3)+,D0
	BEQ.S	.k0
	MOVE.W	(A6,D0.L*2),D1
	OR.W	D1,(A1)
.k0:	MOVE.B	(A3)+,D0
	BEQ.S	.k1
	MOVE.W	(A6,D0.L*2),D1
	OR.W	D1,(36*256*1)(A1)
.k1:	MOVE.B	(A3)+,D0
	BEQ.S	.k2
	MOVE.W	(A6,D0.L*2),D1
	OR.W	D1,(36*256*2)(A1)
.k2:	MOVE.B	(A3)+,D0
	BEQ.S	.k3
	MOVE.W	(A6,D0.L*2),D1
	OR.W	D1,(36*256*3)(A1)
.k3:	ADD.W	#36,A1
	DBF	D2,.r
	RTS

	CNOP	0,4
AmgAgaNext:	DC.L	MiraInterBuc	; the draw line's own entry (JumpCurLine's, before the patch)
AmgAgaSp:	DC.L	0		; the segment being drawn
AmgAgaN:	DC.W	1		; segments this frame (1-AMGAL_MAX)
AmgAgaLn:	DC.W	192		; the draw line
AmgAgaSc:	DC.W	0		; segments left to draw
AmgAgaNs:	DC.W	0		; sprites in the table (no priorities)
AmgAgaRw:	DC.W	0		; rows - 1 (AmgAgaSet1)
AmgAgaCur5:	DC.B	0		; register 5's value in the latest segment
AmgAgaDone:	DC.B	0		; set: drawn this frame, until the frame flag's line
	IFD	AMG_AGAR6
AmgAgaCur6:	DC.B	0		; register 6's latest value
	CNOP	0,4
AmgAgaRet:	DC.L	0		; AmgAgaPut's way back
AmgAgaRegs:	DS.L	5		; D0/D3/D4/A0/A1 round AmgAgaPut
	ENDC
	CNOP	0,4
AmgAgaSeg:	DS.L	AMGAL_MAX	; per segment: first line (word), register 5 (byte), register 6
					; (byte, AMG_AGAR6; else spare)
