; AmgSndMenu.asm: the Sound menu (AMG_SOUNDMENU, 13 Dec 2026; the shared Sound menu spec,
; labels as AmiMSX 6.0/6.1). One program per display, AHI a choice in
; both: the AGA and the RTG program carry AmgAhi.asm (AMG_AHI, AMG_AHICHIP, AMG_AHINOPAULA) and
; play through AHI when the Sound menu says so, on either display. Paula is the default.
;
; The menu, after Options and before Display (the RTG program's), as AmiMSX 6.1 (the classic menu
; and the big RTG menu are the same GadTools strip, so both show it):
;   Sound > Sound Output > Paula / AHI       a radio pair; AHI greyed below a 68040 (AttnFlags)
;           AHI Mode > AHI: <mode name>       an info line (or "AHI default"), not selectable
;                      Pick AHI Mode...       AHI's own mode requester; a pick also sets AHI
;                      Automatic              AHI Prefs' default mode
;   AHI Mode is greyed while Sound Output is Paula. AmiMasterGear had no sound items of its own
;   to move here.
; Changes take effect at the next Power ON or Continue (AhiRunOpen runs at both); Save Settings
; (Juan's SavePrefs) keeps them in S:AmiMasterGear.prefs:
;   $130 "Snd1"  the marker: a file without it (2.3.1 and older) loads as Paula, the default mode
;   $134 .b      Sound Output: 0 Paula, 1 AHI
;   $138 .l      the AHI mode ID, 0 = AHI Prefs' default
; (Juan's free bytes $12C-$1F7; 0.8's and 1.x's files hold zeros there, 2.2 uses $128-$12B.)
;
; The word AHIMODE=OFF | AUTO | <ID> (ToolType of the program's icon or on the Shell line,
; AmgAhi.asm's AhiArgs / AhiTT) wins over the saved settings for the run; a choice in the menu
; replaces it until the program quits (the word's mode goes into the settings with it).
;
; After a game that wanted AHI, the menu's screen title says what the sound played on
; (AhiTell): "Sound: AHI: <mode name>", or Paula with the reason.
;
; The AGA display (the AGA program, or the RTG program without a usable RTG mode): the frame is
; the Amiga's (one copper interrupt a frame; Juan's Wait60fps waits for it): the module's frame
; is that beam's length in E clocks (AhiFrameT), the wait goes through StYield (AhiAgaWait), and
; the chip's samples follow its own clock (AhiSpanSet), so the pitch is the console's and not the
; Amiga frame's (59.28 Hz for the console's 59.92 on the NTSC beam).
;
; Test switch AMG_SNDTEST (AUTOTEST + AUTOHELP + AMG_AHICYC): at the menu's first grab "@S" (the
; state), the Sound menu opened with real mouse events and grabbed (21 Sound Output, 22 AHI
; Mode); with Sound Output Paula and no word, Sound Output > AHI picked with the mouse, the mode
; set as a pick of AMG_SNDTEST would, Save Settings, "@S", grab 23; between the AHICYC visits the
; Output flips (AHI, Paula, AHI); after each game "@A" (what played).

	IFND	AMG_AHI
	FAIL	"AMG_SOUNDMENU needs AMG_AHI"
	ENDC

	IFND	AMG_OLDPREFS
	FAIL	"AMG_SOUNDMENU needs AMG_OLDPREFS (the settings' layout at $12A-$1F7)"
	ENDC

AMGS_MENU	= 3		; Project, Cartridges, Options, Sound (then Display in the RTG program:
				; AMGD_MENU = 4, as AmiMSX 6.1 puts Sound after Emulation)
AMGS_PMARK	= $130		; prefs: the marker
AMGS_POUT	= $134		; prefs: Sound Output
AMGS_PMODE	= $138		; prefs: the AHI mode ID
AMGS_PAD	= 40		; the AHI Mode info line's characters (padded: the menu is laid out once)
AMGS_INFOW	= 64		; AMG_SUBFIT: the whole "AHI: <mode name>" (SM_LABEL), no blanks
AMGS_FPAL	= 14210		; E clocks an AGA frame, PAL beam: 313 lines x 227 colour clocks / 5
AMGS_FNTSC	= 11967		; NTSC beam: 263 lines x 227.5 / 5 (59.28 Hz on a PAL Amiga)
AMGS_ITEM	= $0001		; CHECKIT
AMGS_CHK	= $0100		; CHECKED
AMGS_DIS	= $0010		; NM_ITEMDISABLED (NewMenu); ITEMENABLED in a MenuItem

AHI_N_PAULA	= 0		; AhiNote: Paula was the choice (no title)
AHI_N_AHI	= 1
AHI_N_NODEV	= 2
AHI_N_FAIL	= 3
AHI_N_GONE	= 4
AHI_N_SLOW	= 5
AHI_N_CPU	= 6
AHI_N_PDRV	= 7

	SECTION	AmgSndCode,CODE

; ---- PonPrefs' end (after LoadPrefs, before the menus are made; OS alive): the settings' sound
; bytes checked, the CPU, the AHI Mode line. Keeps every register.
AmgSndInit:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	CMP.L	#"Snd1",DirPrefs+AMGS_PMARK
	BEQ.S	.m
	MOVE.L	#"Snd1",DirPrefs+AMGS_PMARK	; an older file: Paula, AHI Prefs' default mode
	CLR.L	DirPrefs+AMGS_POUT
	CLR.L	DirPrefs+AMGS_PMODE
.m:	TST.B	DirPrefs+AMGS_POUT
	BEQ.S	.p
	MOVE.B	#1,DirPrefs+AMGS_POUT
.p:	MOVE.L	4.W,A6
	MOVE.W	$128(A6),D0		; AttnFlags: AFF_68040 or AFF_68060
	AND.W	#$0088,D0
	SNE	AmgSnd040
	BSR	AmgSndLabel
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS

; ---- -> NE: this run wants AHI (the word, else Sound Output), whatever the CPU. Keeps every
; register.
AmgSndWant:
	TST.B	AhiOff
	BNE.S	.no			; AHIMODE=OFF
	CMP.L	#SM_BAD,AhiWordK
	BNE.S	.yes			; AHIMODE=AUTO or an ID
	TST.B	DirPrefs+AMGS_POUT
	RTS
.no:	MOVE.W	#4,CCR			; EQ
	RTS
.yes:	MOVE.W	#0,CCR			; NE
	RTS

; ---- -> NE: AHI is the run's Sound Output (wanted, and a 68040 or 68060). Keeps every register.
AmgSndEff:
	TST.B	AmgSnd040
	BEQ.S	.r
	BSR.S	AmgSndWant
.r:	RTS

; ---- -> D0 = the AHI mode to show: the word's (AUTO: 0), else the settings'. Keeps the rest.
AmgSndModeId:
	MOVE.L	AhiWordK,D0
	CMP.L	#SM_ID,D0
	BNE.S	.a
	MOVE.L	AhiWordId,D0
	RTS
.a:	CMP.L	#SM_AUTO,D0
	BNE.S	.p
	MOVEQ	#0,D0
	RTS
.p:	MOVE.L	DirPrefs+AMGS_PMODE,D0
	RTS

; ---- OS alive: the AHI Mode line (AmgSndInfoTx): "AHI: <mode name>" for the mode that would be
; asked for (one that is gone gives the saved one, then the default, as SmResolve), "AHI default"
; for the default; padded to AMGS_PAD. ahi.device is opened (no unit) only for an ID. Keeps every
; register.
AmgSndLabel:
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	LEA	AmgSndLab,A0
	BSR	AmgSndModeId
	TST.L	D0
	BEQ.S	.def
	MOVE.L	D0,D2
	SF	D3
	TST.L	SaAhi
	BNE.S	.have
	JSR	SaLib
	TST.L	D0
	BEQ.S	.def			; no ahi.device
	ST	D3			; ours to close
.have:	MOVE.L	D2,D0
	JSR	SmOK
	TST.L	D1
	BEQ.S	.ok
	MOVE.L	DirPrefs+AMGS_PMODE,D0	; the word's mode is gone: the saved one
	JSR	SmOK
	TST.L	D1
	BEQ.S	.ok
	MOVEQ	#0,D0
.ok:	LEA	AmgSndLab,A0
	JSR	SmLabel
	TST.B	D3
	BEQ.S	.pad
	JSR	SaUnlib
	BRA.S	.pad
.def:	MOVEQ	#0,D0
	LEA	AmgSndLab,A0
	JSR	SmLabel			; "AHI default" (no ahi.device call for 0)
.pad:	LEA	AmgSndLab,A0
	LEA	AmgSndInfoTx,A1
	IFD	AMG_SUBFIT
	MOVEQ	#AMGS_INFOW-1,D1		; (40 cut long names: "...48 kHz (lo", A1200 14 Dec)
	ELSE
	MOVEQ	#AMGS_PAD-1,D1
	ENDC
.c:	MOVE.B	(A0)+,D0
	BEQ.S	.sp
	MOVE.B	D0,(A1)+
	DBF	D1,.c
	IFND	AMG_SUBFIT		; padded with blanks: the menu is laid out once
	BRA.S	.e
.sp:
	MOVE.B	#" ",(A1)+
	DBF	D1,.sp
	ELSE
.sp:
	ENDC
.e:	CLR.B	(A1)
	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	RTS

; ---- before CreateMenusA (GadToolsBox, every time the menus are made): the Sound menu's ticks
; and greyed items from the state. Keeps every register.
AmgSndNm:
	MOVEM.L	D0-D1,-(SP)
	MOVE.W	#AMGS_ITEM,D0		; Paula
	MOVE.W	#AMGS_ITEM,D1		; AHI
	BSR	AmgSndEff
	BNE.S	.ahi
	OR.W	#AMGS_CHK,D0
	OR.W	#AMGS_DIS,AmgSndNmMode+10	; AHI Mode greyed
	BRA.S	.c
.ahi:	OR.W	#AMGS_CHK,D1
	AND.W	#~AMGS_DIS,AmgSndNmMode+10
.c:	TST.B	AmgSnd040
	BNE.S	.cpu
	OR.W	#AMGS_DIS,D1		; below a 68040: AHI greyed
.cpu:	MOVE.W	D0,AmgSndNmPaula+10
	MOVE.W	D1,AmgSndNmAhi+10
	MOVEM.L	(SP)+,D0-D1
	RTS

; ---- after LayoutMenusA: each of the Sound menu's submenus starts at its item's right edge, as
; far as the screen allows (as AmgRtgMode.asm's AmgModeSubPos for Display). Keeps every register.
AmgSndSubPos:
	IFD	AMG_SUBFIT
	JSR	AmgSndFitK		; the AHI Mode submenu's margin, as laid out
AmgSndPlace:
	ENDC
	MOVEM.L	D0-D4/A0-A3,-(SP)
	MOVE.L	MainMenuMenus,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVEQ	#AMGS_MENU-1,D1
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

; ---- Juan's ControlMenuPick (OS alive): Sound > Sound Output > Paula / AHI. Keeps every register.
AmgSndPaula:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	BSR	AmgSndTakeWord
	CLR.B	DirPrefs+AMGS_POUT
	BRA	AmgSndDone
AmgSndAhi:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	BSR	AmgSndEff
	SEQ	D1			; Paula before: a switch to AHI
	BSR	AmgSndTakeWord
	MOVE.B	#1,DirPrefs+AMGS_POUT
	TST.B	D1
	BEQ.S	AmgSndDone
	BSR	AmgSndAgaWarn
AmgSndDone:
	BSR	AmgSndSync
	BSR	AmgSndTitleNow
	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

; ---- Sound > AHI Mode > Automatic: AHI Prefs' default mode. Keeps every register.
AmgSndAuto:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	BSR	AmgSndTakeWord
	CLR.L	DirPrefs+AMGS_PMODE
	BRA	AmgSndDone

; ---- Sound > AHI Mode > Pick AHI Mode...: AHI's mode requester (sndmode API 2), centred on the
; menu window and sized from the menu's font (Juan's topaz8 TextAttr, which the big RTG menu points
; at its own font; 0 = the screen's if it won't open), the mode in use preselected (0: AHI's
; default mode entry) with the program's mix rate. A pick is the mode and sets Sound Output to AHI
; (AmgSndPicked); Cancel changes nothing. The menu window is smart refresh and nothing is drawn
; straight into the screen, so Intuition puts back what the requester covered. Keeps every
; register.
AmgSndPick:
	MOVEM.L	D0-D4/A0-A2/A6,-(SP)
	SF	D3
	TST.L	SaAhi
	BNE.S	.have
	JSR	SaLib
	TST.L	D0
	BEQ	.x			; no ahi.device: nothing to pick from
	ST	D3
.have:	BSR	AmgSndPFont		; A2 = topaz8 (its font open) or 0, D4 = the font
	BSR	AmgSndModeId
	MOVE.L	MainMenuWnd,A0
	LEA	AmgSndPickT(PC),A1
	MOVE.L	#AHI_RATE,D1		; the rate the program mixes at
	JSR	SmPick			; D0 = the mode (0: the default), -1 = cancelled
	BSR	AmgSndPEnd		; the font closed
	CMP.L	#-1,D0
	BEQ.S	.cl			; cancelled: the settings, line and output as they were
	BSR	AmgSndPicked
	BSR	AmgSndAgaWarn		; (the AGA program: AHI on the AGA screen is untested)
.cl:	TST.B	D3
	BEQ.S	.x
	JSR	SaUnlib
.x:	MOVEM.L	(SP)+,D0-D4/A0-A2/A6
	RTS
AmgSndPickT:	DC.B	"AmiMasterGear: AHI mode",0
	EVEN

; ---- the AGA program, OS alive: Sound Output switched to AHI or an AHI mode picked: an info
; requester over the menu window when the mode in use is Emu68 HDMI's (the owner, 13 Dec: AHI stays an
; option on AGA, with a warning that the PiStorm's HDMI sound needs the AGA picture on that HDMI;
; other drivers, WinUAE's or a sound card's, play on AGA as normal). Not at start-up; the RTG
; program has none. Keeps every register.
AmgSndAgaWarn:
	IFND	AMG_RTG
	BSR	AmgSndHdmi
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A3/A6,-(SP)
	MOVE.L	MainMenuWnd,A0
	LEA	AmgSndWarnES(PC),A1
	SUB.L	A2,A2
	SUB.L	A3,A3
	MOVE.L	_IntuitionBase,A6
	JSR	-588(A6)		; EasyRequestArgs
	MOVEM.L	(SP)+,D0-D1/A0-A3/A6
.x:
	ENDC
	RTS
	IFND	AMG_RTG
; OS alive -> NE: the AHI mode in use is Emu68 HDMI's (the PiStorm's HDMI sound). The mode: the
; word's, else the settings'; 0 (AHI's default) is the Music unit's mode in ENV:Sys/ahi.prefs
; (AHI_DEFAULT_ID is only for AHI_AllocAudioA); no mode there -> EQ. Its AHIDB_Driver is compared
; with "emu68hdmi", case ignored. Keeps every register.
AmgSndHdmi:
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	SF	AmgSndHdmiF
	CLR.B	AmgSndDrv
	BSR	AmgSndModeId
	MOVE.L	D0,D2
	BNE.S	.q
	BSR	AmgSndPrefsMode		; D2 = AHI's default mode, 0 = none
	TST.L	D2
	BEQ.S	.x
.q:	SF	D3
	MOVE.L	SaAhi,D0
	BNE.S	.have
	JSR	SaLib
	TST.L	D0
	BEQ.S	.x
	ST	D3			; (opened here: closed again)
.have:	MOVE.L	D0,A6
	MOVE.L	D2,D0
	SUB.L	A2,A2
	LEA	AmgSndDrvTags,A1
	JSR	-108(A6)		; AHI_GetAudioAttrsA
	TST.B	D3
	BEQ.S	.c0
	JSR	SaUnlib
.c0:	LEA	AmgSndDrv,A0
	LEA	AmgSndEmuN(PC),A1
.c:	MOVE.B	(A1)+,D1
	BEQ.S	.yes
	MOVE.B	(A0)+,D0
	CMP.B	#"A",D0
	BCS.S	.lc
	CMP.B	#"Z",D0
	BHI.S	.lc
	OR.B	#$20,D0			; lower case
.lc:	CMP.B	D1,D0
	BEQ.S	.c
	BRA.S	.x
.yes:	ST	AmgSndHdmiF
.x:
	IFD	AMG_SNDTEST
	BSR	AmgSndHline		; test: "@H mode drv hdmi" (D2 = the mode)
	ENDC
	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	TST.B	AmgSndHdmiF
	RTS
	IFD	AMG_SNDHDMIN
AmgSndEmuN:	DC.B	"uae",0		; test: WinUAE's uae.audio stands in for Emu68 HDMI
	ELSE
AmgSndEmuN:	DC.B	"emu68hdmi",0
	ENDC
	EVEN

; D2 = the Music unit's (AHI_NO_UNIT, 255) audio mode in ENV:Sys/ahi.prefs (IFF PREF, AHIU
; chunks: unit byte, pad, channels word, mode long), 0 when there's none. Uses D0-D3/A0-A1/A6.
AmgSndPrefsMode:
	MOVE.L	_DosBase,A6
	MOVE.L	#AmgSndAPrefsN,D1
	MOVE.L	#1005,D2		; MODE_OLDFILE
	JSR	-30(A6)			; Open
	MOVEQ	#0,D2
	MOVE.L	D0,D3
	BEQ	.x
	MOVE.L	D3,D1
	MOVE.L	#AmgSndAPrefs,D2
	MOVE.L	#AMGS_APREFS,D3
	MOVE.L	D1,-(SP)
	JSR	-42(A6)			; Read
	MOVE.L	(SP)+,D1
	MOVE.L	D0,-(SP)
	JSR	-36(A6)			; Close
	MOVE.L	(SP)+,D3		; the bytes read (-1: an error)
	MOVEQ	#0,D2
	LEA	AmgSndAPrefs,A0
	CMP.L	#12,D3
	BLT.S	.x
	CMP.L	#"FORM",(A0)
	BNE.S	.x
	CMP.L	#"PREF",8(A0)
	BNE.S	.x
	LEA	12(A0),A1		; the first chunk
	ADD.L	D3,A0			; the end
.ck:	LEA	8(A1),A1		; its data
	CMP.L	A0,A1
	BHI.S	.x
	MOVE.L	-4(A1),D0		; its size
	BMI.S	.x
	CMP.L	#"AHIU",-8(A1)
	BNE.S	.nx
	CMP.L	#8,D0
	BLT.S	.nx
	LEA	8(A1),A6
	CMP.L	A0,A6
	BHI.S	.x
	CMP.B	#255,(A1)		; ahiup_Unit: the Music unit
	BNE.S	.nx
	MOVE.L	4(A1),D2		; ahiup_AudioMode
	BRA.S	.x
.nx:	ADDQ.L	#1,D0			; (IFF: padded to even)
	BCLR	#0,D0
	ADD.L	D0,A1
	BRA.S	.ck
.x:	RTS
AmgSndAPrefsN:	DC.B	"ENV:Sys/ahi.prefs",0
	CNOP	0,4
AmgSndDrvTags:	DC.L	$80008065,AmgSndDrv	; AHIDB_Driver
		DC.L	$8000007A,32		; AHIDB_BufferLen
		DC.L	0
	CNOP	0,4
AmgSndWarnES:	DC.L	20,0,AmgSndWarnT,AmgSndWarnB,AmgSndWarnG
AmgSndWarnT:	DC.B	"AHI on the AGA screen",0
AmgSndWarnB:	DC.B	"AHI's sound comes out of the PiStorm's HDMI.",10
		DC.B	"On the AGA screen you only hear it if the AGA",10
		DC.B	"picture also goes out through that HDMI",10
		DC.B	"(e.g. a Flamethrower). Not tested yet.",0
AmgSndWarnG:	DC.B	"OK",0
	EVEN
	ENDC

; graphics.library and the menu's font (topaz8) for the requester -> A2 = topaz8 (open) or 0.
; Keeps the rest.
AmgSndPFont:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	SUB.L	A2,A2
	CLR.L	AmgSndPTF
	MOVE.L	4.W,A6
	LEA	AmgSndGfxN(PC),A1
	MOVEQ	#36,D0
	JSR	-552(A6)		; OpenLibrary
	MOVE.L	D0,AmgSndPGfx
	BEQ.S	.x
	MOVE.L	D0,A6
	LEA	topaz8,A0
	JSR	-72(A6)			; OpenFont
	MOVE.L	D0,AmgSndPTF
	BEQ.S	.x
	LEA	topaz8,A2
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
; after the requester: the font and graphics.library closed. Keeps every register.
AmgSndPEnd:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	AmgSndPGfx,D0
	BEQ.S	.x
	MOVE.L	D0,A6
	MOVE.L	AmgSndPTF,D0
	BEQ.S	.l
	MOVE.L	D0,A1
	JSR	-78(A6)			; CloseFont
.l:	MOVE.L	A6,A1
	MOVE.L	4.W,A6
	JSR	-414(A6)		; CloseLibrary
	CLR.L	AmgSndPGfx
	CLR.L	AmgSndPTF
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
AmgSndGfxN:	DC.B	"graphics.library",0
	EVEN

; D0 = the picked mode (0 = AHI Prefs' default): the mode, Sound Output AHI, the menu. OS alive.
; Keeps every register.
AmgSndPicked:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	BSR	AmgSndTakeWord
	MOVE.L	(SP),DirPrefs+AMGS_PMODE
	MOVE.B	#1,DirPrefs+AMGS_POUT
	BRA	AmgSndDone

; A menu choice replaces the AHIMODE word until the program quits: its mode (AUTO: the default)
; goes into the settings, then the word is forgotten. Uses D0.
AmgSndTakeWord:
	TST.B	AhiOff
	BEQ.S	.w
	SF	AhiOff			; OFF: the caller sets Sound Output
	RTS
.w:	MOVE.L	AhiWordK,D0
	CMP.L	#SM_BAD,D0
	BEQ.S	.x
	CMP.L	#SM_ID,D0
	BNE.S	.au
	MOVE.L	AhiWordId,DirPrefs+AMGS_PMODE
	BRA.S	.cl
.au:	CLR.L	DirPrefs+AMGS_PMODE
.cl:	MOVE.L	#SM_BAD,AhiWordK
	MOVE.B	#1,DirPrefs+AMGS_POUT	; (the word was AHI; the caller sets its own choice)
.x:	RTS

; OS alive, the strip on the menu window: the ticks, AHI Mode's enable and its info line from
; the state (between ClearMenuStrip and ResetMenuStrip). Keeps every register.
AmgSndSync:
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	MOVE.L	MainMenuWnd,D2
	BEQ	.x
	MOVE.L	MainMenuMenus,D3
	BEQ	.x
	MOVE.L	_IntuitionBase,A6
	MOVE.L	D2,A0
	JSR	-54(A6)			; ClearMenuStrip
	BSR	AmgSndLabel
	MOVE.L	D3,A0
	MOVE.L	#AMGS_MENU+(0<<5)+(0<<11),D0	; Sound Output > Paula
	JSR	-144(A6)		; ItemAddress
	MOVE.L	D0,A1
	MOVE.L	D3,A0
	MOVE.L	#AMGS_MENU+(0<<5)+(1<<11),D0	; Sound Output > AHI
	JSR	-144(A6)
	MOVE.L	D0,A2
	MOVE.L	A1,D0
	BEQ.S	.m
	MOVE.L	A2,D0
	BEQ.S	.m
	AND.W	#~AMGS_CHK,12(A1)	; mi_Flags
	AND.W	#~AMGS_CHK,12(A2)
	BSR	AmgSndEff
	BNE.S	.a
	OR.W	#AMGS_CHK,12(A1)
	BRA.S	.m
.a:	OR.W	#AMGS_CHK,12(A2)
.m:	MOVE.L	D3,A0
	MOVE.L	#AMGS_MENU+(1<<5)+($1F<<11),D0	; AHI Mode
	JSR	-144(A6)
	TST.L	D0
	BEQ.S	.r
	MOVE.L	D0,A1
	OR.W	#AMGS_DIS,12(A1)	; ITEMENABLED
	BSR	AmgSndEff
	BNE.S	.r
	AND.W	#~AMGS_DIS,12(A1)	; greyed while Paula
.r:	MOVE.L	D2,A0
	MOVE.L	D3,A1
	IFD	AMG_SUBFIT
	JSR	AmgSndFit		; the AHI Mode submenu as wide as its text now
	BSR	AmgSndPlace
	JSR	-264(A6)		; SetMenuStrip (sizes changed)
	ELSE
	JSR	-702(A6)		; ResetMenuStrip
	ENDC
	BSR	AmgSndNm		; (the NewMenus too, for a menu made again)
.x:	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	RTS

; OS alive: a "Sound: ..." screen title of ours goes (the window's own again). Keeps every register.
AmgSndTitleOff:
	TST.B	AhiTitled
	BEQ.S	.r
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	SF	AhiTitled
	MOVE.L	MainMenuWnd,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#-1,A1			; the window title as it is
	MOVE.L	MainMenuWG+20,A2	; WA_ScreenTitle's value (AmgTitles)
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)		; SetWindowTitles
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
.r:	RTS

; OS alive, the menu window open (start-up, a Sound menu choice): the screen title for the
; choice. The AGA program with AHI the Sound Output and an Emu68 HDMI mode: the AHI-on-AGA warning
; (the owner, 13 Dec); otherwise a title of ours goes. After a game AhiTell says what played.
; Keeps every register.
AmgSndTitleNow:
	IFND	AMG_RTG
	BSR	AmgSndEff
	BEQ.S	.o
	BSR	AmgSndHdmi		; (Emu68 HDMI's mode only, as the requester)
	BNE.S	.w
.o:
	ENDC
	BRA	AmgSndTitleOff
	IFND	AMG_RTG
.w:	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	MainMenuWnd,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#-1,A1			; the window title as it is
	LEA	AmgSndAgaTT(PC),A2
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)		; SetWindowTitles
	ST	AhiTitled
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS
AmgSndAgaTT:	DC.B	"Sound: AHI (AGA: heard only with the AGA picture on the PiStorm HDMI)",0
	EVEN
	ENDC

; ---- AhiRunOpen (OS alive, SaOpen's frame): D0 = E clocks a frame on this play's display: RTG
; paces by AmgRtgPer; the AGA display by the Amiga's beam (Juan's BEAMCON0 from Screen, Power ON).
; Keeps the other registers.
AhiFrameT:
	IFD	AMG_RTG
	TST.B	AmgRtgOn
	BEQ.S	.aga
	MOVE.L	AmgRtgPer,D0
	RTS
.aga:
	ENDC
	MOVE.L	#AMGS_FPAL,D0
	TST.B	DirPrefs+$0F		; Screen: 0 PAL
	BEQ.S	.x
	MOVE.L	#AMGS_FNTSC,D0
.x:	RTS

; ---- AhiRunOpen, AHI open (OS alive): the chip's span a sample, 24.8 steps of the console's clock
; / 16, on the AGA display (0 on RTG: AmgAhiChip.asm's span from the frame, as 2.3). The clock as
; AmgAhi.asm's AhiRegs: NTSC for Screen NTSC and the Game Gear, else PAL. Keeps every register.
AhiSpanSet:
	MOVEM.L	D0-D1,-(SP)
	MOVEQ	#0,D0
	IFD	AMG_RTG
	TST.B	AmgRtgOn
	BNE.S	.x
	ENDC
	MOVE.L	#3579545*16,D0		; NTSC console
	TST.B	DirPrefs+$0F
	BNE.S	.d
	TST.B	Regs+Consola
	BNE.S	.d
	MOVE.L	#3546893*16,D0		; PAL console
.d:	MOVE.L	AhiRate,D1
	BEQ.S	.z
	DIVU.L	D1,D0
	BRA.S	.x
.z:	MOVEQ	#0,D0
.x:	MOVE.L	D0,AhiSpanFix
	MOVEM.L	(SP)+,D0-D1
	RTS

; ---- Juan's Wait60fps (the AGA frame's end, BufBasura; A3 = Regs, fps60Dat just set to 2): the
; wait for the next copper interrupt; while AHI plays it runs through StYield, the OS let in, as
; AmgRtgFrame's wait does on RTG. Keeps every register.
AhiAgaWait:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	TST.B	AhiPlay
	BNE.S	.y
.l:	CMP.B	#2,fps60Dat(A3)
	BEQ.S	.l
	BRA.S	.x
.y:	LEA	AhiAgaBody(PC),A0
	JSR	StYield			; D2-D7/A2-A6 kept
	ST	AhiYld
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS
AhiAgaBody:
	CMP.B	#2,fps60Dat(A3)
	BEQ.S	AhiAgaBody
	RTS

	IFD	AMG_AGABL
; ---- Juan's Inter (vertical blank) with AMG_AGABDLINE: AmgAgaBdVb, then SOFTINT while AHI plays
; (AmgAhi.asm's AhiVbl). Supervisor stack.
AhiVblBd:
	JSR	AmgAgaBdVb
	TST.B	AhiPlay
	BEQ.S	.x
	MOVE.W	#$8004,$DFF09C		; SOFTINT: exec's exit dispatches
.x:	RTS
	ENDC

	IFND	AMG_RTGCFG
; ---- the AGA program's menu start-up (after Juan's Workbench message and CurrentDir, as
; AmgRtgCfg.asm's AmgCfgRead): the AHIMODE ToolType of the program's own icon. Keeps every register.
AhiWbTT:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.L	MENSWB,D0
	BEQ.S	.x
	MOVE.L	D0,A2
	MOVE.L	$24(A2),D0		; sm_ArgList
	BEQ.S	.x
	MOVE.L	D0,A2
	MOVE.L	4.W,A6
	LEA	AhiIconN(PC),A1
	MOVEQ	#36,D0
	JSR	-552(A6)		; OpenLibrary
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A6
	MOVE.L	4(A2),A0		; wa_Name, in the current directory (wa_Lock)
	JSR	-78(A6)			; GetDiskObject
	MOVE.L	D0,D6
	BEQ.S	.cl
	MOVE.L	D6,A0
	MOVE.L	$36(A0),D5		; do_ToolTypes
	JSR	AhiTT			; AHIMODE= (D5 = 0: none)
	MOVE.L	D6,A0
	JSR	-90(A6)			; FreeDiskObject
.cl:	MOVE.L	A6,A1
	MOVE.L	4.W,A6
	JSR	-414(A6)		; CloseLibrary
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
AhiIconN:	DC.B	"icon.library",0
	EVEN
	ENDC

; ---- AhiRunClose's start (OS alive, before AHI is closed): what this play's sound played on.
; Keeps every register.
AhiNoteSet:
	MOVEM.L	D0-D1,-(SP)
	MOVEQ	#AHI_N_PAULA,D0
	TST.B	AhiWantV
	BEQ.S	.s
	MOVEQ	#AHI_N_CPU,D0
	TST.B	AmgSnd040
	BEQ.S	.s
	TST.B	AhiOn
	BNE.S	.on
	MOVEQ	#AHI_N_NODEV,D0
	CMP.B	#SA_E_DEVICE,AhiErr
	BEQ.S	.s
	MOVEQ	#AHI_N_FAIL,D0
	IFD	AMG_AHINOPAULA
	CMP.B	#AHI_E_PAULA,AhiErr
	BNE.S	.s
	MOVEQ	#AHI_N_PDRV,D0
	ENDC
	BRA.S	.s
.on:	MOVEQ	#AHI_N_AHI,D0
	TST.B	AhiGone
	BEQ.S	.s
	MOVEQ	#AHI_N_GONE,D0		; AHI stopped ...
	MOVE.L	AhiHookF,D1
	BEQ.S	.s			; (no hook at all: it never streamed)
	LSL.L	#2,D1
	CMP.L	AhiFrm,D1
	BCC.S	.s
	MOVEQ	#AHI_N_SLOW,D0		; ... with hooks in fewer than 1/4 of the frames: a bursty mode
.s:	MOVE.B	D0,AhiNote
	MOVEM.L	(SP)+,D0-D1
	RTS

; ---- AhiRunClose's end (OS alive, back to the menu): after a game that wanted AHI the menu's
; screen title says what the sound played on; after a Paula game a title of ours goes. Keeps
; every register.
AhiTell:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	IFD	AMG_SNDTEST
	BSR	AmgSndAline		; test: "@A ..." on the serial port
	ENDC
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	BNE.S	.t
	BSR	AmgSndTitleOff
	BRA.S	.x
.t:	LEA	AhiTitleBuf,A1
	LEA	AhiTxSound(PC),A0
.c0:	MOVE.B	(A0)+,(A1)+
	BNE.S	.c0
	SUBQ.L	#1,A1
	LEA	AhiPlayLab,A0		; AHI: "AHI: <mode name>"
	CMP.B	#AHI_N_AHI,D0
	BEQ.S	.c1
	MOVE.L	(AhiNoteT-8,PC,D0.W*4),A0	; (the table starts at AHI_N_NODEV, 2)
.c1:	MOVE.B	(A0)+,(A1)+
	BNE.S	.c1
	MOVE.L	MainMenuWnd,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#-1,A1
	LEA	AhiTitleBuf,A2
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)		; SetWindowTitles
	ST	AhiTitled
.x:
	IFD	AMG_SNDTEST
	MOVE.L	AhiVisits,D0		; test: the menu with its title, grab 30 + the visit
	ADD.L	#30,D0
	JSR	AutoGrab
	ENDC
	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

AhiNoteT:	DC.L	AhiTxNoDev,AhiTxFail,AhiTxGone,AhiTxSlow,AhiTxCpu,AhiTxPDrv
AhiTxSound:	DC.B	"Sound: ",0
AhiTxNoDev:	DC.B	"Paula (no ahi.device)",0
AhiTxFail:	DC.B	"Paula (the AHI mode didn't open)",0
AhiTxGone:	DC.B	"Paula (AHI stopped, Paula took over)",0
AhiTxSlow:	DC.B	"Paula (AHI mode too slow: pick a low latency mode)",0
AhiTxCpu:	DC.B	"Paula (AHI needs a 68040 or 68060)",0
AhiTxPDrv:	DC.B	"Paula (an AHI Paula mode: Paula plays direct)",0
	EVEN

	IFD	AMG_SNDTEST
	IFND	AUTOTEST
	FAIL	"AMG_SNDTEST needs AUTOTEST (and AUTOHELP for the menu grab)"
	ENDC
	IFND	AMG_AHICYC
	FAIL	"AMG_SNDTEST needs AMG_AHICYC (the visits)"
	ENDC
; ---- test, at the menu's first grab (AutoTest.asm AutoGrab, OS alive): see the head of the file.
AmgSndTest:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	BSR	AmgSndSline
	BSR	AmgSndInOpen
	BEQ	.x
	MOVEQ	#AMGS_MENU,D0		; Sound, the pointer on Sound Output (its submenu: grab 21)
	BSR	AmgSndMtMenu
	BEQ	.cl
	BSR	AmgSndMtTitle
	BSR	AmgSndRDown
	MOVEQ	#40,D1
	BSR	AmgSndDelay
	MOVEQ	#0,D0
	BSR	AmgSndMtItem
	MOVEQ	#21,D0
	JSR	AutoGrab
	MOVEQ	#1,D0			; AHI Mode (grab 22)
	BSR	AmgSndMtItem
	MOVEQ	#22,D0
	JSR	AutoGrab
	MOVEQ	#AMGS_MENU,D0		; back on the title: let go, nothing picked
	BSR	AmgSndMtMenu
	BSR	AmgSndMtTitle
	BSR	AmgSndRUp
	MOVEQ	#30,D1
	BSR	AmgSndDelay
	TST.B	DirPrefs+AMGS_POUT	; a fresh start (Paula, no word): AHI picked with the mouse
	BNE	.cl
	CMP.L	#SM_BAD,AhiWordK
	BNE	.cl
	TST.B	AhiOff
	BNE	.cl
	MOVEQ	#AMGS_MENU,D0
	BSR	AmgSndMtMenu
	BSR	AmgSndMtTitle
	BSR	AmgSndRDown
	MOVEQ	#25,D1
	BSR	AmgSndDelay
	MOVEQ	#0,D0			; Sound Output
	BSR	AmgSndMtItem
	MOVEQ	#1,D0			; > AHI
	BSR	AmgSndMtSub
	BSR	AmgSndRUp
	MOVEQ	#40,D1
	BSR	AmgSndDelay
	MOVE.L	MainMenuGadgets+GD_Exit*4,A0	; Exit: Juan's Control takes the MENUPICK, then returns
	BSR	AmgSndGMid
	BSR	AmgSndInMove
	BSR	AmgSndLDown
	BSR	AmgSndLUp
	BSR	AmgSndInClose		; (the helper opens input.device in the same variables)
	IFND	AMG_RTG
	BSR	AmgSndHdmi		; the AGA program, an Emu68 HDMI mode: the warning on the switch
	BEQ.S	.nk			; to AHI (grab 40), OK
	MOVEQ	#1,D0
	MOVEQ	#40,D1
	MOVEQ	#1,D2
	BSR	AmgSndKidGo
.nk:
	ENDC
	LEA	MainMenuPunts,A1
	JSR	Control
	MOVEQ	#75,D1			; the helper done
	BSR	AmgSndDelay
	BSR	AmgSndInOpen
	BEQ	.x
	MOVEQ	#26,D0			; the screen title after the switch (mode as the settings)
	JSR	AutoGrab
	MOVE.L	#AMG_SNDTEST,D0		; the mode, as Pick AHI Mode... would set it
	BSR	AmgSndPicked
	JSR	SavePrefs		; Save Settings
	BSR	AmgSndSline
	MOVEQ	#24,D0			; the screen title now (AGA: the AHI-on-AGA warning)
	JSR	AutoGrab
	MOVEQ	#AMGS_MENU,D0		; AHI Mode again, now usable (grab 23)
	BSR	AmgSndMtMenu
	BSR	AmgSndMtTitle
	BSR	AmgSndRDown
	MOVEQ	#40,D1
	BSR	AmgSndDelay
	MOVEQ	#1,D0
	BSR	AmgSndMtItem
	MOVEQ	#23,D0
	JSR	AutoGrab
	MOVEQ	#AMGS_MENU,D0
	BSR	AmgSndMtMenu
	BSR	AmgSndMtTitle
	BSR	AmgSndRUp
	MOVEQ	#30,D1
	BSR	AmgSndDelay
	BSR	AmgSndInClose		; Pick AHI Mode... itself (sndmode API 2): the requester grabbed
	MOVEQ	#0,D0			; (41), Cancel; then Sound Output Paula, the requester again (42),
	MOVEQ	#41,D1			; OK on the preselected mode
	BSR	AmgSndRqTest
	JSR	AmgSndPaula
	BSR	AmgSndSline
	MOVEQ	#25,D0			; the screen title after Paula (ours gone)
	JSR	AutoGrab
	MOVEQ	#1,D0
	MOVEQ	#42,D1
	BSR	AmgSndRqTest
	BRA.S	.x
.cl:	BSR	AmgSndInClose
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; D0 = 0 Cancel, 1 OK; D1 = the grab: a helper process waits for the requester, says "@R" (its
; window, the button), grabs, clicks the button (on AGA after an OK the warning too, grab + 2);
; meanwhile Pick AHI Mode... as the menu calls it, then "@S". Keeps every register.
AmgSndRqTest:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVEQ	#1,D2
	IFND	AMG_RTG
	BSR	AmgSndHdmi		; OK on the preselected mode (the one in use), Emu68 HDMI's: then
	BEQ.S	.k			; the warning
	ADD.L	D0,D2
.k:
	ENDC
	BSR	AmgSndKidGo
	BEQ.S	.x
	JSR	AmgSndPick
	MOVEQ	#75,D1			; the helper's input.device closed again
	BSR	AmgSndDelay
	BSR	AmgSndSline
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
; D0 = the first window's button (0 Cancel, 1 OK; later ones OK), D1 = its grab (later ones + 2),
; D2 = how many windows: the helper process started -> NE. Keeps the rest.
AmgSndKidGo:
	MOVEM.L	D1/A0-A1/A6,-(SP)
	MOVE.L	D0,AmgSndRqWhat
	MOVE.L	D1,AmgSndRqGrab
	MOVE.L	D2,AmgSndRqN
	LEA	AmgSndRqTags,A0
	MOVE.L	#AmgSndRqKid,4(A0)
	MOVE.L	A0,D1
	MOVE.L	_DosBase,A6
	JSR	-498(A6)		; CreateNewProc
	MOVEM.L	(SP)+,D1/A0-A1/A6
	TST.L	D0
	RTS
; the helper process
AmgSndRqKid:
	BSR.S	AmgSndRqOne
	MOVEQ	#1,D0			; the next ones: OK
	MOVE.L	D0,AmgSndRqWhat
	ADDQ.L	#2,AmgSndRqGrab
	SUBQ.L	#1,AmgSndRqN
	BNE.S	AmgSndRqKid
	RTS
AmgSndRqOne:
	MOVEQ	#20-1,D7
.w:	MOVEQ	#50,D1
	BSR	AmgSndDelay
	MOVE.L	_IntuitionBase,A0
	MOVE.L	$34(A0),D0		; ib_ActiveWindow
	BEQ.S	.n
	CMP.L	MainMenuWnd,D0
	BNE.S	.got
.n:	DBF	D7,.w
	RTS
.got:	MOVEQ	#50,D1			; drawn
	BSR	AmgSndDelay
	MOVE.L	_IntuitionBase,A0
	MOVE.L	$34(A0),A3		; the requester's window
	MOVE.L	$3E(A3),A2		; wd_FirstGadget: AHI's buttons have no text of their own, so
	MOVEQ	#0,D2			; by place: the lowest row of the window's own gadgets, OK the
	MOVEQ	#-1,D5			; leftmost, Cancel the rightmost (D2 = found, D4/D5 = its middle)
.g:	MOVE.L	A2,D0
	BEQ.S	.nf
	TST.W	16(A2)			; gg_GadgetType: GTYP_SYSGADGET ($8000) skipped
	BMI.S	.ng
	MOVE.W	4(A2),D0		; its middle in the window (GFLG_RELRIGHT / RELBOTTOM: from the
	MOVE.W	6(A2),D1		; right or bottom edge)
	MOVE.W	12(A2),D3
	BTST	#4,D3
	BEQ.S	.rr
	ADD.W	8(A3),D0
	SUBQ.W	#1,D0
.rr:	BTST	#3,D3
	BEQ.S	.rb
	ADD.W	10(A3),D1
	SUBQ.W	#1,D1
.rb:	MOVE.W	8(A2),D3
	LSR.W	#1,D3
	ADD.W	D3,D0
	MOVE.W	10(A2),D3
	LSR.W	#1,D3
	ADD.W	D3,D1
	TST.L	D2
	BEQ.S	.take			; the first
	CMP.W	D5,D1
	BGT.S	.take			; a lower row
	BLT.S	.ng
	CMP.W	D4,D0			; the same row: OK the leftmost, Cancel the rightmost
	TST.L	AmgSndRqWhat
	BEQ.S	.can
	CMP.W	D4,D0
	BLT.S	.take
	BRA.S	.ng
.can:	CMP.W	D4,D0
	BLE.S	.ng
.take:	MOVEQ	#1,D2
	MOVE.W	D0,D4
	MOVE.W	D1,D5
.ng:	MOVE.L	(A2),A2
	BRA.S	.g
.nf:	TST.L	D2
	BNE.S	.k
	MOVEQ	#8,D4			; none: the close gadget
	MOVEQ	#5,D5
.k:	ADD.W	4(A3),D4		; on the screen
	ADD.W	6(A3),D5
	LEA	AmgSndArgv,A2		; "@R left top width height | screen w h | found x y"
	MOVEM.W	4(A3),D0-D1/D3/D6
	EXT.L	D0
	EXT.L	D1
	EXT.L	D3
	EXT.L	D6
	MOVEM.L	D0-D1/D3/D6,(A2)
	MOVE.L	46(A3),A0		; wd_WScreen
	MOVEQ	#0,D0
	MOVE.W	12(A0),D0
	MOVE.L	D0,16(A2)
	MOVE.W	14(A0),D0
	MOVE.L	D0,20(A2)
	MOVE.L	D2,24(A2)
	MOVE.L	D4,D0
	EXT.L	D0
	MOVE.L	D0,28(A2)
	MOVE.L	D5,D0
	EXT.L	D0
	MOVE.L	D0,32(A2)
	LEA	AmgSndRFmt(PC),A0
	BSR	AmgSndFmt
	MOVE.L	AmgSndRqGrab,D0
	JSR	AutoGrab
	BSR	AmgSndInOpen
	BEQ.S	.x
	MOVE.W	D4,D0
	MOVE.W	D5,D1
	BSR	AmgSndInMove
	BSR	AmgSndLDown
	BSR	AmgSndLUp
	BSR	AmgSndInClose
.x:	RTS
AmgSndRFmt:	DC.B	"@R win %ld %ld %ld %ld | screen %ld %ld | button %ld at %ld %ld",10,0
	EVEN

; ---- test, the menu's AHICYC loop before Continue (OS alive): Sound Output flipped as the menu
; does, then "@S". Keeps every register.
AmgSndCyc:
	BSR	AmgSndEff
	BNE.S	.p
	IFND	AMG_RTG
	BSR	AmgSndHdmi		; the AGA program, an Emu68 HDMI mode: the warning (grab 45), OK
	BEQ.S	.a
	MOVEM.L	D0-D2,-(SP)
	MOVEQ	#1,D0
	MOVEQ	#45,D1
	MOVEQ	#1,D2
	BSR	AmgSndKidGo
	MOVEM.L	(SP)+,D0-D2
.a:
	ENDC
	JSR	AmgSndAhi
	BRA.S	AmgSndSline
.p:	JSR	AmgSndPaula
; "@S cpu040 want eff out mode word-kind word-id off | Paula AHI AHI-Mode item flags | the AHI
; Mode line" on the serial port. Keeps every register.
AmgSndSline:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	AmgSndArgv,A2
	MOVEQ	#0,D0
	MOVE.B	AmgSnd040,D0
	AND.B	#1,D0
	MOVE.L	D0,(A2)+
	BSR	AmgSndWant
	SNE	D0
	AND.L	#1,D0
	MOVE.L	D0,(A2)+
	BSR	AmgSndEff
	SNE	D0
	AND.L	#1,D0
	MOVE.L	D0,(A2)+
	MOVEQ	#0,D0
	MOVE.B	DirPrefs+AMGS_POUT,D0
	MOVE.L	D0,(A2)+
	MOVE.L	DirPrefs+AMGS_PMODE,(A2)+
	MOVE.L	AhiWordK,(A2)+
	MOVE.L	AhiWordId,(A2)+
	MOVEQ	#0,D0
	MOVE.B	AhiOff,D0
	AND.B	#1,D0
	MOVE.L	D0,(A2)+
	MOVE.L	#AMGS_MENU+(0<<5)+(0<<11),D0
	BSR.S	.fl
	MOVE.L	#AMGS_MENU+(0<<5)+(1<<11),D0
	BSR.S	.fl
	MOVE.L	#AMGS_MENU+(1<<5)+($1F<<11),D0
	BSR.S	.fl
	MOVE.L	#AmgSndInfoTx,(A2)+
	LEA	AmgSndSFmt(PC),A0
	BSR	AmgSndFmt
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
.fl:	MOVEQ	#-1,D1
	MOVE.L	MainMenuMenus,D2
	BEQ.S	.fs
	MOVE.L	D2,A0
	MOVE.L	_IntuitionBase,A6
	JSR	-144(A6)		; ItemAddress
	TST.L	D0
	BEQ.S	.fs
	MOVE.L	D0,A0
	MOVEQ	#0,D1
	MOVE.W	12(A0),D1		; mi_Flags
.fs:	MOVE.L	D1,(A2)+
	RTS

; "@A visit note on err gone hook-frames frames frame-E span rate mode | the title" (AhiTell,
; OS alive, before the title). Keeps every register.
AmgSndAline:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	AmgSndArgv,A2
	MOVE.L	AhiVisits,(A2)+
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	MOVE.L	D0,(A2)+
	MOVE.B	AhiOn,D0		; (AhiRunClose cleared it: AhiErr 0 and a rate = it opened)
	AND.L	#1,D0
	MOVE.L	D0,(A2)+
	MOVEQ	#0,D0
	MOVE.B	AhiErr,D0
	MOVE.L	D0,(A2)+
	MOVE.B	AhiGone,D0
	AND.L	#1,D0
	MOVE.L	D0,(A2)+
	MOVE.L	AhiHookF,(A2)+
	MOVE.L	AhiFrm,(A2)+
	MOVE.L	AhiCfg+SA_FRAMET,(A2)+
	MOVE.L	AhiSpanFix,(A2)+
	MOVE.L	AhiRate,(A2)+
	MOVE.L	SaModeGot,(A2)+
	LEA	AhiPlayLab,A0
	MOVE.L	A0,(A2)+
	LEA	AmgSndAFmt(PC),A0
	BSR.S	AmgSndFmt
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

	IFND	AMG_RTG
; "@H mode drv hdmi" (AmgSndHdmi, D2 = the mode looked at). Keeps every register.
AmgSndHline:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	AmgSndArgv,A2
	MOVE.L	D2,(A2)+
	LEA	AmgSndDrv,A0
	MOVE.L	A0,(A2)+
	MOVEQ	#0,D0
	MOVE.B	AmgSndHdmiF,D0
	AND.L	#1,D0
	MOVE.L	D0,(A2)+
	LEA	AmgSndHFmt(PC),A0
	BSR.S	AmgSndFmt
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
AmgSndHFmt:	DC.B	"@H mode %08lx drv '%s' hdmi %ld",10,0
	EVEN
	ENDC

; A0 = the format, AmgSndArgv the values: RawDoFmt into AmgSndOut, then AutoPuts. Uses D0-D1/A0-A3/A6.
AmgSndFmt:
	LEA	AmgSndArgv,A1
	LEA	.pc(PC),A2
	LEA	AmgSndOut,A3
	MOVE.L	4.W,A6
	JSR	-522(A6)		; RawDoFmt
	LEA	AmgSndOut,A0
	JMP	AutoPuts
.pc:	MOVE.B	D0,(A3)+
	RTS

AmgSndSFmt:	DC.B	"@S cpu %ld want %ld eff %ld out %ld mode %08lx word %ld %08lx off %ld | "
		DC.B	"paula %04lx ahi %04lx ahimode %04lx | %s",10,0
AmgSndAFmt:	DC.B	"@A visit %ld note %ld on %ld err %ld gone %ld hookfr %ld frames %ld frameE %ld "
		DC.B	"span %ld rate %ld mode %08lx | %s",10,0
	EVEN

; the test's mouse (input.device), as AmgMenu.asm's AMG_BIGTEST helpers -> NE: open
AmgSndInOpen:
	MOVEM.L	D1/A0-A1/A6,-(SP)
	MOVE.L	4.W,A6
	JSR	-666(A6)		; CreateMsgPort
	MOVE.L	D0,AmgSndInPort
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVEQ	#48,D0
	JSR	-654(A6)		; CreateIORequest
	MOVE.L	D0,AmgSndInReq
	BEQ.S	.x
	LEA	AmgSndInName(PC),A0
	MOVEQ	#0,D0
	MOVE.L	AmgSndInReq,A1
	MOVEQ	#0,D1
	JSR	-444(A6)		; OpenDevice
	TST.L	D0
	SEQ	D0
	EXT.W	D0
	EXT.L	D0
.x:	MOVEM.L	(SP)+,D1/A0-A1/A6
	TST.L	D0
	RTS
AmgSndInClose:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	4.W,A6
	MOVE.L	AmgSndInReq,A1
	JSR	-450(A6)		; CloseDevice
	MOVE.L	AmgSndInReq,A0
	JSR	-660(A6)		; DeleteIORequest
	MOVE.L	AmgSndInPort,A0
	JSR	-672(A6)		; DeleteMsgPort
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
; the pointer to D0/D1 on the menu's screen (IECLASS_NEWPOINTERPOS, IESUBCLASS_PIXEL)
AmgSndInMove:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	MOVE.L	Scr,AmgSndInPix
	MOVE.W	D0,AmgSndInPix+4
	MOVE.W	D1,AmgSndInPix+6
	MOVE.L	#$13010000,D0
	MOVE.W	AmgSndInQual,D1
	MOVE.L	#AmgSndInPix,D2
	BSR.S	AmgSndInEv
	MOVEQ	#2,D1
	BSR	AmgSndDelay
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
AmgSndLDown:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	MOVE.L	#$02000068,D0		; IECLASS_RAWMOUSE, IECODE_LBUTTON
	MOVE.L	#$C000,D1		; RELATIVEMOUSE | LEFTBUTTON
	BRA.S	AmgSndInBut
AmgSndLUp:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	MOVE.L	#$020000E8,D0
	MOVE.L	#$8000,D1
	BRA.S	AmgSndInBut
AmgSndRDown:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	MOVE.W	#$2000,AmgSndInQual	; RBUTTON held for the moves
	MOVE.L	#$02000069,D0		; IECODE_RBUTTON
	MOVE.L	#$A000,D1
	BRA.S	AmgSndInBut
AmgSndRUp:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	CLR.W	AmgSndInQual
	MOVE.L	#$020000E9,D0
	MOVE.L	#$8000,D1
AmgSndInBut:
	MOVEQ	#0,D2
	BSR.S	AmgSndInEv
	MOVEQ	#5,D1
	BSR	AmgSndDelay
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
; D0 = class.b subclass.b code.w, D1.w = qualifier, D2 = ie_EventAddress -> written
AmgSndInEv:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	LEA	AmgSndInEvt,A0
	CLR.L	(A0)
	MOVE.L	D0,4(A0)
	MOVE.W	D1,8(A0)
	MOVE.L	D2,10(A0)
	CLR.L	14(A0)
	CLR.L	18(A0)
	MOVE.L	AmgSndInReq,A1
	MOVE.W	#11,28(A1)		; IND_WRITEEVENT
	MOVE.L	#22,36(A1)
	MOVE.L	A0,40(A1)
	MOVE.L	4.W,A6
	JSR	-456(A6)		; DoIO
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
; D1 = ticks
AmgSndDelay:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	_DosBase,A6
	JSR	-198(A6)		; Delay
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
; A0 = a gadget of the main window -> D0/D1 = its middle on the screen
AmgSndGMid:
	MOVE.L	MainMenuWnd,A1
	MOVE.W	4(A1),D0
	ADD.W	4(A0),D0
	MOVE.W	8(A0),D2
	LSR.W	#1,D2
	ADD.W	D2,D0
	MOVE.W	6(A1),D1
	ADD.W	6(A0),D1
	MOVE.W	10(A0),D2
	LSR.W	#1,D2
	ADD.W	D2,D1
	RTS
; D0 = a menu's number -> A2 = it (NE), EQ: none
AmgSndMtMenu:
	MOVE.L	MainMenuWnd,A2
	MOVE.L	28(A2),A2		; wd_MenuStrip
	BRA.S	.t
.n:	MOVE.L	(A2),A2
.t:	MOVE.L	A2,D1
	BEQ.S	.x
	DBF	D0,.n
	MOVE.L	A2,D1
.x:	RTS
; A2 = a menu: the pointer on its title. D5 = the screen's bar height
AmgSndMtTitle:
	MOVE.L	Scr,A1
	MOVEQ	#0,D5
	MOVE.B	30(A1),D5		; sc_BarHeight
	MOVE.W	4(A2),D0
	MOVE.W	8(A2),D2
	LSR.W	#1,D2
	ADD.W	D2,D0
	MOVE.W	D5,D1
	LSR.W	#1,D1
	BRA	AmgSndInMove
; A2 = the open menu, D0 = an item's number: the pointer a quarter into it (its submenu opens);
; A3 = the item, D6/D7 = its box's left and top on the screen
AmgSndMtItem:
	MOVE.L	18(A2),A3		; mu_FirstItem
	BRA.S	.t
.n:	MOVE.L	(A3),A3
.t:	DBF	D0,.n
	MOVE.W	4(A2),D6
	ADD.W	4(A3),D6
	MOVE.W	D5,D7
	ADDQ.W	#1,D7
	ADD.W	6(A3),D7
	MOVE.W	D6,D0
	MOVE.W	8(A3),D2
	LSR.W	#2,D2
	ADD.W	D2,D0
	MOVE.W	D7,D1
	MOVE.W	10(A3),D2
	LSR.W	#1,D2
	ADD.W	D2,D1
	BSR	AmgSndInMove
	MOVEQ	#40,D1
	BRA	AmgSndDelay
; A3 = the item (D6/D7 its place), D0 = a sub-item's number: the pointer on it
AmgSndMtSub:
	MOVE.L	28(A3),A4		; mi_SubItem
	BRA.S	.t
.n:	MOVE.L	(A4),A4
.t:	DBF	D0,.n
	MOVE.W	D6,D0
	ADD.W	4(A4),D0
	MOVE.W	8(A4),D2
	LSR.W	#1,D2
	ADD.W	D2,D0
	MOVE.W	D7,D1
	ADD.W	6(A4),D1
	MOVE.W	10(A4),D2
	LSR.W	#1,D2
	ADD.W	D2,D1
	BSR	AmgSndInMove
	MOVEQ	#40,D1
	BRA	AmgSndDelay
AmgSndInName:	DC.B	"input.device",0
	EVEN
	ENDC

	SECTION	AmgSndData,DATA
; Juan's menu tables (ControlMenuPick): Sound > Sound Output > Paula / AHI, AHI Mode > (the mode
; line) / Pick AHI Mode... / Automatic
MenuSound:	DC.L	AmgSndOutTab
		DC.L	AmgSndModeTab
AmgSndOutTab:	DC.L	AmgSndPaula,AmgSndAhi
AmgSndModeTab:	DC.L	ControlRET,AmgSndPick,AmgSndAuto
AmgSndMTitle:	DC.B	"Sound  ",0	; trailing spaces: menu bar spacing as Juan's titles ('Options  ')
AmgSndOutTx:	DC.B	"Sound Output",0
AmgSndPaulaTx:	DC.B	"Paula",0
AmgSndAhiTx:	DC.B	"AHI",0
AmgSndModeTx:	DC.B	"AHI Mode",0
AmgSndPickTx:	DC.B	"Pick AHI Mode...",0
AmgSndAutoTx:	DC.B	"Automatic",0
AmgSndInfoTx:	DC.B	"AHI default"		; (AmgSndLabel, padded)
		IFD	AMG_SUBFIT
		DCB.B	AMGS_INFOW+1-11,0
		ELSE
		DCB.B	AMGS_PAD+1-11,0
		ENDC
AmgSnd040:	DC.B	0		; a 68040 or 68060: AHI can be chosen
AhiWantV:	DC.B	0		; this play wanted AHI
AhiNote:	DC.B	0		; AHI_N_*: what it played on
AhiTitled:	DC.B	0		; the menu's screen title is ours
	CNOP	0,4
	IFD	AMG_SNDTEST
AmgSndInQual:	DC.W	0
	CNOP	0,4
AmgSndRqTags:	DC.L	$800003EB,0		; NP_Entry
		DC.L	$800003F4,AmgSndRqName	; NP_Name
		DC.L	$800003F5,8192		; NP_StackSize
		DC.L	0
AmgSndRqName:	DC.B	"AmgSndRq",0
	CNOP	0,4
AmgSndRqWhat:	DC.L	0
AmgSndRqGrab:	DC.L	0
AmgSndRqN:	DC.L	0
	ENDC

	SECTION	AmgSndBss,BSS
	IFND	AMG_RTG
AMGS_APREFS	= 1024
AmgSndAPrefs:	DS.B	AMGS_APREFS	; ENV:Sys/ahi.prefs
AmgSndDrv:	DS.B	32		; AHIDB_Driver
AmgSndHdmiF:	DS.B	1		; AmgSndHdmi's answer
	CNOP	0,4
	ENDC
AhiHookF:	DS.L	1		; frames a hook came in, this play
AmgSndPGfx:	DS.L	1		; graphics.library over Pick AHI Mode...
AmgSndPTF:	DS.L	1		; its font
AhiHookL:	DS.L	1		; SaHooks at the last frame
AhiSpanFix:	DS.L	1		; the chip's span on AGA (24.8), 0 = from the frame
AmgSndLab:	DS.B	SM_LABEL	; SmLabel's "AHI: <mode name>"
AhiPlayLab:	DS.B	SM_LABEL	; the mode that played
AhiTitleBuf:	DS.B	SM_LABEL+64
	IFD	AMG_SNDTEST
AmgSndInPort:	DS.L	1
AmgSndInReq:	DS.L	1
AmgSndInPix:	DS.L	2
AmgSndInEvt:	DS.B	22
	CNOP	0,4
AmgSndArgv:	DS.L	16
AmgSndOut:	DS.B	256
	ENDC

	IFD	AMG_GAMESDIR
; ---- Insert's requester: a saved drawer that is gone (the owner, 14 Dec 2026). Before RequestFile
; (OS alive), A0 = the file requester: its drawer (saved in S:AmiMasterGear.prefs, or the last one
; used) is tested with a silent Lock (no "insert volume" requester). Gone, e.g. a test folder
; deleted since: the requester opens in the GAMES ToolType's folder, else the program's own
; (a real path, so Save Settings stores one), not in the volume list. Keeps every register.
	SECTION	AmgGamesCode,CODE
AmgDrawerChk:
	MOVEM.L	D0-D3/A0-A2/A6,-(SP)
	MOVE.L	A0,A2
	TST.L	8(A2)			; fr_Drawer
	BEQ.S	.as
	MOVE.L	4.W,A6
	SUB.L	A1,A1
	JSR	-294(A6)		; FindTask(0)
	MOVE.L	D0,A1
	MOVE.L	$B8(A1),-(SP)		; pr_WindowPtr
	MOVE.L	A1,-(SP)
	MOVEQ	#-1,D0
	MOVE.L	D0,$B8(A1)		; no DOS requesters
	MOVE.L	_DosBase,A6
	MOVE.L	8(A2),D1
	MOVEQ	#-2,D2			; ACCESS_READ
	JSR	-84(A6)			; Lock
	MOVE.L	(SP)+,A1
	MOVE.L	(SP)+,$B8(A1)
	TST.L	D0
	BEQ.S	.gone
	MOVE.L	D0,D1
	JSR	-90(A6)			; UnLock
	BRA.S	.as
.gone:	LEA	AmgGamesDir,A1
	TST.B	(A1)
	BNE.S	.d
	JSR	-600(A6)		; GetProgramDir
	MOVE.L	D0,D1
	BEQ.S	.as
	MOVE.L	#AmgProgPath,D2
	MOVE.L	#AMG_GAMESMAX,D3
	JSR	-402(A6)		; NameFromLock
	LEA	AmgProgPath,A1
	TST.L	D0
	BEQ.S	.as
.d:	MOVE.L	A1,AmgInsTags+4
	MOVE.L	#$80080009,AmgInsTags	; ASLFR_InitialDrawer
	BRA.S	.x
.as:	MOVEQ	#1,D0			; TAG_IGNORE: as before
	MOVE.L	D0,AmgInsTags
.x:	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	RTS

; ---- AhiTT (Workbench start): D5 = the icon's ToolTypes (0: none), A6 = icon.library: the GAMES
; ToolType -> AmgGamesDir. Keeps every register.
AmgGamesTT:
	IFD	AMG_COLECO
	JMP	AmgColGamesTT		; 3.0: AmgColTT (BIOS=), then the two below (the same 6 bytes)
AmgGamesTTB	EQU	*
	ELSE
	MOVEM.L	D0-D1/A0-A1,-(SP)
	TST.L	D5
	ENDC
	BEQ.S	.x
	MOVE.L	D5,A0
	LEA	AmgGamesN(PC),A1
	JSR	-96(A6)			; FindToolType
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A0
	LEA	AmgGamesDir,A1
	MOVE.W	#AMG_GAMESMAX-2,D0
.c:	MOVE.B	(A0)+,(A1)+
	DBEQ	D0,.c
	CLR.B	(A1)
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS
AmgGamesN:	DC.B	"GAMES",0
	EVEN
AMG_GAMESMAX	=256

	SECTION	AmgGamesData,DATA
AmgInsTags:	DC.L	1,0		; ASLFR_InitialDrawer when the drawer is gone (AmgDrawerChk)
	DC.L	2,InsLoadTags		; TAG_MORE: Juan's
	SECTION	AmgGamesBss,BSS
AmgGamesDir:	DS.B	AMG_GAMESMAX	; the GAMES ToolType, "" = none
AmgProgPath:	DS.B	AMG_GAMESMAX	; the program's folder
	ENDC

	IFD	AMG_SUBFIT
; ---- the AHI Mode submenu fits its text (the owner, 14 Dec 2026): the info line is no longer padded
; to AMGS_PAD; after LayoutMenus AmgSndFitK keeps GadTools' margin (the sub-items' width less the
; widest text), and on every change AmgSndSync sets the sub-items' width to the widest text plus
; that margin, pulled left if the screen needs (AmgSndPlace moves it right again when there is
; room), then SetMenuStrip. Keep every register.
	SECTION	AmgSubFitCode,CODE
AmgSndFitK:
	MOVEM.L	D0-D3/A0-A3/A6,-(SP)
	BSR.W	AmgSndModeSub
	BEQ.S	.x
	BSR.W	AmgSndMaxW
	MOVE.W	8(A2),D0		; mi_Width
	SUB.W	D2,D0
	MOVE.W	D0,AmgSndFitKv
.x:	MOVEM.L	(SP)+,D0-D3/A0-A3/A6
	RTS
AmgSndFit:
	MOVEM.L	D0-D3/A0-A3/A6,-(SP)
	TST.W	AmgSndFitKv
	BMI.S	.x			; not laid out yet
	BSR.W	AmgSndModeSub
	BEQ.S	.x
	BSR.W	AmgSndMaxW
	ADD.W	AmgSndFitKv,D2		; the new width
	MOVE.L	Scr,A0
	MOVE.W	12(A0),D3		; the room: screen width - menu left - item left - width
	SUB.W	4(A1),D3
	SUB.W	4(A3),D3
	SUB.W	D2,D3
	BPL.S	.r
	MOVEQ	#0,D3
.r:	MOVE.L	A2,A0
.s:	MOVE.W	D2,8(A0)
	CMP.W	4(A0),D3		; past the screen's right edge: pulled left
	BGE.S	.n
	MOVE.W	D3,4(A0)
.n:	MOVE.L	(A0),D0
	MOVE.L	D0,A0
	BNE.S	.s
.x:	MOVEM.L	(SP)+,D0-D3/A0-A3/A6
	RTS
; A1 = the Sound menu, A3 = AHI Mode, A2 = its first sub-item (Z: none); A6 = intuition
AmgSndModeSub:
	MOVE.L	_IntuitionBase,A6
	MOVE.L	MainMenuMenus,D0
	BEQ.S	.z
	MOVE.L	D0,A1
	MOVEQ	#AMGS_MENU-1,D1
.m:	MOVE.L	(A1),D0			; mu_NextMenu
	BEQ.S	.z
	MOVE.L	D0,A1
	DBF	D1,.m
	MOVE.L	MainMenuMenus,A0
	MOVE.L	#AMGS_MENU+(1<<5)+($1F<<11),D0	; AHI Mode
	MOVE.L	A1,-(SP)
	JSR	-144(A6)		; ItemAddress
	MOVE.L	(SP)+,A1
	TST.L	D0
	BEQ.S	.z
	MOVE.L	D0,A3
	MOVE.L	28(A3),D0		; mi_SubItem
	MOVE.L	D0,A2
	RTS
.z:	MOVEQ	#0,D0
	RTS
; A2 = the first sub-item, A6 = intuition -> D2.W = the widest text. Keeps A1-A3.
AmgSndMaxW:
	MOVEQ	#0,D2
	MOVEM.L	A1-A2,-(SP)
.i:	MOVE.L	18(A2),D0		; mi_ItemFill
	BEQ.S	.n
	MOVE.L	D0,A0
	MOVE.L	A2,-(SP)
	JSR	-330(A6)		; IntuiTextLength
	MOVE.L	(SP)+,A2
	CMP.W	D2,D0
	BLE.S	.n
	MOVE.W	D0,D2
.n:	MOVE.L	(A2),D0			; mi_NextItem
	MOVE.L	D0,A2
	BNE.S	.i
	MOVEM.L	(SP)+,A1-A2
	RTS
	SECTION	AmgSubFitData,DATA
AmgSndFitKv:	DC.W	-1		; GadTools' margin, -1 = not laid out yet
	ENDC
