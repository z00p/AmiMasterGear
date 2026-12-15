; AmgRtgMode.asm: the RTG play mode choice (AMG_RTGMODE, 2.1), as AmiPCEngine 2.1 and Arnold
; (z00p/arnold-amiga#2: a mode the emulator picks may be one the monitor can't show). With the
; shared asm kit rtgmode.s / rtgmode_data.s (rtg-framework, MIT, copied unchanged).
;
; The choice is the GAME screen's mode; the big menu keeps its own automatic size.
;   - RTGMODE=AUTO | <w>x<h> | $<ModeID> (also 0x...) on the Shell line or as a ToolType of the
;     program's icon (the word): wins at start.
;   - "RtgMode = Auto | $<ModeID> | <w>x<h>" in PROGDIR:AmiMasterGear.config (the saved choice,
;     written by the menu; Auto = 0 = automatic).
;   - Order at start (RmResolve): the word, then the saved mode if it is still usable here (another
;     monitor file or board can remove it: passed over quietly, the config keeps it), then automatic
;     (AmgRtgFind: Screen = Sharp | Bigger as before).
;   - Usable (RmOK): a Picasso96 mode in one of the 16-bit formats AmgRtg draws (AmgModeFmts, the
;     formats of AmgRtgFmts) and at least 256x224, so the Master System's tallest picture fits at
;     1x (smaller modes would cut it). The picture goes at the largest whole-number scale that
;     fits (AmgRtgLayout), in the middle.
;   - The pull-down menu: Display > "RTG mode: <mode>" > Pick mode... (the ASL screen mode
;     requester, only usable modes) / Automatic, in the big and the classic menu. It writes the
;     config line at once; the next Power ON uses it. (The first pass also had a Mode row in the
;     big menu's Screen Options: taken out after the A1200 test, 30 Nov 2026.)
;   - AMG_DISPMENU (2.1, 30 Nov 2026): Juan's display items move from Options to Display, under
;     RTG mode and a bar: Black Border (Amiga-B), Show fps., Video Emulation >, Screen mode on
;     exit >. Same handlers, keys, ticks and prefs bytes; AmiMasterGear_Menu.asm reads the ticks
;     at the new numbers.
;   - The Display submenus start at their item's right edge (AmgModeSubPos; GadTools put the
;     RTG mode one over the end of "RTG mode: RTG 800x600").
;   - A chosen mode that does not open at Power ON: the automatic one is used for the rest of the
;     run (the config keeps the choice), and the menu's screen title says so when the game ends.

	IFND	AMG_RTGCFG
	FAIL	"AMG_RTGMODE needs AMG_RTGCFG"
	ENDC
	IFD	AMG_DISPMENU
	IFND	AMG_RTGMODE
	FAIL	"AMG_DISPMENU needs AMG_RTGMODE (the Display menu)"
	ENDC
	ENDC
	IFND	AMG_BIGMENU
	FAIL	"AMG_RTGMODE needs AMG_BIGMENU (its config writer)"
	ENDC

AMGM_WORDMAX	= 32

	SECTION	AmgModeCode,CODE
	INCLUDE	"rtgmode.s"

; ---- the program's first instruction (AmiMasterGear_Main.asm): A0 = the Shell line, D0 its
; length. A Shell start: "RTGMODE=..." anywhere on it (any case) is the word. Keeps every register.
AmgModeArgs:
	IFD	AMG_AHI
	JSR	AhiArgs			; the RTG AHI program: AHIMODE= (AmgAhi.asm)
	ENDC
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	MOVE.L	D0,D3
	MOVE.L	A0,A2
	SUB.L	A1,A1
	MOVE.L	4.W,A6
	JSR	-294(A6)		; FindTask(0)
	MOVE.L	D0,A0
	TST.L	$AC(A0)			; pr_CLI: a Workbench start has no Shell line
	BEQ.S	.x
	CMP.L	#512,D3
	BLS.S	.s
	MOVE.L	#512,D3
.s:	SUBQ.L	#8,D3			; room for "RTGMODE="
	BMI.S	.x
.f:	LEA	AmgModeKeyEq(PC),A1
	MOVE.L	A2,A0
	MOVEQ	#8-1,D1
.c:	MOVE.B	(A0)+,D0
	OR.B	#$20,D0			; lower case ("=" stays "=")
	CMP.B	(A1)+,D0
	DBNE	D1,.c
	BNE.S	.n
	BSR.S	AmgModeCopy
	BRA.S	.x
.n:	ADDQ.L	#1,A2
	DBF	D3,.f
.x:	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	RTS

; A0 = the word's value -> AmgModeWord (up to a blank or the end, at most AMGM_WORDMAX-1). Keeps
; every register.
AmgModeCopy:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	LEA	AmgModeWord,A1
	MOVEQ	#AMGM_WORDMAX-2,D1
.v:	MOVE.B	(A0)+,D0
	CMP.B	#" ",D0
	BLS.S	.e
	MOVE.B	D0,(A1)+
	DBF	D1,.v
.e:	CLR.B	(A1)
	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

; ---- AmgCfgRead (Workbench start), D5 = the icon's ToolTypes (0: none), A6 = icon.library:
; RTGMODE=. Keeps every register.
AmgModeTT:
	IFD	AMG_AHI
	JSR	AhiTT			; AHIMODE= (AmgAhi.asm)
	ENDC
	MOVEM.L	D0-D1/A0-A1,-(SP)
	TST.L	D5
	BEQ.S	.x
	MOVE.L	D5,A0
	LEA	AmgModeTTN(PC),A1
	JSR	-96(A6)			; FindToolType
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A0
	BSR.S	AmgModeCopy
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

; ---- the end of AmgCfgRead (the config text is in AmgCfgTxt): the saved mode and the word ->
; AmgModeCur (RmResolve), the labels. OS alive. Keeps every register.
AmgModeInit:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	CLR.L	AmgModeCur
	BSR	AmgModeLibs
	BEQ	.lab
	MOVEQ	#0,D3			; the saved mode: the config's last "RtgMode =" line
	LEA	AmgCfgTxt,A0
.line:	MOVE.B	(A0),D0
	BEQ.S	.ld
	CMP.B	#" ",D0
	BEQ.S	.sk
	CMP.B	#9,D0
	BEQ.S	.sk
	MOVE.L	A0,A2
	LEA	AmgModeKey(PC),A1
	JSR	AmgCfgKey
	BNE.S	.val
	MOVE.L	A2,A0
	BRA.S	.next
.val:	BSR	RmParse
	CMP.L	#RM_AUTO,D0
	BNE.S	.v1
	MOVEQ	#0,D3
.v1:	CMP.L	#RM_ID,D0
	BNE.S	.v2
	MOVE.L	D1,D3
.v2:	CMP.L	#RM_SIZE,D0
	BNE.S	.next
	BSR	RmFindWH
	MOVE.L	D0,D3
.next:	MOVE.B	(A0)+,D0		; to the next line
	BEQ.S	.ld
	CMP.B	#10,D0
	BNE.S	.next
	BRA.S	.line
.sk:	ADDQ.L	#1,A0
	BRA.S	.line
.ld:	MOVE.L	D3,AmgModeSaved
	MOVEQ	#RM_BAD,D0		; the word
	LEA	AmgModeWord,A0
	TST.B	(A0)
	BEQ.S	.res
	BSR	RmParse
.res:	BSR	RmResolve		; D3 = the saved mode
	MOVE.L	D0,AmgModeCur
	BSR	AmgModeLabel
	BSR	AmgModeLibsOff
	BRA.S	.x
.lab:	BSR	AmgModeLabel		; no Picasso96: Automatic
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; ---- AmgRtgOpen, after AmgRtgFind (its libraries open): D0 = the automatic ModeID -> D0 = the
; play ModeID: the chosen one when there is one, it is usable and it has not failed this run; then
; the screen tags and AmgRtgScrW/H are its own. Keeps the other registers.
AmgModePlay:
	MOVEM.L	D1-D4/A0-A1,-(SP)
	SF	AmgModeUsed
	MOVE.L	D0,D4
	MOVE.L	AmgModeCur,D2
	BEQ.S	.x
	TST.B	AmgModeFail
	BNE.S	.x
	MOVE.L	AmgRtgGfx,RmGfx
	MOVE.L	AmgRtgP96,RmP96
	MOVE.L	D2,D0
	BSR	RmOK
	TST.L	D1
	BNE.S	.x
	MOVEQ	#P96IDA_WIDTH_RM,D1
	BSR	RmAttr
	MOVE.W	D0,AmgRtgScrW
	MOVE.L	D0,AmgRtgTagW+4
	MOVE.L	D2,D0
	MOVEQ	#P96IDA_HEIGHT_RM,D1
	BSR	RmAttr
	MOVE.W	D0,AmgRtgScrH
	MOVE.L	D0,AmgRtgTagH+4
	MOVE.L	D2,D0
	MOVEQ	#2,D1			; P96IDA_DEPTH
	BSR	RmAttr
	MOVE.L	D0,AmgRtgTagD+4
	MOVE.L	D2,D4
	ST	AmgModeUsed
.x:	MOVE.L	D4,D0
	MOVEM.L	(SP)+,D1-D4/A0-A1
	RTS

; ---- AmgRtgOpen: the chosen mode's screen did not open -> EQ: it was the automatic one (give
; up as before); NE: try again with the automatic one (AmgModeFail set, the message made).
; Keeps every register but D0.
AmgModeOpenFail:
	TST.B	AmgModeUsed
	BEQ.S	.r
	MOVEM.L	D0-D1/A0-A2,-(SP)
	SF	AmgModeUsed
	ST	AmgModeFail
	SF	AmgModeTold
	LEA	AmgModeMsg,A0		; "RTG 800x600 did not open: Automatic used."
	MOVE.L	AmgModeCur,D0
	BSR	RmLabel
.e:	TST.B	(A0)+
	BNE.S	.e
	SUBQ.L	#1,A0
	LEA	AmgModeFailTx(PC),A1
.c:	MOVE.B	(A1)+,(A0)+
	BNE.S	.c
	MOVEM.L	(SP)+,D0-D1/A0-A2
	MOVEQ	#1,D0			; NE (D0 is set again by AmgRtgFind)
.r:	RTS

; ---- AmgRtgClose (OS alive, back to the menu): the screen title of the menu's main window
; says once that the chosen mode did not open. Keeps every register.
AmgModeTell:
	TST.B	AmgModeFail
	BEQ.S	.r
	TST.B	AmgModeTold
	BNE.S	.r
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	MainMenuWnd,D0
	BEQ.S	.x
	ST	AmgModeTold
	MOVE.L	D0,A0
	MOVE.L	#-1,A1			; the window title as it is
	LEA	AmgModeMsg,A2
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)		; SetWindowTitles
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
.r:	RTS

; ---- Display > RTG mode > Pick mode...: the ASL screen mode requester over
; the menu window, only the modes AmiMasterGear can use; a pick is the new choice, written to the
; config at once. Keeps every register.
AmgModePick:
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	BSR	AmgModeLibs
	BEQ.S	.x
	MOVE.L	4.W,A6
	LEA	AmgModeAslN(PC),A1
	MOVEQ	#38,D0
	JSR	-552(A6)		; OpenLibrary
	MOVE.L	D0,RmAsl
	BEQ.S	.off
	MOVE.L	MainMenuWnd,A0
	LEA	AmgModeReqT(PC),A1
	MOVE.L	AmgModeCur,D0
	BSR	RmPick
	TST.L	D0
	BEQ.S	.cl			; cancelled
	MOVE.L	D0,AmgModeCur
	SF	AmgModeFail
	BSR	AmgModeLabel
	BSR	AmgModeSave
.cl:	MOVE.L	RmAsl,A1
	CLR.L	RmAsl
	MOVE.L	4.W,A6
	JSR	-414(A6)		; CloseLibrary
.off:	BSR	AmgModeLibsOff
.x:	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS

; ---- Display > RTG mode > Automatic. Keeps every register.
AmgModeAuto:
	CLR.L	AmgModeCur
	SF	AmgModeFail
	BSR	AmgModeLabel
	BSR	AmgModeSave
	RTS

; "RtgMode = Auto" or "RtgMode = $<ModeID>" into the config (AmgMenu.asm's writer). Keeps every
; register.
AmgModeSave:
	MOVEM.L	D0-D2/A0-A3,-(SP)
	LEA	AmgModeVal,A2
	MOVE.B	#" ",(A2)		; (the writer wants a blank first)
	LEA	1(A2),A0
	MOVE.L	AmgModeCur,D0
	BNE.S	.id
	LEA	AmgModeAutoW(PC),A1
.cw:	MOVE.B	(A1)+,(A0)+
	BNE.S	.cw
	BRA.S	.w
.id:	MOVE.B	#"$",(A0)+
	MOVEQ	#8-1,D1
.h:	ROL.L	#4,D0
	MOVE.B	D0,D2
	AND.W	#15,D2
	MOVE.B	AmgModeHex(PC,D2.W),(A0)+
	DBF	D1,.h
	CLR.B	(A0)
.w:	LEA	AmgModeKeyW(PC),A3
	JSR	bm_cfgset
	IFD	AMG_CFGBIG
	JSR	bm_cfgmsg		; not written: Juan's error window says so
	ENDC
	MOVEM.L	(SP)+,D0-D2/A0-A3
	RTS
AmgModeHex:	DC.B	"0123456789ABCDEF"

; AmgModeCur -> the mode's name (AmgModeLab: "RTG 800x600" / "Automatic") and the pull-down item
; ("RTG mode: RTG 800x600", padded to its widest so the menu is laid out wide enough). RmLabel
; needs the libraries for a mode (not for Automatic). Keeps every register.
AmgModeLabel:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	MOVE.L	AmgModeCur,D0
	LEA	AmgModeLab,A0
	BSR	RmLabel
	LEA	AmgModeMItem+10,A1	; after "RTG mode: "
	MOVEQ	#13-1,D1
.c:	MOVE.B	(A0)+,D0
	BEQ.S	.p
	MOVE.B	D0,(A1)+
	DBF	D1,.c
	BRA.S	.x
.p:	MOVE.B	#" ",(A1)+
	DBF	D1,.p
.x:	CLR.B	(A1)
	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

; ---- after LayoutMenus (GadToolsBox): each submenu of the Display menu starts at its item's
; right edge (sub-items are placed from their item's left edge), as far as the screen allows
; (never further left than GadTools put it). Keeps every register.
AmgModeSubPos:
	MOVEM.L	D0-D4/A0-A3,-(SP)
	MOVE.L	MainMenuMenus,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVEQ	#AMGD_MENU-1,D1		; Display: the fourth menu (the fifth after Sound)
.m:	MOVE.L	(A0),D0			; mu_NextMenu
	BEQ.S	.x
	MOVE.L	D0,A0
	DBF	D1,.m
	MOVE.L	Scr,A3
	MOVE.L	18(A0),A1		; mu_FirstItem
.i:	MOVE.L	A1,D0
	BEQ.S	.x
	MOVE.L	28(A1),D0		; mi_SubItem
	BEQ.S	.n
	MOVE.L	D0,A2
	MOVE.W	12(A3),D3		; the room: screen width - menu left - item left - submenu width
	SUB.W	4(A0),D3
	SUB.W	4(A1),D3
	SUB.W	8(A2),D3
	MOVE.W	8(A1),D2		; the item's width
	CMP.W	D3,D2
	BLE.S	.f
	MOVE.W	D3,D2
.f:	CMP.W	4(A2),D2		; not left of GadTools' place
	BLE.S	.n
.s:	MOVE.W	D2,4(A2)		; every sub-item's left edge
	MOVE.L	(A2),D0
	MOVE.L	D0,A2
	BNE.S	.s
.n:	MOVE.L	(A1),A1			; mi_NextItem
	BRA.S	.i
.x:	MOVEM.L	(SP)+,D0-D4/A0-A3
	RTS

; graphics.library 39 and Picasso96API.library 2 into RmGfx / RmP96 (the kit's), the kit's limits
; -> NE: both open. Keeps every register (not CCR).
AmgModeLibs:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	CLR.L	RmGfx			; (AmgModePlay leaves AmgRtg's there)
	CLR.L	RmP96
	MOVE.L	#AmgModeFmts,RmFmts
	MOVE.W	#1,RmFmtSz
	MOVE.W	#256,RmMinW		; the Master System's picture at 1x, 224 lines
	MOVE.W	#224,RmMinH
	MOVE.L	4.W,A6
	LEA	AmgRtgGfxN,A1
	MOVEQ	#39,D0
	JSR	-552(A6)		; OpenLibrary
	MOVE.L	D0,RmGfx
	BEQ.S	.no
	LEA	AmgRtgP96N,A1
	MOVEQ	#2,D0
	JSR	-552(A6)
	MOVE.L	D0,RmP96
	BEQ.S	.no
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	MOVEQ	#1,D0			; (D0 not kept: NE)
	RTS
.no:	BSR.S	AmgModeLibsOff
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	CMP.B	D0,D0			; EQ
	RTS
AmgModeLibsOff:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	4.W,A6
	MOVE.L	RmP96,D0
	BEQ.S	.g
	CLR.L	RmP96
	MOVE.L	D0,A1
	JSR	-414(A6)		; CloseLibrary
.g:	MOVE.L	RmGfx,D0
	BEQ.S	.x
	CLR.L	RmGfx
	MOVE.L	D0,A1
	JSR	-414(A6)
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS

	IFD	AUTOTEST
; test builds, AmgRtgOpen with the screen open: "@M <ModeID> <width> <height> U<chosen used> F<failed>"
; on the serial port. Keeps every register.
AmgModeReport:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	AmgModeRep,A0
	MOVE.B	#"@",(A0)+
	MOVE.B	#"M",(A0)+
	MOVE.B	#" ",(A0)+
	MOVE.L	AmgRtgTagM+4,D0
	MOVEQ	#8-1,D1
.h:	ROL.L	#4,D0
	MOVE.B	D0,D2
	AND.W	#15,D2
	MOVE.B	AmgModeHex(PC,D2.W),(A0)+
	DBF	D1,.h
	MOVE.B	#" ",(A0)+
	MOVEQ	#0,D0
	MOVE.W	AmgRtgScrW,D0
	BSR	RmDec
	MOVE.B	#" ",(A0)+
	MOVE.W	AmgRtgScrH,D0
	BSR	RmDec
	MOVE.B	#" ",(A0)+
	MOVE.B	#"U",(A0)+
	MOVE.B	AmgModeUsed,D0
	AND.B	#1,D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A0)+
	MOVE.B	#" ",(A0)+
	MOVE.B	#"F",(A0)+
	MOVE.B	AmgModeFail,D0
	AND.B	#1,D0
	ADD.B	#"0",D0
	MOVE.B	D0,(A0)+
	MOVE.B	#10,(A0)+
	CLR.B	(A0)
	LEA	AmgModeRep,A0
	JSR	AutoPuts
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
	ENDC

AmgModeKeyEq:	DC.B	"rtgmode="
AmgModeKey:	DC.B	"rtgmode",0	; the config key (AmgCfgKey: lower case)
AmgModeKeyW:	DC.B	"RtgMode",0	; as written
AmgModeTTN:	DC.B	"RTGMODE",0
AmgModeAutoW:	DC.B	"Auto",0
AmgModeAslN:	DC.B	"asl.library",0
AmgModeReqT:	DC.B	"RTG screen mode for play",0
AmgModeFailTx:	DC.B	" did not open: Automatic used.",0
	EVEN

	SECTION	AmgModeData,DATA
	INCLUDE	"rtgmode_data.s"
AmgModeCur:	DC.L	0		; the choice: 0 = automatic
AmgModeSaved:	DC.L	0		; the config's (for the record)
AmgModeFmts:	DC.B	10,4,11,5,12,13,0	; AmgRtgFmts' formats (RmOK: one byte each, 0 ends)
AmgModeUsed:	DC.B	0		; this Power ON opens the chosen mode
AmgModeFail:	DC.B	0		; the chosen mode did not open: automatic for the rest of the run
AmgModeTold:	DC.B	0
AmgModePickTx:	DC.B	"Pick mode...",0
AmgModeAutoTx:	DC.B	"Automatic",0
	IFD	AMG_SOUNDMENU
AmgModeMTitle:	DC.B	"Display  ",0	; the pull-down menu; trailing spaces space the menu bar as Juan's titles do
	ELSE
AmgModeMTitle:	DC.B	"Display",0	; the pull-down menu
	ENDC
AmgModeMItem:	DC.B	"RTG mode: RTG 1920x1080",0	; (AmgModeLabel)
	EVEN
; Juan's menu tables (ControlMenuPick): Display > RTG mode > Pick mode... / Automatic
MenuDisplay:	DC.L	AmgModeSubTab
	IFD	AMG_DISPMENU		; Juan's display items from Options (GadToolsBox/AmiMasterGear.s)
	DC.L	ControlRET		; -----
	DC.L	ControlRET		; Black Border
	DC.L	ControlRET		; Show fps.
	DC.L	SubMenuVideo		; Video Emulation
	DC.L	SubMenuExitmode		; Screen mode on exit
	ENDC
AmgModeSubTab:	DC.L	AmgModePick,AmgModeAuto

	SECTION	AmgModeBss,BSS
AmgModeWord:	DS.B	AMGM_WORDMAX	; RTGMODE= (Shell or ToolType)
AmgModeLab:	DS.B	16
AmgModeVal:	DS.B	16		; " $50041100"
AmgModeMsg:	DS.B	64
	IFD	AUTOTEST
AmgModeRep:	DS.B	48
	ENDC
