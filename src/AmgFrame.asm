; AmgFrame.asm: 2.2 frame timing, stage 1 of docs/timing-research.md (the owner, 2 Dec 2026: "Go
; ahead"; section 11 "Implemented"). Two switches, each on its own:
;
;  AMG_VBLONCE  The VDP's interrupt line as on the console. The frame flag (status bit 7) is set
;               once a frame, on the line after the picture's last (V counter $C1 / $E1, as
;               Mesen 2 and MacDonald), not on two lines as v0.8 did. /INT is a level: held
;               while (frame flag and register 1 bit 5) or (line flag and register 0 bit 4), so
;               the interrupt comes on any line, at EI (after the next instruction, as the Z80)
;               and at a register 0/1 write that enables a flag already set; a status read
;               clears both flags. Hooks in Main: the line loop (AmgIrqChk), EI, MiraInter
;               (AmgIrqFrcGo), VDPRuts 0/1 (AmgVdpR01 here).
;
;  AMG_FRAME    The console's frame. V.Lines "Auto" (prefs $128 = 0, the default): 228 Z80
;               cycles a line (342 VDP clocks), 262 lines on the NTSC console, 313 on the PAL
;               one, one line loop step a line, and the V counter's jump (port $7E) per region
;               and height. Screen (prefs $0F) picks the console: PAL = the PAL console, NTSC =
;               the NTSC one; a Game Gear is always the NTSC console (there is no PAL Game
;               Gear; Mesen 2 does the same). A typed V.Lines number is v0.8's model exactly:
;               215-cycle lines, line 255 stretched to make the number, the V counter = the
;               line's low byte. Prefs saved before this (no marker at $12B; every one holds
;               V.Lines 289, the gadget's default since 0.8) load as Auto.
;               Speed = Fast CPU (v0.8) stays outside the model: it holds the frame at line
;               192 until the Amiga's next vertical blank, as before.
;
;  AMG_VLCYCLE  (needs AMG_FRAME; the owner, 3 Dec 2026) V.Lines is a cycle gadget like Speed beside
;               it, "Auto" (the default) or "289" (v0.8's frame exactly, as 2.1), instead of a
;               string gadget (where a cleared field meant Auto, but showed nothing). Prefs $128
;               as before: 0 + the marker = Auto, 289 = 289; a file without the marker loads
;               as Auto (as before), one with any other number (typed in the string gadget's
;               test builds) as 289. Takes effect at Power ON and Continue, as before.

	IFD	AMG_FRAME
	IFND	AMG_M224
	FAIL	"AMG_FRAME needs AMG_M224 (the line table by height)"
	ENDC
	IFND	AMG_OLDPREFS
	FAIL	"AMG_FRAME needs AMG_OLDPREFS (the prefs upgrade)"
	ENDC
	ENDC
	IFD	AMG_VLCYCLE
	IFND	AMG_FRAME
	FAIL	"AMG_VLCYCLE needs AMG_FRAME"
	ENDC
; The main window's V.Lines and Speed gadgets (GadToolsBox/AmiMasterGear.s; Juan's 640x212
; numbers, the big RTG menu scales them): Speed's row (143) and height (13) for both. V.Lines
; is 60 wide for "Auto" beside the cycle mark (Juan's string gadget: 98, 46 wide), so it starts
; 2 to the left and Speed (label and gadget) moves 8 right and is 3 narrower ("Turbo" still
; fits with a little room): the row stays inside its box (inner 26-285; Juan's 34-275, now
; 32-280).
AMGVL_X		= 96			; V.Lines (label to its left, as Juan's)
AMGVL_W		= 60
AMGVL_SPX	= 210			; Speed (Juan's 202, 73 wide)
AMGVL_SPW	= 70
AMGVL_OLD	= 289			; the second value: v0.8's frame (prefs $128)
	ENDC

	SECTION	AmgFrameCode,CODE

	IFD	AMG_VBLONCE
; ---- VDPRuts entries 0 and 1 (Main's EsVDP, after the register is stored; D1.L = the
; register, D2 swapped as for every VDPRuts routine). An enable written while its flag is set:
; with interrupts on, the interrupt comes at the end of this OUT (MiraInter's forced check).
AmgVdpR01:
	SWAP	D2
	IFD	AMG_COLECO
	JMP	AmgColVdpR01		; 3.0: the two below, or the ColecoVision's NMI (the same 6 bytes)
AmgVdpR01B	EQU	*
	ELSE
	TST.B	IFF(A3)
	BEQ.S	.x
	ENDC
	MOVE.B	Estado(A3),D1
	AND.B	#$C0,D1
	BEQ.S	.x
	BSET	#7,AmgIrqFrc
	BNE.S	.x
	MOVE.W	(A3),AmgIrqCnt
	SUB.W	#$4000,(A3)		; the line ends at once: MiraInter puts the count back
.x:	RTS

AmgIrqFrc:	DC.B	0		; bit 7: MiraInter checks /INT first (AmgIrqFrcGo in Main)
	CNOP	0,2
AmgIrqCnt:	DC.W	0		; the line's count when the check was asked for (HALT next)
	ENDC

	IFD	AMG_FRAME
AMGF_MAX	= 320			; JumpCurLine entries and TabRasCMDS lines (Main)
AMGF_MARK	= "V"			; prefs $12B: $128 is 0 (Auto) or a typed V.Lines (2.2)

; ---- Power ON and Continue (Main's EsContinue): the model from V.Lines (prefs $128) and
; Screen ($0F), the console from Consola. All registers kept.
AmgFrameSet:
	MOVEM.L	D0-D5/A0-A1,-(SP)
	TST.B	AmgFrmTabs
	BNE.S	.tabs
	BSR	AmgFrmMakeV		; the seven V counter tables, once
	ST	AmgFrmTabs
.tabs:	MOVE.W	DirPrefs+$128,D0
	IFD	AUTOVLINES
	MOVE.W	#AUTOVLINES,D0		; test builds: a typed V.Lines
	ENDC
	MOVE.W	D0,AmgFrmVL
	TST.W	D0
	BEQ.S	.auto
; a typed number: v0.8's model, as its power on sets it (and now Continue too)
	SF	AmgFrmAuto
	MOVE.W	#HPeriod,AmgHPer	; 215
	SUB.W	#256,D0
	BCC.S	.v1
	MOVEQ	#0,D0
.v1:	CMP.W	#$7F,D0
	BCS.S	.v2
	MOVE.W	#$7F,D0
.v2:	AND.W	#$007F,D0
	ADDQ.W	#1,D0
	MULU	#HPeriod,D0
	MOVE.W	D0,Regs+VLines		; line 255's length, as v0.8
	MOVE.W	#256,AmgFrmN
	BRA.S	.tab
.auto:	ST	AmgFrmAuto
	MOVE.W	#228,AmgHPer
	MOVE.W	#262,D1
	TST.B	Regs+Consola		; Game Gear: always the NTSC console
	BNE.S	.n
	TST.B	DirPrefs+$0F		; Screen: 0 PAL, 1 NTSC
	BNE.S	.n
	MOVE.W	#313,D1
.n:	MOVE.W	D1,AmgFrmN
.tab:	BSR	AmgFrameTab
	IFD	AUTOTEST
	IFD	AMG_FRAMETEST
	BSR	AmgFrmReport
	ENDC
	ENDC
	MOVEM.L	(SP)+,D0-D5/A0-A1
	RTS

; ---- JumpCurLine from line 192 to the end: the picture's last lines (224-line frames), the
; line after it (line counter's last count; v0.8's frame flag), the next (the frame drawn; the
; frame flag), the blank lines, then MiraInterFin (the next frame). A typed V.Lines: v0.8's
; table exactly, as AmgM224Set made it. Also from AmgM224Set when the height changes. All
; registers kept.
AmgFrameTab:
	MOVEM.L	D0-D3/A0,-(SP)
	LEA	JumpCurLine+(192*4),A0
	MOVE.W	#192,D3			; the line after the picture
	TST.B	AmgM224On
	BEQ.S	.h
	MOVEQ	#(224-192)-1,D1
.p:	MOVE.L	#MiraInterBuc,(A0)+	; lines 192-223 are shown
	DBF	D1,.p
	MOVE.W	#224,D3
.h:	MOVE.L	#MiraInter192,(A0)+
	MOVE.L	#MiraInter193,(A0)+
	MOVE.W	D3,D0
	ADDQ.W	#2,D0			; D0 = the line
	MOVE.W	#256,D2			; the lines a frame (a typed V.Lines: 0-255, 255 stretched)
	TST.B	AmgFrmAuto
	BEQ.S	.l
	MOVE.W	AmgFrmN,D2
.l:	CMP.W	D2,D0
	BCC.S	.fin
	MOVE.L	#MiraInterBuc3,D1
	CMP.W	#255,D0
	BCC.S	.b255
	CMP.W	#192,D3
	BNE.S	.b2
	CMP.W	#224,D0
	BCC.S	.put
.b2:	MOVE.L	#MiraInterBuc2,D1	; v0.8: the frame interrupt looked at (194-223, 226-254)
	BRA.S	.put
.b255:	TST.B	AmgFrmAuto
	BNE.S	.put
	MOVE.L	#MiraInter255,D1	; v0.8: line 255 lasts the rest of V.Lines
.put:	MOVE.L	D1,(A0)+
	ADDQ.W	#1,D0
	BRA.S	.l
.fin:	CMP.W	#AMGF_MAX,D0
	BCC.S	.end
	MOVE.L	#MiraInterFin,(A0)+
	ADDQ.W	#1,D0
	BRA.S	.fin
.end:	BSR	AmgFrameVSel
	MOVEM.L	(SP)+,D0-D3/A0
	RTS

; ---- The V counter table for port $7E (Main's IN7E reads ([AmgVPtr],CurLine)): v0.8's, or
; the console's for the region and the height in the registers (MacDonald section 11, Mesen
; ReadVerticalCounter). The 240-line picture (M4, M2, M3; PAL only) is not drawn by AMG (192
; lines): only its V counter is. From AmgM224Frame at every frame's start, and AmgFrameTab.
; All registers kept.
AmgFrameVSel:
	MOVEM.L	D0-D1,-(SP)
	MOVEQ	#0,D0			; table 0: v0.8's
	TST.B	AmgFrmAuto
	BEQ.S	.got
	MOVEQ	#1,D0			; 1-3 NTSC, 4-6 PAL: 192, 224, 240 lines
	CMP.W	#313,AmgFrmN
	BNE.S	.r
	MOVEQ	#4,D0
.r:	MOVE.B	VDPRegs+0,D1
	AND.B	#$06,D1
	CMP.B	#$06,D1			; M4 and M2
	BNE.S	.got
	BTST	#3,VDPRegs+1		; M3: 240 lines
	BEQ.S	.m1
	ADDQ.W	#2,D0
	BRA.S	.got
.m1:	BTST	#4,VDPRegs+1		; M1: 224 lines
	BEQ.S	.got
	ADDQ.W	#1,D0
.got:	MULU	#AMGF_MAX,D0
	ADD.L	#AmgFrmVT,D0
	MOVE.L	D0,AmgVPtr
	MOVEM.L	(SP)+,D0-D1
	RTS

; ---- The seven tables: v0.8's (the line's low byte), then for each region and height the
; value is the line up to the last one before the jump, then the line less the frame's lines.
; D0-D5/A0-A1 used.
AmgFrmMakeV:
	LEA	AmgFrmVT,A0
	MOVE.W	#AMGF_MAX-1,D1
	MOVEQ	#0,D0
.j:	MOVE.B	D0,(A0)+
	ADDQ.W	#1,D0
	DBF	D1,.j
	LEA	AmgFrmLim(PC),A1
	MOVEQ	#6-1,D2
.t:	MOVE.W	(A1)+,D3		; lines a frame
	MOVE.W	(A1)+,D4		; the last value before the jump
	MOVEQ	#0,D0
	MOVE.W	#AMGF_MAX-1,D1
.v:	MOVE.W	D0,D5
	CMP.W	D4,D0
	BLS.S	.s
	SUB.W	D3,D5
.s:	MOVE.B	D5,(A0)+
	ADDQ.W	#1,D0
	DBF	D1,.v
	DBF	D2,.t
	RTS
; NTSC 192: 00-DA, D5-FF; 224: 00-EA, E5-FF; 240: 00-FF, 00-05 (the picture rolls).
; PAL 192: 00-F2, BA-FF; 224: 00-FF, 00-02, CA-FF; 240: 00-FF, 00-0A, D2-FF.
AmgFrmLim:	DC.W	262,$DA, 262,$EA, 262,$7FFF, 313,$F2, 313,$102, 313,$10A

; ---- Prefs. After LoadPrefs has copied a file in (Amg10's AmgOldPrefs): without the marker
; it was saved before 2.2's frame timing, where V.Lines held the gadget's "289" (every Save
; Prefs since 0.8, the gadget never read back from the file): Auto.
AmgFrmPrefsUp:
	CMP.B	#AMGF_MARK,DirPrefs+$12B
	BEQ.S	.x
	IFD	AMG_BBONCE
	JSR	AmgBbOnce		; 2.2: the same, and Black Border off once (AmgBorder2.asm)
	ELSE
	CLR.W	DirPrefs+$128
	ENDC
	MOVE.B	#AMGF_MARK,DirPrefs+$12B
.x:
	IFD	AMG_VLCYCLE
	TST.W	DirPrefs+$128		; the cycle gadget: Auto (0) or 289; any other number = 289
	BEQ.S	.c
	MOVE.W	#AMGVL_OLD,DirPrefs+$128
.c:
	ENDC
	RTS

	IFD	AMG_VLCYCLE
; PonPrefs (before the main window is made): the V.Lines cycle gadget from prefs $128, Auto (0)
; or 289 (anything else), as Juan's PonPrefs sets Speed.
AmgFramePon:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	MainMenuPunts,A0
	LEA	MainMenuGTags,A1
	MOVE.W	#GD_Vlines,D0
	MOVE.L	#$8008000F,D1		; GTCY_Active
	MOVEQ	#0,D2
	TST.W	DirPrefs+$128
	BEQ.S	.a
	MOVEQ	#1,D2
.a:	JSR	OverrideTag
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS

; ActuPrefs: the V.Lines cycle gadget's value, 0 Auto, 1 289. Writes prefs $128 and the marker.
AmgFrameActu:
	MOVEM.L	D0-D1/A0,-(SP)
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_Vlines,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	TST.W	D0
	BEQ.S	.auto
	MOVE.W	#AMGVL_OLD,DirPrefs+$128
	BRA.S	.m
.auto:	CLR.W	DirPrefs+$128
.m:	MOVE.B	#AMGF_MARK,DirPrefs+$12B
	MOVEM.L	(SP)+,D0-D1/A0
	RTS
	ELSE
; PonPrefs (before the main window is made): the V.Lines gadget's text from prefs $128,
; "Auto" or the number.
AmgFramePon:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	VlinesString,A0
	MOVE.W	DirPrefs+$128,D0
	BNE.S	.num
	MOVE.B	#"A",(A0)+
	MOVE.B	#"u",(A0)+
	MOVE.B	#"t",(A0)+
	MOVE.B	#"o",(A0)+
	CLR.B	(A0)
	BRA.S	.x
.num:	CMP.W	#9999,D0
	BLS.S	.d
	MOVE.W	#9999,D0
.d:	LEA	AmgFrmDig+6(PC),A1
	CLR.B	-(A1)
	AND.L	#$FFFF,D0
.dl:	DIVU	#10,D0
	SWAP	D0
	ADD.B	#"0",D0
	MOVE.B	D0,-(A1)
	CLR.W	D0
	SWAP	D0
	TST.W	D0
	BNE.S	.dl
.cp:	MOVE.B	(A1)+,(A0)+
	BNE.S	.cp
.x:	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
AmgFrmDig:	DS.B	6

; ActuPrefs: A0 = the V.Lines gadget's text. A number: Juan's model with it (read as v0.8
; reads it); anything else ("Auto", empty, a word): Auto. Writes prefs $128 and the marker.
AmgFrameActu:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.B	(A0),D0
	SUB.B	#"0",D0
	CMP.B	#10,D0
	BCC.S	.auto
	JSR	CalculPok		; D0 = the number
	TST.W	D0
	BNE.S	.set
	MOVE.W	#256,D0			; 0 typed: v0.8 makes it 256 lines (0 means Auto here)
.set:	MOVE.W	D0,DirPrefs+$128
	BRA.S	.m
.auto:	CLR.W	DirPrefs+$128
.m:	MOVE.B	#AMGF_MARK,DirPrefs+$12B
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ENDC

	IFD	AUTOTEST
	IFD	AMG_FRAMETEST
; Test builds: "@T A<auto> N<lines> H<cycles a line> V<prefs $128> K<prefs $12B> S<Screen>
; C<Consola>" at each Power ON / Continue (hex).
AmgFrmReport:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	AmgFrmRepT,A1
	MOVE.B	#"@",(A1)+
	MOVE.B	#"T",(A1)+
	MOVE.B	#" ",(A1)+
	MOVE.B	#"A",(A1)+
	MOVE.B	AmgFrmAuto,D0
	BSR.S	.h2
	MOVE.B	#"N",(A1)+
	MOVE.W	AmgFrmN,D0
	BSR.S	.h4
	MOVE.B	#"H",(A1)+
	MOVE.W	AmgHPer,D0
	BSR.S	.h4
	MOVE.B	#"V",(A1)+
	MOVE.W	AmgFrmVL,D0
	BSR.S	.h4
	MOVE.B	#"K",(A1)+
	MOVE.B	DirPrefs+$12B,D0
	BSR.S	.h2
	MOVE.B	#"S",(A1)+
	MOVE.B	DirPrefs+$0F,D0
	BSR.S	.h2
	MOVE.B	#"C",(A1)+
	MOVE.B	Regs+Consola,D0
	BSR.S	.h2
	MOVE.B	#10,-1(A1)
	CLR.B	(A1)
	LEA	AmgFrmRepT,A0
	JSR	AutoPuts
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
.h4:	MOVEQ	#4-1,D2
	SWAP	D0
	BRA.S	.h
.h2:	MOVEQ	#2-1,D2
	ROR.L	#8,D0
.h:	ROL.L	#4,D0
	MOVE.B	D0,D1
	AND.B	#$F,D1
	ADD.B	#"0",D1
	CMP.B	#"9",D1
	BLS.S	.hd
	ADDQ.B	#7,D1
.hd:	MOVE.B	D1,(A1)+
	DBF	D2,.h
	MOVE.B	#" ",(A1)+
	RTS
AmgFrmRepT:	DS.B	64
	CNOP	0,4
	ENDC
	ENDC

	CNOP	0,4
AmgVPtr:	DC.L	AmgFrmVT	; the V counter table in use
AmgHPer:	DC.W	228		; Z80 cycles a line: 228, or 215 (a typed V.Lines)
AmgFrmN:	DC.W	262		; lines a frame (256 = a typed V.Lines: 0-255, 255 stretched)
AmgFrmVL:	DC.W	0		; V.Lines as used (0 = Auto)
AmgFrmAuto:	DC.B	$FF		; set: the console's frame (Auto); clear: v0.8's (a number)
AmgFrmTabs:	DC.B	0		; the V counter tables are made
	CNOP	0,4

	SECTION	AmgFrameData,BSS
AmgFrmVT:	DS.B	AMGF_MAX*7
	ENDC
