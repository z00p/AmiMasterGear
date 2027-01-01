; AmgAhi.asm: the RTG AHI program's sound (AMG_AHI, AHI framework step 4): the SN76489 through AHI
; instead of Paula. The sound module is ahi-framework's (src/ahi: sndahi.s, sndmode.s, sndthaw.s,
; SOURCE.txt), included here. Plan and results: docs/ahi-plan.md, docs/ahi-log.md.
;
; T-yield (DESIGN.md section 3): the Z80 core keeps A7 as the Restas table, so play runs under
; Forbid (StYieldInit at the takeover) and the OS only gets the CPU in the frame-end wait, which
; runs through StYield on the task's own stack (the play's stack pointer, PILA's level) with SaPoll
; as StPoll. A frame with no wait (late, Turbo) still yields once, with no wait. Nothing here runs
; on the Z80 path.
;
; Stage 1, like for like: the mixer plays what the RTG Paula program plays (Amg10.asm AmgPsgPlay),
; from the same numbers, once a frame at TocaPSG: tones 0-2 Paula's two-byte square (127, -128)
; at period 16N scaled by AmgPsgK, volume AmgPsgVol, N under 8 silent; the noise the white LFSR
; sample (16384 steps, taps 0 and 3) or the one-in-sixteen pulse at period 32N scaled (at least
; 124), AmgPsgVol or AmgPsgVolP, started again from its beginning on a white / periodic change.
; Each voice is a byte stream at Paula's clock (3546895, 3579545 on an NTSC Amiga); each output
; sample is the box average of the stream over its span (band-limited), x the volume; Paula's
; sides (tone 0 and the noise left, tones 1 and 2 right), x 2: Paula's whole range is 16 bits'
; whole range, so nothing can clip and there is no automatic gain. The tables are in fast RAM
; (chip RAM is slow on the PiStorm).
;
; Order (ahi-framework asm/README.md, "Wiring it into an emulator"):
;   AhiArgs, AhiTT  start-up (AmgModeArgs, AmgModeTT): the Shell word or ToolType
;                AHIMODE=AUTO | $ID | 0xID | OFF
;   AhiRunOpen   AmgRtgOpen's end, OS alive, the RTG screen open: SmResolve, SaOpen (the frame
;                = AmgRtgPer E clocks, the program's own pacing clock); any failure: Paula
;   AhiCongela   Juan's CongelaAMIGA (a JSR in place of its INTENA / INTREQ saves and clears):
;                AHI open: StYieldInit (Forbid), INTENA cleared $1FFF (INTEN and EXTER stay: the
;                driver's level 6 is never held off), INTREQ cleared but EXTER and SOFTINT
;   AhiVbl, AhiCop  Juan's Inter (VERTB) and VDPEmul (COPER) exits: SOFTINT while AHI plays, so
;                exec's exit dispatches a task the interrupt woke (DESIGN.md 2.3)
;   AMG_RTGTHAW  (3.3.1, RTG) the same takeover on Paula too: Forbid, EXTER and SOFTINT on from the
;                play's EI (AmgPlayEna) to AhiLeave. VideoCore.card 2.0 has a refresh interrupt and
;                Picasso96 may sleep for it in ScrollVPort (AmgRtgPan): with both off play stopped
;                on its first picture. tests/vcirq stands in for that driver in WinUAE
;   AhiRtgWait   AmgRtgFrame's wait while AHI plays: StYield with AhiWaitBody
;   AmgAhiToca   TocaPSG (Juan's JMP, retargeted): the first time AhiStart (SaStart, StThaw $0030);
;                each frame SaFrame, the render, SaPut, then the registers for the next frame;
;                SaFrame D1 = -1 (AHI gave up): StFreeze, Paula (AmgPsgPlay) from then on
;   AhiLeave     Juan's DescongelaAMIGA's first instruction (task stack, thawed): SaStop, StFreeze
;   AhiRunClose  AmgRtgClose's start, OS alive: SaClose, Permit (StYieldDone)
;
; Test switches: AMG_AHIDUMP=s keeps the first s seconds of the stream handed to SaPut and writes
; it to PROGDIR:AmiMG.ahidump at each close ("AHD1", rate, bytes, frames, then S16BE L/R), and a
; line of statistics a visit to PROGDIR:AmiMG.ahi; AMG_AHICOST adds the mix's cost to that line
; (E clocks); AMG_AHICYC=n (AUTOTEST) leaves for the menu at AutoTest frames n and 2n and comes
; back with Continue (the menu's AutoTest loop).

	IFND	AMG_SOUNDMENU		; (the Sound menu: AHI in the AGA program too, AmgSndMenu.asm)
	IFND	AMG_RTG
	FAIL	"AMG_AHI needs AMG_RTG"
	ENDC
	IFND	AMG_RTGMODE
	FAIL	"AMG_AHI needs AMG_RTGMODE (the Shell word's hook)"
	ENDC
	ENDC
	IFND	AMG_PSG
	FAIL	"AMG_AHI needs AMG_PSG"
	ENDC

; the module first (its equates are used below)
	INCLUDE	"ahi/sndahi.s"
	INCLUDE	"ahi/sndmode.s"
	INCLUDE	"ahi/sndthaw.s"

	IFND	AHI_RATE
AHI_RATE	=48000
	ENDC
AHI_KEEPRQ	=$2004		; INTREQ: EXTER and SOFTINT kept pending at the takeover's clears
AHI_PALCK	=3546895	; Paula's clock, PAL Amiga
AHI_NTSCCK	=3579545	; NTSC Amiga
AHI_WHITE	=16384		; the white noise sample, as AMG_PSGWHITE

; a voice: a loop of bytes played one every VC_PER (24.8) Paula clocks, as Paula plays a sample
VC_PTR	=0		; l the byte playing
VC_BEG	=4		; l the loop's start
VC_END	=8		; l the loop's end (after its last byte)
VC_CNT	=12		; l Paula clocks left of the byte playing, 24.8
VC_PER	=16		; l the period, 24.8 (taken when the next byte starts, as Paula does)
VC_CUR	=20		; l the byte playing, sign-extended
VC_VOL	=24		; l the volume, 0-64
VC_SIZE	=28

	SECTION	AmgAhiCode,CODE

; ---- start-up (AmgModeArgs, before its own work), A0/D0 = the Shell line. Keeps every register.
AhiArgs:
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
.s:	SUBQ.L	#8,D3			; room for "AHIMODE="
	BMI.S	.x
.f:	LEA	AhiKeyEq(PC),A1
	MOVE.L	A2,A0
	MOVEQ	#8-1,D1
.c:	MOVE.B	(A0)+,D0
	OR.B	#$20,D0			; lower case ("=" stays "=")
	CMP.B	(A1)+,D0
	DBNE	D1,.c
	BNE.S	.n
	MOVE.B	(A0),D0			; OFF: Paula
	OR.B	#$20,D0
	CMP.B	#"o",D0
	BNE.S	.p
	ST	AhiOff
	BRA.S	.x
.p:	JSR	SmParse
	MOVE.L	D0,AhiWordK
	MOVE.L	D1,AhiWordId
	BRA.S	.x
.n:	ADDQ.L	#1,A2
	DBF	D3,.f
.x:	MOVEM.L	(SP)+,D0-D3/A0-A2/A6
	RTS

; ---- Workbench start (AmgModeTT, from AmgCfgRead): the AHIMODE ToolType, D5 = the icon's
; ToolTypes (0: none), A6 = icon.library. Keeps every register.
AhiTT:
	IFD	AMG_GAMESDIR
	JSR	AmgGamesTT		; GAMES= (AmgSndMenu.asm)
	ENDC
	MOVEM.L	D0-D1/A0-A1,-(SP)
	TST.L	D5
	BEQ.S	.x
	MOVE.L	D5,A0
	LEA	AhiTTName(PC),A1
	JSR	-96(A6)			; FindToolType
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.B	(A0),D0			; OFF: Paula
	OR.B	#$20,D0
	CMP.B	#"o",D0
	BNE.S	.p
	ST	AhiOff
	BRA.S	.x
.p:	JSR	SmParse
	MOVE.L	D0,AhiWordK
	MOVE.L	D1,AhiWordId
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS
AhiTTName:	DC.B	"AHIMODE",0
	CNOP	0,2

; ---- AmgRtgOpen's end, OS alive (Power ON and Continue). Keeps every register.
AhiRunOpen:
	IFD	AMG_COLECO
	IFND	AMG_RTG
	JMP	AmgColAhiOpen		; 3.0, AGA: AmgColPick, then the two below (6 + 4 bytes)
	NOP
	NOP
AhiRunOpenB	EQU	*
	ELSE
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	AhiOn
	ENDC
	ELSE
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	AhiOn
	ENDC
	SF	AhiPlay
	SF	AhiGone
	SF	AhiYld
	SF	AhiFbd
	IFD	AMG_RTGTHAW
	SF	AmgThaw
	MOVE.W	#$C030,AmgPlayEna
	ENDC
	CLR.L	AhiLate
	CLR.L	AhiLateF
	CLR.L	AhiLateL
	MOVE.L	#1,AhiFrm
	CLR.L	AhiCostE
	CLR.L	AhiCostF
	CLR.B	AhiErr
	IFD	AMG_SOUNDMENU
	CLR.L	AhiHookF
	CLR.B	AhiNote
	SF	AhiWantV
	JSR	AmgSndWant		; the Sound menu's Output (or the AHIMODE word): AHI? (AmgSndMenu.asm)
	BEQ	.x			; Paula (the default)
	ST	AhiWantV
	TST.B	AmgSnd040
	BEQ	.x			; AHI needs a 68040 or 68060: Paula
	ELSE
	TST.B	AmgRtgOn
	BEQ	.x			; no RTG screen: the AGA picture, Paula
	TST.B	AhiOff
	BNE	.x			; AHIMODE=OFF
	ENDC
	MOVE.B	#SA_E_DEVICE,AhiErr
	JSR	SaLib
	TST.L	D0
	BEQ	.x			; no ahi.device
	MOVE.L	AhiWordK,D0
	MOVE.L	AhiWordId,D1
	IFD	AMG_SOUNDMENU
	MOVE.L	DirPrefs+AMGS_PMODE,D2	; the Sound menu's AHI mode (0 = AHI Prefs' default)
	ELSE
	MOVEQ	#0,D2			; no prefs ID (yet)
	ENDC
	JSR	SmResolve
	LEA	AhiCfg,A0
	MOVE.L	D0,SA_MODE(A0)
	MOVE.L	#AHI_RATE,SA_RATE(A0)
	MOVE.L	4.W,A1
	MOVE.L	$238(A1),SA_EFREQ(A0)	; ex_EClockFrequency: AmgRtgPer's ticks
	IFD	AMG_SOUNDMENU
	JSR	AhiFrameT		; E clocks a frame: RTG's pacing clock, or the AGA beam's (AmgSndMenu.asm)
	MOVE.L	D0,SA_FRAMET(A0)
	ELSE
	MOVE.L	AmgRtgPer,SA_FRAMET(A0)	; E clocks a console frame: the pacing clock
	ENDC
	JSR	SaOpen
	MOVE.B	D1,AhiErr
	TST.L	D0
	BEQ.S	.no
	CMP.L	#8000,D0		; the spans need 8 kHz or more
	BCC.S	.rok
	JSR	SaClose
	MOVE.B	#SA_E_RATE,AhiErr
	BRA.S	.no
.rok:	MOVE.L	D0,AhiRate
	IFD	AMG_AHINOPAULA
	BSR	AhiPaulaDrv		; 2.3.1: a mode on AHI's Paula driver (paula.audio) needs the AUD
	TST.L	D0			; interrupts the play holds off (AhiCongela) and hung at Continue:
	BEQ.S	.drv			; Paula direct instead, as AHIMODE=OFF
	JSR	SaClose
	MOVE.B	#AHI_E_PAULA,AhiErr
	BRA.S	.no
.drv:
	ENDC
	ST	AhiOn
	IFD	AMG_SOUNDMENU
	LEA	AhiPlayLab,A0		; "AHI: <mode name>" for the title after the game
	MOVE.L	SaModeGot,D0
	JSR	SmLabel
	JSR	AhiSpanSet		; the AGA display: the chip's span from its own clock
	ENDC
	BSR	AhiTables
	IFD	AMG_AHIDUMP
	BSR	AhiDumpAlloc
	ENDC
	BRA.S	.x
.no:	JSR	SaUnlib			; the mode won't open (or a single-client driver is busy)
.x:	ADDQ.L	#1,AhiVisits
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

	IFD	AMG_AHINOPAULA
; ---- OS alive, after SaOpen: D0 = -1 when the mode got (SaModeGot) is on AHI's Paula driver
; (AHIDB_Driver "paula"), else 0. Keeps the other registers.
AHI_E_PAULA	= 6			; AhiErr: a Paula-driver mode, refused
AhiPaulaDrv:
	MOVEM.L	D1/A0-A2/A6,-(SP)
	CLR.B	AhiDrv
	MOVE.L	SaAhi,A6
	MOVE.L	SaModeGot,D0
	LEA	AhiDrvTags,A1
	SUB.L	A2,A2
	JSR	-108(A6)		; AHI_GetAudioAttrsA
	LEA	AhiDrv,A0
	LEA	AhiPaulaStr(PC),A1
.c:	MOVE.B	(A0)+,D1
	OR.B	#$20,D1			; lower case
	CMP.B	(A1)+,D1
	BNE.S	.n
	TST.B	(A1)
	BNE.S	.c
	TST.B	(A0)			; "paula" and no more
	BNE.S	.n
	MOVEQ	#-1,D0
	BRA.S	.x
.n:	MOVEQ	#0,D0
.x:	MOVEM.L	(SP)+,D1/A0-A2/A6
	RTS
AhiPaulaStr:	DC.B	"paula",0
	CNOP	0,2
	ENDC

; ---- the white noise and the Paula clock, once (OS alive). Uses D0-D3/A0-A1.
AhiTables:
	TST.B	AhiTabOK
	BNE.S	.x
	MOVE.L	4.W,A0
	MOVE.L	#AHI_PALCK,AhiClock
	CLR.B	AhiAmiga
	CMP.L	#712000,568(A0)		; ex_EClockFrequency: 709379 PAL, 715909 NTSC (as AmgPsgMakeWhite)
	BCS.S	.pal
	MOVE.L	#AHI_NTSCCK,AhiClock
	MOVE.B	#2,AhiAmiga
.pal:	LEA	AhiWhite,A0		; AmgPsgMakeWhite's sequence, in fast RAM
	MOVE.W	#$8000,D0
	MOVE.W	#AHI_WHITE-1,D3
.g:	MOVE.W	D0,D1
	LSR.W	#3,D1
	EOR.W	D0,D1
	AND.W	#1,D1
	BTST	#0,D0
	SNE	D2
	EOR.B	#$80,D2			; bit 0: 1 = +127, 0 = -128
	MOVE.B	D2,(A0)+
	LSR.W	#1,D0
	ROR.W	#1,D1
	OR.W	D1,D0
	DBF	D3,.g
	ST	AhiTabOK
.x:	RTS

; ---- Juan's CongelaAMIGA, in place of its INTENA / INTREQ saves and clears (A6 = $DFF000,
; D7 = $7FFF, the task's stack: one return address below the play's). Keeps every register.
AhiCongela:
	MOVE.W	$1C(A6),INTENA
	TST.B	AhiOn
	BNE.S	.ahi
	IFD	AMG_RTGTHAW
	TST.B	AmgRtgOn		; RTG on Paula: as AHI, the board's refresh interrupt is served
	BNE.S	.ahi
	ENDC
	MOVE.W	D7,$9A(A6)		; Juan's
	MOVE.W	$1E(A6),INTREQ
	MOVE.W	D7,$9C(A6)
	RTS
.ahi:	MOVEM.L	D0-D1/A0-A1,-(SP)
	JSR	StYieldInit		; Forbid; the yield's stack is this one (nothing below it is kept)
	MOVEM.L	(SP)+,D0-D1/A0-A1
	ST	AhiFbd
	MOVE.W	#$1FFF,$9A(A6)		; INTEN and EXTER stay: the driver's interrupt is never held off
	MOVE.W	$1E(A6),INTREQ
	MOVE.W	#$7FFF-AHI_KEEPRQ,$9C(A6) ; the OS's pending EXTER and SOFTINT kept
	IFD	AMG_RTGTHAW
	TST.B	AmgRtgOn
	BEQ.S	.nr
	ST	AmgThaw			; the play's INTENA (Juan's EI at BUC): + EXTER, SOFTINT, so that
	MOVE.W	#$8030|ST_OS,AmgPlayEna	; the first picture's pan can sleep (AHI: before AhiStart too)
.nr:
	ENDC
	RTS

; ---- Juan's Inter, vertical blank (in place of ADDQ.W #1,IntFpsConta). Supervisor stack.
AhiVbl:
	ADDQ.W	#1,IntFpsConta
	IFD	AMG_RTGTHAW
	TST.B	AmgThaw
	BNE.S	.t
	ENDC
	TST.B	AhiPlay
	BEQ.S	.x
.t:
	MOVE.W	#$8004,$DFF09C		; SOFTINT: exec's exit dispatches
.x:	RTS

; ---- Juan's VDPEmul's end (in place of MOVE.W #$0010,$DFF09C). Supervisor stack.
AhiCop:
	MOVE.W	#$0010,$DFF09C
	IFD	AMG_RTGTHAW
	TST.B	AmgThaw
	BNE.S	.t
	ENDC
	TST.B	AhiPlay
	BEQ.S	.x
.t:
	MOVE.W	#$8004,$DFF09C
.x:	RTS

	IFD	AMG_RTG		; (the AGA program with the Sound menu has no RTG display)
; ---- AmgRtgFrame's wait while AHI plays (BufBasura): StYield runs AhiWaitBody on the task's
; stack with the OS let in. Out: D0 = now (AmgRtgNow). D2-D7/A2-A6 kept.
AhiRtgWait:
	LEA	AhiWaitBody(PC),A0
	JSR	StYield
	ST	AhiYld
	IFD	AMG_SYNCLOG
	MOVEM.L	D1-D2,-(SP)		; test: 8, the yield back past the frame's due time (E clocks / 16)
	JSR	AmgRtgNow
	SUB.L	AmgRtgDue,D0
	LSR.L	#4,D0
	CMP.L	#$FFFF,D0
	BLS.S	.ov
	MOVE.L	#$FFFF,D0
.ov:	MOVE.W	D0,D2
	MOVEQ	#8,D1
	JSR	AmgSyncLog
	MOVEM.L	(SP)+,D1-D2
	ENDC
	JMP	AmgRtgNow

; the wait itself (task stack, Permit): the page flip as AmgRtgFrame's wait does it, inside
; Forbid (it pans on a stack of its own), and the clock against the frame's time
AhiWaitBody:
	IFD	AMG_RTGDBUF
	TST.B	AmgRtgFlipPend
	BEQ.S	.n
	MOVE.L	4.W,A6
	JSR	StLVOForbid(A6)
	JSR	AmgRtgFlipPoll
	MOVE.L	4.W,A6
	JSR	StLVOPermit(A6)
.n:
	ENDC
	JSR	AmgRtgNow
	SUB.L	AmgRtgDue,D0
	BMI.S	AhiWaitBody
	RTS
	ENDC

AhiNoWait:
	RTS

; ---- TocaPSG (once a frame, after the wait; RTG: AmgRtgFrame on BufBasura, every register saved
; there). Not AHI: Juan's Paula (AmgPsgPlay).
AmgAhiToca:
	TST.B	AhiOn
	BEQ.S	.paula
	TST.B	AhiGone
	BEQ.S	.ahi
.paula:
	IFD	AMG_AHICYC
	BSR	AhiCyc			; test: the visits on Paula leave for the menu too
	ENDC
	JMP	AmgPsgPlay
.ahi:	MOVEM.L	D2-D7/A0-A5,-(SP)
	TST.B	AhiPlay
	BNE.S	.p
	BSR	AhiStart
	IFD	AMG_SOUNDMENU
	CLR.L	AhiHookL		; (SaStart cleared SaHooks)
	ENDC
.p:	TST.B	AhiYld
	BNE.S	.y
	LEA	AhiNoWait(PC),A0	; no wait this frame (late, Turbo): the OS's window all the same
	JSR	StYield
	ADDQ.L	#1,AhiLate
	MOVE.L	AhiFrm,AhiLateL		; the last late sound frame (and the first)
	TST.L	AhiLateF
	BNE.S	.y
	MOVE.L	AhiFrm,AhiLateF
.y:	SF	AhiYld
	ADDQ.L	#1,AhiFrm
	IFD	AMG_AHICYC
	BSR	AhiCyc
	ENDC
	IFD	AMG_SOUNDMENU
	MOVE.L	SaHooks,D0		; the frames a hook came in (the "too slow" title: a bursty mode)
	CMP.L	AhiHookL,D0
	BEQ.S	.nh
	MOVE.L	D0,AhiHookL
	ADDQ.L	#1,AhiHookF
.nh:
	ENDC
	JSR	SaFrame
	TST.L	D1
	BMI	.fall
	MOVE.W	D0,AhiN
	IFD	AMG_AHICOST
	JSR	AmgRtgNow
	MOVE.L	D0,AhiCostT
	ENDC
	IFD	AMG_AHICHIP
	IFD	AMG_COLECO
	JSR	AmgColAhiRender		; 3.0: Sega's noise or the TI chip's (the same 6 bytes)
	ELSE
	JSR	AhiChipRender		; stage 2: the chip, from the frame's logged writes
	ENDC
	ELSE
	BSR	AhiRender
	ENDC
	LEA	AhiBuf,A0
	MOVE.W	AhiN,D0
	JSR	SaPut
	IFD	AMG_AHIDUMP
	BSR	AhiDumpPut
	ENDC
	IFND	AMG_AHICHIP
	BSR	AhiRegs
	ENDC
	IFD	AMG_AHICOST
	JSR	AmgRtgNow
	SUB.L	AhiCostT,D0
	ADD.L	D0,AhiCostE
	ADDQ.L	#1,AhiCostF
	ENDC
	MOVEM.L	(SP)+,D2-D7/A0-A5
	RTS
.fall:
	IFD	AMG_RTGTHAW
	TST.B	AmgThaw			; RTG: EXTER and SOFTINT stay on for the pans
	BNE.S	.fth
	ENDC
	JSR	StFreeze		; AHI gave up (no stream): Paula from now on
.fth:
	IFD	AMG_AHICHIP
	JSR	AhiChipOff
	ENDC
	SF	AhiPlay
	ST	AhiGone
	MOVE.B	#$FF,AmgPsgMode		; Paula's noise sample chosen again
	MOVEM.L	(SP)+,D2-D7/A0-A5
	JMP	AmgPsgPlay

; ---- the first sound frame of a visit (frozen): the module, the thaw, the voices. Uses D0-D7/A0-A1.
AhiStart:
	JSR	SaStart
	IFD	AMG_AHIWHO
	MOVE.L	#AhiWho,StPoll		; test: who runs at the yield's Permit, then SaPoll
	ELSE
	MOVE.L	#SaPoll,StPoll
	ENDC
	MOVE.W	#$0030,D0		; Juan's play mask (COPER, VERTB)
	JSR	StThaw			; + INTEN, EXTER, SOFTINT: $E034
	ST	AhiPlay
	IFD	AMG_AHICHIP
	JMP	AhiChipInit
	ENDC
	LEA	AhiVc,A0		; tones: Paula's square; the noise: none yet (AhiNMode)
	MOVEQ	#3-1,D1
.t:	MOVE.L	#AhiOnda,VC_BEG(A0)
	MOVE.L	#AhiOnda+2,VC_END(A0)
	MOVE.L	#AhiOnda+1,VC_PTR(A0)
	CLR.L	VC_CNT(A0)
	CLR.L	VC_CUR(A0)
	CLR.L	VC_VOL(A0)
	MOVE.L	#128<<8,VC_PER(A0)
	LEA	VC_SIZE(A0),A0
	DBF	D1,.t
	MOVE.L	#AhiPulse,VC_BEG(A0)
	MOVE.L	#AhiPulse+16,VC_END(A0)
	MOVE.L	#AhiPulse+15,VC_PTR(A0)
	CLR.L	VC_CNT(A0)
	CLR.L	VC_CUR(A0)
	CLR.L	VC_VOL(A0)
	MOVE.L	#124<<8,VC_PER(A0)
	MOVE.B	#$FF,AhiNMode
	MOVE.L	AhiClock,D0		; the span: Paula clocks an output sample, 24.8, rounded
	LSL.L	#8,D0
	MOVE.L	AhiRate,D1
	MOVE.L	D1,D2
	LSR.L	#1,D2
	ADD.L	D2,D0
	DIVU.L	D1,D0
	MOVE.L	D0,AhiSpan
	BRA	AhiRegs

; ---- the registers (PSG_Tab) into the voices, as AmgPsgPlay sets Paula's. Uses D0-D3/A0-A2.
AhiRegs:
	MOVEQ	#0,D0
	TST.B	DirPrefs+$0F		; screen: 0 PAL, else NTSC
	BNE.S	.ntsc
	TST.B	Regs+Consola		; the Game Gear is always NTSC
	BEQ.S	.pal
.ntsc:	MOVEQ	#1,D0
.pal:	OR.B	AhiAmiga,D0
	MOVE.W	(AmgPsgK.L,D0.W*2),D2	; period scale x 4096
	LEA	PSG_Tab,A0
	LEA	AmgPsgVol,A1
	LEA	AhiVc,A2
	MOVEQ	#3-1,D3
.tone:	MOVE.W	(A0)+,D0
	AND.L	#$3FF,D0
	MOVEQ	#$0F,D1
	AND.B	(A0),D1
	ADDQ.L	#2,A0
	MOVE.B	(A1,D1.W),D1
	CMP.W	#8,D0
	BCC.S	.aud
	MOVEQ	#0,D1			; above 14 kHz: Paula can't, silent
	MOVEQ	#8,D0
.aud:	MULU.W	D2,D0			; 16N scaled, x 256
	LSR.L	#8,D0
	LSL.L	#8,D0			; 24.8 (whole clocks, as Paula's period register)
	MOVE.L	D0,VC_PER(A2)
	AND.L	#$FF,D1
	MOVE.L	D1,VC_VOL(A2)
	LEA	VC_SIZE(A2),A2
	DBF	D3,.tone
; the noise: A0 = PSG_Tab+12, A2 = voice 3
	MOVEQ	#$0F,D1
	AND.B	2(A0),D1
	IFD	AMG_NOISELVL
	BTST	#2,(A0)			; periodic noise: its own volumes
	BNE.S	.nw
	LEA	AmgPsgVolP,A1
.nw:
	ENDC
	MOVE.B	(A1,D1.W),D1
	AND.L	#$FF,D1
	MOVE.L	D1,VC_VOL(A2)
	MOVEQ	#7,D3
	AND.B	(A0),D3			; noise control
	MOVEQ	#3,D1
	AND.L	D3,D1
	CMP.W	#3,D1
	BNE.S	.fix
	MOVE.W	PSG_Tab+8,D1		; tone 2's N
	AND.L	#$3FF,D1
	BRA.S	.rate
.fix:	MOVEQ	#$10,D0
	LSL.W	D1,D0
	MOVE.L	D0,D1
.rate:	MULU.W	D2,D1			; 32N scaled
	LSR.L	#7,D1
	CMP.L	#124,D1
	BCC.S	.per
	MOVEQ	#124,D1			; Paula's fastest
.per:	LSL.L	#8,D1
	MOVE.L	D1,VC_PER(A2)
	AND.B	#4,D3			; white or periodic: a change starts the new sample from its start
	CMP.B	AhiNMode,D3
	BEQ.S	.keep
	MOVE.B	D3,AhiNMode
	LEA	AhiPulse,A0
	MOVEQ	#16,D0
	TST.B	D3
	BEQ.S	.ld
	LEA	AhiWhite,A0
	MOVE.L	#AHI_WHITE,D0
.ld:	MOVE.L	A0,VC_BEG(A2)
	ADD.L	D0,A0
	MOVE.L	A0,VC_END(A2)
	SUBQ.L	#1,A0
	MOVE.L	A0,VC_PTR(A2)		; the next byte is the first
	CLR.L	VC_CNT(A2)
.keep:	RTS

; one voice's contribution to an output sample: the box sum of its bytes over the span, x its
; volume. A0 = the voice, D6 = the span (24.8). Out: D3. Uses D1-D5/A1.
AHIVOICE	MACRO
	MOVE.L	VC_CNT(A0),D4
	MOVE.L	VC_CUR(A0),D5
	MOVE.L	D6,D2			; span left
	MOVEQ	#0,D3
.l\@:	CMP.L	D2,D4
	BHI.S	.p\@			; the byte playing outlasts the span
	MOVE.L	D4,D1
	MULS.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D4,D2
	MOVE.L	VC_PTR(A0),A1		; the next byte
	ADDQ.L	#1,A1
	CMP.L	VC_END(A0),A1
	BCS.S	.n\@
	MOVE.L	VC_BEG(A0),A1		; the loop again
.n\@:	MOVE.L	A1,VC_PTR(A0)
	MOVE.B	(A1),D5
	EXTB.L	D5
	MOVE.L	VC_PER(A0),D4
	TST.L	D2
	BNE.S	.l\@
	BRA.S	.d\@
.p\@:	MOVE.L	D2,D1
	MULS.L	D5,D1
	ADD.L	D1,D3
	SUB.L	D2,D4
.d\@:	MOVE.L	D4,VC_CNT(A0)
	MOVE.L	D5,VC_CUR(A0)
	MULS.L	VC_VOL(A0),D3
	ENDM

; ---- AhiN samples into AhiBuf (16-bit stereo): left = voices 0 and 3, right = 1 and 2, x 2 /
; the span. Uses D0-D7/A0-A5.
AhiRender:
	LEA	AhiBuf,A3
	LEA	AhiVc,A2
	MOVE.L	AhiSpan,D6
	MOVE.W	AhiN,D7
	SUBQ.W	#1,D7
	BMI	.x
.s:	MOVE.L	A2,A0
	AHIVOICE			; tone 0
	MOVE.L	D3,A4
	LEA	VC_SIZE(A0),A0
	AHIVOICE			; tone 1
	MOVE.L	D3,A5
	LEA	VC_SIZE(A0),A0
	AHIVOICE			; tone 2
	ADD.L	D3,A5
	LEA	VC_SIZE(A0),A0
	AHIVOICE			; noise
	ADD.L	A4,D3			; left
	ADD.L	D3,D3
	DIVS.L	D6,D3
	MOVE.W	D3,(A3)+
	MOVE.L	A5,D3			; right
	ADD.L	D3,D3
	DIVS.L	D6,D3
	MOVE.W	D3,(A3)+
	DBF	D7,.s
.x:	RTS

; ---- Juan's DescongelaAMIGA's first instruction (MOVE.B Filtro,D7): leaving play, on the task's
; stack (PILA), still thawed and under Forbid: the sound off. Keeps every register but D7.
AhiLeave:
	TST.B	AhiPlay
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	JSR	SaStop
	JSR	StFreeze
	SF	AhiPlay
	IFD	AMG_AHICHIP
	JSR	AhiChipOff
	ENDC
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:
	IFD	AMG_RTGTHAW
	TST.B	AmgThaw			; RTG on Paula: EXTER and SOFTINT off before the giving back
	BEQ.S	.nth
	JSR	StFreeze
	SF	AmgThaw
.nth:
	ENDC
	IFD	AMG_CVSGM
	JMP	AmgSgmLeave		; 3.0: the SGM's Paula stream off, then the MOVE (the same 6 bytes)
	ELSE
	MOVE.B	Filtro,D7
	ENDC
	RTS

; ---- AmgRtgClose's start, OS alive (the machine given back). Keeps every register.
AhiRunClose:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	IFD	AMG_RTGTHAW
	MOVE.W	#$8004,$DFF09C		; a software interrupt queued as Juan's code cleared INTREQ runs now
	ENDC
	IFD	AMG_SOUNDMENU
	JSR	AhiNoteSet		; what the sound played on, for the title (AmgSndMenu.asm)
	ENDC
	TST.B	AhiOn
	BEQ.S	.nf
	LEA	AhiSt,A0
	JSR	SaStats
	LEA	AhiStT,A0
	JSR	StStats
	JSR	SaClose
	JSR	SaUnlib
	SF	AhiOn
	SF	AhiPlay
.nf:	TST.B	AhiFbd
	BEQ.S	.np
	SF	AhiFbd
	JSR	StYieldDone		; Permit: the play's Forbid ends
.np:
	IFD	AMG_AHIDUMP
	BSR	AhiReport
	ENDC
	IFD	AMG_SOUNDMENU
	JSR	AhiTell			; the menu's screen title: "Sound: ..." (AmgSndMenu.asm)
	ENDC
	IFD	AMG_COLECO
	IFND	AMG_RTG
	JMP	AmgColAhiClose		; 3.0, AGA: AmgColDone, then the two below (the same 6 bytes)
	ELSE
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ENDC
	ELSE
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ENDC

	IFD	AMG_AHICYC
; ---- test: leave for the menu at AutoTest frames AMG_AHICYC and twice that; the menu's AutoTest
; loop comes back with Continue (AhiCycMore). Uses D0.
AhiCyc:
	MOVE.L	AutoFrames,D0
	CMP.L	#AMG_AHICYC,D0
	BEQ.S	.go
	CMP.L	#AMG_AHICYC*2,D0
	BNE.S	.x
.go:	ST	Regs+SalirMenu		; as Esc
	ST	AhiCycMore
.x:	RTS
	ENDC

	IFD	AMG_AHIDUMP
AHI_DUMPB	=AMG_AHIDUMP*AHI_RATE*4

; ---- the dump's buffer, once (OS alive). Uses D0-D1/A0-A1/A6.
AhiDumpAlloc:
	TST.L	AhiDump
	BNE.S	.x
	MOVE.L	4.W,A6
	MOVE.L	#AHI_DUMPB+16,D0
	MOVEQ	#1,D1			; MEMF_PUBLIC
	JSR	-198(A6)		; AllocMem
	MOVE.L	D0,AhiDump
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#"AHD1",(A0)+
	MOVE.L	AhiRate,(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
.x:	RTS

; ---- this frame's block into the dump while there is room. Uses D0-D1/A0-A1.
AhiDumpPut:
	MOVE.L	AhiDump,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVEQ	#0,D1
	MOVE.W	AhiN,D1
	LSL.L	#2,D1
	MOVE.L	8(A1),D0
	ADD.L	D1,D0
	CMP.L	#AHI_DUMPB,D0
	BHI.S	.x
	MOVE.L	D0,8(A1)
	ADDQ.L	#1,12(A1)
	SUB.L	D1,D0
	LEA	16(A1,D0.L),A1
	LEA	AhiBuf,A0
	LSR.L	#2,D1
	SUBQ.W	#1,D1
.c:	MOVE.L	(A0)+,(A1)+
	DBF	D1,.c
.x:	RTS

; ---- OS alive: this visit's line of statistics, all the lines so far to PROGDIR:AmiMG.ahi and
; the dump to PROGDIR:AmiMG.ahidump. Uses D0-D7/A0-A6.
AhiReport:
	LEA	AhiArgv,A1
	MOVE.L	AhiVisits,(A1)+
	MOVEQ	#0,D0
	MOVE.B	AhiErr,D0
	MOVE.L	D0,(A1)+
	LEA	AhiSt,A0
	MOVE.L	SAS_FRAMES(A0),(A1)+
	MOVE.L	SAS_UNDER(A0),(A1)+
	MOVE.L	SAS_OVER(A0),(A1)+
	MOVE.L	SAS_HOOKS(A0),(A1)+
	MOVE.L	SAS_RESTARTS(A0),(A1)+
	MOVE.L	SAS_GAPMAX(A0),(A1)+
	MOVE.L	SAS_STATE(A0),(A1)+
	MOVE.L	SAS_CORR(A0),(A1)+
	MOVE.L	SAS_RATE(A0),(A1)+
	MOVE.L	SAS_MODE(A0),(A1)+
	MOVE.L	SAS_MAXPLAY(A0),(A1)+
	LEA	AhiStT,A0
	MOVE.L	STS_YIELDS(A0),(A1)+
	MOVE.L	STS_SAR(A0),(A1)+
	MOVE.L	AhiLate,(A1)+
	MOVE.L	AhiLateF,(A1)+
	MOVE.L	AhiLateL,(A1)+
	MOVE.L	AhiCostE,(A1)+
	MOVE.L	AhiCostF,(A1)+
	IFD	AMG_SOUNDMENU
	MOVE.L	AhiCfg+SA_FRAMET,(A1)+	; the frame's E clocks given to the module (RTG or AGA)
	ELSE
	MOVE.L	AmgRtgPer,(A1)+
	ENDC
	MOVEQ	#0,D0
	MOVE.B	AhiGone,D0
	MOVE.L	D0,(A1)+
	LEA	AhiFmt(PC),A0
	LEA	AhiArgv,A1
	LEA	AhiPutCh(PC),A2
	MOVE.L	AhiTxtP,A3
	CMP.L	#AhiTxt+3800,A3
	BCC.S	.w
	MOVE.L	4.W,A6
	JSR	-522(A6)		; RawDoFmt
	LEA	AhiTxt,A3
.e:	TST.B	(A3)+
	BNE.S	.e
	SUBQ.L	#1,A3
	MOVE.L	A3,AhiTxtP
	IFD	AMG_AHIWHO
	BSR	AhiWhoReport
	ENDC
.w:	LEA	AhiStName(PC),A0
	LEA	AhiTxt,A1
	MOVE.L	AhiTxtP,D3
	SUB.L	A1,D3
	BSR.S	AhiWrite
	MOVE.L	AhiDump,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVE.L	8(A1),D3
	ADD.L	#16,D3
	LEA	AhiDumpName(PC),A0
	BSR.S	AhiWrite
.x:	RTS

AhiPutCh:
	MOVE.B	D0,(A3)+
	RTS

; A0 = the name, A1 = the data, D3 = its length. Uses D0-D4/A6.
AhiWrite:
	MOVE.L	_DosBase,D0
	BEQ.S	.x
	MOVE.L	D0,A6
	MOVE.L	A1,-(SP)
	MOVE.L	A0,D1
	MOVE.L	#1006,D2		; MODE_NEWFILE
	JSR	-30(A6)			; Open
	MOVE.L	(SP)+,D2
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	JSR	-48(A6)			; Write (D3 = length)
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	RTS

	IFD	AMG_AHIWHO
;---- test (AMG_AHIWHO): StPoll in the yield (task stack, Forbid, just before StYieldInit's Permit).
; With a task switch waiting (SysFlags SF_SAR), the ready list's head is the task that runs at
; the Permit: counted by name (AhiWhoTab: 16 x name pointer, count, the name's first 23 bytes),
; and with AMG_SYNCLOG logged as type 9 (info: its index). Then SaPoll. Keeps D2-D7/A2-A6.
AHIWHO_N	= 16
AhiWho:
	MOVEM.L	D2-D3/A2,-(SP)
	MOVE.L	4.W,A1
	TST.W	$124(A1)
	BPL.S	.go
	MOVE.L	$196(A1),A0		; TaskReady's head
	TST.L	(A0)
	BEQ.S	.go
	MOVE.L	10(A0),D0		; ln_Name
	BNE.S	.nm
	MOVEQ	#1,D0			; no name: one entry for all of them
.nm:	LEA	AhiWhoTab,A2
	MOVEQ	#0,D3
.f:	CMP.W	#AHIWHO_N,D3
	BCC.S	.go
	TST.L	(A2)
	BEQ.S	.new
	CMP.L	(A2),D0
	BEQ.S	.hit
	LEA	32(A2),A2
	ADDQ.W	#1,D3
	BRA.S	.f
.new:	MOVE.L	D0,(A2)
	LEA	8(A2),A1
	MOVE.B	#"?",(A1)
	CMP.L	#1,D0
	BEQ.S	.hit
	MOVE.L	D0,A0
	MOVEQ	#23-1,D2
.c:	MOVE.B	(A0)+,(A1)+
	DBEQ	D2,.c
	CLR.B	(A1)
.hit:	ADDQ.L	#1,4(A2)
	IFD	AMG_SYNCLOG
	MOVEQ	#9,D1
	MOVE.W	D3,D2
	JSR	AmgSyncLog
	ENDC
.go:	MOVEM.L	(SP)+,D2-D3/A2
	JMP	SaPoll

; OS alive: "who <name> <count>" lines after the visit's line (AhiTxt). Uses D0-D3/A0-A3/A6.
AhiWhoReport:
	LEA	AhiWhoTab,A2
	MOVEQ	#AHIWHO_N-1,D2
.l:	TST.L	4(A2)
	BEQ.S	.n
	LEA	AhiArgv,A1
	LEA	8(A2),A0
	MOVE.L	A0,(A1)
	MOVE.L	4(A2),4(A1)
	MOVE.L	AhiTxtP,A3
	CMP.L	#AhiTxt+3800,A3
	BCC.S	.x
	LEA	AhiWhoFmt(PC),A0
	MOVE.L	A2,-(SP)
	LEA	AhiPutCh(PC),A2
	MOVE.L	4.W,A6
	JSR	-522(A6)		; RawDoFmt
	MOVE.L	(SP)+,A2
	MOVE.L	AhiTxtP,A3
.e:	TST.B	(A3)+
	BNE.S	.e
	SUBQ.L	#1,A3
	MOVE.L	A3,AhiTxtP
.n:	LEA	32(A2),A2
	DBF	D2,.l
.x:	RTS
AhiWhoFmt:	DC.B	"who %s %ld",10,0
	CNOP	0,4
	ENDC

AhiFmt:		DC.B	"visit %ld err %ld frames %ld under %ld over %ld hooks %ld restarts %ld "
		DC.B	"gapmax %ld state %ld corr %ld rate %ld mode %lx maxplay %ld yields %ld sar %ld "
		DC.B	"late %ld (first %ld last %ld) costE %ld costF %ld perE %ld gone %ld",10,0
AhiStName:	DC.B	"PROGDIR:AmiMG.ahi",0
AhiDumpName:	DC.B	"PROGDIR:AmiMG.ahidump",0
	CNOP	0,4
	ENDC

AhiKeyEq:	DC.B	"ahimode="
	CNOP	0,4

	SECTION	AmgAhiData,DATA
AhiOnda:	DC.B	127,-128		; Paula's square (Juan's ONDA)
; the one-in-sixteen pulse, centred (Amg10.asm AmgPsgPulse)
AhiPulse:	DC.B	127,-9,-9,-9,-9,-9,-9,-9
		DC.B	-9,-9,-9,-9,-9,-9,-9,-9
	CNOP	0,4
	IFD	AMG_AHIID		; test builds: this mode when no AHIMODE word (AUTOCYCLE runs)
AhiWordK:	DC.L	SM_ID
AhiWordId:	DC.L	AMG_AHIID
	ELSE
AhiWordK:	DC.L	SM_BAD			; no AHIMODE word: AHI Prefs' default
AhiWordId:	DC.L	0
	ENDC
	IFD	AMG_AHIDUMP
AhiTxtP:	DC.L	AhiTxt
	ENDC
	IFD	AMG_AHINOPAULA
	CNOP	0,4
AhiDrvTags:	DC.L	$80008065,AhiDrv	; AHIDB_Driver
		DC.L	$8000007A,32		; AHIDB_BufferLen
		DC.L	0
AhiDrv:		DS.B	32
	ENDC
	IFD	AMG_RTGTHAW
	CNOP	0,2
AmgPlayEna:	DC.W	$C030		; the play's INTENA at Juan's EI (+ EXTER, SOFTINT on RTG)
AmgThaw:	DC.B	0		; RTG play: EXTER and SOFTINT on, on Paula too
	ENDC
AhiOn:		DC.B	0		; AHI open this visit
AhiPlay:	DC.B	0		; playing (thawed)
AhiGone:	DC.B	0		; gave up this visit: Paula
AhiYld:		DC.B	0		; this frame yielded in the wait
AhiFbd:		DC.B	0		; the play's Forbid is on
AhiOff:		DC.B	0		; AHIMODE=OFF
AhiErr:		DC.B	0		; SaOpen's SA_E_* (0 = opened; 6 = AHI_E_PAULA)
AhiTabOK:	DC.B	0
AhiAmiga:	DC.B	0		; 2: an NTSC Amiga (as AmgPsgAmiga)
AhiNMode:	DC.B	$FF		; the noise sample: 4 white, 0 periodic, $FF none yet
AhiCycMore:	DC.B	0
	CNOP	0,4

	SECTION	AmgAhiBss,BSS
AhiCfg:		DS.B	SA_SIZE
AhiRate:	DS.L	1
AhiClock:	DS.L	1
AhiSpan:	DS.L	1
AhiLate:	DS.L	1
AhiLateF:	DS.L	1
AhiLateL:	DS.L	1
AhiFrm:		DS.L	1
AhiCostT:	DS.L	1
AhiCostE:	DS.L	1
AhiCostF:	DS.L	1
AhiVisits:	DS.L	1
AhiDump:	DS.L	1
AhiN:		DS.W	1
		DS.W	1
AhiVc:		DS.B	4*VC_SIZE
AhiSt:		DS.B	SAS_SIZE
AhiStT:		DS.B	STS_SIZE
AhiArgv:	DS.L	24
AhiBuf:		DS.L	SA_MAXN
AhiWhite:	DS.B	AHI_WHITE
	IFD	AMG_AHIDUMP
AhiTxt:		DS.B	4096
	IFD	AMG_AHIWHO
AhiWhoTab:	DS.B	AHIWHO_N*32
	ENDC
	ENDC

	IFD	AMG_AHICHIP
	INCLUDE	"AmgAhiChip.asm"
	ENDC
