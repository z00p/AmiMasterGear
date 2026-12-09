; AmgStates.asm: 2.2, AMG_STATES - "Frozen" becomes "save state" (the owner, 24 Nov 2026 for 2.0,
; plan-2.0.md; done in 2.2, 7-8 Dec 2026, docs/plan-2.2.md). Both programs (Juan's shared menu).
;
; The words: Cartridges > Load State / Save State (Amiga-L / Amiga-S as before), the requesters
; "Load State file." / "Save State file." / "Select States Directory.", the messages "Not a save
; state file!" / "Save state not loaded!" / "Save state not saved!", Options > xpk for save >
; Save states, and the prefs window's two "Frozen" labels "States" (all in Juan's Menu and
; GadToolsBox source, each string at its old size, so nothing moves). New saves are
; "<cartridge>.state" (Insert's default name, v0.8 ".Frozen"); the format inside is unchanged
; ("Gfzn"), and Load State takes any file with that ID, old ".Frozen" files included (the
; requester has no pattern: every file but the .info ones shows, as before).
;
; The drawer (this file): the requesters' InitialDrawer is prefs $200 (FroReqBase's tags), and
; AMG_DRAWERS checked that name at start-up. But Juan's defaults put the name two bytes late: VLines
; (DC.W at $128) is followed by DS.B $200-$128, so "Frozen" sits at $202 and $200-$201 are 0 (and
; "Battery" at $302), in v0.8 and every version since (the 2.1 binary: "AmiMGv12",0,0,"Frozen").
; So $200 has been empty: the requester opened in the current directory (the program's drawer
; from Workbench) and saves went there, never into the Frozen drawer the 2.1 archive ships;
; AMG_DRAWERS' Lock of "" (the current directory) always found it. Edit Prefs (the only place to
; type a drawer) is disabled since v0.8, so a prefs file holds the same: $200 empty. There is no
; other key: $200 is the one setting, read as before; Save Prefs writes back the drawer in use.
; At start-up (AMG_DRAWERS' check, before the requesters are made):
;  - the default, $200 empty, "States", "Frozen" or "PROGDIR:" (any case; PROGDIR: is only
;    ever this check's own fallback, kept by a Save Prefs): a "Frozen" drawer first (an
;    existing one is still used), then "States", then PROGDIR: (AMG_DRAWERS' fallback);
;  - any other name: as AMG_DRAWERS did (that drawer, else PROGDIR:).
; The chosen name is written at $200 (over the start of Juan's "Frozen" at $202, which nothing
; reads). Site: AmgDrawers' second LEA + BSR.S .one (Amg10.asm, 8 bytes) become JSR AmgStDrw +
; NOP. Names are relative to the current directory, as AMG_DRAWERS' were.

	SECTION	AmgStates,CODE

; OS alive (AmgDrawers, the menu's start). Keeps every register.
AmgStDrw:
	MOVEM.L	D0-D2/A0-A2/A6,-(SP)
	MOVE.L	_DosBase,A6
	LEA	DirPrefs+$200,A2
	TST.B	(A2)			; empty: Juan's default (the name is at $202)
	BEQ.S	.def
	LEA	AmgStNmS(PC),A1
	BSR.S	AmgStSame
	BEQ.S	.def
	LEA	AmgStNmF(PC),A1
	BSR.S	AmgStSame
	BEQ.S	.def
	LEA	AmgStNmP(PC),A1
	BSR.S	AmgStSame
	BEQ.S	.def
	MOVE.L	A2,A0			; a drawer of the user's own: as AMG_DRAWERS
	BSR.S	AmgStLock
	BNE.S	.x
	BRA.S	.pd
	IFD	AMG_STFIRST		; 2.2 (border round 2): States first, then an existing Frozen drawer
.def:	LEA	AmgStNmS(PC),A0
	BSR.S	AmgStLock
	BNE.S	.cp
	LEA	AmgStNmF(PC),A0
	BSR.S	AmgStLock
	BNE.S	.cp
	ELSE
.def:	LEA	AmgStNmF(PC),A0		; an existing Frozen drawer first
	BSR.S	AmgStLock
	BNE.S	.cp
	LEA	AmgStNmS(PC),A0		; then States
	BSR.S	AmgStLock
	BNE.S	.cp
	ENDC
.pd:	LEA	AmgStNmP(PC),A0		; then the program's drawer
.cp:	MOVE.B	(A0)+,(A2)+
	BNE.S	.cp
.x:	MOVEM.L	(SP)+,D0-D2/A0-A2/A6
	RTS

; A1 = a name, A2 = prefs $200: EQ when they are the same, upper or lower case alike
AmgStSame:
	MOVE.L	A2,A0
.c:	MOVE.B	(A1)+,D1
	MOVE.B	(A0)+,D0
	BEQ.S	.end
	TST.B	D1
	BEQ.S	.ne
	OR.B	#$20,D0
	OR.B	#$20,D1
	CMP.B	D0,D1
	BEQ.S	.c
.ne:	MOVEQ	#1,D0			; NE
	RTS
.end:	TST.B	D1			; EQ when both end here
	RTS

; A0 = a drawer's name: NE when it can be locked (it is there). Keeps A0-A2. A6 = DOS.
AmgStLock:
	MOVEM.L	A0-A1,-(SP)
	MOVE.L	A0,D1
	MOVEQ	#-2,D2			; ACCESS_READ
	JSR	-$54(A6)		; Lock
	MOVE.L	D0,D1
	BEQ.S	.no
	JSR	-$5A(A6)		; UnLock
	MOVEQ	#1,D0
.no:	MOVEM.L	(SP)+,A0-A1		; (MOVEM to An leaves the flags)
	RTS

AmgStNmS:	DC.B	"States",0
AmgStNmF:	DC.B	"Frozen",0
AmgStNmP:	DC.B	"PROGDIR:",0
	CNOP	0,4
