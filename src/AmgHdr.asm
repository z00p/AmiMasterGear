; AmgHdr.asm: 2.2, settings picked from the cartridge at Insert (AMG_HDRPICK, AMG_PALLIST).
;
; Called from Juan's Insert (AmiMasterGear_Menu.asm) right after his MiraTipoCart, which has set
; the System row from the extension (.sms / .ms = Master System, .gg = Game Gear, anything else
; left as it was), in place of his Game Gear country check (v0.8: on a Game Gear, ROM $7FFF
; bits 5-4 = 01 -> Japanese, else European).
;
; Cartridges > Auto-Detect Settings (a tick, prefs byte $12A: 0 = on, the default and what every
; older prefs file holds; $FF = off). Off: nothing here runs, not even Juan's country check: the
; System row comes from the extension only, Country Code and Screen stay as the user set them.
; On, in this order:
;  1. Console. The extension decides for .sms / .ms and .gg (the ROM can't: a Game Gear runs a
;     cartridge in Master System mode when the cartridge holds a pin of the console's cartridge
;     port, nothing in the ROM says so; native Game Gear games with an export Master System
;     header and Master System-mode Game Gear cartridges with Game Gear headers both exist).
;     Exceptions, by CRC-32: AmghList kind 1, .gg files that are Master System-mode cartridges
;     (the pin) -> Master System. Any other extension: the header's region nibble (below), when
;     there is a valid header: 3/4 -> Master System, 5/6/7 -> Game Gear; no header: as before.
;  2. Country Code (prefs $19: Game Gear port $00 bit 6, Master System port $3F/$DD TH read-back):
;     Game Gear: Juan's v0.8 check of ROM $7FFF, unchanged, but for the console just picked (his
;     read prefs $16, the console of the last Power ON). Master System: from a valid header only,
;     nibble 3 -> Japanese, 4 -> European; 5-7 or no header: as the user set it.
;  3. 50 Hz (AMG_PALLIST): a Master System cartridge in AmghList kind 2 sets Screen to PAL; the
;     user's own Screen comes back at the next Insert of anything else (unless the user has
;     changed Screen since). Game Gear: never.
;     AMG_PALTEMP (needs AMG_PALLIST): that PAL is the game's, not the user's. Save Prefs writes
;     the user's own Screen (AmghSavePrefs), and a Screen picked by hand on the gadget is the
;     user's from then on (AmghScrUser), also while the listed game is in: the next Insert
;     leaves it alone. Loading prefs is only at start-up (no listed game in yet). Load Frozen
;     does not touch Screen (a frozen file holds no prefs), so it leaves both alone.
; The user can change System, Country Code and Screen after Insert as before: those win until the
; next Insert.
;
; Header ("TMR SEGA"): at ROM $7FF0, else $3FF0, else $1FF0; byte +$F high nibble = region:
; 3 SMS Japan, 4 SMS export, 5 GG Japan, 6 GG export, 7 GG international. Valid = the signature
; and a nibble 3-7 (the checksum is not looked at: homebrew often leaves it wrong).

	IFND	AMG_ANYSIZE
	FAIL	"AMG_HDRPICK needs AMG_ANYSIZE (AmgRealPages)"
	ENDC
	IFD	AMG_PALTEMP
	IFND	AMG_PALLIST
	FAIL	"AMG_PALTEMP needs AMG_PALLIST"
	ENDC
	ENDC

AMGH_ITEM	= 11		; Cartridges menu: 10 bar, 11 Auto-Detect Settings

	SECTION	AmgHdrCode,CODE

AmgHdrPick:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	AmghCrcOk
	SF	AmghPalNow
	MOVE.B	#"-",AmghSrc
	BSR	AmghSize			; D7 = the ROM's bytes
	IFD	AMG_PALLIST
	TST.B	AmghPalSet			; a listed game set PAL last time: the user's Screen back
	BEQ.S	.np
	SF	AmghPalSet
	BSR	AmghScrGet
	TST.W	D0
	BNE.S	.np				; changed by the user since: theirs
	MOVEQ	#0,D1
	MOVE.B	AmghPalUser,D1
	BSR	AmghScrSet
.np:
	ENDC
	IFD	AMG_COLECO
	JMP	AmgColHdr			; 3.0: a ColecoVision cartridge, else the three below
	NOP					; (AmgColeco.asm; 6 + 4 bytes)
	NOP
AmgHdrCcB	EQU	*
	ELSE
	MOVEQ	#1,D1				; Cartridges > Auto-Detect Settings
	MOVEQ	#AMGH_ITEM,D0
	JSR	CogeCheck
	ENDC
	BNE.S	.on
	MOVE.B	#"O",AmghSrc
	BRA	.done
.on:
	MOVE.L	InsReqBase,A0			; the extension again, as MiraTipoCart found it
	MOVE.L	4(A0),A0
	IFD	AUTOTEST
	LEA	FileNom,A0
	ENDC
	JSR	BuscaExt
	MOVE.L	D0,D6
	BMI.S	.other
	BEQ.S	.sys				; .sms / .ms: the extension
	MOVE.B	#"E",AmghSrc			; .gg: the extension, unless listed
	MOVEQ	#1,D0
	BSR	AmghFind
	BEQ.S	.sys
	MOVE.B	#"L",AmghSrc
	MOVEQ	#0,D1				; a Master System-mode Game Gear cartridge
	BSR	AmghSys
	BRA.S	.sys
.other:
	BSR	AmghHdr
	TST.L	D0
	BEQ.S	.sys				; no valid header: the row as it was
	MOVE.B	#"H",AmghSrc
	MOVEQ	#0,D1
	CMP.B	#5,D0
	BCS.S	.hs
	MOVEQ	#1,D1
.hs:	BSR	AmghSys
.sys:
	CMP.B	#"-",AmghSrc
	BNE.S	.sys2
	TST.L	D6
	BMI.S	.sys2
	MOVE.B	#"E",AmghSrc
.sys2:
	LEA	MainMenuPunts,A0		; the console now on the System row
	MOVE.W	#GD_EmuType,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	TST.W	D0
	BEQ.S	.ms
	MOVE.L	DirCart,A0			; Game Gear: Juan's v0.8 check of ROM $7FFF
	ADD.L	#$80+$4000+$80+$3FFF,A0
	MOVE.B	(A0),D0
	AND.B	#$30,D0
	CMP.B	#$10,D0
	BEQ.S	.gj
	JSR	European
	BRA.S	.done
.gj:	JSR	Japanese
	BRA.S	.done
.ms:	BSR	AmghHdr				; Master System: a valid header's 3 or 4
	CMP.B	#3,D0
	BNE.S	.m4
	JSR	Japanese
	BRA.S	.pal
.m4:	CMP.B	#4,D0
	BNE.S	.pal
	JSR	European
.pal:
	IFD	AMG_PALLIST
	MOVEQ	#2,D0
	BSR	AmghFind
	BEQ.S	.done
	BSR	AmghScrGet			; a game that needs 50 Hz: Screen PAL, the user's kept
	MOVE.B	D0,AmghPalUser
	ST	AmghPalSet
	ST	AmghPalNow
	MOVEQ	#0,D1
	BSR	AmghScrSet
	ENDC
	IFD	AMG_COLECO
AmgHdrDoneB	EQU	*
	ENDC
.done:
	IFD	AMG_HDRTEST
	BSR	AmghReport
	ENDC
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; D7 = the cartridge's bytes: the file (less a 512-byte copier header) within its 16K pages
AmghSize:
	MOVE.L	BucFile,D7
	TST.B	RawCartSize
	BEQ.S	.r
	SUB.L	#$200,D7
.r:	MOVEQ	#0,D0
	MOVE.W	AmgRealPages,D0
	MOVEQ	#14,D1
	LSL.L	D1,D0
	CMP.L	D0,D7
	BLS.S	.ok
	MOVE.L	D0,D7
.ok:	RTS

; D0 = a ROM address -> A0 = its byte in DirCart (pages of $4000 bytes, $4080 apart, after $80).
; D1-D2 used.
AmghPtr:
	MOVE.L	D0,D1
	MOVEQ	#14,D2
	LSR.L	D2,D1
	MULU.W	#$4080,D1
	AND.L	#$3FFF,D0
	ADD.L	D1,D0
	MOVE.L	DirCart,A0
	LEA	$80(A0,D0.L),A0
	RTS

; -> D0.L = the region nibble (3-7) of a valid header, else 0. D1-D2, A0-A1 used.
AmghHdr:
	LEA	AmghOffs(PC),A1
.n:	MOVE.L	(A1)+,D0
	BEQ.S	.none
	BSR.S	AmghPtr
	CMP.L	#"TMR ",(A0)
	BNE.S	.n
	CMP.L	#"SEGA",4(A0)
	BNE.S	.n
	MOVEQ	#0,D0
	MOVE.B	15(A0),D0
	LSR.B	#4,D0
	CMP.B	#3,D0
	BCS.S	.none
	CMP.B	#7,D0
	BHI.S	.none
	RTS
.none:	MOVEQ	#0,D0
	RTS
AmghOffs:	DC.L	$7FF0,$3FF0,$1FF0,0

; D1 = 0 Master System, 1 Game Gear: the System row, as MiraTipoCart sets it
AmghSys:
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_EmuType,D2
	MOVE.L	#$8008000F,D0			; GTCY_Active
	JMP	UpdateTag

	IFD	AMG_PALLIST
; -> D0.W = the Screen row (0 PAL, 1 NTSC)
AmghScrGet:
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_ScrMode,D1
	MOVEQ	#0,D0
	JMP	GetGadgetValue
; D1 = 0 PAL, 1 NTSC: the Screen row
AmghScrSet:
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_ScrMode,D2
	MOVE.L	#$8008000F,D0
	JMP	UpdateTag
	ENDC

	IFD	AMG_PALTEMP
; Juan's GADGETUP dispatch (MainMenuPunts) calls this after a click on the Screen gadget: the
; Screen picked by hand is the user's own, also while a listed game's PAL is in.
AmghScrUser:
	MOVEM.L	D0-D1/A0,-(SP)
	BSR	AmghScrGet
	MOVE.B	D0,AmghPalUser
	SF	AmghPalSet
	MOVEM.L	(SP)+,D0-D1/A0
	RTS

; Juan's SavePrefs jumps here. His routine (AmghSavePrefs0: ActuPrefs, AmghPrefsUser, the file)
; writes the user's own Screen; then prefs $0F holds the live Screen again, as ActuPrefs leaves it.
AmghSavePrefs:
	JSR	AmghSavePrefs0
	MOVEM.L	D0-D1/A0,-(SP)
	BSR	AmghScrGet
	MOVE.B	D0,DirPrefs+$0F
	MOVEM.L	(SP)+,D0-D1/A0
	RTS
; In Juan's SavePrefs after ActuPrefs: while a listed game's PAL is in, prefs $0F = the user's own
AmghPrefsUser:
	TST.B	AmghPalSet
	BEQ.S	.r
	MOVE.B	AmghPalUser,DirPrefs+$0F
.r:	RTS
	ENDC

; D0 = the kind wanted, D7 = the ROM's bytes -> Z clear (NE) when the cartridge is in AmghList.
; Size and the long at ROM $7FFC first, so the CRC-32 is only worked out for a likely match.
AmghFind:
	MOVEM.L	D1-D6/A0-A1,-(SP)
	MOVE.L	D0,D6
	CMP.L	#$8000,D7
	BCS.S	.no
	MOVE.L	#$7FFC,D0
	BSR	AmghPtr
	MOVE.L	(A0),D5
	LEA	AmghList,A1
.n:	MOVE.L	(A1)+,D0
	BEQ.S	.no
	MOVEM.L	(A1)+,D1-D3			; the long at $7FFC, CRC-32, kind
	CMP.L	D6,D3
	BNE.S	.n
	CMP.L	D7,D0
	BNE.S	.n
	CMP.L	D5,D1
	BNE.S	.n
	BSR	AmghCrc
	CMP.L	D2,D0
	BNE.S	.n
	MOVEQ	#1,D0
	BRA.S	.r
.no:	MOVEQ	#0,D0
.r:	MOVEM.L	(SP)+,D1-D6/A0-A1
	TST.L	D0
	RTS

; D7 = the ROM's bytes -> D0 = their CRC-32 (zip / No-Intro), worked out once an Insert.
; The table (1K) is made at the first use.
AmghCrc:
	TST.B	AmghCrcOk
	BEQ.S	.c
	MOVE.L	AmghCrcVal,D0
	RTS
.c:	MOVEM.L	D1-D4/A0-A2,-(SP)
	LEA	AmghTab,A2
	TST.B	AmghTabOk
	BNE.S	.t
	MOVE.L	A2,A0
	MOVEQ	#0,D1
.g:	MOVE.L	D1,D0
	MOVEQ	#8-1,D2
.b:	LSR.L	#1,D0
	BCC.S	.x
	EOR.L	#$EDB88320,D0
.x:	DBF	D2,.b
	MOVE.L	D0,(A0)+
	ADDQ.W	#1,D1
	CMP.W	#256,D1
	BNE.S	.g
	ST	AmghTabOk
.t:	MOVEQ	#-1,D0
	MOVE.L	D7,D3
	MOVE.L	DirCart,A1
	LEA	$80(A1),A1
.pg:	MOVE.L	#$4000,D4
	CMP.L	D4,D3
	BCC.S	.full
	MOVE.L	D3,D4
.full:	SUB.L	D4,D3
	MOVE.L	A1,A0
	SUBQ.W	#1,D4
.by:	MOVE.B	(A0)+,D1
	EOR.B	D0,D1
	AND.W	#$FF,D1
	LSR.L	#8,D0
	MOVE.L	(A2,D1.W*4),D2
	EOR.L	D2,D0
	DBF	D4,.by
	ADD.L	#$4080,A1
	TST.L	D3
	BNE.S	.pg
	NOT.L	D0
	MOVE.L	D0,AmghCrcVal
	ST	AmghCrcOk
	MOVEM.L	(SP)+,D1-D4/A0-A2
	RTS

	IFD	AMG_HDRTEST
; test builds (AUTOTEST): "@H S<System row> C<Country $19> V<Screen row> <how> <CRC-32> P<50 Hz set>
; A<prefs $12A>" after each Insert (AMG_PALTEMP: then " U<the user's own Screen>"); how: E
; extension, L list, H header, - none, O Auto-Detect off.
; ActuPrefs first (as Power ON and Save Prefs do), so $12A shows the tick as Save Prefs stores it.
AmghReport:
	MOVE.L	D7,-(SP)
	JSR	ActuPrefs
	MOVE.L	(SP)+,D7
	LEA	AmghRepTx+4,A1
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_EmuType,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	ADD.B	#"0",D0
	MOVE.B	D0,(A1)
	MOVE.B	DirPrefs+$19,D0
	ADD.B	#"0",D0
	MOVE.B	D0,3(A1)
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_ScrMode,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	ADD.B	#"0",D0
	MOVE.B	D0,6(A1)
	MOVE.B	AmghSrc,8(A1)
	BSR	AmghCrc				; (D7 = the size, from AmgHdrPick)
	LEA	10(A1),A0
	MOVEQ	#8-1,D2
.hx:	ROL.L	#4,D0
	MOVEQ	#$F,D1
	AND.B	D0,D1
	MOVE.B	AmghHex(PC,D1.W),(A0)+
	DBF	D2,.hx
	MOVE.B	#"0",20(A1)
	TST.B	AmghPalNow
	BEQ.S	.p
	MOVE.B	#"1",20(A1)
.p:	MOVEQ	#0,D0
	MOVE.B	DirPrefs+$12A,D0
	MOVEQ	#$F,D1
	AND.B	D0,D1
	MOVE.B	AmghHex(PC,D1.W),24(A1)
	LSR.B	#4,D0
	MOVE.B	AmghHex(PC,D0.W),23(A1)
	IFD	AMG_PALTEMP
	LEA	MainMenuPunts,A0		; U<the user's own Screen>: the kept one while a listed
	MOVE.W	#GD_ScrMode,D1			; game's PAL is in, else the row
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	TST.B	AmghPalSet
	BEQ.S	.u
	MOVE.B	AmghPalUser,D0
.u:	ADD.B	#"0",D0
	MOVE.B	D0,27(A1)
	ENDC
	LEA	AmghRepTx,A0
	JMP	AutoPuts
AmghHex:	DC.B	"0123456789ABCDEF"
	IFD	AMG_PALTEMP
AmghRepTx:	DC.B	"@H S0 C0 V0 - 00000000 P0 A00 U0",10,0
	ELSE
AmghRepTx:	DC.B	"@H S0 C0 V0 - 00000000 P0 A00",10,0
	ENDC
	CNOP	0,4
	ENDC

; The cartridges set by their CRC-32: size, the long at ROM $7FFC (a quick first check), CRC-32,
; kind. Sources and how each was confirmed: docs/plan-2.2.md.
	CNOP	0,4
AmghList:
; kind 1: .gg files that are Master System-mode Game Gear cartridges (run as Master System)
	DC.L	$10000,$0000004C,$5CE19A61,1	; Black Sea Treasure Hunters (2023), "Black SeaGAMEGEAR.gg"
	IFD	AMG_PALLIST
; kind 2: Master System games that need the 50 Hz console (Screen PAL). Without AMG_FRAME none: of
; the 20 SMS Power candidates none looks different in Juan's frame at 60 Hz (docs/plan-2.2.md, 50 Hz).
; With it (262 / 313 lines) the games that fail at 60 Hz in AMG as on hardware (docs/timing-research.md):
	IFD	AMG_FRAME
	DC.L	$40000,$20702040,$2D48C1D3,2	; Back to the Future Part III (Europe): measures the frame and
						; locks up on a 60 Hz console (SMS Power; docs/timing-research.md 4)
	ENDC
	IFD	AMG_PALTEST
	DC.L	$40000,$00000040,$A577CE46,2	; test builds only: Micro Machines (Europe), to try the mechanism
	ENDC
	ENDC
	DC.L	0

AmgPickMName:	DC.B	'Auto-Detect Settings',0	; the Cartridges menu's tick (GadToolsBox/AmiMasterGear.s)
	CNOP	0,4

	SECTION	AmgHdrData,BSS
AmghTab:	DS.L	256
AmghCrcVal:	DS.L	1
AmghTabOk:	DS.B	1
AmghCrcOk:	DS.B	1
AmghPalSet:	DS.B	1
AmghPalUser:	DS.B	1
AmghPalNow:	DS.B	1
AmghSrc:	DS.B	1
