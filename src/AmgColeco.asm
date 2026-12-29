; AmgColeco.asm: 3.0, the ColecoVision (AMG_COLECO). The console is the same Z80, TMS9918 VDP
; (the SMS VDP's TMS modes, register writes masked as the TMS decodes them) and SN76489 PSG (TI's
; 15-bit noise) as the Master System's, with its own memory map, ports, NMI and keypads.
;
; Picked at Insert (AmgHdrPick, before the Sega checks): a .col file, or a file with no SMS
; header whose first two bytes are the cartridge's $AA $55 / $55 $AA (.rom, .bin, ...). The System
; row then shows ColecoVision (a third label). Power ON with that row runs the ColecoVision:
; AmgColPick (OS alive, before MasterGearEmul) sets AmgColOn and puts prefs $16 back to 0 for the
; play, so Juan's code sees a Master System (Consola 0: the 256x192 picture, both pads, the
; NTSC/PAL frame from Screen); AmgColDone puts the row's 2 back afterwards. AmgColOn is taken at
; Power ON only: Continue goes on with the console that was powered on.
;
; BIOS: PROGDIR:coleco.rom, or the BIOS ToolType's path (Workbench start). 8K, read at Insert of a
; ColecoVision cartridge or at Power ON, kept. Missing: a message ("ColecoVision BIOS not
; found!"), and Power ON runs a stub (DI, HALT: a blank screen, Esc back to the menu).
;
; Memory (8K pages, AMG_RAMMIRROR's tables): $0000-$1FFF BIOS; $2000-$5FFF the expansion port,
; nothing there (reads $FF); $6000-$7FFF the RAM; $8000-$FFFF the cartridge in 8K pages, those
; past the file read $FF. The RAM is 1K on the console, seen 8 times over $6000-$7FFF; here it is
; 8K (IRAM+$2000) kept as 8 equal copies: with AMG_CVMIRROR (3.0, the owner 16 Dec 2026) every write
; to $6000-$7FFF goes to all 8 (the AmgMr hooks, a ColecoVision only), so a read through any
; mirror sees it (Sacred Tribe writes $7400 and reads $7000). Without it, 8K. ROM writes go
; to scratch: $E000-$FFFF to IRAM+$0000-$1FFF, so Juan's $FFFC-$FFFF mapper trap finds the
; mapper registers all MapRET (AmgCmInstall: no Sega or Codemasters mapper for a ColecoVision).
;
; Ports (A7-A5 decoded, AmgPortMirror): $80-$9F out: keypad mode; $A0-$BF the VDP (even data, odd
; control/status); $C0-$DF out: joystick mode; $E0-$FF out: the PSG, in: the pads (A1: 0 pad 1,
; 1 pad 2); the rest nothing (in $FF). The VDP's frame interrupt goes to the NMI, an edge of
; (frame flag AND register 1 bit 5): AmgColIrq from Juan's AmgIrqChk (JMP in place of its BTST and
; BNE, same size).
;
; Pads, active low: joystick mode bits 0-3 up, right, down, left, bit 6 the left fire; keypad mode
; bits 0-3 the key's code, bit 6 the right fire; bits 4-5 high, bit 7 low (Mesen 2: an idle pad
; reads $7F). Pad 1 and 2 from Juan's JoyX (directions, button 1 = left fire, button 2 = right
; fire: Space / Left Alt and Left Shift / Left Amiga on the keyboard, red and blue on a CD32 pad).
; The keypad from the keyboard: 1-0 on the top row, - for * and = for #; on the numeric pad 0-9,
; * for * and . for # (keypad 2 with the config's ColecoNumpad = 2). On a CD32 pad green, yellow,
; Play and the forward shoulder are keypad keys (ColecoPadKeys, default 1 2 * #), pad 2's on
; keypad 2 (AmgColPadP1 / P2).
;
; Juan's files: same-size changes behind the switch (AmgIrqChk's JMP, VDPEmul's JSR
; AmgColKbd in place of JSR MiraTeclado, EsContinue's JSR AmgColMapInit in place of JSR
; MapperInit, the prefs load's AND #3 in place of AND #1, the pad read's JSR AmgColPadP1 / P2 in
; place of JSR AmgPadMapP1 / P2), so the Z80 core keeps its addresses.

	IFND	AMG_RAMMIRROR
	FAIL	"AMG_COLECO needs AMG_RAMMIRROR (8K pages)"
	ENDC
	IFND	AMG_PORTMIRROR
	FAIL	"AMG_COLECO needs AMG_PORTMIRROR (the port tables at power on)"
	ENDC
	IFND	AMG_VBLONCE
	FAIL	"AMG_COLECO needs AMG_VBLONCE (AmgIrqChk)"
	ENDC
	IFND	AMG_CODIES
	FAIL	"AMG_COLECO needs AMG_CODIES (AmgCmInstall, the mapper registers)"
	ENDC
	IFND	AMG_HDRPICK
	FAIL	"AMG_COLECO needs AMG_HDRPICK (the Insert hook)"
	ENDC
	IFND	AMG_PADMAP
	FAIL	"AMG_COLECO needs AMG_PADMAP (the CD32 buttons' hook)"
	ENDC
	IFND	AMG_TMSG1
	FAIL	"AMG_COLECO needs AMG_TMSG1 (Graphic I and multicolour)"
	ENDC
	IFND	AMG_RTG
	IFND	AMG_SOUNDMENU
	FAIL	"AMG_COLECO on AGA needs AMG_SOUNDMENU (AhiRunOpen, the Power ON hook)"
	ENDC
	ENDC
	IFD	AMG_AHI
	IFND	AMG_AHICHIP
	FAIL	"AMG_COLECO with AMG_AHI needs AMG_AHICHIP (the TI noise)"
	ENDC
	ENDC

	SECTION	AmgColCode,CODE

; ---- start-up (AmgTitles, OS alive): the System row's third label, the $FF page, the TI noise
; samples. Keeps every register.
AmgColStart:
	MOVEM.L	D0-D3/A0-A1,-(SP)
	LEA	MainMenuGTags,A0	; GTCY_Labels, EmuTypeLabels -> ours
.t:	CMP.L	#$8008000E,(A0)
	BNE.S	.tn
	CMP.L	#EmuTypeLabels,4(A0)
	BNE.S	.tn
	MOVE.L	#AmgColSysL,4(A0)
	BRA.S	.td
.tn:	ADDQ.L	#4,A0
	CMP.L	#MainMenuGTags+4096,A0
	BCS.S	.t
.td:	LEA	AmgColFF,A0
	MOVE.W	#$2000/4-1,D0
	MOVEQ	#-1,D1
.ff:	MOVE.L	D1,(A0)+
	DBF	D0,.ff
; the TI chip's white noise: 15-bit shift register from $4000, bit 0 out, bit 0 xor bit 1 in at
; bit 14 (Sega's: 16 bits, taps 0 and 3, AmgPsgMakeWhite)
	LEA	AmgColWhite,A0
	MOVE.W	#$4000,D0
	MOVE.W	#AMG_PSGWHITE-1,D3
.g:	MOVE.W	D0,D1
	LSR.W	#1,D1
	EOR.W	D0,D1
	AND.W	#1,D1
	BTST	#0,D0
	SNE	D2
	EOR.B	#$80,D2			; bit 0: 1 = +127, 0 = -128
	MOVE.B	D2,(A0)+
	LSR.W	#1,D0
	ROR.W	#2,D1			; bit 0 -> bit 14
	OR.W	D1,D0
	DBF	D3,.g
	MOVEM.L	(SP)+,D0-D3/A0-A1
	RTS

; ---- ToolTypes (AmgGamesTT): BIOS=<path>. D5 = the ToolTypes (0: none), A6 = icon.library.
; Keeps every register.
AmgColTT:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	TST.L	D5
	BEQ.S	.x
	MOVE.L	D5,A0
	LEA	AmgColTTN(PC),A1
	JSR	-96(A6)			; FindToolType
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A0
	TST.B	(A0)
	BEQ.S	.x
	LEA	AmgColPath,A1
	MOVE.W	#AMGC_PATHMAX-2,D0
.c:	MOVE.B	(A0)+,(A1)+
	DBEQ	D0,.c
	CLR.B	(A1)
	SF	AmgColBiosOk		; read again from the new path
	ST	AmgColTTSet		; (the config's ColecoBIOS line then left alone)
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS
AmgColTTN:	DC.B	"BIOS",0
	EVEN

; ---- the BIOS into AmgColBios (OS alive). Out: Z clear = there. Keeps every register.
AmgColLoad:
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	TST.B	AmgColBiosOk
	BNE.S	.x
	BSR	AmgColCfg
	MOVE.L	_DosBase,A6
	MOVE.L	#AmgColPath,D1
	MOVE.L	#1005,D2		; MODE_OLDFILE
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVE.L	#AmgColBios,D2
	MOVE.L	#$2000,D3
	JSR	-42(A6)			; Read
	CMP.L	#$2000,D0
	SEQ	AmgColBiosOk
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	TST.B	AmgColBiosOk
	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	RTS

; ---- AmiMasterGear.config's ColecoVision lines, once, at the first BIOS read (OS alive; AGA and
; RTG alike). Lines starting with ";" are notes; keys in any case.
;   ColecoBIOS = <path>     the BIOS (to the line's end; blanks at the end and quotes left out).
;                           The icon's BIOS ToolType wins. Default PROGDIR:coleco.rom.
;   ColecoNumpad = 1 | 2    the keypad the Amiga's numeric pad works (default 1; the top row is
;                           always keypad 1)
;   ColecoPadKeys = <4>     the CD32 pad's green, yellow, Play and forward shoulder in a
;                           ColecoVision game: a keypad key each (0-9, *, #), or - for the
;                           button's usual job. Default 12*# (the left shoulder: the menu). Each
;                           pad works its own player's keypad.
; Keeps every register.
AmgColCfg:
	MOVEM.L	D0-D4/A0-A2/A6,-(SP)
	TST.B	AmgColCfgDn
	BNE	.x
	ST	AmgColCfgDn
	MOVE.L	_DosBase,A6
	MOVE.L	#AmgColCfgN,D1
	MOVE.L	#1005,D2		; MODE_OLDFILE
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ	.x
	MOVE.L	D4,D1
	MOVE.L	#AmgColCfgT,D2
	MOVE.L	#AMGC_CFGSZ-1,D3
	JSR	-42(A6)			; Read
	MOVE.L	D0,D3
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
	TST.L	D3
	BLE	.x
	LEA	AmgColCfgT,A0
	CLR.B	(A0,D3.L)		; the end
.line:	MOVE.B	(A0),D0
	BEQ	.x
	CMP.B	#" ",D0
	BEQ	.sk
	CMP.B	#9,D0
	BEQ	.sk
	LEA	AmgColCfgKB(PC),A1
	BSR	AmgColKey
	BNE.S	.bios
	LEA	AmgColCfgKN(PC),A1
	BSR	AmgColKey
	BNE.S	.np
	LEA	AmgColCfgKP(PC),A1
	BSR	AmgColKey
	BNE.S	.pk
.next:	MOVE.B	(A0)+,D0		; to the next line
	BEQ	.x
	CMP.B	#10,D0
	BNE.S	.next
	BRA	.line
.sk:	ADDQ.L	#1,A0
	BRA	.line
; ColecoNumpad: 2 -> keypad 2, anything else keypad 1
.np:	CMP.B	#"2",(A0)
	SEQ	AmgColNp2
	BRA.S	.next
; ColecoPadKeys: four characters
.pk:	LEA	AmgColPadK,A1
	MOVEQ	#4-1,D1
.pc:	MOVE.B	(A0),D0
	MOVEQ	#10,D2
	CMP.B	#"*",D0
	BEQ.S	.pp
	MOVEQ	#11,D2
	CMP.B	#"#",D0
	BEQ.S	.pp
	MOVEQ	#-1,D2
	CMP.B	#"-",D0
	BEQ.S	.pp
	SUB.B	#"0",D0
	CMP.B	#9,D0
	BHI.S	.next			; the line's end or another character: the rest as they are
	MOVE.B	D0,D2
.pp:	MOVE.B	D2,(A1)+
	ADDQ.L	#1,A0
	DBF	D1,.pc
	BRA.S	.next
; ColecoBIOS: the path, unless the ToolType gave one
.bios:	TST.B	AmgColTTSet
	BNE.S	.next
	LEA	AmgColCfgP,A1
	MOVE.W	#AMGC_PATHMAX-2,D1
.c:	MOVE.B	(A0),D0
	BEQ.S	.ce
	CMP.B	#10,D0
	BEQ.S	.ce
	CMP.B	#13,D0
	BEQ.S	.ce
	ADDQ.L	#1,A0
	CMP.B	#34,D0			; a quote
	BEQ.S	.c
	MOVE.B	D0,(A1)+
	DBF	D1,.c
.ce:	LEA	AmgColCfgP,A2
.tb:	CMP.L	A2,A1			; the blanks at the end off
	BLS.S	.te
	CMP.B	#" ",-1(A1)
	BEQ.S	.t1
	CMP.B	#9,-1(A1)
	BNE.S	.te
.t1:	SUBQ.L	#1,A1
	BRA.S	.tb
.te:	CLR.B	(A1)
	CMP.L	A2,A1
	BEQ	.next			; empty: the default
	LEA	AmgColPath,A1
.cp:	MOVE.B	(A2)+,(A1)+
	BNE.S	.cp
	BRA	.next
.x:	MOVEM.L	(SP)+,D0-D4/A0-A2/A6
	RTS

; A0 at a line's first word, A1 = a key (lower case) -> NE: it is the key, A0 after "=" and the
; blanks. EQ: not it, A0 kept. D0, D1 and A1 used.
AmgColKey:
	MOVE.L	A0,-(SP)
.k:	MOVE.B	(A1)+,D0
	BEQ.S	.ke
	MOVE.B	(A0),D1
	OR.B	#$20,D1
	CMP.B	D1,D0
	BNE.S	.no
	ADDQ.L	#1,A0
	BRA.S	.k
.ke:	BSR.S	.bl
	CMP.B	#"=",(A0)
	BNE.S	.no
	ADDQ.L	#1,A0
	BSR.S	.bl
	ADDQ.L	#4,SP
	MOVEQ	#1,D0
	RTS
.no:	MOVE.L	(SP)+,A0
	MOVEQ	#0,D0
	RTS
.bl:	CMP.B	#" ",(A0)
	BEQ.S	.b1
	CMP.B	#9,(A0)
	BNE.S	.b2
.b1:	ADDQ.L	#1,A0
	BRA.S	.bl
.b2:	RTS

AmgColCfgKB:	DC.B	"colecobios",0
AmgColCfgKN:	DC.B	"coleconumpad",0
AmgColCfgKP:	DC.B	"colecopadkeys",0
AmgColCfgN:	DC.B	"PROGDIR:AmiMasterGear.config",0
	EVEN

; ---- the stub BIOS (no BIOS file): DI, HALT. Keeps every register.
AmgColStub:
	MOVE.L	A0,-(SP)
	LEA	AmgColBios,A0
	MOVE.W	#$F376,(A0)		; F3 DI, 76 HALT
	MOVE.L	(SP)+,A0
	RTS

; ---- the message (OS alive, a menu window open). Keeps every register.
AmgColNoBios:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	AmgColErr,A0
	JSR	ImpError
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; ---- Insert (AmgHdrPick's start, OS alive, the cartridge loaded). Out: D0.L = 1 when it is a
; ColecoVision cartridge (the System row set to it, the BIOS read or the message shown), 0 when
; not (a System row left on ColecoVision back to Master System). Keeps the other registers.
AmgColDetect:
	MOVEM.L	D1-D7/A0-A6,-(SP)
	MOVE.L	InsReqBase,A0		; the file's name
	MOVE.L	4(A0),A0
	IFD	AUTOTEST
	LEA	FileNom,A0
	ENDC
	MOVE.L	A0,A2
	JSR	BuscaExt		; .sms / .ms / .gg: a Sega cartridge
	TST.L	D0
	BPL	.no
	MOVE.L	A2,A0
	SUB.L	A1,A1			; the last "."
.e:	MOVE.B	(A0)+,D0
	BEQ.S	.ee
	CMP.B	#".",D0
	BNE.S	.e
	MOVE.L	A0,A1
	BRA.S	.e
.ee:	MOVE.L	A1,D0
	BEQ.S	.sig
	MOVE.B	(A1)+,D0		; ".col": a ColecoVision cartridge
	OR.B	#$20,D0
	CMP.B	#"c",D0
	BNE.S	.sig
	MOVE.B	(A1)+,D0
	OR.B	#$20,D0
	CMP.B	#"o",D0
	BNE.S	.sig
	MOVE.B	(A1)+,D0
	OR.B	#$20,D0
	CMP.B	#"l",D0
	BNE.S	.sig
	TST.B	(A1)
	BEQ.S	.yes
.sig:	MOVE.L	DirCart,A0		; any other: the cartridge's signature, and no SMS header
	MOVE.W	$80(A0),D0
	CMP.W	#$AA55,D0
	BEQ.S	.sg
	CMP.W	#$55AA,D0
	BEQ.S	.sg
	MOVE.W	PagCart,D0		; a MegaCart has it in its last 16K bank
	SUBQ.W	#1,D0
	BLS	.no
	MULU.W	#$4080,D0
	MOVE.W	$80(A0,D0.L),D0
	CMP.W	#$AA55,D0
	BEQ.S	.sg
	CMP.W	#$55AA,D0
	BNE	.no
.sg:	JSR	AmghHdr
	TST.L	D0
	BNE	.no
.yes:	MOVEQ	#2,D1
	JSR	AmghSys			; System: ColecoVision
	BSR	AmgColLoad
	BNE.S	.ok
	BSR	AmgColNoBios
.ok:	MOVEQ	#1,D0
	BRA.S	.x
.no:	LEA	MainMenuPunts,A0	; not one: a row left on ColecoVision -> Master System
	MOVE.W	#GD_EmuType,D1
	MOVEQ	#0,D0
	JSR	GetGadgetValue
	CMP.W	#2,D0
	BNE.S	.n0
	MOVEQ	#0,D1
	JSR	AmghSys
.n0:	MOVEQ	#0,D0
.x:	MOVEM.L	(SP)+,D1-D7/A0-A6
	RTS

; ---- Power ON / Continue (OS alive, ActuPrefs done, before MasterGearEmul; RTG: AmgRtgOpen's
; start, AGA: AhiRunOpen's). D7 = 0 Power ON, -1 Continue. Keeps every register.
AmgColPick:
	MOVEM.L	D0-D1/A0,-(SP)
	IFD	AMG_FZNCON
	JSR	AmgFznPick		; 3.1: that MOVE, and a loaded state's console (AmgFznCon.asm)
	NOP
	NOP
	ELSE
	MOVE.B	DirPrefs+$16,AmgColRow	; the row, back after the play (AmgColDone)
	ENDC
	TST.L	D7
	BNE.S	.cont
	CMP.B	#2,DirPrefs+$16
	SEQ	AmgColOn
	BNE.S	.cont
	BSR	AmgColLoad
	BNE.S	.cont
	BSR	AmgColNoBios
	BSR	AmgColStub
.cont:
	IFD	AUTOCOLSTUB
	TST.B	AmgColOn
	BEQ.S	.nostub
	MOVE.L	#$31007418,AmgColBios	; test: LD SP,$7400; JR $
	MOVE.B	#$FE,AmgColBios+4
.nostub:
	ENDC
	TST.B	AmgColOn
	BNE.S	.ms
	CMP.B	#2,DirPrefs+$16
	BNE.S	.x
.ms:	CLR.B	DirPrefs+$16		; the play sees a Master System
.x:	MOVE.B	#$FF,AmgPsgMode		; Paula's noise sample chosen again (Sega's or TI's)
	MOVE.L	#AmgPsgWhite,AmgColWhP
	MOVE.L	#AmgPsgPulse,AmgColPuP
	MOVE.W	#16/2,AmgColPuL
	TST.B	AmgColOn
	BEQ.S	.snd
	MOVE.L	#AmgColWhite,AmgColWhP
	MOVE.L	#AmgColPulse,AmgColPuP
	MOVE.W	#30/2,AmgColPuL
.snd:	MOVEM.L	(SP)+,D0-D1/A0
	RTS

; ---- after MasterGearEmul (OS alive): the System row's prefs value back. Keeps every register.
AmgColDone:
	MOVE.B	AmgColRow,DirPrefs+$16
	IFD	AUTOAYREC
	JSR	AmgSgmRecSave		; test: the SGM's Paula stream to PROGDIR:ayrec.raw
	ENDC
	IFD	AUTOFILE
	JSR	AutoFSave		; test (real A1200): the play's lines to PROGDIR:autolog.txt
	ENDC
	RTS

; ---- save states (Juan's chunks, AmiMasterGear_Menu.asm). A ColecoVision game's state has one more
; chunk, "CVRM": its 8K RAM (IRAM+$2000), then the MegaCart bank, the pads' mode and the NMI
; line. Load State takes it back; Continue then sets the pages from it (AmgColMapInit, the bank
; through AmgCmgInit). A Sega state has no such chunk, and a Sega program skips one (Juan's loop
; skips a chunk it does not know). AmgColOn is the powered-on console's, as for Continue: a
; ColecoVision state is for the ColecoVision game powered on.
; Save (in place of MOVE.L #"FIN!",(A1)+): A1 = the next chunk, A2 = its data (Juan's CanviChunk).
AmgColFznSave:
	TST.B	AmgColOn
	BEQ.S	.fin
	MOVEM.L	D0/A0,-(SP)
	MOVE.L	#"CVRM",(A1)+
	CLR.L	(A1)+
	LEA	IRAM+$2000,A0
	MOVE.W	#$2000/4-1,D0
.c:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.c
	IFD	AMG_CVMEGA
	MOVE.B	AmgColBank,(A1)+
	ELSE
	CLR.B	(A1)+
	ENDC
	MOVE.B	AmgColMode,(A1)+
	MOVE.B	AmgColNmiLv,(A1)+
	IFD	AMG_CVSGM
	JSR	AmgSgmFznS		; the version byte, this chunk's end and the SGM's chunk (8 bytes)
	NOP
	ELSE
	CLR.B	(A1)+
	JSR	CanviChunk
	ENDC
	MOVEM.L	(SP)+,D0/A0
.fin:	MOVE.L	#"FIN!",(A1)+
	RTS
; Load (in place of LFznBuc's LEA IRAM,A2): A1 = a chunk. "CVRM": taken, then on to Juan's
; FznSkip (the next chunk); anything else: back with A2 = IRAM, as before.
AmgColFznLoad:
	IFD	AMG_CVSGM
	JSR	AmgSgmFznL		; "CVSG", or an older state's SGM off, then this CMP (6 bytes)
	ELSE
	CMP.L	#"CVRM",(A1)
	ENDC
	BEQ.S	.cv
	LEA	IRAM,A2
	RTS
.cv:	ADDQ.L	#4,SP			; not back: to FznSkip
	MOVEM.L	D0/A0/A2,-(SP)
	LEA	8(A1),A0
	LEA	IRAM+$2000,A2
	MOVE.W	#$2000/4-1,D0
.c:	MOVE.L	(A0)+,(A2)+
	DBF	D0,.c
	IFD	AMG_CVMEGA
	MOVE.B	(A0)+,AmgColBank
	ELSE
	ADDQ.L	#1,A0
	ENDC
	MOVE.B	(A0)+,AmgColMode
	MOVE.B	(A0)+,AmgColNmiLv
	MOVEM.L	(SP)+,D0/A0/A2
	IFD	AMG_FZNCON
	NOP				; 3.1: always, AmgFznChk has seen to the console
	NOP
	NOP
	NOP
	ELSE
	TST.B	AmgColOn		; Juan's Regs chunk (before this one) set the System row to
	BEQ.S	.x
	ENDC
					; Master System (Consola 0): back to ColecoVision, so a later
	MOVEM.L	D0-D2/A0-A3/A6,-(SP)	; Power ON is still this console
	LEA	MainMenuPunts,A0
	MOVE.W	#GD_EmuType,D2
	MOVE.L	#$8008000F,D0		; GTCY_Active
	MOVEQ	#2,D1
	JSR	UpdateTag
	MOVEM.L	(SP)+,D0-D2/A0-A3/A6
.x:	JMP	FznSkip

; ---- EsContinue, in place of JSR MapperInit (Power ON and Continue), A3 = Regs, OS frozen:
; Master System: Juan's MapperInit. ColecoVision: the pages. CreaTabPag follows.
AmgColMapInit:
	TST.B	AmgColOn
	BNE.S	.cv
	IFD	AMG_CVMEGA
	BSR	AmgCmgOff		; a Sega cartridge: Juan's read handlers, as always
	ENDC
	IFD	AMG_CVMIRROR
	JMP	AmgMrSega		; and Juan's write handlers, then MapperInit (the same 6 bytes)
	ELSE
	JMP	MapperInit
	ENDC
.cv:	MOVEM.L	D0-D3/A0-A1,-(SP)
	IFD	AUTOCOLTR
	MOVE.L	DirContinua,AmgColDC
	MOVE.W	PCReg,AmgColDC+4
	ENDC
	IFD	AMG_CVMIRROR
	JSR	AmgMrCv			; the mirror's hooks in, then this CMP (the same 10 bytes)
	NOP
	NOP
	ELSE
	CMP.L	#Bucle,DirContinua	; Power ON: the RAM's last long (Juan's mapper copy) cleared
	ENDC
	BNE.S	.pg
	CLR.L	IRAM+$3FFC
	SF	AmgColNmiLv
	SF	AmgColMode
	IFD	AMG_CVSPIKE
	BSR	AmgCvSpike		; step 0 spike: the read hooks' cost (test builds only)
	ENDC
	IFD	AUTOCOLTR
	LEA	Instr,A0		; test: every opcode through AmgColTrOp for the first 512
	LEA	AmgColShd,A1
	MOVE.W	#256-1,D0
.sh:	MOVE.L	(A0),(A1)+
	MOVE.L	#AmgColTrOp,(A0)+
	MOVE.L	#AmgColTrOp,(A0)+
	DBF	D0,.sh
	MOVE.L	#AmgColT2,AmgColT2P
	ENDC
.pg:	MOVE.L	#AmgColBios,PagRead+$00(A3)
	MOVE.L	#AmgColFF-$2000,PagRead+$04(A3)
	MOVE.L	#AmgColFF-$4000,PagRead+$08(A3)
	MOVE.L	#IRAM+$2000-$6000,PagRead+$0C(A3)
	MOVE.L	#NoRAM-$0000,PagWrite+$00(A3)	; ROM and nothing: writes to scratch
	MOVE.L	#NoRAM-$2000,PagWrite+$04(A3)
	MOVE.L	#NoRAM-$4000,PagWrite+$08(A3)
	MOVE.L	#IRAM+$2000-$6000,PagWrite+$0C(A3)
	MOVE.L	#NoRAM-$8000,PagWrite+$10(A3)
	MOVE.L	#NoRAM-$A000,PagWrite+$14(A3)
	MOVE.L	#NoRAM-$C000,PagWrite+$18(A3)
	MOVE.L	#IRAM-$E000,PagWrite+$1C(A3)	; $FFFC-$FFFF: Juan's mapper trap, MapRET
; the cartridge: 8K page k of the file at DirCart + $80 + (k/2) x $4080 + (k&1) x $2000
	MOVE.L	BucFile,D2
	TST.B	RawCartSize
	BEQ.S	.raw
	SUB.L	#$200,D2
.raw:	LEA	PagRead+$10(A3),A0
	MOVEQ	#0,D0			; k
.c:	MOVE.L	D0,D1
	LSL.L	#8,D1
	LSL.L	#5,D1			; k x $2000
	CMP.L	D2,D1
	BCC.S	.none
	MOVE.L	D0,D1
	LSR.L	#1,D1
	MULU.W	#$4080,D1
	ADD.L	DirCart,D1
	ADD.L	#$80,D1
	BTST	#0,D0
	BEQ.S	.ev
	ADD.L	#$2000,D1
.ev:	BRA.S	.set
.none:	MOVE.L	#AmgColFF,D1
.set:	MOVE.L	D0,D3			; minus the page's Z80 address
	ADDQ.L	#4,D3
	LSL.L	#8,D3
	LSL.L	#5,D3
	SUB.L	D3,D1
	MOVE.L	D1,(A0)+
	ADDQ.W	#1,D0
	CMP.W	#4,D0
	BCS.S	.c
	IFD	AMG_CVMEGA
	BSR	AmgCmgInit		; a MegaCart: its banks and read hooks, else the hooks out
	ENDC
	MOVEM.L	(SP)+,D0-D3/A0-A1
	RTS

	IFD	AMG_CVMEGA
; ---- MegaCart (step 4): a cartridge over 32K. $8000-$BFFF is the last 16K bank, $C000-$FFFF
; the bank chosen by the last READ of $FFC0-$FFFF (bank = address bits 5-0, as many as the
; cartridge has), bank 0 at power on. Juan's core reads through its pages with no hook, so for
; a MegaCart only, the common read opcodes (through HL, BC, DE and (nn)) go through a check of
; the address first (AmgCmgR / AmgCmgN), as Amg10's AmgCmInstall swaps in the Codemasters
; writes. Other cartridges, and every Sega one, keep Juan's handlers: no cost for them.
; From AmgColMapInit (Power ON and Continue), A3 = Regs, D2 = the file's size. Uses D0-D1/A0-A1.
AmgCmgInit:
	BSR	AmgCmgOff		; the hooks out first (the last play may have been a MegaCart)
	IFD	AMG_CVSGM
	JSR	AmgSgmEnd		; the Super Game Module's pages, then this CMP (the same 6 bytes)
	ELSE
	CMP.L	#$8000,D2
	ENDC
	BLS	.x			; 32K or less: as before
	ST	AmgCmgOn
	MOVE.W	PagCart,D0		; banks (a power of two): the mask
	SUBQ.W	#1,D0
	MOVE.W	D0,AmgCmgMask
	MULU.W	#$4080,D0		; $8000-$BFFF: the last bank
	ADD.L	DirCart,D0
	ADD.L	#$80-$8000,D0
	MOVE.L	D0,PagRead+$10(A3)
	MOVE.L	D0,PagRead+$14(A3)
	CMP.L	#Bucle,DirContinua
	BNE.S	.cont
	CLR.B	AmgColBank		; Power ON: bank 0 at $C000
.cont:	MOVEQ	#0,D0
	MOVE.B	AmgColBank,D0
	AND.W	AmgCmgMask,D0
	MULU.W	#$4080,D0
	ADD.L	DirCart,D0
	ADD.L	#$80-$C000,D0
	MOVE.L	D0,PagRead+$18(A3)
	MOVE.L	D0,PagRead+$1C(A3)
	LEA	AmgCmgList,A0		; the hooks in (CreaTabPag follows in Main)
	LEA	Instr,A1
.i:	MOVE.W	(A0)+,D0
	BMI.S	.x
	MOVE.L	(A1,D0.W*8),D1
	LEA	AmgCmgShd,A1
	MOVE.L	D1,(A1,D0.W*4)
	LEA	Instr,A1
	MOVE.L	(A0)+,D1
	MOVE.L	D1,(A1,D0.W*8)
	MOVE.L	D1,4(A1,D0.W*8)
	BRA.S	.i
.x:	RTS

; the hooks out, Juan's handlers back (also for a Sega cartridge after a MegaCart: AmgColMapInit).
; Keeps every register.
AmgCmgOff:
	TST.B	AmgCmgOn
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	LEA	AmgCmgList,A0
	LEA	Instr,A1
.r:	MOVE.W	(A0)+,D0
	BMI.S	.rd
	ADDQ.W	#4,A0
	MOVE.L	(AmgCmgShd,PC,D0.W*4),D1
	MOVE.L	D1,(A1,D0.W*8)
	MOVE.L	D1,4(A1,D0.W*8)
	BRA.S	.r
.rd:	SF	AmgCmgOn
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:	RTS

; A bank switch. Juan's core keeps D1's upper word 0 between handlers (its CogePag takes the
; whole long: JP, CALL, RET and the (nn) reads add D1.L to the page pointer), so everything here
; ends with D1's upper word 0 again. The first MegaCart code (15 Dec) left the bank's Amiga
; address there, and the next JP/CALL/RET that built its address in D1 sent the PC into
; nowhere: Sydney Hunter (both), Princess Quest, Mecha-8 and Spelunker stopped on a black screen
; at their first switch to another bank (CrackPots only ever picks bank 0 at the start). Test
; builds that went through a per-opcode trace (MOVEQ #0,D1 each time) ran them, which pointed at it.
;
; After the switch the PC is worked out again from its Z80 address through the new pages (A5,
; A7), so code running in $C000-$FFFF goes on in the new bank, as on the console, and an SP up
; there follows the bank too (AMG_SPREAD).
;
; AmgCmgSet: the bank for the address in D1.W ($FFC0-$FFFF): its pages, Restas and Desbor as
; CreaTabPag sets them for pages 6 and 7. Uses D1.
AmgCmgSet	MACRO
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgCmgCnt		; test: bank switches
	ENDC
	AND.W	#$003F,D1
	AND.W	AmgCmgMask,D1
	MOVE.B	D1,AmgColBank
	MULU.W	#$4080,D1
	ADD.L	DirCart,D1
	ADD.L	#$80-$C000,D1
	MOVE.L	D1,PagRead+$18(A3)
	MOVE.L	D1,PagRead+$1C(A3)
	MOVE.W	D1,Restas+$30(A3)
	MOVE.W	D1,Restas+$38(A3)
	ADD.L	#$C001,D1
	MOVE.L	D1,Restas+Desbor+$30(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Restas+Desbor+$34(A3)
	ADDQ.L	#1,D1
	MOVE.L	D1,Restas+Desbor+$38(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Restas+Desbor+$3C(A3)
	ENDM
; AmgCmgPc: A5 and A7 for the Z80 PC in AmgCmgPC through the pages as they are now, and A6 for
; an SP in $C000-$FFFF. Out: D1 = 0.
AmgCmgPc	MACRO
	MOVEQ	#0,D1
	MOVE.W	AmgCmgPC,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	IFD	AMG_SPREAD
	CMP.W	#$C000,D0
	BCS.S	.sp\@
	JSR	AmgSpSet		; (A7 on a Restas entry: its JSR slot)
.sp\@:
	ENDC
	MOVEQ	#0,D1
	ENDM

; a read through a register (HL, BC, DE) of $FFC0-$FFFF: the switch, then Juan's handler (in
; AmgCmgGo) reads from the new bank. D1 = the address.
	CNOP	0,4
AmgCmgSw:
	MOVE.L	A5,A4			; the PC of the next opcode
	SUB.W	(A7),A4
	MOVE.W	A4,AmgCmgPC
	AmgCmgSet
	AmgCmgPc
	JMP	([AmgCmgGo])

; through a register (\2: D4 HL, D5 BC, D6 DE), opcode \1
AmgCmgR	MACRO
AmgCmg\1:
	CMP.W	#$FFC0,\2
	BCC.S	.h\@
	JMP	([AmgCmgShd+$\1*4])
.h\@:	MOVE.L	AmgCmgShd+$\1*4,AmgCmgGo
	MOVE.W	\2,D1
	BRA	AmgCmgSw
	ENDM

; LD A,(nn) (3A) and LD HL,(nn) (2A) are done here when they touch $FFC0-$FFFF: the operand is
; fetched first (from the bank the instruction is in), then each read in turn, a switch on each
; one in the range (LD HL,($FFBF) reads $FFBF then $FFC0: bank 0), as on the console. Anything
; else: Juan's handler. The operand straight from A5 unless it crosses the page's end (then
; through the pages, as Juan's CheckW does).
; AmgCmgOp: D1.W = the operand (nn); AmgCmgPC = the PC after it. Uses A4.
AmgCmgOp	MACRO
	LEA	2(A5),A4
	CMP.L	Desbor+4(A7),A4
	BHI.S	.x\@
	MOVE.B	1(A5),D1
	LSL.W	#8,D1
	MOVE.B	(A5),D1
	SUB.W	(A7),A4
	MOVE.W	A4,AmgCmgPC
	BRA.S	.d\@
.x\@:	MOVE.L	A5,A4			; across the page's end: byte by byte through the pages
	SUB.W	(A7),A4
	MOVE.W	A4,AmgCmgPC
	MOVEQ	#0,D1
	MOVE.W	A4,D1
	CogePag	D1,A4
	MOVE.B	(A4),AmgCmgAd+1
	MOVEQ	#0,D1
	MOVE.W	AmgCmgPC,D1
	ADDQ.W	#1,D1
	CogePag	D1,A4
	MOVE.B	(A4),AmgCmgAd
	ADDQ.W	#2,AmgCmgPC
	MOVE.W	AmgCmgAd,D1
.d\@:
	ENDM
; AmgCmgRd: \1.B = the byte at the address in AmgCmgAd (a switch first if it is $FFC0-$FFFF).
; Uses D1, A4.
AmgCmgRd	MACRO
	MOVE.W	AmgCmgAd,D1
	CMP.W	#$FFC0,D1
	BCS.S	.r\@
	AmgCmgSet
.r\@:	MOVEQ	#0,D1
	MOVE.W	AmgCmgAd,D1
	CogePag	D1,A4
	MOVE.B	(A4),\1
	ENDM

	AmgCmgR	7E,D4
	AmgCmgR	46,D4
	AmgCmgR	4E,D4
	AmgCmgR	56,D4
	AmgCmgR	5E,D4
	AmgCmgR	66,D4
	AmgCmgR	6E,D4
	AmgCmgR	86,D4
	AmgCmgR	8E,D4
	AmgCmgR	96,D4
	AmgCmgR	9E,D4
	AmgCmgR	A6,D4
	AmgCmgR	AE,D4
	AmgCmgR	B6,D4
	AmgCmgR	BE,D4
	AmgCmgR	0A,D5
	AmgCmgR	1A,D6

	CNOP	0,4
AmgCmg3A:
	AmgCmgOp
	CMP.W	#$FFC0,D1
	BCC.S	.h
	MOVEQ	#0,D1			; not in the range: Juan's LD A,(nn)
	JMP	([AmgCmgShd+$3A*4])
.h:	MOVE.W	D1,AmgCmgAd
	AmgCmgRd D7
	AmgCmgPc
	Otra	13

	CNOP	0,4
AmgCmg2A:
	AmgCmgOp
	CMP.W	#$FFBF,D1
	BCC.S	.h
	MOVEQ	#0,D1
	JMP	([AmgCmgShd+$2A*4])
.h:	MOVE.W	D1,AmgCmgAd
	AmgCmgRd D4			; L
	ADDQ.W	#1,AmgCmgAd		; ($FFFF + 1 = $0000: the BIOS, no switch)
	AmgCmgRd AmgCmgHi		; H
	MOVE.W	D4,D1
	MOVE.B	AmgCmgHi,D1
	LSL.W	#8,D1
	MOVE.B	D4,D1
	MOVE.W	D1,D4
	AmgCmgPc
	Otra	16

AmgCmgL	MACRO
	DC.W	$\1
	DC.L	AmgCmg\1
	ENDM
AmgCmgList:
	AmgCmgL	7E
	AmgCmgL	46
	AmgCmgL	4E
	AmgCmgL	56
	AmgCmgL	5E
	AmgCmgL	66
	AmgCmgL	6E
	AmgCmgL	86
	AmgCmgL	8E
	AmgCmgL	96
	AmgCmgL	9E
	AmgCmgL	A6
	AmgCmgL	AE
	AmgCmgL	B6
	AmgCmgL	BE
	AmgCmgL	0A
	AmgCmgL	1A
	AmgCmgL	3A
	AmgCmgL	2A
	DC.W	-1
AmgCmgShd:	DS.L	256		; Juan's handlers (CODE hunk: PC-relative above)
AmgCmgGo:	DC.L	0
AmgCmgPC:	DC.W	0		; the Z80 PC after the switching instruction
AmgCmgAd:	DC.W	0		; the address read
AmgCmgHi:	DC.B	0,0
AmgCmgMask:	DC.W	0
	IFD	AUTOCOLDBG
AmgCmgCnt:	DC.L	0		; test: bank switches
	ENDC
AmgCmgOn:	DC.B	0
AmgColBank:	DC.B	0
	EVEN
	ENDC

	IFD	AMG_CVSPIKE
; ---- Step 0 spike (test builds only, never released): what a MegaCart read hook (AMG_CVSPIKE=1)
; or an exact 1K RAM mirror (AMG_CVSPIKE=2) would cost, measured on the 030/50 rig. The common
; memory opcodes (through HL, BC, DE and (nn); not the DD/FD/CB/ED ones, so a lower bound) go
; through a check before Juan's handler: 1 = is the address $FFC0 or above (a MegaCart bank
; switch), 2 = is it in $6000-$7FFF (both reads and writes; a hit works out the 1K address as
; the mirror would). Nothing else changes: the game runs as without the spike.
AmgCvSpike:
	MOVEM.L	D0/A0-A2,-(SP)
	LEA	Instr,A0
	LEA	AmgCvShd,A1
	MOVE.W	#256-1,D0
.c:	MOVE.L	(A0),(A1)+
	ADDQ.W	#8,A0
	DBF	D0,.c
	LEA	AmgCvList,A1
.l:	MOVE.W	(A1)+,D0
	BMI.S	.x
	MOVE.L	(A1)+,A2
	LEA	Instr,A0
	MOVE.L	A2,(A0,D0.W*8)
	MOVE.L	A2,4(A0,D0.W*8)
	BRA.S	.l
.x:	MOVEM.L	(SP)+,D0/A0-A2
	RTS

; through a register (\2 = D4 HL, D5 BC, D6 DE), opcode \1
AmgCvR	MACRO
AmgCv\1:
	IFEQ	AMG_CVSPIKE-1
	CMP.W	#$FFC0,\2
	BCC.S	.h\@
	JMP	([AmgCvShd+$\1*4])
.h\@:	MOVE.W	\2,D1			; the bank number, as a MegaCart would take it
	AND.W	#$003F,D1
	JMP	([AmgCvShd+$\1*4])
	ELSE
	MOVE.W	\2,D1
	AND.W	#$E000,D1
	CMP.W	#$6000,D1
	BNE.S	.m\@
	MOVE.W	\2,D1			; the 1K address
	AND.W	#$63FF,D1
.m\@:	JMP	([AmgCvShd+$\1*4])
	ENDC
	ENDM
; through (nn), opcode \1
AmgCvN	MACRO
AmgCv\1:
	MOVE.B	1(A5),D1
	IFEQ	AMG_CVSPIKE-1
	CMP.B	#$FF,D1
	BNE.S	.m\@
	MOVE.B	(A5),D1
	CMP.B	#$C0,D1
	ELSE
	AND.B	#$E0,D1
	CMP.B	#$60,D1
	BNE.S	.m\@
	MOVE.B	(A5),D1
	AND.B	#$03,D1
	ENDC
.m\@:	JMP	([AmgCvShd+$\1*4])
	ENDM

	AmgCvR	7E,D4
	AmgCvR	46,D4
	AmgCvR	4E,D4
	AmgCvR	56,D4
	AmgCvR	5E,D4
	AmgCvR	66,D4
	AmgCvR	6E,D4
	AmgCvR	86,D4
	AmgCvR	8E,D4
	AmgCvR	96,D4
	AmgCvR	9E,D4
	AmgCvR	A6,D4
	AmgCvR	AE,D4
	AmgCvR	B6,D4
	AmgCvR	BE,D4
	AmgCvR	34,D4
	AmgCvR	35,D4
	AmgCvR	0A,D5
	AmgCvR	1A,D6
	AmgCvN	3A
	AmgCvN	2A
	IFEQ	AMG_CVSPIKE-2
	AmgCvR	70,D4
	AmgCvR	71,D4
	AmgCvR	72,D4
	AmgCvR	73,D4
	AmgCvR	74,D4
	AmgCvR	75,D4
	AmgCvR	77,D4
	AmgCvR	36,D4
	AmgCvR	02,D5
	AmgCvR	12,D6
	AmgCvN	32
	AmgCvN	22
	ENDC

AmgCvList:
	DC.W	$7E
	DC.L	AmgCv7E
	DC.W	$46
	DC.L	AmgCv46
	DC.W	$4E
	DC.L	AmgCv4E
	DC.W	$56
	DC.L	AmgCv56
	DC.W	$5E
	DC.L	AmgCv5E
	DC.W	$66
	DC.L	AmgCv66
	DC.W	$6E
	DC.L	AmgCv6E
	DC.W	$86
	DC.L	AmgCv86
	DC.W	$8E
	DC.L	AmgCv8E
	DC.W	$96
	DC.L	AmgCv96
	DC.W	$9E
	DC.L	AmgCv9E
	DC.W	$A6
	DC.L	AmgCvA6
	DC.W	$AE
	DC.L	AmgCvAE
	DC.W	$B6
	DC.L	AmgCvB6
	DC.W	$BE
	DC.L	AmgCvBE
	DC.W	$34
	DC.L	AmgCv34
	DC.W	$35
	DC.L	AmgCv35
	DC.W	$0A
	DC.L	AmgCv0A
	DC.W	$1A
	DC.L	AmgCv1A
	DC.W	$3A
	DC.L	AmgCv3A
	DC.W	$2A
	DC.L	AmgCv2A
	IFEQ	AMG_CVSPIKE-2
	DC.W	$70
	DC.L	AmgCv70
	DC.W	$71
	DC.L	AmgCv71
	DC.W	$72
	DC.L	AmgCv72
	DC.W	$73
	DC.L	AmgCv73
	DC.W	$74
	DC.L	AmgCv74
	DC.W	$75
	DC.L	AmgCv75
	DC.W	$77
	DC.L	AmgCv77
	DC.W	$36
	DC.L	AmgCv36
	DC.W	$02
	DC.L	AmgCv02
	DC.W	$12
	DC.L	AmgCv12
	DC.W	$32
	DC.L	AmgCv32
	DC.W	$22
	DC.L	AmgCv22
	ENDC
	DC.W	-1
	SECTION	AmgCvSpikeBss,BSS
AmgCvShd:	DS.L	256
	SECTION	AmgColCode,CODE
	ENDC

; ---- Main's Power ON, in place of MOVE.L #$0100,D2 (A5 = PagRead[0], A7 = Restas: the JSR goes
; in the slot before it, as Main's JSR AmgSpSet). v0.8 starts with a NOP that is not in the
; cartridge: its page check sees A5 at the page's first byte as outside the page and takes the
; PC as $FFFF, so the Z80 runs the byte at $FFFF first. On a Master System that is RAM (0 at power
; on, a NOP). On a ColecoVision it is the cartridge or nothing ($FF, RST $38), and the BIOS never
; starts. The real Z80 starts at $0000: here the first opcode is fetched as any other.
AmgColPc0:
	MOVE.L	#$0100,D2
	TST.B	AmgColOn
	BEQ.S	.x
	MOVE.B	(A5)+,D2
.x:	RTS

; ---- AmgPortMirror's start (power on and Continue, A3 = Regs). Master System: ports $00-$3F as
; v0.8 has them (after a ColecoVision run), then AmgPortMirror goes on. ColecoVision: every port
; here, then RTS from AmgPortMirror (Z set: the caller returns). Uses D0/A0-A1.
AmgColPorts:
	LEA	Ins,A0
	LEA	Outs,A1
	TST.B	AmgColOn
	BNE.S	.cv
	MOVEQ	#$40-1,D0
.s:	MOVE.L	#INXX,(A0)+
	MOVE.L	#OUTXX,(A1)+
	DBF	D0,.s
	MOVE.L	#IN00,Ins+($00*4)
	MOVE.L	#IN05,Ins+($05*4)
	MOVE.L	#OUT00,Outs+($00*4)
	MOVE.L	#OUT3F,Outs+($3F*4)
	MOVEQ	#1,D0			; Z clear: AmgPortMirror goes on
	RTS
.cv:	MOVEQ	#0,D0
.p:	CMP.B	#$80,D0
	BCC.S	.p80
	MOVE.L	#INXX,(A0)		; $00-$7F: nothing
	MOVE.L	#OUTXX,(A1)
	BRA.S	.n
.p80:	CMP.B	#$A0,D0
	BCC.S	.pa0
	MOVE.L	#INXX,(A0)		; $80-$9F: keypad mode
	MOVE.L	#AmgColOutKp,(A1)
	BRA.S	.n
.pa0:	CMP.B	#$C0,D0
	BCC.S	.pc0
	CMP.B	#$BE,D0
	BEQ.S	.n			; v0.8's own: switched as VRAM or CRAM is addressed
	BTST	#0,D0
	BNE.S	.ctl
	MOVE.L	#AmgInData,(A0)		; even: data
	MOVE.L	#AmgOutData,(A1)
	BRA.S	.n
.ctl:	MOVE.L	#AmgColInBF,(A0)	; odd: status and control
	MOVE.L	#AmgColOutBF,(A1)
	BRA.S	.n
.pc0:	CMP.B	#$E0,D0
	BCC.S	.pe0
	MOVE.L	#INXX,(A0)		; $C0-$DF: joystick mode
	MOVE.L	#AmgColOutJy,(A1)
	BRA.S	.n
.pe0:	MOVE.L	#AmgColIn,(A0)		; $E0-$FF: the pads, the PSG
	MOVE.L	#OUT7F,(A1)
.n:	ADDQ.W	#4,A0
	ADDQ.W	#4,A1
	ADDQ.B	#1,D0
	BNE.S	.p
	RTS				; Z set

; ---- the Z80's ports (Juan's JSR, A7 = Restas, A3 = Regs, D2.B = the port): no stack, D0/D2
; and the Z80's registers kept; D1 and A4 free.
AmgColOutKp:
	SF	AmgColMode		; keypad mode
	RTS
AmgColOutJy:
	ST	AmgColMode		; joystick mode
	RTS

; status read: the frame flag is cleared, so /NMI goes high
AmgColInBF:
	SF	AmgColNmiLv
	JMP	INBF

; control port: a register write (second byte, bit 7 set) as the TMS9918 decodes it: bit 6 not
; looked at, 8 registers (bits 2-0), register 0 only bits 1-0 (M3, external video): no mode 4,
; no line interrupt, no CRAM
AmgColOutBF:
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgColDbgN
	ENDC
	TST.B	IOBF(A3)
	BEQ.S	.go			; the first byte
	TST.B	D1
	BPL.S	.go			; an address
	AND.B	#$87,D1
	CMP.B	#$80,D1
	BNE.S	.go
	SWAP	D2
	AND.B	#$03,D2
	SWAP	D2
.go:
	IFD	AMG_RDAHEAD
	JMP	AmgOutBF
	ELSE
	JMP	OUTBF
	ENDC

; the pads ($E0-$FF in, A1 = the pad): D1 = the byte
AmgColIn:
	MOVE.L	D0,AmgColD0
	BTST	#1,D2
	BNE.S	.p2
	MOVE.B	JoyX+0(A3),D0		; b0 up, b1 down, b2 left, b3 right, b4 button 1, b5 button 2
	MOVE.B	AmgColKp1,D1
	BRA.S	.mk
.p2:	MOVE.W	JoyX+0(A3),D0		; player 2: $DC bits 7-6 down, up; $DD bits 3-0 b2, b1, right, left
	ROL.W	#2,D0			; -> as player 1's
	MOVE.B	AmgColKp2,D1
.mk:	TST.B	AmgColMode
	BNE.S	.joy
	OR.B	#$70,D1			; keypad: the key's code, bit 6 the right fire (button 2)
	BTST	#5,D0
	BNE.S	.x
	BCLR	#6,D1
	BRA.S	.x
.joy:	MOVEQ	#$0F,D1			; joystick: up, right, down, left; bit 6 the left fire
	AND.W	D0,D1
	MOVE.B	AmgColJoyT(PC,D1.W),D1
	BTST	#4,D0
	BNE.S	.x
	BCLR	#6,D1
.x:	MOVE.L	AmgColD0,D0
	RTS
; JoyX's b0 up, b1 down, b2 left, b3 right (active low) -> bit 0 up, 1 right, 2 down, 3 left, $70
AmgColJoyT:
AmgColN	SET	0
	REPT	16
	DC.B	$70|(AmgColN&1)|((AmgColN>>2)&2)|((AmgColN<<1)&4)|((AmgColN<<1)&8)
AmgColN	SET	AmgColN+1
	ENDR

; ---- AmgIrqChk (Juan's Main) with the frame flag set: D1 = Estado, D2 = the next opcode.
; Master System: Juan's test (register 1 bit 5 -> InterRun, else the line flag). ColecoVision:
; the NMI on the rising edge of (frame flag AND register 1 bit 5); no maskable interrupt.
	CNOP	0,4
AmgColIrq:
	TST.B	AmgColOn
	BNE.S	.cv
	BTST	#5,VDPRegs+1
	BEQ.S	.l
	JMP	InterRun
.l:	JMP	AmgIrqChkL
.cv:
	IFD	AUTOCOLTR
	MOVE.L	AmgColTrP,A4		; test: the PC and SP at the first 128 frame-flag checks
	CMP.L	#AmgColTrE,A4
	BCC.S	.trx
	CMP.L	#AmgColTr,A4
	BNE.S	.tr1
	MOVE.L	A5,(A4)+
	MOVE.L	A7,(A4)+
.tr1:
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	MOVE.W	D1,(A4)+
	MOVE.W	D0,(A4)+
	MOVE.L	A4,AmgColTrP
.trx:
	ENDC
	BTST	#5,VDPRegs+1
	BEQ.S	.low
	TST.B	AmgColNmiLv
	BNE.S	.none
	ST	AmgColNmiLv
	BRA.S	AmgColNmi
.low:	SF	AmgColNmiLv
.none:	JMP	([A3,D2.W*8])

; the NMI: InterRun's work (Juan's Main) without IFF's test, 11 cycles, to $0066; IFF1 to IFF2
AmgColNmi:
	SUB.W	#11,(A3)
	MOVE.B	IFF(A3),IFF0(A3)
	SF	IFF(A3)
	IFD	AUTODUMP
	ADDQ.L	#1,AutoIrqs
	ENDC
	TST.B	HaltDat(A3)
	BEQ.S	.nh
	SF	HaltDat(A3)
	ADDQ.W	#1,A5
.nh:	SUBQ.W	#1,A5			; the Z80 PC
	IFD	AMG_CVMIRROR
	JMP	AmgMrNmi		; these three and the push to all 8 copies (the same 6 bytes)
	ELSE
	SUB.W	(A7),A5
	MOVE.W	A5,D2
	MOVEQ	#0,D1			; pushed
	ENDC
AmgColNmiR:
	SUBQ.W	#2,D0
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	D2,(A6)
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	IFD	AMG_SPREAD
	LSR.W	#8,D2
	JSR	AmgSpPB
	ELSE
	CogePagE D1,A4
	LSR.W	#8,D2
	MOVE.B	D2,(A4)
	ENDC
	MOVE.W	#$0100,D2
	MOVE.L	PagRead(A3),A4
	LEA	$66(A4),A5
	LEA	Restas(A3),A7
	Otra2

; ---- VDPEmul, in place of JSR MiraTeclado (the copper interrupt, every Amiga frame): the keypad
; keys, then MiraTeclado as before. Keeps every register MiraTeclado keeps.
	IFD	AUTOCOLTR
AmgColTrOp:
	MOVE.L	AmgColT2P,A4
	CMP.L	#AmgColT2E,A4
	IFD	AUTOCOLRING
	BCS.S	.nw			; test: a ring, the last 505 opcodes
	LEA	AmgColT2+28,A4
	ST	AmgColT2W
.nw:
	ELSE
	BCC.S	.go
	ENDC
	CMP.L	#AmgColT2,A4
	BNE.S	.t1
	MOVE.L	A5,(A4)+
	MOVE.L	A7,(A4)+
	MOVE.L	DirContinua,(A4)+
	MOVE.L	AmgColDC,(A4)+
	MOVE.L	AmgColDC+4,(A4)+
	MOVE.L	#Bucle,(A4)+
	MOVE.L	#Regs,(A4)+
.t1:
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	MOVE.W	D1,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.B	D0,(A4)+
	MOVE.L	A4,AmgColT2P
.go:	LEA	AmgColShd,A4
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	MOVE.L	(A4,D1.W*4),A4
	JMP	(A4)
	ENDC

AmgColKbd:
	IFD	AUTOCOLTR
	MOVE.L	A0,-(SP)
	MOVE.L	AmgColKtP,A0		; test: the Z80's A5, A7, D0 at the first 24 copper interrupts
	CMP.L	#AmgColKtE,A0
	BCC.S	.kt
	MOVE.L	8+13*4(SP),(A0)+	; VDPEmul's MOVEM: A5
	MOVE.L	8+0*4(SP),(A0)+		; D0
	MOVE.L	USP,A1
	MOVE.L	A1,(A0)+
	MOVE.L	A0,AmgColKtP
.kt:	MOVE.L	(SP)+,A0
	ENDC
	TST.B	AmgColOn
	BEQ.S	.j
	MOVEM.L	D0-D2/A0,-(SP)
	MOVEQ	#0,D0
	MOVE.B	$BFEC01,D0		; the key MiraTeclado is about to take
	BEQ.S	.x
	NOT.B	D0
	LSR.B	#1,D0			; C: released
	SCS	D2
	MOVE.B	AmgColKeyT(PC,D0.W),D0
	BMI.S	.x
	LEA	AmgColKeys,A0
	BCLR	#5,D0			; the numeric pad: keypad 2 with ColecoNumpad = 2
	BEQ.S	.k1
	TST.B	AmgColNp2
	BEQ.S	.k1
	LEA	AmgColKeys2,A0
.k1:	MOVE.W	(A0),D1
	BSET	D0,D1
	TST.B	D2
	BEQ.S	.st
	BCLR	D0,D1
.st:	MOVE.W	D1,(A0)
	BSR	AmgColCode
.x:	MOVEM.L	(SP)+,D0-D2/A0
.j:	JMP	MiraTeclado

; raw key -> keypad key (0-9, 10 *, 11 #), -1 none; +$20 the numeric pad
AmgColKeyT:
	DC.B	-1,1,2,3,4,5,6,7,8,9,0,10,11,-1,-1,$20	; $00-$0F: 1-0, - (*), = (#); $0F pad 0
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,$21,$22,$23	; $1D-$1F pad 1-3
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,$24,$25,$26	; $2D-$2F pad 4-6
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,$2B,$27,$28,$29	; $3C pad . (#), $3D-$3F pad 7-9
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,$2A,-1,-1	; $5D pad * (*)
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1
	DC.B	-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1

; the keys held -> AmgColKp1 and AmgColKp2: the code of each keypad's keys (several: their codes
; ANDed, as the keypad's diode matrix gives), $0F none. Keypad 1: the keyboard's AmgColKeys and
; pad 1's buttons; keypad 2: AmgColKeys2 (the numeric pad with ColecoNumpad = 2) and pad 2's.
; Uses D0-D2/A0.
AmgColCode:
	MOVE.W	AmgColKeys,D1
	OR.W	AmgColPadB1,D1
	BSR.S	.c
	MOVE.B	D2,AmgColKp1
	MOVE.W	AmgColKeys2,D1
	OR.W	AmgColPadB2,D1
	BSR.S	.c
	MOVE.B	D2,AmgColKp2
	RTS
.c:	MOVEQ	#$0F,D2
	LEA	AmgColCodes(PC),A0
	MOVEQ	#12-1,D0
.k:	LSR.W	#1,D1
	BCC.S	.n
	AND.B	(A0),D2
.n:	ADDQ.W	#1,A0
	DBF	D0,.k
	RTS

; ---- the CD32 pads (Main's pad read, VDPEmul: JSR here in place of JSR AmgPadMapP1 / P2, the same
; size). In a ColecoVision game the green, yellow, Play and forward shoulder buttons are keypad
; keys (AmgColPadK, the config's ColecoPadKeys; default 1, 2, *, #), each pad its own player's
; keypad; those buttons are then taken out of D0, so AmgPadMap does not also do their usual job
; (Pause, Start, the menu). The left shoulder stays the way back to the menu. A Master System or
; Game Gear game: AmgPadMap as before. In: D0.B = the CD32 byte (AmgReadCD32), D3, A3 as
; AmgPadMap takes them.
AmgColPadP1:
	IFD	AUTOCD32
	JSR	AutoCd32In		; test: CD32 buttons held over set frames (AutoTest.asm)
	ENDC
	TST.B	AmgColOn
	BEQ.S	.j
	MOVEM.L	D1-D3/A0-A1,-(SP)
	LEA	AmgColPadB1,A1
	BSR.S	AmgColPadKs
	MOVEM.L	(SP)+,D1-D3/A0-A1
.j:	JMP	AmgPadMapP1
AmgColPadP2:
	TST.B	AmgColOn
	BEQ.S	.j
	MOVEM.L	D1-D3/A0-A1,-(SP)
	LEA	AmgColPadB2,A1
	BSR.S	AmgColPadKs
	MOVEM.L	(SP)+,D1-D3/A0-A1
.j:	JMP	AmgPadMapP2
; D0.B -> (A1): the keypad keys its buttons hold (bit n = key n); D0 without those buttons; the
; codes again when the keys changed. D1-D3/A0 used.
AmgColPadKs:
	MOVEQ	#0,D2
	LEA	AmgColPadK,A0
	MOVEQ	#4,D1			; green
	BSR.S	.b
	MOVEQ	#5,D1			; yellow
	BSR.S	.b
	MOVEQ	#1,D1			; Play
	BSR.S	.b
	MOVEQ	#3,D1			; forward shoulder
	BSR.S	.b
	CMP.W	(A1),D2
	BEQ.S	.s
	MOVE.W	D2,(A1)
	MOVE.L	D0,-(SP)
	BSR	AmgColCode
	MOVE.L	(SP)+,D0
.s:	RTS
.b:	MOVE.B	(A0)+,D3
	BMI.S	.r			; "-": the button's usual job
	BTST	D1,D0
	BEQ.S	.r
	BCLR	D1,D0
	BSET	D3,D2
.r:	RTS
; the keypad's codes: 0-9, *, # (MAME's and Mesen 2's)
AmgColCodes:	DC.B	$0A,$0D,$07,$0C,$02,$03,$0E,$05,$01,$0B,$09,$06
	EVEN

	IFD	AUTOCOL
; ---- test builds: the keypad and fire buttons held over set frames, as tools/cvbase.py's Mesen
; plan (MESEN_PLAN). From AutoFrame (D0 = the frame just emulated, A0 free): the keys for the
; next frame. All registers kept.
AmgColAuto:
	MOVEM.L	D0-D4/A0-A1,-(SP)
	ADDQ.L	#1,D0			; the next frame
	LEA	AmgColPlan,A0
	MOVEQ	#0,D3			; keypad keys
	MOVEQ	#-1,D4			; KeyX byte 0: fire buttons (active low)
.p:	MOVE.L	(A0)+,D1
	BEQ.S	.e
	MOVE.L	(A0)+,D2
	MOVE.L	(A0)+,A1
	CMP.L	D1,D0
	BCS.S	.p
	CMP.L	D2,D0
	BHI.S	.p
	MOVE.L	A1,D1
	CMP.W	#$80,D1
	BCC.S	.f
	BSET	D1,D3
	BRA.S	.p
.f:	CMP.W	#$84,D1
	BCC.S	.dir
	SUB.W	#$80-4,D1		; $80 left fire (button 1, bit 4), $81 right (button 2, bit 5)
	BCLR	D1,D4
	BRA.S	.p
.dir:	SUB.W	#$84,D1			; $84-$87 up, down, left, right (bits 0-3)
	BCLR	D1,D4
	BRA.S	.p
.e:	MOVE.W	D3,AmgColKeys
	BSR	AmgColCode
	LEA	Regs,A0
	OR.B	#$3F,KeyX(A0)
	AND.B	D4,KeyX(A0)
	OR.B	#$3F,JoyX(A0)		; let go now too, not at the next interrupt: runs repeat
	AND.B	D4,JoyX(A0)
	MOVEM.L	(SP)+,D0-D4/A0-A1
	RTS
; from, to, key (0-9, 10 *, 11 #; $80 left fire, $81 right fire; $84-$87 up, down, left, right)
	IFD	AUTOCD32
AmgColPlan:	DC.L	0		; test: the CD32 buttons only (AutoCd32Plan)
	ELSE
	IFD	AUTOCOLLP
AmgColPlan:				; test: the listening pack (fire on the title screens: the SGM titles into play)
	DC.L	550,561,$80
	DC.L	650,661,$80
	DC.L	0
	ELSE
	IFD	AUTOCOLDRIVE
AmgColPlan:				; test: Spy Hunter driving (1 twice, then up held)
	DC.L	800,806,1
	DC.L	1000,1006,1
	DC.L	1200,9999,$84
	DC.L	0
	ELSE
AmgColPlan:
	DC.L	800,806,1
	DC.L	1000,1006,1
	DC.L	1300,1310,$80
	DC.L	1700,1710,$80
	DC.L	2100,2110,$81
	DC.L	2500,2506,1
	DC.L	2800,2810,$80
	DC.L	0
	ENDC
	ENDC
	ENDC
	ENDC


; ---- The hooks (3.0). Each is a same-size change in another file (a JMP in place of the same
; number of bytes, NOPs to fill), which jumps here and back to an EQU * label there, so every
; hunk before AmgColeco.asm's keeps its 2.3 size and every label its address: the 030's caches
; see the same layout as the snd program (docs/plan-coleco.md). A Sega cartridge goes the old way
; through each, plus a JMP or two.

; AmgCmInstall (Amg10.asm), Power ON: a ColecoVision cartridge has no Codemasters handlers and no
; mapper ($FFFC-$FFFF writes do nothing).
AmgColCmInst:
	IFD	AMG_COLIFF2
	JSR	AmgColIff		; EI, DI, LD A,I and LD A,R: the ColecoVision's or Juan's
	ENDC
	TST.B	AmgColOn
	BNE.S	.cv
	MOVEM.L	D0-D1/A0-A2,-(SP)
	MOVE.L	DirCart,A0
	JMP	AmgCmInstB
.cv:	MOVEM.L	D0-D1/A0-A1,-(SP)
	SF	AmgCodies
	LEA	AmgCmOps,A0
	LEA	Instr,A1
.op:	MOVE.W	(A0)+,D0
	BMI.S	.map
	ADDQ.W	#4,A0			; (the Codemasters handler)
	MOVE.L	(A0)+,D1		; v0.8's
	MOVE.L	D1,(A1,D0.W*8)
	MOVE.L	D1,4(A1,D0.W*8)
	BRA.S	.op
.map:	LEA	MapperROM,A1
	LEA	AmgCmNone,A0
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

	IFD	AMG_COLIFF2
; The Z80's IFF2. A real Z80 sets IFF1 and IFF2 together on EI and DI, copies IFF1 to IFF2 when it takes
; an NMI (AmgColNmi) and back on RETN, and gives IFF2 in P/V on LD A,I and LD A,R. Juan's core
; keeps IFF2 (IFF0) only across an NMI and gives IFF1, which inside an NMI handler is always 0.
; ColecoVision NMI handlers that start "LD A,I / JP PO,skip" (Wonder Boy) then always skip,
; never read the status, and with the frame flag held the edge-triggered NMI never comes again.
; For a ColecoVision play these four take IFF2 as the Z80 does; a Sega cartridge gets Juan's
; handlers back (nothing changes for it). Power ON (AmgColCmInst). Keeps every register.
; Its own switch, AMG_COLIFF2 (on in the coleco target): docs/z80-fix-ledger.md.
AmgColIff:
	MOVEM.L	D0-D3/A0,-(SP)
	MOVE.L	#EI,D0
	MOVE.L	#DI,D1
	MOVE.L	#LDAI,D2
	MOVE.L	#LDAR,D3
	TST.B	AmgColOn
	BEQ.S	.set
	MOVE.L	#AmgColEI,D0
	MOVE.L	#AmgColDI,D1
	MOVE.L	#AmgColLDAI,D2
	MOVE.L	#AmgColLDAR,D3
.set:	LEA	Instr,A0
	MOVE.L	D0,$FB*8(A0)
	MOVE.L	D0,$FB*8+4(A0)
	MOVE.L	D1,$F3*8(A0)
	MOVE.L	D1,$F3*8+4(A0)
	LEA	InsED,A0
	MOVE.L	D2,$57*4(A0)
	MOVE.L	D3,$5F*4(A0)
	MOVEM.L	(SP)+,D0-D3/A0
	RTS

AmgColEI:
	ST	IFF0(A3)
	JMP	EI
AmgColDI:
	SF	IFF0(A3)
	JMP	DI
; Juan's LDAI and LDAR with IFF2 in P/V
AmgColLDAI:
	MOVE.B	D3,D1
	MOVE.B	I(A3),D7
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}
	MOVE.B	IFF0(A3),D1
	BFINS	D1,D3{30:1}
	Otra	9
AmgColLDAR:
	MOVE.B	D3,D1
	IFD	AUTOPICSUM
	MOVE.B	1(A3),D7		; tests: the same in every run
	NOP
	ELSE
	MOVE.B	$DFF007,D7
	ENDC
	AND.B	#$7F,D7
	OR.B	R(A3),D7
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}
	MOVE.B	IFF0(A3),D1
	BFINS	D1,D3{30:1}
	Otra	9
	ENDC

; AmgTitles' end (Amg10.asm): the System row's ColecoVision
AmgColTitles:
	JSR	AmgColStart
	MOVEM.L	(SP)+,D0-D2/A0-A2
	RTS

; AmgPortMirror (Amg10.asm), Power ON: the ColecoVision's ports, or v0.8's mirrors
AmgColPortMir:
	IFD	AMG_CVSGM
	JSR	AmgSgmPorts		; and the Super Game Module's (AmgSgm.asm; the same 6 bytes)
	ELSE
	JSR	AmgColPorts
	ENDC
	BNE.S	.sega
	JMP	AmgPortMirD
.sega:	LEA	Ins+($40*4),A0
	JMP	AmgPortMirB

; AmgPsgPlay (Amg10.asm): the periodic noise sample, Sega's or the TI chip's
AmgColPulseT:
	MOVE.L	AmgColPuP,$D0(A6)
	MOVE.W	AmgColPuL,$D4(A6)
	JMP	AmgPsgWaitB

; AmgTmsPal (Amg10.asm): the TMS9918's own colours on a ColecoVision
AmgColTmsPal:
	LEA	AmgTmsRGB,A0
	TST.B	AmgColOn
	BEQ.S	.x
	LEA	AmgColRGB,A0
.x:	JMP	AmgTmsPalB

; AmgTmsStatus's sprite pass done (Amg10.asm): D4 = the first line with a fifth sprite (192:
; none), D7 = the sprites looked at, A1 = the sprite table, D6 = a sprite's lines on screen.
; Status bits 4-0, as the TMS9918: the fifth sprite's number (the first such line's, held until
; the status is read); without one, the number of the last sprite looked at (the $D0 entry, or 31).
AmgColSt5:
	CMP.W	#192,D4
	BCC.S	.none
	BSET	#6,D5
	BTST	#6,AmgVdpSpr		; a fifth not read yet: its number stays
	BNE.S	.x
	MOVEM.L	D0-D3/D7,-(SP)
	MOVEQ	#0,D3			; the sprites on line D4 so far
	MOVEQ	#0,D7
.f:	CMP.B	#$D0,(A1,D7.W*4)
	BEQ.S	.fx
	JSR	AmgSprTop		; D0 = its top line
	MOVE.W	D4,D1
	SUB.W	D0,D1
	BMI.S	.fn
	CMP.W	D6,D1
	BCC.S	.fn
	ADDQ.W	#1,D3
	CMP.W	#5,D3
	BEQ.S	.ff
.fn:	ADDQ.W	#1,D7
	CMP.W	#32,D7
	BCS.S	.f
.fx:	MOVEQ	#31,D7
.ff:	MOVE.B	D7,AmgVdp5N
	MOVEM.L	(SP)+,D0-D3/D7
.x:	JMP	AmgTmsSt5B
.none:	BTST	#6,AmgVdpSpr
	BNE.S	.x
	MOVEQ	#31,D0
	CMP.W	D0,D7
	BHI.S	.n31
	MOVE.W	D7,D0
.n31:	MOVE.B	D0,AmgVdp5N
	BRA.S	.x

; AmgVdpStatRd's TMS modes (Amg10.asm), a port read (no stack): and the fifth sprite's number
AmgColStatRd:
	OR.B	AmgVdpSpr,D1
	OR.B	AmgVdp5N,D1
	JMP	AmgVdpStRdB

	IFD	AMG_TMSG1
; AmgTmsWhich's M3 off (Amg10.asm), D0 = register 1's M1 and M2: 3 Graphic I (neither), 4
; multicolour (M2), 1 text (M1), else 0
AmgColTmsWhich:
	TST.B	D0
	BNE.S	.m2
	MOVEQ	#3,D0
	RTS
.m2:	CMP.B	#$08,D0
	BNE.S	.m1
	MOVEQ	#4,D0
	RTS
.m1:	CMP.B	#$10,D0
	BNE.S	.none
	MOVEQ	#1,D0
	RTS
.none:	MOVEQ	#0,D0
	RTS

; AmgTmsGfx's draw (Amg10.asm), D7 = the mode
AmgColTmsGfx:
	IFD	AMG_CVNOBG
	SF	AmgTmsFull		; test builds only: no background drawn (what drawing it costs)
	RTS
	ENDC
	CMP.B	#1,D7
	BNE.S	.g
	IFD	AMG_CVFAST
	JMP	AmgCfText		; 3.1: the same, and noted (AmgCvFast.asm)
	ELSE
	JMP	AmgTmsText
	ENDC
.g:
	IFD	AMG_CVDIRTY
	IFD	AMG_CVFAST
	JMP	AmgCvF			; 3.1: only what changed (AmgCvFast.asm; the same 10 bytes)
	NOP
	NOP
AmgCvFB:
	ELSE
	MOVE.B	AmgTmsFull,AmgCvFull	; all drawn: all of VRAM into the copy afterwards
	ENDC
	CMP.B	#3,D7
	BCC.S	.g1m
	BSR	AmgCvG2
	BRA	AmgCvSync
.g1m:	BSR	AmgTmsG1M
	BRA	AmgCvSync
	ELSE
	CMP.B	#3,D7
	BCC	AmgTmsG1M
	JMP	AmgTmsG2
	ENDC

; 3.0: Graphic I (D7 = 3) and multicolour (D7 = 4), as AmgTmsG2 draws Graphic II: 32x24 cells
; into v0.8's planes, a cell drawn again when its name, pattern or colours are written, or after
; a register change. Graphic I: 256 patterns at register 4 x $800 (bits 2-0), one colour byte for
; each 8 patterns at register 3 x $40. Multicolour: each cell is 2x2 blocks of 4x4 pixels, the
; colours (left in the high nibble, right in the low) in its pattern's bytes (row AND 3) x 2 for the
; top blocks and +1 for the bottom ones. Both made into eight pattern rows and eight colour
; bytes (AmgTmsPR, AmgTmsCR) for AmgTmsRowM.
AmgTmsG1M:
	MOVE.B	D7,AmgTmsMode
	MOVEQ	#$07,D0
	AND.B	VDPRegs+4,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	MOVE.L	D0,AmgTmsPatB		; pattern base
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+3,D0
	LSL.W	#6,D0
	MOVE.L	D0,AmgTmsColB		; colour base (Graphic I)
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+2,D0
	AND.B	#$0F,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.L	D0,D5			; name table offset
	IFD	AMG_CVDIRTY
	MOVE.L	AmgTmsPatB,D0		; any of the 2K of patterns written?
	MOVEQ	#64/4-1,D1
	BSR	AmgCvAny
	MOVE.B	D2,AmgCvAnyPC
	MOVE.L	AmgTmsColB,D0		; or Graphic I's colours?
	MOVEQ	#0,D1
	BSR	AmgCvAny
	OR.B	D2,AmgCvAnyPC
	ENDC
	LEA	PantGfxFast,A2
	LEA	TabBorGfx,A6
	MOVEQ	#0,D7			; row 0-23
.row:	MOVEQ	#-1,D0			; a whole redraw: every row new (AmgTmsG2 stores 0 here)
	TST.B	AmgTmsFull
	BNE.S	.rnew
	MOVE.L	D5,D1
	LSR.W	#5,D1
	ADD.W	D7,D1
	LEA	Regs+TabRedef,A0
	MOVE.B	(A0,D1.W),D0
.rnew:	MOVE.B	D0,AmgTmsRowD
	IFD	AMG_CVDIRTY
	BNE.S	.rgo			; names written (or a whole redraw)
	TST.B	AmgCvAnyPC
	BNE.S	.rgo			; some pattern or colour written: cell by cell
	ADD.W	#256*8,A2		; nothing this row is made from was written
	ADDQ.W	#1,A6
	BRA	.rnext
.rgo:
	ENDC
	LEA	VRAM,A1
	ADD.L	D5,A1
	MOVE.W	D7,D0
	LSL.W	#5,D0
	ADD.W	D0,A1			; A1 = this row's names
	MOVEQ	#0,D6			; flags for TabBorGfx
	MOVEQ	#0,D4			; column 0-31
.cell:	MOVEQ	#0,D0
	MOVE.B	(A1)+,D0
	LEA	Regs+TabRedef,A0
	CMP.B	#4,AmgTmsMode
	BEQ	.mc
; Graphic I: D0 = name
	MOVE.L	D0,D1
	LSL.W	#3,D0
	ADD.L	AmgTmsPatB,D0		; its pattern
	LSR.W	#3,D1
	ADD.L	AmgTmsColB,D1		; its colour byte
	TST.B	AmgTmsRowD
	BNE.S	.g1c
	MOVE.W	D0,D2
	LSR.W	#5,D2
	TST.B	(A0,D2.W)
	BNE.S	.g1c
	MOVE.W	D1,D2
	LSR.W	#5,D2
	TST.B	(A0,D2.W)
	BEQ	.skip
.g1c:
	IFD	AMG_CVDIRTY
	TST.B	AmgTmsFull		; written: drawn only if its bytes differ from the drawn ones
	BNE.S	.g1d
	BSR	AmgCvName
	BNE.S	.g1d
	MOVE.L	D0,D2
	BSR	AmgCvCmp8
	BNE.S	.g1d
	MOVE.L	D1,D2
	BSR	AmgCvCmp1
	BEQ	.skip
	ENDC
.g1d:	LEA	VRAM,A3
	MOVE.B	(A3,D1.L),D2		; the colour byte, all eight rows
	ADD.L	D0,A3
	LEA	AmgTmsPR,A4
	MOVE.L	(A3)+,(A4)+		; the pattern rows (A3 may be odd: bytes)
	MOVE.L	(A3)+,(A4)+
	MOVE.B	D2,D1
	LSL.W	#8,D1
	MOVE.B	D2,D1
	MOVE.W	D1,D2
	SWAP	D1
	MOVE.W	D2,D1
	MOVE.L	D1,(A4)+		; AmgTmsCR
	MOVE.L	D1,(A4)
	BRA.S	.draw
; multicolour: the pattern's two bytes for this row
.mc:	LSL.W	#3,D0
	MOVEQ	#3,D1
	AND.W	D7,D1
	ADD.W	D1,D1
	ADD.W	D1,D0
	ADD.L	AmgTmsPatB,D0
	TST.B	AmgTmsRowD
	BNE.S	.mcc
	MOVE.W	D0,D2
	LSR.W	#5,D2
	TST.B	(A0,D2.W)
	BEQ	.skip
.mcc:
	IFD	AMG_CVDIRTY
	TST.B	AmgTmsFull
	BNE.S	.mcd
	BSR	AmgCvName
	BNE.S	.mcd
	MOVE.L	D0,D2
	BSR	AmgCvCmp2
	BEQ	.skip
	ENDC
.mcd:	LEA	VRAM,A3
	MOVE.B	(A3,D0.L),D1		; top blocks
	MOVE.B	1(A3,D0.L),D2		; bottom blocks
	LEA	AmgTmsPR,A4
	MOVE.L	#$F0F0F0F0,(A4)+	; the left four pixels "set": high nibble's colour
	MOVE.L	#$F0F0F0F0,(A4)+
	MOVE.B	D1,(A4)+
	MOVE.B	D1,(A4)+
	MOVE.B	D1,(A4)+
	MOVE.B	D1,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.B	D2,(A4)
.draw:	LEA	AmgTmsPR,A3
	LEA	AmgTmsCR,A4
	LEA	AmgTmsRep,A0
	LEA	AmgTmsXY,A5
	MOVE.L	A2,D3
	AmgTmsRowM	0
	AmgTmsRowM	256
	AmgTmsRowM	512
	AmgTmsRowM	768
	AmgTmsRowM	1024
	AmgTmsRowM	1280
	AmgTmsRowM	1536
	AmgTmsRowM	1792
	MOVE.L	D3,A2
	MOVE.W	D4,D0
	LSR.W	#2,D0
	MOVE.B	#$80,D1
	LSR.B	D0,D1
	OR.B	D1,D6
.skip:	ADDQ.W	#1,A2
	ADDQ.W	#1,D4
	CMP.W	#32,D4
	BCS	.cell
	OR.B	D6,(A6)+
	ADD.W	#(256*8)-32,A2
.rnext:	ADDQ.W	#1,D7
	CMP.W	#24,D7
	BCS	.row
	SF	AmgTmsFull
	RTS

	IFD	AMG_CVDIRTY
; 3.0: a cell is drawn again only when the bytes it is made from differ from the ones it was last
; drawn from (AmgCvVdr, VRAM as drawn), as on the real VDP, where rewriting a byte with the value
; it holds changes nothing. v0.8's TabRedef only says a 32-byte block was written: Galaxian
; rewrites its whole name table every frame and Alcazar its Graphic I colour block (one block,
; every cell), each a whole redraw on every frame without this.

; AmgTmsG2 (Amg10.asm) with that test
AmgCvG2:
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+4,D0
	MOVE.L	D0,D1
	AND.W	#$04,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	MOVE.L	D0,AmgTmsPatB
	AND.W	#$03,D1
	LSL.W	#8,D1
	LSL.W	#3,D1
	OR.W	#$07FF,D1
	MOVE.W	D1,AmgTmsPatM
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+3,D0
	MOVE.L	D0,D1
	AND.W	#$80,D0
	LSL.W	#6,D0
	MOVE.L	D0,AmgTmsColB
	AND.W	#$7F,D1
	LSL.W	#6,D1
	OR.W	#$003F,D1
	MOVE.W	D1,AmgTmsColM
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+2,D0
	AND.B	#$0F,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.L	D0,D5			; name table offset
	MOVE.L	AmgTmsPatB,D0		; any of the 6K of patterns written?
	MOVEQ	#192/4-1,D1
	BSR	AmgCvAny
	MOVE.B	D2,AmgCvAnyPC
	MOVE.L	AmgTmsColB,D0		; or of the colours?
	MOVEQ	#192/4-1,D1
	BSR	AmgCvAny
	OR.B	D2,AmgCvAnyPC
	LEA	PantGfxFast,A2
	LEA	TabBorGfx,A6
	MOVEQ	#0,D7			; row 0-23
.row:	MOVEQ	#-1,D0			; a whole redraw: every row new (AmgTmsG2 stores 0 here)
	TST.B	AmgTmsFull
	BNE.S	.rnew
	MOVE.L	D5,D1
	LSR.W	#5,D1
	ADD.W	D7,D1
	LEA	Regs+TabRedef,A0
	MOVE.B	(A0,D1.W),D0
.rnew:	MOVE.B	D0,AmgTmsRowD
	IFD	AMG_CVDIRTY
	BNE.S	.rgo			; names written (or a whole redraw)
	TST.B	AmgCvAnyPC
	BNE.S	.rgo			; some pattern or colour written: cell by cell
	ADD.W	#256*8,A2		; nothing this row is made from was written
	ADDQ.W	#1,A6
	BRA	.rnext
.rgo:
	ENDC
	MOVE.W	D7,D0
	LSR.W	#3,D0
	LSL.W	#8,D0
	MOVE.W	D0,AmgTmsThird
	LEA	VRAM,A1
	ADD.L	D5,A1
	MOVE.W	D7,D0
	LSL.W	#5,D0
	ADD.W	D0,A1			; A1 = this row's names
	MOVEQ	#0,D6			; flags for TabBorGfx
	MOVEQ	#0,D4			; column 0-31
.cell:	MOVEQ	#0,D0
	MOVE.B	(A1)+,D0
	ADD.W	AmgTmsThird,D0
	LSL.W	#3,D0
	MOVE.L	D0,D1
	AND.W	AmgTmsPatM,D0
	ADD.L	AmgTmsPatB,D0
	AND.W	AmgTmsColM,D1
	ADD.L	AmgTmsColB,D1
	TST.B	AmgTmsRowD
	BNE.S	.chk
	LEA	Regs+TabRedef,A0
	MOVE.W	D0,D2
	LSR.W	#5,D2
	TST.B	(A0,D2.W)
	BNE.S	.chk
	MOVE.W	D1,D2
	LSR.W	#5,D2
	TST.B	(A0,D2.W)
	BEQ	.skip
.chk:	TST.B	AmgTmsFull
	BNE.S	.draw
	BSR	AmgCvName
	BNE.S	.draw
	MOVE.L	D0,D2
	BSR	AmgCvCmp8
	BNE.S	.draw
	MOVE.L	D1,D2
	BSR	AmgCvCmp8
	BEQ	.skip
.draw:	LEA	VRAM,A3
	LEA	(A3,D1.L),A4		; colour rows
	ADD.L	D0,A3			; pattern rows
	LEA	AmgTmsRep,A0
	LEA	AmgTmsXY,A5
	MOVE.L	A2,D3
	AmgTmsRowM	0
	AmgTmsRowM	256
	AmgTmsRowM	512
	AmgTmsRowM	768
	AmgTmsRowM	1024
	AmgTmsRowM	1280
	AmgTmsRowM	1536
	AmgTmsRowM	1792
	MOVE.L	D3,A2
	MOVE.W	D4,D0
	LSR.W	#2,D0
	MOVE.B	#$80,D1
	LSR.B	D0,D1
	OR.B	D1,D6
.skip:	ADDQ.W	#1,A2
	ADDQ.W	#1,D4
	CMP.W	#32,D4
	BCS	.cell
	OR.B	D6,(A6)+
	ADD.W	#(256*8)-32,A2
.rnext:	ADDQ.W	#1,D7
	CMP.W	#24,D7
	BCS	.row
	SF	AmgTmsFull
	RTS

; The cell's name, at -1(A1) (row D7, column D4, table at D5), against the drawn one; only when
; its row's block was written. Z clear: it differs. D2, D3, A3.
AmgCvName:
	TST.B	AmgTmsRowD
	BEQ.S	.same
	MOVE.W	D7,D2
	LSL.W	#5,D2
	ADD.W	D4,D2
	ADD.W	D5,D2
	LEA	AmgCvVdr,A3
	MOVE.B	-1(A1),D3
	CMP.B	(A3,D2.W),D3
.same:	RTS

; The 8, 2 or 1 bytes at VRAM offset D2.L (8: a multiple of 8, 2: even) against the drawn ones;
; only when their block was written. Z clear: they differ. D3, A3, A4.
AmgCvCmp8:
	MOVE.W	D2,D3
	LSR.W	#5,D3
	LEA	Regs+TabRedef,A3
	TST.B	(A3,D3.W)
	BEQ.S	.same
	LEA	VRAM,A3
	LEA	AmgCvVdr,A4
	MOVE.L	(A3,D2.L),D3
	CMP.L	(A4,D2.L),D3
	BNE.S	.same
	MOVE.L	4(A3,D2.L),D3
	CMP.L	4(A4,D2.L),D3
.same:	RTS
AmgCvCmp2:
	MOVE.W	D2,D3
	LSR.W	#5,D3
	LEA	Regs+TabRedef,A3
	TST.B	(A3,D3.W)
	BEQ.S	.same
	LEA	VRAM,A3
	LEA	AmgCvVdr,A4
	MOVE.W	(A3,D2.L),D3
	CMP.W	(A4,D2.L),D3
.same:	RTS
AmgCvCmp1:
	MOVE.W	D2,D3
	LSR.W	#5,D3
	LEA	Regs+TabRedef,A3
	TST.B	(A3,D3.W)
	BEQ.S	.same
	LEA	VRAM,A3
	LEA	AmgCvVdr,A4
	MOVE.B	(A3,D2.L),D3
	CMP.B	(A4,D2.L),D3
.same:	RTS

; D0.L = a VRAM offset (a multiple of 128), D1.W = 32-byte blocks / 4, less 1. Out: D2.B $FF if
; any of those blocks was written since the last drawing, else 0. A0.
AmgCvAny:
	LSR.W	#5,D0
	LEA	Regs+TabRedef,A0
	ADD.W	D0,A0
.l:	TST.L	(A0)+
	DBNE	D1,.l
	SNE	D2
	RTS

; After a drawing: the blocks written since the last one (all of VRAM after a whole redraw) into
; AmgCvVdr, before ActualizaGFX clears TabRedef; four blocks' flags at a time.
AmgCvSync:
	LEA	VRAM,A0
	LEA	AmgCvVdr,A1
	TST.B	AmgCvFull
	BNE.S	.all
	LEA	Regs+TabRedef,A2
	MOVEQ	#512/4-1,D0
.q:	TST.L	(A2)+
	BNE.S	.four
	LEA	128(A0),A0
	LEA	128(A1),A1
	DBF	D0,.q
	RTS
.four:	SUBQ.W	#4,A2
	MOVEQ	#4-1,D2
.b:	TST.B	(A2)+
	BEQ.S	.n
	MOVEM.L	(A0),D1/D3-D7/A3-A4
	MOVEM.L	D1/D3-D7/A3-A4,(A1)
.n:	LEA	32(A0),A0
	LEA	32(A1),A1
	DBF	D2,.b
	DBF	D0,.q
	RTS
.all:	MOVE.W	#512-1,D0
.a:	MOVEM.L	(A0)+,D1-D7/A3
	MOVEM.L	D1-D7/A3,(A1)
	LEA	32(A1),A1
	DBF	D0,.a
	RTS
	ENDC
	ENDC

; AmgHdrPick (AmgHdr.asm): a ColecoVision cartridge, else Cartridges > Auto-Detect Settings
AmgColHdr:
	JSR	AmgColDetect
	TST.L	D0
	BEQ.S	.cc
	JMP	AmgHdrDoneB
.cc:	MOVEQ	#1,D1
	MOVEQ	#AMGH_ITEM,D0
	JSR	CogeCheck
	JMP	AmgHdrCcB		; (its flags)

; AmgVdpR01 (AmgFrame.asm), a register 0/1 write: the ColecoVision's NMI doesn't wait for EI
AmgColVdpR01:
	TST.B	AmgColOn
	BNE.S	.go
	TST.B	IFF(A3)
	BEQ.S	.x
.go:	JMP	AmgVdpR01B
.x:	RTS

; AmgGamesTT (AmgSndMenu.asm), Workbench start: BIOS=
AmgColGamesTT:
	JSR	AmgColTT
	MOVEM.L	D0-D1/A0-A1,-(SP)
	TST.L	D5
	JMP	AmgGamesTTB		; (its flags)

	IFD	AMG_RTG
; AmgRtgOpen and AmgRtgClose (AmgRtg.asm), OS alive: the ColecoVision or not, and the System
; row's prefs value back after the play
AmgColRtgOpen:
	JSR	AmgColPick
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	AmgRtgOn
	JMP	AmgRtgOpenB
AmgColRtgClose:
	JSR	AmgColDone
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ELSE
; AhiRunOpen and AhiRunClose (AmgAhi.asm), the AGA program, OS alive: the same
AmgColAhiOpen:
	JSR	AmgColPick
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	AhiOn
	JMP	AhiRunOpenB
AmgColAhiClose:
	JSR	AmgColDone
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ENDC

	IFD	AMG_AHICHIP
; the AHI frame (AmgAhi.asm): AhiChipRender, or its copy with the TI chip's noise
AmgColAhiRender:
	IFD	AMG_CVSGM
	JMP	AmgSgmAhiR		; the TI chip, then the AY added (AmgSgm.asm; the same 6 bytes)
	ELSE
	TST.B	AmgColOn
	ENDC
	BNE.S	AhiChipRenderT
	JMP	AhiChipRender
AhiChipRenderT:
	AHIRENDER	T,JSR
	ENDC

	IFD	AMG_RTGTMS
; AmgRtgTmsLuts (AmgRtgTms.asm), OS alive: the TMS9918's own colours on a ColecoVision
AmgColRtgLuts:
	TST.B	AmgColOn
	BNE.S	.cv
	LEA	AmgTmsByte,A0
	JMP	AmgRtgTmsLuB
.cv:	MOVEM.L	D0-D3/A0/A2,-(SP)
	LEA	AmgColRGB24,A0
	LEA	AmgRtgTmsLut,A2
	MOVEQ	#16-1,D3
.k:	MOVEQ	#0,D0
	MOVEQ	#0,D1
	MOVEQ	#0,D2
	MOVE.B	(A0)+,D0
	MOVE.B	(A0)+,D1
	MOVE.B	(A0)+,D2
	JSR	AmgRtgRGB
	MOVE.W	D0,(A2)+
	DBF	D3,.k
	MOVEM.L	(SP)+,D0-D3/A0/A2
	RTS

	IFD	AMG_TMSG1
; AmgRtgTms's line (AmgRtgTms.asm), D6 = the mode: text, Graphic II, Graphic I or multicolour
AmgColRtgMode:
	CMP.B	#1,D6
	BNE.S	.g
	JMP	AmgRtgTmsTxB
.g:	CMP.B	#3,D6
	BCS.S	.g2
	BNE.S	.mc
	BSR	AmgRtgTmsG1
	BRA.S	.spr
.mc:	BSR	AmgRtgTmsMC
	BRA.S	.spr
.g2:	JSR	AmgRtgTmsG2
.spr:	JSR	AmgRtgTmsSpr
	JMP	AmgRtgTmsCvB

; ---- 3.0: Graphic I, line D7: 32 cells of 8 pixels, 256 patterns at register 4 x $800 (bits
; 2-0), one colour byte for each 8 patterns at register 3 x $40. A0 = VRAM, A1 = AmgRtgIdx,
; A6 = VDPRegs. D7 kept; A6 changed.
AmgRtgTmsG1:
	MOVEQ	#7,D2			; pattern base + the line in the cell
	AND.W	D7,D2
	MOVEQ	#$07,D0
	AND.B	4(A6),D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	ADD.W	D2,D0
	LEA	(A0,D0.W),A3		; A3 = VRAM + pattern base + line
	MOVEQ	#0,D0
	MOVE.B	3(A6),D0
	LSL.W	#6,D0
	LEA	(A0,D0.W),A4		; A4 = the colour table
	MOVEQ	#0,D0			; name table: register 2 x $400, + this row
	MOVE.B	2(A6),D0
	AND.B	#$0F,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.W	D7,D1
	LSR.W	#3,D1
	LSL.W	#5,D1
	ADD.W	D1,D0
	LEA	(A0,D0.W),A2		; A2 = this row's names
	LEA	AmgRtgTmsXY,A5
	MOVEQ	#32-1,D1
.cell:	MOVEQ	#0,D0
	MOVE.B	(A2)+,D0
	MOVEQ	#0,D4
	MOVE.B	(A3,D0.W*8),D4		; the pattern row
	LSR.W	#3,D0
	MOVE.B	(A4,D0.W),D0		; its colours
	LEA	AmgRtgTmsExp,A6
	LEA	(A6,D4.W*8),A6		; the row as 8 bytes of 0 or $FF
	MOVE.L	(A6)+,D2		; pixel = ((row AND (fore EOR back)) EOR back
	AND.L	(A5,D0.W*8),D2
	MOVE.L	4(A5,D0.W*8),D4
	EOR.L	D4,D2
	MOVE.L	D2,(A1)+
	MOVE.L	(A6),D2
	AND.L	(A5,D0.W*8),D2
	EOR.L	D4,D2
	MOVE.L	D2,(A1)+
	DBF	D1,.cell
	RTS

; ---- 3.0: multicolour, line D7: each cell 2x2 blocks of 4x4 pixels, the colours (left in the
; high nibble, right in the low) in the cell's pattern byte (cell row AND 3) x 2, +1 for the
; bottom blocks. A0 = VRAM, A1 = AmgRtgIdx, A6 = VDPRegs. D7 kept.
AmgRtgTmsMC:
	MOVE.W	D7,D2			; (row AND 3) x 2 + (line in the cell) / 4
	LSR.W	#3,D2
	AND.W	#3,D2
	ADD.W	D2,D2
	BTST	#2,D7
	BEQ.S	.top
	ADDQ.W	#1,D2
.top:	MOVEQ	#$07,D0
	AND.B	4(A6),D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	ADD.W	D2,D0
	LEA	(A0,D0.W),A3		; A3 = VRAM + pattern base + the byte in the pattern
	MOVEQ	#0,D0
	MOVE.B	2(A6),D0
	AND.B	#$0F,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.W	D7,D1
	LSR.W	#3,D1
	LSL.W	#5,D1
	ADD.W	D1,D0
	LEA	(A0,D0.W),A2		; A2 = this row's names
	MOVEQ	#32-1,D1
.cell:	MOVEQ	#0,D0
	MOVE.B	(A2)+,D0
	MOVE.B	(A3,D0.W*8),D0		; left colour, right colour
	MOVE.B	D0,D2
	LSR.B	#4,D2
	MOVE.B	D2,(A1)+
	MOVE.B	D2,(A1)+
	MOVE.B	D2,(A1)+
	MOVE.B	D2,(A1)+
	AND.B	#$0F,D0
	MOVE.B	D0,(A1)+
	MOVE.B	D0,(A1)+
	MOVE.B	D0,(A1)+
	MOVE.B	D0,(A1)+
	DBF	D1,.cell
	RTS
	ENDC
	ENDC

	IFD	AUTOCOLDBG
; ---- test builds: "@R CV <on> <bios ok> <row> <BIOS 16 bytes> <PagRead 8> <PagWrite 8> <RAM $6000 32>
; <VDP regs 8> <mode> <nmi> <keys>" at each AutoTest stop (AutoTest.asm). Keeps every register.
	SECTION	AmgColDbgCode,CODE
AmgColDbg:
	MOVEM.L	D0-D3/A0-A3,-(SP)
	LEA	Regs,A3
	MOVE.L	#"@R C",AmgColDbgT
	MOVE.W	#"V ",AmgColDbgT+4
	LEA	AmgColDbgT+6,A1
	MOVE.B	AmgColOn,D0
	BSR	.b
	MOVE.B	AmgColBiosOk,D0
	BSR	.b
	MOVE.B	AmgColRow,D0
	BSR	.b
	LEA	AmgColBios,A2
	MOVEQ	#16-1,D3
.bi:	MOVE.B	(A2)+,D0
	BSR	.h2
	DBF	D3,.bi
	MOVE.B	#" ",(A1)+
	MOVE.L	AmgColFF,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	LEA	PagRead(A3),A2
	MOVEQ	#16-1,D3
.pg:	MOVE.L	(A2)+,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	DBF	D3,.pg
	LEA	IRAM+$2000,A2
	MOVEQ	#32-1,D3
.rm:	MOVE.B	(A2)+,D0
	BSR	.h2
	DBF	D3,.rm
	MOVE.B	#" ",(A1)+
	LEA	VDPRegs,A2
	MOVEQ	#8-1,D3
.vr:	MOVE.B	(A2)+,D0
	BSR	.b
	DBF	D3,.vr
	MOVE.B	AmgColMode,D0
	BSR	.b
	MOVE.B	AmgColNmiLv,D0
	BSR	.b
	MOVE.W	AmgColKeys,D0
	BSR	.w
	MOVE.L	AmgColDbgN,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	MOVE.L	Bufer+13*4(A3),D0	; A5, D0 (SP) as MiraInter193 saved them
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	MOVE.L	Bufer+0*4(A3),D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	MOVE.W	PCReg,D0
	BSR	.w
	IFD	AUTOCOLTR
	LEA	AmgColTr,A2
.tr:	CMP.L	AmgColTrP,A2
	BCC.S	.tre
	MOVE.B	#" ",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	MOVE.B	#":",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	BRA.S	.tr
.tre:	MOVE.L	#AmgColTr,AmgColTrP
	MOVE.B	#" ",(A1)+
	MOVE.B	#"K",(A1)+
	LEA	AmgColKt,A2
.kt:	CMP.L	AmgColKtP,A2
	BCC.S	.kte
	MOVE.B	#" ",(A1)+
	MOVEQ	#3-1,D3
.kt3:	MOVE.L	(A2)+,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#"/",(A1)+
	DBF	D3,.kt3
	BRA.S	.kt
.kte:	MOVE.L	#AmgColKt,AmgColKtP
	MOVE.B	#" ",(A1)+
	MOVE.B	#"T",(A1)+
	LEA	AmgColT2,A2
.t2:	CMP.L	AmgColT2P,A2
	BCC.S	.t2e
	MOVE.B	#" ",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	MOVE.B	#":",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	BRA.S	.t2
.t2e:
	IFD	AUTOCOLRING
	TST.B	AmgColT2W
	BEQ.S	.t2x
	MOVE.B	#"/",(A1)+
	MOVE.L	AmgColT2P,A2
.t2r:	CMP.L	#AmgColT2E,A2
	BCC.S	.t2s
	MOVE.B	#" ",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	MOVE.B	#":",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	BRA.S	.t2r
.t2s:	MOVE.B	#"/",(A1)+
	LEA	AmgColT2+28,A2
.t2q:	CMP.L	AmgColT2P,A2
	BCC.S	.t2x
	MOVE.B	#" ",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	MOVE.B	#":",(A1)+
	MOVE.W	(A2)+,D0
	BSR	.w
	BRA.S	.t2q
.t2x:
	ELSE
	MOVE.L	#AmgColT2E,AmgColT2P
	ENDC
	ENDC
	IFD	AMG_CVMEGA
	MOVE.B	#" ",(A1)+
	MOVE.B	#"M",(A1)+
	MOVE.B	#" ",(A1)+
	MOVE.B	AmgCmgOn,D0
	BSR	.b
	MOVE.B	AmgColBank,D0
	BSR	.b
	MOVE.L	AmgCmgCnt,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	ENDC
	IFD	AMG_CVSGM
	MOVE.B	#" ",(A1)+		; S <24K on> <8K on> <AY used> <switches>
	MOVE.B	#"S",(A1)+
	MOVE.B	#" ",(A1)+
	MOVE.B	AmgSgmHi,D0
	BSR	.b
	MOVE.B	AmgSgmLo,D0
	BSR	.b
	MOVE.B	AmgAyUsed,D0
	BSR	.b
	MOVE.L	AmgSgmCnt,D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	MOVE.L	AmgSgmAcc,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	ENDC
	IFD	AMG_CVMIRROR
	MOVE.B	#" ",(A1)+		; R <hooks in> <bytes of copies 1-7 not as copy 0>
	MOVE.B	#"R",(A1)+
	MOVE.B	#" ",(A1)+
	MOVE.B	AmgMrIs,D0
	BSR	.b
	LEA	IRAM+$2000,A2
	MOVEQ	#0,D0
	MOVE.W	#$1C00-1,D3
.mr:	MOVE.B	$400(A2),D2
	CMP.B	(A2)+,D2
	BEQ.S	.mq
	ADDQ.W	#1,D0
.mq:	DBF	D3,.mr
	BSR	.w
	IFD	AUTOCOLMIR
	MOVE.L	AmgMrCntP,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	MOVE.L	AmgMrCntW,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	MOVE.L	AmgMrCntL,D0
	SWAP	D0
	BSR	.w
	SWAP	D0
	BSR	.w
	MOVE.B	#" ",(A1)+
	LEA	IRAM+$2400,A2		; test: the first 12 bytes not as copy 0: offset:byte/copy 0's
	MOVEQ	#12-1,D1
	MOVE.W	#$1C00-1,D3
.m2:	MOVE.B	(A2)+,D2
	MOVE.L	A2,D0
	SUB.L	#IRAM+$2400+1,D0
	AND.W	#$03FF,D0
	LEA	IRAM+$2000,A0
	CMP.B	(A0,D0.W),D2
	BEQ.S	.m3
	MOVE.L	A2,D0
	SUB.L	#IRAM+$2000+1,D0
	BSR	.w
	MOVE.B	#":",(A1)+
	MOVE.B	-1(A2),D0
	BSR	.h2
	MOVE.B	#"/",(A1)+
	MOVE.L	A2,D0
	SUB.L	#IRAM+$2400+1,D0
	AND.W	#$03FF,D0
	MOVE.B	(A0,D0.W),D0
	BSR	.b
	SUBQ.W	#1,D1
	BMI.S	.m4
.m3:	DBF	D3,.m2
.m4:
	ENDC
	ENDC
	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AmgColDbgT,A0
	JSR	AutoPuts
	MOVEM.L	(SP)+,D0-D3/A0-A3
	RTS
.b:	BSR.S	.h2
	MOVE.B	#" ",(A1)+
	RTS
.w:	MOVE.W	D0,-(SP)
	LSR.W	#8,D0
	BSR.S	.h2
	MOVE.W	(SP)+,D0
.h2:	MOVE.W	D0,D2
	LSR.B	#4,D2
	BSR.S	.nb
	MOVE.W	D0,D2
.nb:	AND.W	#$F,D2
	MOVE.B	.dg(PC,D2.W),(A1)+
	RTS
.dg:	DC.B	"0123456789ABCDEF"
	SECTION	AmgColDbgBss,BSS
AmgColDbgT:	DS.B	32768
	IFD	AUTOCOLTR
AmgColTr:	DS.L	128
AmgColTrE:
AmgColKt:	DS.L	3*24
AmgColKtE:
AmgColShd:	DS.L	256
AmgColT2:	DS.L	512
AmgColT2E:
	SECTION	AmgColDbgData,DATA
AmgColTrP:	DC.L	AmgColTr
AmgColKtP:	DC.L	AmgColKt
AmgColT2P:	DC.L	AmgColT2E
AmgColT2W:	DC.B	0
	EVEN
AmgColDC:	DC.L	0,0
	ENDC
AmgColDbgN:	DS.L	1
	ENDC

	SECTION	AmgColData,DATA
AmgColSysL:	DC.L	EmuTypeLab0,EmuTypeLab1,AmgColLab,0
AmgColLab:	DC.B	"ColecoVision",0
AmgColErr:	DC.B	" ColecoVision BIOS not found! ",0
	EVEN
AMGC_PATHMAX	=256
AmgColPath:	DC.B	"PROGDIR:coleco.rom",0
	DS.B	AMGC_PATHMAX-19
	EVEN
AmgColWhP:	DC.L	AmgPsgWhite	; Paula's noise samples now (AmgPsgPlay): Sega's or TI's
AmgColPuP:	DC.L	AmgPsgPulse
AmgColPuL:	DC.W	16/2		; its words
AmgVdp5N:	DC.B	0		; TMS status bits 4-0: the fifth sprite's number (AmgColSt5)
	IFD	AMG_TMSG1
AmgTmsMode:	DC.B	0		; 3 Graphic I, 4 multicolour (AmgTmsG1M)
AmgTmsPR:	DS.B	8		; a Graphic I / multicolour cell's pattern rows
AmgTmsCR:	DS.B	8		; and its colour bytes
	ENDC
	EVEN
AmgColKeys:	DC.W	0		; keypad 1's keys held, bit n = key n
AmgColKeys2:	DC.W	0		; keypad 2's keys held (the numeric pad with ColecoNumpad = 2)
AmgColPadB1:	DC.W	0		; keypad 1's keys held on pad 1's buttons
AmgColPadB2:	DC.W	0		; keypad 2's keys held on pad 2's buttons
AmgColKp1:	DC.B	$0F		; keypad codes now
AmgColKp2:	DC.B	$0F
AmgColOn:	DC.B	0		; this play is a ColecoVision (Power ON)
AmgColRow:	DC.B	0		; prefs $16 before the play
AmgColMode:	DC.B	0		; 0 keypad mode, $FF joystick mode
AmgColNmiLv:	DC.B	0		; /NMI held low (frame flag AND register 1 bit 5)
AmgColBiosOk:	DC.B	0
AmgColNp2:	DC.B	0		; ColecoNumpad = 2: the numeric pad is keypad 2
AmgColPadK:	DC.B	1,2,10,11	; ColecoPadKeys: green, yellow, Play, forward shoulder (-1: usual job)
AmgColTTSet:	DC.B	0		; the BIOS ToolType gave the path
AmgColCfgDn:	DC.B	0		; the config looked at
	IFD	AMG_CVDIRTY
AmgCvFull:	DC.B	0		; the drawing in hand is a whole one
AmgCvAnyPC:	DC.B	0		; a pattern or colour block was written since the last drawing
	ENDC
	EVEN
AmgColD0:	DC.L	0

	SECTION	AmgColBss,BSS
AMGC_CFGSZ	=16384		; the config read, at most (less one)
AmgColCfgT:	DS.B	AMGC_CFGSZ
AmgColCfgP:	DS.B	AMGC_PATHMAX
AmgColBios:	DS.B	$2000
AmgColFF:	DS.B	$2000		; $FF: nothing there
	IFD	AMG_CVDIRTY
AmgCvVdr:	DS.B	$4000		; VRAM as the background was last drawn from (AmgCvSync)
	ENDC

	SECTION	AmgColChip,DATA_C
; periodic noise, TI: one step high in fifteen, centred (Sega's: one in sixteen, AmgPsgPulse);
; two periods, Paula plays words
AmgColPulse:	DC.B	127,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9
		DC.B	127,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9,-9
	SECTION	AmgColWhiteBuf,BSS_C
AmgColWhite:	DS.B	AMG_PSGWHITE

	SECTION	AmgColPal,DATA
; the TMS9918's colours as Mesen 2 shows them (its 15-bit values: 000000 000000 21CE42 5ADE7B
; 5252EF 7B73FF D6524A 42EFF7 FF5252 FF7B7B D6C652 E7CE84 21B539 CE5ABD CECECE FFFFFF; the
; standard TMS9918A palette in 5 bits a gun). AGA: 4 bits a gun, rounded; RTG: as they are.
AmgColRGB:	DC.W	$000,$000,$2C4,$5D7,$55E,$77F,$D54,$4EF
		DC.W	$F55,$F77,$DC5,$EC8,$2B3,$C5B,$CCC,$FFF
AmgColRGB24:	DC.B	$00,$00,$00, $00,$00,$00, $21,$CE,$42, $5A,$DE,$7B
		DC.B	$52,$52,$EF, $7B,$73,$FF, $D6,$52,$4A, $42,$EF,$F7
		DC.B	$FF,$52,$52, $FF,$7B,$7B, $D6,$C6,$52, $E7,$CE,$84
		DC.B	$21,$B5,$39, $CE,$5A,$BD, $CE,$CE,$CE, $FF,$FF,$FF
	EVEN

	IFD	AMG_CVMIRROR
	SECTION	AmgMrCode,CODE
	IFD	AMG_CVMRFOLD		; the folded hooks, each part on its own (test builds can pick)
AMG_CVMRFOLD_S	SET	1
AMG_CVMRFOLD_M	SET	1
AMG_CVMRFOLD_X	SET	1
AMG_CVMRFOLD_P	SET	1
AMG_CVMRFOLD_C	SET	1
AMG_CVMRFOLD_N	SET	1
	ENDC
; ---- the RAM's mirrors (3.0, AMG_CVMIRROR; the owner's call, 16 Dec 2026). The console's RAM is 1K,
; seen 8 times over $6000-$7FFF: a byte written through one mirror is there through all 8. Juan's
; core reads and writes the 8K at IRAM+$2000 straight through its pages, so here every write to
; $6000-$7FFF also goes to the 7 other copies of its 1K cell. The 8 copies stay the same, so every
; read (an operand, a POP, code running in RAM) sees the 1K RAM with no change to Juan's reads.
; Sydney Hunter - Sacred Tribe writes $7400/$7401 and reads them back through $7000/$7001;
; Spelunker's RAM test finds 1K and shows its "8K of RAM" screen, as on the console without the
; Super Game Module (3.1).
; How: for a ColecoVision only, AmgMrSwap (Power ON) puts hooks in Juan's opcode tables (Instr and
; the CB, DD, ED, FD, DD CB, FD CB tables) in place of every handler that writes memory. A hook
; works out the byte(s) the handler is about to write and where, writes them to the 8 copies
; (AmgMrW), then jumps to Juan's handler, which writes its copy again and does the rest (flags,
; cycles, the next opcode). A read-modify-write (INC/DEC (HL), the CB rotates, SET/RES, RLD/RRD,
; EX (SP),HL) works the new byte out and leaves the addressed copy alone (AmgMrWR), so Juan's
; handler still reads the old one. LDIR/LDDR and INI/IND/INIR/INDR are done here whole (each byte
; can change what the next one reads). The NMI's push: AmgColNmi. A Sega cartridge gets Juan's
; tables back (AmgMrSwap at its Power ON): no cost for it.
; AMG_CVMRFOLD (3.0, the mirror's cost): the plain stores (LD (rr),r, LD (nn),A / rr, LD (IX+d),r
; / n, LD (HL),n, PUSH rr, CALL / CALL cc) finish Juan's handler in the hook when the write is in
; the RAM: the 8 copies, then what the handler does after its store (A5, SP and A6, the PC and
; its page for a CALL), Juan's cycles, Otra. Anything else (outside $6000-$7FFF, a word across
; two 1K cells or into $6000 from $5FFF, an operand or SP across a page or a 256-byte boundary)
; takes the path above, unchanged. D2 is written only by byte: Juan keeps D2.W = $01xx (the
; tables' index for Otra's JMP ([A3,D2.W*8])). The parts can be picked in test builds
; (AMG_CVMRFOLD_S / M / X / P / C / N).

; AmgMrW: D1.W = a Z80 address, D2.B = the byte written there: in $6000-$7FFF, all 8 copies of its
; cell get it. AmgMrW8: the same with D1.W known to be in $6000-$7FFF. Uses D1 (low word), A4.
; JSR from a hook (A7's Restas slot, no deeper).
	CNOP	0,4
AmgMrW:
	CMP.W	#$6000,D1
	BCS.S	AmgMrX
	CMP.W	#$8000,D1
	BCC.S	AmgMrX
AmgMrW8:
	IFD	AUTOCOLMIR
	ADDQ.L	#1,AmgMrCntW		; test: RAM writes seen
	ENDC
	AND.W	#$03FF,D1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.B	D2,(A4)
	IFND	AMG_CVMRX1		; (test builds: one copy only, what the 7 others cost)
	MOVE.B	D2,$0400(A4)
	MOVE.B	D2,$0800(A4)
	MOVE.B	D2,$0C00(A4)
	MOVE.B	D2,$1000(A4)
	MOVE.B	D2,$1400(A4)
	MOVE.B	D2,$1800(A4)
	MOVE.B	D2,$1C00(A4)
	ENDC
AmgMrX:	RTS

; AmgMrWo: as AmgMrW, and anywhere else the byte goes through Juan's write pages (as his handlers
; write it). For the hooks that do the whole instruction.
AmgMrWo:
	CMP.W	#$6000,D1
	BCS.S	.o
	CMP.W	#$8000,D1
	BCS.S	AmgMrW8
.o:	CogePagE D1,A4
	MOVE.B	D2,(A4)
	RTS

; AmgMrWR: as AmgMrW, but the addressed copy keeps its byte (a read-modify-write: Juan's handler
; reads it next, then writes the new byte there itself).
AmgMrWR:
	CMP.W	#$6000,D1
	BCS.S	.x
	CMP.W	#$8000,D1
	BCC.S	.x
	LEA	IRAM+$2000-$6000,A4
	ADD.L	D1,A4			; (D1's upper word is 0)
	MOVE.L	A4,AmgMrPtr
	MOVE.B	(A4),AmgMrOld
	AND.W	#$03FF,D1		; (no BSR to AmgMrW8: A7's slot holds one return address)
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.B	D2,(A4)
	IFND	AMG_CVMRX1		; (test builds: one copy only, what the 7 others cost)
	MOVE.B	D2,$0400(A4)
	MOVE.B	D2,$0800(A4)
	MOVE.B	D2,$0C00(A4)
	MOVE.B	D2,$1000(A4)
	MOVE.B	D2,$1400(A4)
	MOVE.B	D2,$1800(A4)
	MOVE.B	D2,$1C00(A4)
	ENDC
	MOVE.L	AmgMrPtr,A4
	MOVE.B	AmgMrOld,(A4)
.x:	RTS

; AmgMrN2: D1.W = the word (nn) at the PC (A5), low byte first, through the pages (it crosses the
; page's end, as Juan's CheckW sees it). Uses A4.
AmgMrN2:
	MOVE.L	A5,A4
	SUB.W	(A7),A4
	MOVE.W	A4,AmgMrPc
	MOVEQ	#0,D1
	MOVE.W	A4,D1
	CogePag	D1,A4
	MOVE.B	(A4),AmgMrNn+1
	MOVEQ	#0,D1
	MOVE.W	AmgMrPc,D1
	ADDQ.W	#1,D1
	CogePag	D1,A4
	MOVE.B	(A4),AmgMrNn
	MOVE.W	AmgMrNn,D1
	RTS

; AmgMrB: D2.B = the byte \1 on from the PC (A5); through the pages if it is past the page's end.
; Uses D1, A4.
AmgMrB	MACRO
	LEA	\1+1(A5),A4
	CMP.L	Desbor+4(A7),A4
	BHI.S	.s\@
	MOVE.B	\1(A5),D2
	BRA.S	.d\@
.s\@:	MOVE.W	A5,D1
	SUB.W	(A7),D1
	ADD.W	#\1,D1
	CogePag	D1,A4
	MOVE.B	(A4),D2
.d\@:
	ENDM

; AmgMrN: D1.W = the word (nn) at the PC (A5). Uses A4.
AmgMrN	MACRO
	LEA	2(A5),A4
	CMP.L	Desbor+4(A7),A4
	BHI.S	.s\@
	MOVE.B	1(A5),D1
	LSL.W	#8,D1
	MOVE.B	(A5),D1
	BRA.S	.d\@
.s\@:	JSR	AmgMrN2
.d\@:
	ENDM

; LD (rr),r: \1 Juan's handler, \2 the address (D4 HL, D5 BC, D6 DE), \3 the register, \4 L its
; low byte, H its high byte
AmgMrS	MACRO
	CNOP	0,4
AmgMr_\1:
	IFC	"\4","H"
	MOVE.W	\3,D1
	LSR.W	#8,D1
	MOVE.B	D1,D2
	ELSE
	MOVE.B	\3,D2
	ENDC
	MOVE.W	\2,D1		; AmgMrW in line
	CMP.W	#$6000,D1
	BCS.S	AmgMrJ\@
	CMP.W	#$8000,D1
	BCC.S	AmgMrJ\@
	AND.W	#$03FF,D1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.B	D2,(A4)
	IFND	AMG_CVMRX1		; (test builds: one copy only, what the 7 others cost)
	MOVE.B	D2,$0400(A4)
	MOVE.B	D2,$0800(A4)
	MOVE.B	D2,$0C00(A4)
	MOVE.B	D2,$1000(A4)
	MOVE.B	D2,$1400(A4)
	MOVE.B	D2,$1800(A4)
	MOVE.B	D2,$1C00(A4)
	ENDC
	IFD	AMG_CVMRFOLD_S
	Otra	7			; Juan's handler's end (MLDRR 10/11): in the RAM it is all done
	ENDC
AmgMrJ\@:	JMP	\1
	ENDM

; LD (nn),A (\3 B) and LD (nn),rr (\3 W, \2 the register: low byte at nn)
AmgMrM	MACRO
	CNOP	0,4
AmgMr_\1:
	IFD	AMG_CVMRFOLD_M
	LEA	2(A5),A4
	CMP.L	Desbor+4(A7),A4
	BHI.S	AmgMrO\@			; nn across the page's end: as below, then Juan's handler
	MOVE.B	1(A5),D1
	LSL.W	#8,D1
	MOVE.B	(A5),D1
	IFC	"\3","W"
	CMP.W	#$5FFF,D1
	BCS.S	AmgMrJ\@
	BEQ.S	AmgMrO\@			; $5FFF: its high byte goes to $6000 (as below)
	CMP.W	#$7FFF,D1
	BCC.S	AmgMrO\@
	AND.W	#$03FF,D1
	CMP.W	#$03FF,D1
	BEQ.S	AmgMrO\@			; across two cells: byte by byte (as below: nn read again)
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.W	\2,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	MOVE.W	D1,$0400(A4)
	MOVE.W	D1,$0800(A4)
	MOVE.W	D1,$0C00(A4)
	MOVE.W	D1,$1000(A4)
	MOVE.W	D1,$1400(A4)
	MOVE.W	D1,$1800(A4)
	MOVE.W	D1,$1C00(A4)
	ELSE
	CMP.W	#$6000,D1
	BCS.S	AmgMrJ\@
	CMP.W	#$8000,D1
	BCC.S	AmgMrJ\@
	MOVE.B	\2,D2
	AND.W	#$03FF,D1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.B	D2,(A4)
	IFND	AMG_CVMRX1		; (test builds: one copy only, what the 7 others cost)
	MOVE.B	D2,$0400(A4)
	MOVE.B	D2,$0800(A4)
	MOVE.B	D2,$0C00(A4)
	MOVE.B	D2,$1000(A4)
	MOVE.B	D2,$1400(A4)
	MOVE.B	D2,$1800(A4)
	MOVE.B	D2,$1C00(A4)
	ENDC
	ENDC
	ADDQ.L	#2,A5
	Otra	\4			; Juan's handler's end: in the RAM it is all done
AmgMrJ\@:	JMP	\1
AmgMrO\@:
	ENDC
	AmgMrN
	IFC	"\3","W"
	MOVE.W	\2,AmgMrV
	MOVE.W	D1,AmgMrA
	MOVE.B	AmgMrV+1,D2
	JSR	AmgMrW
	MOVE.W	AmgMrA,D1
	ADDQ.W	#1,D1
	MOVE.B	AmgMrV,D2
	JSR	AmgMrW
	ELSE
	MOVE.B	\2,D2
	JSR	AmgMrW
	ENDC
	JMP	\1
	ENDM

; LD (IX+d),r / LD (IY+d),r, d at the PC: \2 A0 / A1, \3 the register, \4 L / H as AmgMrS; N:
; LD (IX+d),n (n after d)
AmgMrX	MACRO
	CNOP	0,4
AmgMr_\1:
	IFD	AMG_CVMRFOLD_X
	IFC	"\4","N"
	LEA	2(A5),A4
	ELSE
	LEA	1(A5),A4
	ENDC
	CMP.L	Desbor+4(A7),A4
	BHI.S	AmgMrO\@			; past the page's end: as below, then Juan's handler
	MOVE.B	(A5),D1
	EXT.W	D1
	ADD.W	\2,D1
	CMP.W	#$6000,D1
	BCS.S	AmgMrJ\@
	CMP.W	#$8000,D1
	BCC.S	AmgMrJ\@
	IFC	"\4","N"
	MOVE.B	1(A5),D2
	ENDC
	IFC	"\4","L"
	MOVE.B	\3,D2
	ENDC
	AND.W	#$03FF,D1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	IFC	"\4","H"
	MOVE.W	\3,D1			; (D2.B only: Juan keeps D2.W = $01xx, Otra's dispatch)
	LSR.W	#8,D1
	MOVE.B	D1,D2
	ENDC
	MOVE.B	D2,(A4)
	IFND	AMG_CVMRX1		; (test builds: one copy only, what the 7 others cost)
	MOVE.B	D2,$0400(A4)
	MOVE.B	D2,$0800(A4)
	MOVE.B	D2,$0C00(A4)
	MOVE.B	D2,$1000(A4)
	MOVE.B	D2,$1400(A4)
	MOVE.B	D2,$1800(A4)
	MOVE.B	D2,$1C00(A4)
	ENDC
	IFC	"\4","N"
	ADDQ.L	#2,A5
	ELSE
	ADDQ.L	#1,A5
	ENDC
	Otra	19			; Juan's handler's end (MLDRR 12/13/12N)
AmgMrJ\@:	JMP	\1
AmgMrO\@:
	ENDC
	IFC	"\4","N"
	AmgMrB	1
	MOVE.B	D2,AmgMrF
	ENDC
	AmgMrB	0
	MOVE.B	D2,D1
	EXT.W	D1
	ADD.W	\2,D1
	IFC	"\4","N"
	MOVE.B	AmgMrF,D2
	ENDC
	IFC	"\4","H"
	MOVE.W	\3,AmgMrV
	MOVE.B	AmgMrV,D2
	ENDC
	IFC	"\4","L"
	MOVE.B	\3,D2
	ENDC
	JSR	AmgMrW
	JMP	\1
	ENDM

; a push's two bytes (the word in AmgMrV): the high one to SP-1, the low one to SP-2. Both in
; one 1K cell of the RAM (nearly always): one word, low byte first, into each copy (the 68030
; takes a word at an odd address). Otherwise byte by byte.
AmgMrPush	MACRO
	IFD	AUTOCOLMIR
	ADDQ.L	#1,AmgMrCntP		; test: pushes seen
	ENDC
	MOVE.W	D0,D1
	SUBQ.W	#2,D1
	CMP.W	#$6000,D1
	BCS.S	.s\@
	CMP.W	#$7FFF,D1
	BCC.S	.s\@
	AND.W	#$03FF,D1
	CMP.W	#$03FF,D1
	BEQ.S	.s\@			; across two cells
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.W	AmgMrV,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	IFND	AMG_CVMRX1		; (test builds: one copy only, what the 7 others cost)
	MOVE.W	D1,$0400(A4)
	MOVE.W	D1,$0800(A4)
	MOVE.W	D1,$0C00(A4)
	MOVE.W	D1,$1000(A4)
	MOVE.W	D1,$1400(A4)
	MOVE.W	D1,$1800(A4)
	MOVE.W	D1,$1C00(A4)
	ENDC
	BRA.S	.d\@
.s\@:	MOVE.W	D0,D1
	SUBQ.W	#1,D1
	MOVE.B	AmgMrV,D2
	JSR	AmgMrW
	MOVE.W	D0,D1
	SUBQ.W	#2,D1
	MOVE.B	AmgMrV+1,D2
	JSR	AmgMrW
.d\@:
	ENDM

; PUSH rr (\2)
AmgMrPU	MACRO
	CNOP	0,4
AmgMr_\1:
	IFD	AMG_CVMRFOLD_P
	CMP.B	#2,D0
	BCS.S	AmgMrO\@			; SP's low byte below 2: Juan's slow path (as below)
	MOVE.W	D0,D1
	SUBQ.W	#2,D1
	CMP.W	#$6000,D1
	BCS.S	AmgMrO\@
	CMP.W	#$7FFF,D1
	BCC.S	AmgMrO\@
	AND.W	#$03FF,D1
	CMP.W	#$03FF,D1
	BEQ.S	AmgMrO\@			; across two cells: as below
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.W	\2,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	MOVE.W	D1,$0400(A4)
	MOVE.W	D1,$0800(A4)
	MOVE.W	D1,$0C00(A4)
	MOVE.W	D1,$1000(A4)
	MOVE.W	D1,$1400(A4)
	MOVE.W	D1,$1800(A4)
	MOVE.W	D1,$1C00(A4)
	SUBQ.B	#2,D0			; Juan's MPUSH: SP, and A6 on its copy
	SUBQ.L	#2,A6
	Otra	\3
AmgMrO\@:
	ENDC
	MOVE.W	\2,AmgMrV
	AmgMrPush
	JMP	\1
	ENDM

; CALL nn, CALL cc,nn (\2: the 68k condition Juan's MCALLC tests, AL: always): the return address
AmgMrCA	MACRO
	CNOP	0,4
AmgMr_\1:
	IFNC	"\2","AL"
	MOVE.W	D3,CCR
	B\2.S	.t\@
	JMP	\1
.t\@:
	ENDC
	IFD	AMG_CVMRFOLD_C
	LEA	2(A5),A4
	CMP.L	Desbor+4(A7),A4
	BHI.S	AmgMrO\@		; nn across the page's end: as below, then Juan's handler
	CMP.B	#2,D0
	BCS.S	AmgMrO\@		; SP's low byte below 2: Juan's slow path
	MOVE.W	D0,D1
	SUBQ.W	#2,D1
	CMP.W	#$6000,D1
	BCS.S	AmgMrO\@
	CMP.W	#$7FFF,D1
	BCC.S	AmgMrO\@
	AND.W	#$03FF,D1
	CMP.W	#$03FF,D1
	BEQ.S	AmgMrO\@		; across two cells: as below
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.W	A5,D1			; the return address (D2 stays: Juan keeps D2.W = $01xx,
	ADDQ.W	#2,D1			; Otra's dispatch)
	SUB.W	(A7),D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	MOVE.W	D1,$0400(A4)
	MOVE.W	D1,$0800(A4)
	MOVE.W	D1,$0C00(A4)
	MOVE.W	D1,$1000(A4)
	MOVE.W	D1,$1400(A4)
	MOVE.W	D1,$1800(A4)
	MOVE.W	D1,$1C00(A4)
	SUBQ.B	#2,D0			; Juan's MCALL: SP, A6 on its copy, then the PC
	SUBQ.L	#2,A6
	MOVEQ	#0,D1
	MOVE.B	1(A5),D1
	LSL.W	#8,D1
	MOVE.B	(A5),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	17
AmgMrO\@:
	ENDC
	MOVE.W	A5,D1
	ADDQ.W	#2,D1
	SUB.W	(A7),D1
	MOVE.W	D1,AmgMrV
	AmgMrPush
	JMP	\1
	ENDM

; RST n: the return address
AmgMrRS	MACRO
	CNOP	0,4
AmgMr_\1:
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	MOVE.W	D1,AmgMrV
	AmgMrPush
	JMP	\1
	ENDM

; EX (SP),rr (\2): rr's low byte to SP, its high byte to SP+1 (Juan's handler reads the old ones)
AmgMrEX	MACRO
	CNOP	0,4
AmgMr_\1:
	MOVE.W	\2,AmgMrV
	MOVE.W	D0,D1
	MOVE.B	AmgMrV+1,D2
	JSR	AmgMrWR
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	MOVE.B	AmgMrV,D2
	JSR	AmgMrWR
	JMP	\1
	ENDM

; read-modify-writes: \2 where (HL; XD / YD: IX / IY + d at the PC; XC / YC: IX / IY + D1, as
; Juan's DD CB / FD CB handlers get it, D1 kept for them), \3 what (INC DEC RLC RRC RL RR SLA SRA
; SLL SRL SET RES RLD RRD), \4 the bit (SET, RES)
AmgMrRM	MACRO
	CNOP	0,4
AmgMr_\1:
	IFC	"\2","HL"
	MOVE.W	D4,D1
	ENDC
	IFC	"\2","XD"
	AmgMrB	0
	MOVE.B	D2,D1
	EXT.W	D1
	ADD.W	A0,D1
	ENDC
	IFC	"\2","YD"
	AmgMrB	0
	MOVE.B	D2,D1
	EXT.W	D1
	ADD.W	A1,D1
	ENDC
	IFC	"\2","XC"
	MOVE.W	D1,AmgMrD
	ADD.W	A0,D1
	ENDC
	IFC	"\2","YC"
	MOVE.W	D1,AmgMrD
	ADD.W	A1,D1
	ENDC
	CMP.W	#$6000,D1
	BCS	AmgMrJ\@
	CMP.W	#$8000,D1
	BCC	AmgMrJ\@
	LEA	IRAM+$2000-$6000,A4
	MOVE.B	(A4,D1.L),D2
	IFC	"\3","INC"
	ADDQ.B	#1,D2
	ENDC
	IFC	"\3","DEC"
	SUBQ.B	#1,D2
	ENDC
	IFC	"\3","RLC"
	ROL.B	#1,D2
	ENDC
	IFC	"\3","RRC"
	ROR.B	#1,D2
	ENDC
	IFC	"\3","RL"
	MOVE.B	D3,AmgMrF		; X = the Z80's C (D3 bit 0), as Juan's MROT
	LSR.B	#1,D3
	ROXL.B	#1,D2
	MOVE.B	AmgMrF,D3
	ENDC
	IFC	"\3","RR"
	MOVE.B	D3,AmgMrF
	LSR.B	#1,D3
	ROXR.B	#1,D2
	MOVE.B	AmgMrF,D3
	ENDC
	IFC	"\3","SLA"
	ASL.B	#1,D2
	ENDC
	IFC	"\3","SRA"
	ASR.B	#1,D2
	ENDC
	IFC	"\3","SLL"
	OR.B	#$10,CCR
	ROXL.B	#1,D2
	ENDC
	IFC	"\3","SRL"
	LSR.B	#1,D2
	ENDC
	IFC	"\3","SET"
	BSET	#\4,D2
	ENDC
	IFC	"\3","RES"
	BCLR	#\4,D2
	ENDC
	IFC	"\3","RLD"
	LSL.B	#4,D2			; (HL) << 4, A's low nibble below
	MOVE.B	D7,AmgMrF
	AND.B	#$0F,AmgMrF
	OR.B	AmgMrF,D2
	ENDC
	IFC	"\3","RRD"
	LSR.B	#4,D2			; A's low nibble above (HL) >> 4
	ROL.B	#4,D7
	MOVE.B	D7,AmgMrF
	ROR.B	#4,D7
	AND.B	#$F0,AmgMrF
	OR.B	AmgMrF,D2
	ENDC
	JSR	AmgMrWR
AmgMrJ\@:
	IFC	"\2","XC"
	MOVE.W	AmgMrD,D1
	ENDC
	IFC	"\2","YC"
	MOVE.W	AmgMrD,D1
	ENDC
	JMP	\1
	ENDM

; LDI / LDD: (HL) to (DE)
AmgMrLI	MACRO
	CNOP	0,4
AmgMr_\1:
	MOVE.W	D4,D1
	CogePag	D1,A4
	MOVE.B	(A4),D2
	MOVE.W	D6,D1
	JSR	AmgMrW
	JMP	\1
	ENDM

; LDIR / LDDR, here whole: chunk by chunk (each inside one source page and one destination page,
; or one 1K cell of the RAM), Juan's byte loop for each. The RAM's side always goes through
; copy 0 (IRAM+$2000 + address AND $3FF), so a copy within the RAM sees what the console's 1K
; sees (overlaps included), and each chunk written to the RAM goes on to the other 7 copies
; straight after. Cycles, flags and registers as Juan's: BC 0, HL and DE moved on, V off.
; Uses D1, A4; D2/A0/A1 kept in AmgMrSv.
AmgMrLR	MACRO				; \1 LDIR / LDDR, \2 0 up, 1 down
	CNOP	0,4
AmgMr_\1:
	IFD	AMG_ZTIME
	AmgZtLd				; this line's rounds (AmgZtime.asm)
	MOVEM.L	D2/A0-A1,AmgMrSv
	MOVEQ	#0,D2
	MOVE.W	D5,D2
	ELSE
	MOVE.W	D5,D1
	AND.W	#$0FFF,D1
	SUB.W	D1,(A3)
	MOVEM.L	D2/A0-A1,AmgMrSv
	MOVEQ	#0,D2
	MOVE.W	D5,D2
	SUBQ.W	#1,D2
	ENDC
	ADDQ.L	#1,D2			; n: 1-65536 (BC 0 = 65536)
	MOVE.L	D2,AmgMrLn
.c\1:	MOVEQ	#0,D1			; the source
	MOVE.W	D4,D1
	MOVE.W	D1,D2
	AND.W	#$E000,D2
	CMP.W	#$6000,D2
	BNE.S	.sp\1
	AND.W	#$03FF,D1
	LEA	IRAM+$2000,A0
	ADD.W	D1,A0
	IFEQ	\2
	MOVE.L	#$400,D2
	SUB.L	D1,D2
	ELSE
	MOVE.L	D1,D2
	ADDQ.L	#1,D2
	ENDC
	BRA.S	.sd\1
.sp\1:	MOVE.L	D1,A0
	MOVE.L	D1,D2
	CogePag2 D1,A0
	AND.L	#$1FFF,D2
	IFEQ	\2
	SUB.L	#$2000,D2
	NEG.L	D2
	ELSE
	ADDQ.L	#1,D2
	ENDC
.sd\1:	CMP.L	AmgMrLn,D2		; k = min(n, source's, destination's)
	BLS.S	.k1\1
	MOVE.L	AmgMrLn,D2
.k1\1:	MOVEQ	#0,D1			; the destination
	MOVE.W	D6,D1
	MOVE.W	D1,A1
	AND.W	#$E000,D1
	CMP.W	#$6000,D1
	BNE.S	.dp\1
	MOVE.W	A1,D1
	AND.L	#$03FF,D1
	LEA	IRAM+$2000,A1
	ADD.W	D1,A1
	IFEQ	\2
	SUB.L	#$400,D1
	NEG.L	D1
	ELSE
	ADDQ.L	#1,D1
	ENDC
	CMP.L	D1,D2
	BLS.S	.k2\1
	MOVE.L	D1,D2
.k2\1:	MOVE.L	A1,A4			; RAM: copy 0, then the others
	BSR	AmgMrCp\1
	MOVE.L	D2,D1
	SUBQ.W	#1,D1
	IFNE	\2
	SUB.L	D2,A4
	ADDQ.L	#1,A4
	ENDC
.b\1:	MOVE.B	(A4)+,D2		; (D2 free here: the count is in D1)
	MOVE.B	D2,$0400-1(A4)
	MOVE.B	D2,$0800-1(A4)
	MOVE.B	D2,$0C00-1(A4)
	MOVE.B	D2,$1000-1(A4)
	MOVE.B	D2,$1400-1(A4)
	MOVE.B	D2,$1800-1(A4)
	MOVE.B	D2,$1C00-1(A4)
	DBF	D1,.b\1
	MOVE.L	AmgMrLk,D2
	BRA.S	.nx\1
.dp\1:	MOVE.W	A1,D1			; not the RAM: through the write page
	MOVE.L	D1,A1
	CogePagE2 D1,A1
	MOVE.W	D6,D1
	AND.L	#$1FFF,D1
	IFEQ	\2
	SUB.L	#$2000,D1
	NEG.L	D1
	ELSE
	ADDQ.L	#1,D1
	ENDC
	CMP.L	D1,D2
	BLS.S	.k3\1
	MOVE.L	D1,D2
.k3\1:	BSR	AmgMrCp\1
.nx\1:
	IFEQ	\2
	ADD.W	D2,D4
	ADD.W	D2,D6
	ELSE
	SUB.W	D2,D4
	SUB.W	D2,D6
	ENDC
	SUB.L	D2,AmgMrLn
	BNE	.c\1
	MOVEQ	#0,D5
	MOVEQ	#0,D1
	MOVEM.L	AmgMrSv,D2/A0-A1
	IFD	AMG_ZTIME
	MOVE.W	AmgZtBC,D5
	BEQ.S	\@z
	JMP	AmgZtRep		; more to do
\@z:	AND.B	#$FD,D3			; V off
	Otra	16
	ELSE
	AND.B	#$FD,D3			; V off
	Otra	5
	ENDC
; k (D2) bytes from A0 to A1, Juan's loop (A7's slot: this BSR's return). Keeps D2 (also in
; AmgMrLk).
AmgMrCp\1:	MOVE.L	D2,AmgMrLk
	MOVE.L	D2,D1
	SUBQ.L	#1,D1
	IFEQ	\2
AmgMrCl\1:	MOVE.B	(A0)+,(A1)+
	ELSE
	ADDQ.L	#1,A0
	ADDQ.L	#1,A1
AmgMrCl\1:	MOVE.B	-(A0),-(A1)
	ENDC
	DBF	D1,AmgMrCl\1
	MOVEQ	#0,D1
	RTS
	ENDM

; INI / IND, here whole (\2 ADDQ / SUBQ): Juan's code with the write through AmgMrWo
AmgMrIN	MACRO
	CNOP	0,4
AmgMr_\1:
	MOVE.B	D5,D2
	LEA	Ins-$400,A4
	JSR	([A4,D2.W*4])
	MOVE.B	D1,D2
	MOVE.W	D4,D1
	JSR	AmgMrWo
	\2.W	#1,D4
	SUBBZ	2
	Otra	16
	ENDM

; INIR / INDR, here whole (\2 ADDQ / SUBQ): Juan's code with the write through AmgMrWo
AmgMrIR	MACRO
	CNOP	0,4
AmgMr_\1:
	IFND	AMG_ZTIME
	MOVE.W	D5,D1
	LSR.W	#8,D1
	LSL.W	#4,D1
	SUB.W	D1,(A3)
	ENDC
	MOVE.B	D5,D2
.b\@:	LEA	Ins-$400,A4
	JSR	([A4,D2.W*4])
	MOVE.B	D1,D2
	MOVE.W	D4,D1
	JSR	AmgMrWo
	\2.W	#1,D4
	IFD	AMG_ZTIME
	AmgZtIo	.b\@			; (AmgZtime.asm)
	ELSE
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	.f\@
	MOVE.B	D2,D5
	BRA.S	.b\@
.f\@:	MOVE.B	D2,D5
	OR.B	#$04,D3			; Z on
	Otra	5
	ENDC
	ENDM

	AmgMrS	LDHLB,D4,D5,H
	AmgMrS	LDHLC,D4,D5,L
	AmgMrS	LDHLD,D4,D6,H
	AmgMrS	LDHLE,D4,D6,L
	AmgMrS	LDHLH,D4,D4,H
	AmgMrS	LDHLL,D4,D4,L
	AmgMrS	LDHLA,D4,D7,L
	AmgMrS	LDBCA,D5,D7,L
	AmgMrS	LDDEA,D6,D7,L

	CNOP	0,4
AmgMr_LDHLMN:				; LD (HL),n
	IFD	AMG_CVMRFOLD_N
	LEA	1(A5),A4
	CMP.L	Desbor+4(A7),A4
	BHI.S	AmgMrLO			; n past the page's end: as below, then Juan's handler
	MOVE.W	D4,D1
	CMP.W	#$6000,D1
	BCS.S	AmgMrLJ
	CMP.W	#$8000,D1
	BCC.S	AmgMrLJ
	MOVE.B	(A5)+,D2
	AND.W	#$03FF,D1
	LEA	IRAM+$2000,A4
	ADD.W	D1,A4
	MOVE.B	D2,(A4)
	MOVE.B	D2,$0400(A4)
	MOVE.B	D2,$0800(A4)
	MOVE.B	D2,$0C00(A4)
	MOVE.B	D2,$1000(A4)
	MOVE.B	D2,$1400(A4)
	MOVE.B	D2,$1800(A4)
	MOVE.B	D2,$1C00(A4)
	Otra	10			; Juan's LDHLMN's end
AmgMrLJ:	JMP	LDHLMN
AmgMrLO:
	ENDC
	AmgMrB	0
	MOVE.W	D4,D1
	JSR	AmgMrW
	JMP	LDHLMN

	AmgMrM	LDMA,D7,B,13
	AmgMrM	LDMHL,D4,W,16
	AmgMrM	LDMHL2,D4,W,20
	AmgMrM	LDMBC,D5,W,20
	AmgMrM	LDMDE,D6,W,20
	AmgMrM	LDMSP,D0,W,20
	AmgMrM	LDMIX,A0,W,20
	AmgMrM	LDMIY,A1,W,20

	AmgMrX	LDIXB,A0,D5,H
	AmgMrX	LDIXC,A0,D5,L
	AmgMrX	LDIXD,A0,D6,H
	AmgMrX	LDIXE,A0,D6,L
	AmgMrX	LDIXH,A0,D4,H
	AmgMrX	LDIXL,A0,D4,L
	AmgMrX	LDIXA,A0,D7,L
	AmgMrX	LDIXMN,A0,D7,N
	AmgMrX	LDIYB,A1,D5,H
	AmgMrX	LDIYC,A1,D5,L
	AmgMrX	LDIYD,A1,D6,H
	AmgMrX	LDIYE,A1,D6,L
	AmgMrX	LDIYH,A1,D4,H
	AmgMrX	LDIYL,A1,D4,L
	AmgMrX	LDIYA,A1,D7,L
	AmgMrX	LDIYMN,A1,D7,N

	AmgMrPU	PUSHBC,D5,11
	AmgMrPU	PUSHDE,D6,11
	AmgMrPU	PUSHHL,D4,11
	AmgMrPU	PUSHIX,A0,15
	AmgMrPU	PUSHIY,A1,15
	CNOP	0,4
AmgMr_PUSHAF:				; PUSH AF: A, then F as Juan's MPUSH makes it
	MOVE.B	D7,AmgMrV
	MOVE.B	Flags_Push(A3,D3.W*4),AmgMrV+1
	AmgMrPush
	JMP	PUSHAF

	AmgMrCA	CALL,AL
	AmgMrCA	CALLNZ,NE
	AmgMrCA	CALLZ,EQ
	AmgMrCA	CALLNC,CC
	AmgMrCA	CALLC,CS
	AmgMrCA	CALLP,PL
	AmgMrCA	CALLM,MI
	AmgMrCA	CALLPO,VC
	AmgMrCA	CALLPE,VS

	AmgMrRS	RST0
	AmgMrRS	RST8
	AmgMrRS	RST10
	AmgMrRS	RST18
	AmgMrRS	RST20
	AmgMrRS	RST28
	AmgMrRS	RST30
	AmgMrRS	RST38

	AmgMrEX	EXSPHL,D4
	AmgMrEX	EXSPMIX,A0
	AmgMrEX	EXSPMIY,A1

	AmgMrRM	INCHLM,HL,INC
	AmgMrRM	DECHLM,HL,DEC
	AmgMrRM	INCIXM,XD,INC
	AmgMrRM	DECIXM,XD,DEC
	AmgMrRM	INCIYM,YD,INC
	AmgMrRM	DECIYM,YD,DEC
	AmgMrRM	IRLD,HL,RLD
	AmgMrRM	IRRD,HL,RRD

AmgMrRot	MACRO			; \1 the CB rotate's name (Juan's MInsCB2), \2 what
	AmgMrRM	\1HL,HL,\2
	AmgMrRM	\1IX,XC,\2
	AmgMrRM	\1IY,YC,\2
	ENDM
	AmgMrRot RLC,RLC
	AmgMrRot RRC,RRC
	AmgMrRot RL,RL
	AmgMrRot RR,RR
	AmgMrRot SLA,SLA
	AmgMrRot SRA,SRA
	AmgMrRot SRR,SLL
	AmgMrRot SRL,SRL

AmgMrBit	MACRO			; \1 SET / RES, \2 the bit
	AmgMrRM	\1\2HL,HL,\1,\2
	AmgMrRM	\1\2IX,XC,\1,\2
	AmgMrRM	\1\2IY,YC,\1,\2
	ENDM
	AmgMrBit SET,0
	AmgMrBit SET,1
	AmgMrBit SET,2
	AmgMrBit SET,3
	AmgMrBit SET,4
	AmgMrBit SET,5
	AmgMrBit SET,6
	AmgMrBit SET,7
	AmgMrBit RES,0
	AmgMrBit RES,1
	AmgMrBit RES,2
	AmgMrBit RES,3
	AmgMrBit RES,4
	AmgMrBit RES,5
	AmgMrBit RES,6
	AmgMrBit RES,7

	AmgMrLI	LDI
	AmgMrLI	LDD
	AmgMrLR	LDIR,0
	AmgMrLR	LDDR,1
	AmgMrIN	INI,ADDQ
	AmgMrIN	IND,SUBQ
	AmgMrIR	INIR,ADDQ
	AmgMrIR	INDR,SUBQ

; the pairs: Juan's handler, its hook
AmgMrP	MACRO
	DC.L	\1,AmgMr_\1
	ENDM
AmgMrPf	MACRO
	IFD	AMG_CVMRF2
	DC.L	\1,AmgMf_\1		; 3.1: the whole instruction (AmgCvFold.asm)
	ELSE
	DC.L	\1,AmgMr_\1
	ENDC
	ENDM
AmgMrPr	MACRO
	AmgMrP	\1HL
	AmgMrP	\1IX
	AmgMrP	\1IY
	ENDM
	CNOP	0,4
AmgMrList:
	AmgMrP	LDHLB
	AmgMrP	LDHLC
	AmgMrP	LDHLD
	AmgMrP	LDHLE
	AmgMrP	LDHLH
	AmgMrP	LDHLL
	AmgMrP	LDHLA
	AmgMrP	LDBCA
	AmgMrP	LDDEA
	AmgMrP	LDHLMN
	AmgMrP	LDMA
	AmgMrP	LDMHL
	AmgMrP	LDMHL2
	AmgMrP	LDMBC
	AmgMrP	LDMDE
	AmgMrP	LDMSP
	AmgMrP	LDMIX
	AmgMrP	LDMIY
	AmgMrP	LDIXB
	AmgMrP	LDIXC
	AmgMrP	LDIXD
	AmgMrP	LDIXE
	AmgMrP	LDIXH
	AmgMrP	LDIXL
	AmgMrP	LDIXA
	AmgMrP	LDIXMN
	AmgMrP	LDIYB
	AmgMrP	LDIYC
	AmgMrP	LDIYD
	AmgMrP	LDIYE
	AmgMrP	LDIYH
	AmgMrP	LDIYL
	AmgMrP	LDIYA
	AmgMrP	LDIYMN
	AmgMrP	PUSHBC
	AmgMrP	PUSHDE
	AmgMrP	PUSHHL
	AmgMrP	PUSHIX
	AmgMrP	PUSHIY
	AmgMrPf	PUSHAF
	AmgMrP	CALL
	AmgMrP	CALLNZ
	AmgMrP	CALLZ
	AmgMrP	CALLNC
	AmgMrP	CALLC
	AmgMrP	CALLP
	AmgMrP	CALLM
	AmgMrP	CALLPO
	AmgMrP	CALLPE
	AmgMrPf	RST0
	AmgMrPf	RST8
	AmgMrPf	RST10
	AmgMrPf	RST18
	AmgMrPf	RST20
	AmgMrPf	RST28
	AmgMrPf	RST30
	AmgMrPf	RST38
	AmgMrPf	EXSPHL
	AmgMrPf	EXSPMIX
	AmgMrPf	EXSPMIY
	AmgMrP	INCHLM
	AmgMrP	DECHLM
	AmgMrP	INCIXM
	AmgMrP	DECIXM
	AmgMrP	INCIYM
	AmgMrP	DECIYM
	AmgMrP	IRLD
	AmgMrP	IRRD
	AmgMrPr	RLC
	AmgMrPr	RRC
	AmgMrPr	RL
	AmgMrPr	RR
	AmgMrPr	SLA
	AmgMrPr	SRA
	AmgMrPr	SRR
	AmgMrPr	SRL
	AmgMrPr	SET0
	AmgMrPr	SET1
	AmgMrPr	SET2
	AmgMrPr	SET3
	AmgMrPr	SET4
	AmgMrPr	SET5
	AmgMrPr	SET6
	AmgMrPr	SET7
	AmgMrPr	RES0
	AmgMrPr	RES1
	AmgMrPr	RES2
	AmgMrPr	RES3
	AmgMrPr	RES4
	AmgMrPr	RES5
	AmgMrPr	RES6
	AmgMrPr	RES7
	AmgMrP	LDI
	AmgMrP	LDD
	AmgMrP	LDIR
	AmgMrP	LDDR
	AmgMrP	INI
	AmgMrP	IND
	AmgMrP	INIR
	AmgMrP	INDR
	DC.L	0,0
; Juan's tables: the address, longs - 1 (Instr: 256 entries of two longs, both the handler)
AmgMrTabs:
	DC.L	Instr
	DC.W	512-1
	DC.L	InsCB
	DC.W	256-1
	DC.L	InsDD
	DC.W	256-1
	DC.L	InsED
	DC.W	256-1
	DC.L	InsFD
	DC.W	256-1
	DC.L	InsCBIX
	DC.W	256-1
	DC.L	InsCBIY
	DC.W	256-1
	DC.L	0

; AmgMrSwap: D2.W = 0: Juan's handlers to the hooks (a ColecoVision's Power ON and Continue); 4:
; back (a Sega cartridge's, only if they are in: AmgMrIs). The hooks go in every time: Power ON
; puts Juan's LD (HL)/(BC)/(DE)/(nn),A back (AmgColCmInst). AmgStack's list gets them too: when
; SP leaves a ROM page it puts "Juan's" PUSH, CALL, RST and EX (SP) back, which were the stack
; writes the first build (16 Dec) left in one copy only. Keeps every register.
AmgMrSwap:
	MOVEM.L	D0-D4/A0-A2,-(SP)
	TST.W	D2
	SEQ	D0
	BEQ.S	.in			; in: always (Power ON puts some of Juan's back: AmgColCmInst)
	TST.B	AmgMrIs
	BEQ.S	.x			; out, and not in
.in:	MOVE.B	D0,AmgMrIs
	MOVEQ	#4,D4
	SUB.W	D2,D4			; the other field
	IFD	AMG_SPREAD
	LEA	AmgSpOps,A0		; AmgStack's list: SP leaving a ROM page puts its "Juan's" back
.sp:	TST.L	(A0)+
	BEQ.S	.spx
	MOVE.L	(A0),D0
	LEA	AmgMrList,A1
.sq:	TST.L	(A1)
	BEQ.S	.sn
	CMP.L	(A1,D2.W),D0
	BEQ.S	.ss
	ADDQ.L	#8,A1
	BRA.S	.sq
.ss:	MOVE.L	(A1,D4.W),(A0)
.sn:	ADDQ.L	#8,A0
	BRA.S	.sp
.spx:
	ENDC
	LEA	AmgMrTabs,A2
.t:	MOVE.L	(A2)+,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.W	(A2)+,D3
.e:	MOVE.L	(A0),D0
	LEA	AmgMrList,A1
.p:	TST.L	(A1)
	BEQ.S	.n
	CMP.L	(A1,D2.W),D0
	BEQ.S	.s
	ADDQ.L	#8,A1
	BRA.S	.p
.s:	MOVE.L	(A1,D4.W),(A0)
.n:	ADDQ.L	#4,A0
	DBF	D3,.e
	BRA.S	.t
.x:	MOVEM.L	(SP)+,D0-D4/A0-A2
	RTS

AmgMrPtr:	DC.L	0		; AmgMrWR: the addressed copy
AmgMrV:		DC.W	0		; the word written (high byte first)
AmgMrA:		DC.W	0		; its address
AmgMrNn:	DC.W	0
AmgMrPc:	DC.W	0
AmgMrD:		DC.W	0		; a DD CB / FD CB hook: D1 for Juan's handler
AmgMrOld:	DC.B	0
AmgMrF:		DC.B	0
AmgMrIs:	DC.B	0		; -1: the hooks are in
	EVEN
	IFD	AUTOCOLMIR
AmgMrCntP:	DC.L	0
AmgMrCntW:	DC.L	0
AmgMrCntL:	DC.L	0
	ENDC
AmgMrSv:	DS.L	3		; LDIR / LDDR: D2, A0, A1
AmgMrLn:	DC.L	0		; bytes to go
AmgMrLk:	DC.L	0		; this chunk's

; the trampolines from AmgColeco's own code (each the size of what it replaces, so the code
; after it, the Sega path's too, keeps its place; AmgColCode is as it was before the mirror)
; AmgColMapInit, a Sega cartridge: Juan's write handlers back, then MapperInit
AmgMrSega:
	MOVE.L	D2,-(SP)
	MOVEQ	#4,D2
	BSR	AmgMrSwap
	MOVE.L	(SP)+,D2
	JMP	MapperInit
; AmgColMapInit, a ColecoVision (Power ON and Continue): the hooks in, then its CMP (flags out)
AmgMrCv:
	IFD	AMG_CVSGM
	CMP.L	#Bucle,DirContinua	; Power ON: the Super Game Module too (AmgSgm.asm)
	BNE.S	.c
	JSR	AmgSgmPower
.c:
	ENDC
	MOVEQ	#0,D2
	BSR	AmgMrSwap
	CMP.L	#Bucle,DirContinua	; Power ON: the RAM's last long (Juan's mapper copy) cleared
	RTS
; AmgColNmi: the PC pushed to all 8 copies (A7 on a Restas entry: its slot is AmgMrPush's)
AmgMrNmi:
	SUB.W	(A7),A5
	MOVE.W	A5,D2
	TST.B	AmgMrIs
	BEQ.S	.n			; the hooks out (the SGM's 24K is there): plain RAM
	MOVE.W	D2,AmgMrV
	AmgMrPush
	MOVE.W	AmgMrV,D2
.n:
	MOVEQ	#0,D1			; pushed
	JMP	AmgColNmiR
	ENDC

	IFD	AMG_CVSGM
	INCLUDE	"AmgSgm.asm"		; the Super Game Module (last hunks)
	ENDC

	IFD	AMG_CVST5
	INCLUDE	"AmgSt5.asm"		; the fifth-sprite flag line by line (last hunks)
	ENDC

	IFD	AMG_FZNCON
	INCLUDE	"AmgFznCon.asm"	; 3.1: Load State and the console (last hunks)
	ENDC

	IFD	AMG_IDLE
	INCLUDE	"AmgIdle.asm"	; 3.1: a game's waiting loops (last hunks)
	ENDC

	IFD	AMG_AYFAST
	INCLUDE	"AmgAyFast.asm"	; 3.1: the AY's samples in runs (last hunks)
	ENDC

	IFD	AMG_CVFAST
	INCLUDE	"AmgCvFast.asm"	; 3.1: the TMS picture from what changed (last hunks)
	ENDC

	IFD	AMG_CVMRF2
	INCLUDE	"AmgCvFold.asm"	; 3.1: RST and PUSH AF whole in the RAM mirror's hooks (last hunks)
	ENDC

	IFD	AMG_CVSPR
	INCLUDE	"AmgCvSpr.asm"		; 3.1: the TMS sprites with less work (last hunks)
	ENDC
