; AutoTest.asm: test builds only (-DAUTOTEST=1), never in a release.
;
;	AmiMasterGear <ROM path>
;
; Loads the ROM through the menu's own loader, powers on and runs flat out. On the frames in
; AutoStops it sends "@F<frame>" on the serial port and holds the picture until the PC answers
; with a byte, then carries on; after the last one it leaves as Esc does. Loader errors go to
; the serial port as "@ERR <text>". tools/score.py is the PC side.

	SECTION	AutoTestCode,CODE

	IFND	AUTO_SERPER
AUTO_SERPER=30				; 115200 baud (a test build may ask for faster: -DAUTO_SERPER=n)
	ENDC

; A0/D0 = the command line
AutoArgs:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	IFD	AUTOPAL
	CLR.B	DirPrefs+$0F		; test: Screen PAL from the start (the prefs default is NTSC)
	ENDC
	IFD	AUTOHDROFF
	ST	DirPrefs+$12A		; test: Cartridges > Auto-Detect Settings off from the start (2.2)
	ENDC
	IFD	AUTOCYCLE
; Several cartridges on the command line: the first now, the rest by AutoNextRom from the menu
	LEA	AutoCmd,A1
	MOVE.W	#AUTOCMDMAX-2,D1
.cc:	SUBQ.L	#1,D0
	BMI.S	.ce
	MOVE.B	(A0)+,(A1)+
	DBF	D1,.cc
.ce:	CLR.B	(A1)
	MOVE.L	#AutoCmd,AutoCmdPtr
	BSR	AutoNextRom
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
	ENDC
	LEA	FileNom,A1
	MOVE.W	#$100-2,D1
.copy:
	SUBQ.L	#1,D0
	BMI.S	.end
	MOVE.B	(A0)+,D2
	CMP.B	#" ",D2
	BLS.S	.end
	MOVE.B	D2,(A1)+
	DBF	D1,.copy
.end:
	CLR.B	(A1)
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS

; A0 = text. All registers kept.
AutoPuts:
	IFD	AUTOFILE
; AUTOFILE (real A1200, no PC on the serial port): the text into a buffer instead, written to
; PROGDIR:autolog.txt after each play with the OS alive (AutoFSave, from AmgColDone).
	MOVEM.L	D0/A0-A1,-(SP)
	MOVE.L	AutoFP,A1
.fc:	MOVE.B	(A0)+,D0
	BEQ.S	.fd
	CMP.L	#AutoFBufE,A1
	BCC.S	.fc
	MOVE.B	D0,(A1)+
	BRA.S	.fc
.fd:	MOVE.L	A1,AutoFP
	MOVEM.L	(SP)+,D0/A0-A1
	RTS
	ENDC
	MOVEM.L	D0-D1/A0/A6,-(SP)
	LEA	$DFF000,A6
	MOVE.W	#AUTO_SERPER,$032(A6)
.next:
	MOVEQ	#0,D0
	MOVE.B	(A0)+,D0
	BEQ.S	.done
.wait:
	MOVE.W	$018(A6),D1		; SERDATR
	BTST	#13,D1			; transmit buffer empty?
	BEQ.S	.wait
	OR.W	#$0100,D0		; stop bit
	MOVE.W	D0,$030(A6)
	BRA.S	.next
.done:
	MOVEM.L	(SP)+,D0-D1/A0/A6
	RTS

; A0 = the menu's error text
AutoError:
	MOVE.L	A0,-(SP)
	ST	AutoFailed
	LEA	AutoErrText,A0
	BSR	AutoPuts
	MOVE.L	(SP)+,A0
	BSR	AutoPuts
	LEA	AutoNL,A0
	BSR	AutoPuts
	RTS

	IFD	AMG_ERRSHOW
; test (with AUTOHELP; ImpError's hook, AmiMasterGear_Menu.asm): "@ERR <text>" as AutoError, then
; Juan's error window opened with the text as ImpError does, grabbed (90, 91, ...) and closed
; without waiting for Continue. A0 = the text. All registers kept.
AutoErrShow:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.L	A0,ImpErrorText0+$C	; (before AutoError, which leaves A0 on its newline)
	BSR	AutoError
	MOVEM.L	MCeros,D0-D7/A0-A6
	JSR	OpenImpErrorWindow
	MOVE.L	AutoErrN,D0
	ADDQ.L	#1,AutoErrN
	ADD.L	#90,D0
	JSR	AutoGrab
	JSR	CloseImpErrorWindow
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
AutoErrN:	DC.L	0
	ENDC

; After each emulated frame. The caller has saved the registers.
AutoFrame:
	ADDQ.L	#1,AutoFrames
	IFD	AUTOPICSUM
	BSR	AutoPicFrame		; tests: picture, sprites, memory and sound as sums, every frame
	ENDC
	IFD	AUTOA2CHK
	BSR	AutoA2Frame		; test: the VDP pointer (A2) against DirVRAM
	ENDC
	IFD	AUTOVLOG
	BSR	AutoVHook		; test: registers 6 and 8 logged with the line and its cycles left
	ENDC
	MOVE.L	AutoFrames,D0
	IFD	AUTOSPQUIT
	CMP.L	#AUTOSPQUIT,D0		; from this frame on: to the menu at a line end with SP in ROM
	BNE.S	.nosq			; (Main's MiraInter)
	ST	AutoSpArm
.nosq:
	ENDC
	IFD	AUTOCOL
	JSR	AmgColAuto		; 3.0 tests: the ColecoVision's keypad and fire plan (AmgColeco.asm)
	ENDC
	IFD	AUTOPAD
; Pad 1 buttons held over set frames (as tools/mesen_trace.lua's input=), through the keyboard
; state that VDPEmul ANDs into the pad each vblank, and straight into the pad for this frame.
	LEA	AutoPadPlan,A0
	MOVEQ	#-1,D1
.pad:	MOVE.L	(A0)+,D2
	BEQ.S	.padset
	MOVE.L	(A0)+,D3
	MOVE.L	(A0)+,D4
	CMP.L	D2,D0
	BCS.S	.pad
	CMP.L	D3,D0
	BHI.S	.pad
	NOT.B	D4
	AND.B	D4,D1
	BRA.S	.pad
.padset:
	LEA	Regs,A0
	MOVE.B	D1,KeyX(A0)
	AND.B	D1,JoyX(A0)
	IFD	AUTOOASIS
	MOVE.L	D0,D2			; Game Gear Start (Enter, KeyX+2 bit 7) at 4500-4505 and 4600-4605
	SUB.L	#4500,D2
	CMP.L	#6,D2
	BCS.S	.start
	SUB.L	#100,D2
	CMP.L	#6,D2
	BCC.S	.nostart
.start:	BCLR	#7,KeyX+2(A0)
	BRA.S	.startok
.nostart:
	BSET	#7,KeyX+2(A0)		; released again: a press is an edge, as Enter gives
.startok:
	ENDC
	IFD	AUTOSHOWST
	LEA	AutoStartPlan,A1	; showcase plans: GG Start (KeyX+2 bit 7) held over from-to pairs
	BSET	#7,KeyX+2(A0)
.ss:	MOVE.L	(A1)+,D2
	BEQ.S	.se
	MOVE.L	(A1)+,D3
	CMP.L	D2,D0
	BCS.S	.ss
	CMP.L	D3,D0
	BHI.S	.ss
	BCLR	#7,KeyX+2(A0)
.se:
	ENDC
	IFD	AUTOTMS
	MOVE.L	D0,D2			; Game Gear Start at 1000-1005 and 1240-1245
	SUB.L	#1000,D2
	CMP.L	#6,D2
	BCS.S	.tstart
	SUB.L	#240,D2
	CMP.L	#6,D2
	BCC.S	.tnost
.tstart:	BCLR	#7,KeyX+2(A0)
	BRA.S	.tstok
.tnost:	BSET	#7,KeyX+2(A0)
.tstok:
	ENDC
	ENDC
	MOVE.L	AutoNext,A0
	CMP.L	(A0),D0
	BNE.S	.ret
	ADDQ.L	#4,A0
	MOVE.L	A0,AutoNext
	IFD	AUTOSPEED
	BSR	AutoSpdLine		; "@R SPD": frames and the Amiga's frame count, no pause
	TST.L	(A0)
	BEQ.S	.spdlast		; the last stop grabs and leaves
	RTS
.spdlast:
	ENDC

	LEA	AutoDigits+4,A1
	MOVEQ	#4-1,D1
.digit:
	DIVUL.L	#10,D2:D0
	ADD.B	#"0",D2
	MOVE.B	D2,-(A1)
	DBF	D1,.digit

	LEA	$DFF000,A6
	MOVE.W	#$0800,$09C(A6)		; forget bytes already received
	LEA	AutoMark,A0
	BSR	AutoPuts
	IFD	AUTODUMP
	BSR	AutoRegDump
	ENDC
	IFD	AUTOCOLDBG
	JSR	AmgColDbg		; 3.0 tests: the ColecoVision's state (AmgColeco.asm)
	ENDC
	IFD	AUTOCD32
	BSR	AutoCd32Line
	ENDC
	IFD	AUTODEL
	BSR	AutoDelLine
	ENDC
	IFD	AUTOSCR
	BSR	AutoScrLine
	ENDC
	IFD	AUTOBLANK
	BSR	AutoBlankLine
	ENDC
	IFD	AUTOPREFS
	BSR	AutoPrefsLine
	ENDC
	IFD	AUTOVLOG
	BSR	AutoVLine
	ENDC
	IFD	AMG_RTG
	JSR	AmgRtgAuto		; RTG test builds: the cost line and the picture (AmgRtg.asm)
	IFD	AMG_BDTEST
	IFD	AMG_RTGBD
	JSR	AmgRtgBdDump		; 2.2 tests: the RTG border (AmgBorder2.asm)
	ENDC
	ENDC
	ENDC
	IFD	AUTONOHOLD
	BRA.S	.held			; real A1200: no PC on the serial port, leave straight away
	ENDC
.hold:
	MOVE.W	$018(A6),D0
	BTST	#14,D0			; receive buffer full = the PC has its picture
	BEQ.S	.hold
	MOVE.W	#$0800,$09C(A6)
.held:
	MOVE.L	AutoNext,A0
	TST.L	(A0)
	BNE.S	.ret
	ST	Regs+SalirMenu		; as Esc
.ret:
	RTS

	IFD	AUTODUMP
; "@R <A5> <PagRead 0-3> <VDP registers 0-10> <IFF> <Estado> <irqs> <status reads> <with bit 7>
; <palette RAM 64> <VRAM sums 16> <RAM sums 8> <D1> <IX> <IY> <D0> <D4> <A6> <A3> <A7> <Restas words 0-3>": where the Z80 is and the VDP's state.
; A5 = Z80 PC + PagRead[page]; the PC side works out the PC.
AutoRegDump:
	MOVEM.L	D0-D3/A0-A3,-(SP)
	LEA	Regs,A3
	LEA	AutoLine+3,A1
	MOVE.L	Bufer+13*4(A3),D0	; A5 as MiraInter193 saved it
	BSR	.long
	LEA	PagRead(A3),A2
	MOVEQ	#4-1,D3
.pages:	MOVE.L	(A2)+,D0
	IFD	AMG_RAMMIRROR
	ADDQ.W	#4,A2			; 8K pages: the first of each 16K slot
	ENDC
	BSR	.long
	DBF	D3,.pages
	LEA	VDPRegs,A2
	MOVEQ	#11-1,D3
.vdp:	MOVE.B	(A2)+,D0
	BSR	.byte
	DBF	D3,.vdp
	MOVE.B	$489(A3),D0
	BSR	.byte
	MOVE.B	Estado(A3),D0
	BSR	.byte
	MOVE.L	AutoIrqs,D0		; since the last grab
	BSR	.long
	MOVE.L	AutoStatRd,D0
	BSR	.long
	MOVE.L	AutoStat7,D0
	BSR	.long
	LEA	VPAL,A2			; the palette RAM, 64 bytes (SMS uses the first 32)
	MOVEQ	#64-1,D3
.pal:	MOVE.B	(A2)+,D0
	BSR	.byte
	DBF	D3,.pal
	LEA	VRAM,A2			; VRAM as 16 sums, one per 1K (bytes added, mod $10000)
	MOVEQ	#16-1,D3
.vsum:	MOVEQ	#0,D0
	MOVEQ	#0,D1
	MOVE.W	#1024-1,D2
.vadd:	MOVE.B	(A2)+,D1
	ADD.W	D1,D0
	DBF	D2,.vadd
	BSR	.word
	MOVE.B	#" ",(A1)+
	DBF	D3,.vsum
	LEA	IRAM,A2			; work RAM $C000-$DFFF as 8 sums, one per 1K
	MOVEQ	#8-1,D3
.rsum:	MOVEQ	#0,D0
	MOVEQ	#0,D1
	MOVE.W	#1024-1,D2
.radd:	MOVE.B	(A2)+,D1
	ADD.W	D1,D0
	DBF	D2,.radd
	BSR	.word
	MOVE.B	#" ",(A1)+
	DBF	D3,.rsum
	MOVE.L	Bufer+1*4(A3),D0	; D1, IX (A0) and IY (A1) as MiraInter193 saved them
	BSR	.long
	MOVE.L	Bufer+8*4(A3),D0
	BSR	.long
	MOVE.L	Bufer+9*4(A3),D0
	BSR	.long
	MOVE.L	Bufer+0*4(A3),D0	; D0 (SP), D4 (HL), A6 (SP in Amiga memory), A3
	BSR	.long
	MOVE.L	Bufer+4*4(A3),D0
	BSR	.long
	MOVE.L	Bufer+14*4(A3),D0
	BSR	.long
	MOVE.L	Bufer+11*4(A3),D0
	BSR	.long
	MOVE.L	Bufer+15*4(A3),D0	; A7 (the page pointer) and the four Restas words
	BSR	.long
	MOVE.W	Restas+0(A3),D0
	BSR	.word
	MOVE.B	#" ",(A1)+
	MOVE.W	Restas+8(A3),D0
	BSR	.word
	MOVE.B	#" ",(A1)+
	MOVE.W	Restas+16(A3),D0
	BSR	.word
	MOVE.B	#" ",(A1)+
	MOVE.W	Restas+24(A3),D0
	BSR	.word
	MOVE.B	#" ",(A1)+
	CLR.L	AutoIrqs
	CLR.L	AutoStatRd
	CLR.L	AutoStat7
	MOVE.B	#10,-1(A1)
	CLR.B	(A1)
	LEA	AutoLine,A0
	BSR	AutoPuts
	IFD	AUTORAM
; "@M <RAM $C000-$FFFF in hex>" on one line, sent 128 bytes at a time. v0.8 keeps $E000-$FFFF
; apart from $C000-$DFFF, so all 16K.
	LEA	AutoRamMark,A0
	BSR	AutoPuts
	IFD	AUTOVRAM
	LEA	VRAM,A2			; AUTOVRAM: the 16K of VRAM instead
	ELSE
	LEA	IRAM,A2
	ENDC
	MOVEQ	#128-1,D3
.mchunk:
	LEA	AutoLine+3,A1
	MOVEQ	#128-1,D1
.mbyte:	MOVE.B	(A2)+,D0
	MOVE.W	D1,-(SP)
	BSR.S	.hex2
	MOVE.W	(SP)+,D1
	DBF	D1,.mbyte
	CLR.B	(A1)
	LEA	AutoLine+3,A0
	BSR	AutoPuts
	DBF	D3,.mchunk
	LEA	AutoNL,A0
	BSR	AutoPuts
	ENDC
	MOVEM.L	(SP)+,D0-D3/A0-A3
	RTS
.long:	SWAP	D0
	BSR.S	.word
	SWAP	D0
	BSR.S	.word
	MOVE.B	#" ",(A1)+
	RTS
.word:	MOVE.W	D0,-(SP)
	LSR.W	#8,D0
	BSR.S	.hex2
	MOVE.W	(SP)+,D0
	BRA.S	.hex2
.byte:	BSR.S	.hex2
	MOVE.B	#" ",(A1)+
	RTS
.hex2:	MOVE.W	D0,D2
	LSR.B	#4,D2
	BSR.S	.nib
	MOVE.W	D0,D2
.nib:	AND.W	#$F,D2
	MOVE.B	.digits(PC,D2.W),(A1)+
	RTS
.digits:	DC.B	"0123456789ABCDEF"
	ENDC

	IFD	AUTOHELP
; Test builds: "@F<D0>" on the serial port, then wait for the PC's byte (it has grabbed the
; screen). For the menu and help page grabs (AmiMasterGear_Menu.asm). All registers kept.
AutoGrab:
	MOVEM.L	D0-D2/A0-A1/A6,-(SP)
	LEA	AutoDigits+4,A1
	MOVEQ	#4-1,D1
.digit:	DIVUL.L	#10,D2:D0
	ADD.B	#"0",D2
	MOVE.B	D2,-(A1)
	DBF	D1,.digit
	LEA	$DFF000,A6
	MOVE.W	#$0800,$09C(A6)
	LEA	AutoMark,A0
	BSR	AutoPuts
.hold:	MOVE.W	$018(A6),D0
	BTST	#14,D0
	BEQ.S	.hold
	MOVE.W	#$0800,$09C(A6)
	IFD	AMG_BIGTEST
	IFND	AMG_LAYTEST		; (AMG_LAYTEST uses AMG_BIGTEST's mouse only)
	CMP.L	#1,(SP)			; after the menu's grab: the big menu's Scanlines picked (AmgMenu.asm)
	BNE.S	.nb
	IFD	AMG_MENUTEST
	IFD	AMG_CFGTEST
	JSR	bm_cfgtest		; or the config and prefs writes (AmgMenu.asm)
	ELSE
	IFD	AMG_TICKTEST
	JSR	bm_ticktest		; or the submenu ticks (AmgMenu.asm)
	ELSE
	IFD	AMG_STTEST
	JSR	bm_sttest		; 2.2: the save state items first (AmgMenu.asm)
	ENDC
	JSR	bm_menutest		; or the Display menu and the prefs (AmgMenu.asm)
	ENDC
	ENDC
	ELSE
	JSR	bm_autotest
	ENDC
.nb:
	ENDC
	ENDC
	IFD	AMG_SNDTEST
	CMP.L	#1,(SP)			; after the menu's grab: the Sound menu test (AmgSndMenu.asm)
	BNE.S	.ns
	JSR	AmgSndTest
.ns:
	ENDC
	IFD	AMG_LAYTEST
	CMP.L	#1,(SP)			; at the menu's grab: a cartridge in, the menu again (AmgMenu.asm)
	BNE.S	.nl
	JSR	bm_laytest
.nl:
	ENDC
	IFD	AMG_TBTEST
	CMP.L	#2,(SP)			; at the help page's grab: its title bar gadgets clicked (AmgMenu.asm)
	BNE.S	.nt
	JSR	bm_tbtest
.nt:
	ENDC
	MOVEM.L	(SP)+,D0-D2/A0-A1/A6
	RTS
	ENDC

	IFD	AUTODEL
; Del (the keyboard's Pause) pressed on the 300th VDPEmul and released on the 330th, as MiraTeclado
; does it (key down clears KeyX+3 bit 0, key up sets it), before VDPEmul ANDs KeyX into the pad.
; Called from VDPEmul with the registers saved. The stops print "@R NMI <n> VBL <n>" (hex):
; the Pause NMIs taken so far and VDPEmul's count.
AutoDelKey:
	ADDQ.L	#1,AutoVbls
	CMP.L	#300,AutoVbls
	BNE.S	.up
	BCLR	#0,Regs+KeyX+3
.up:	CMP.L	#330,AutoVbls
	BNE.S	.ret
	BSET	#0,Regs+KeyX+3
.ret:	RTS
AutoDelLine:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	AutoDelText+7,A1
	MOVE.L	AutoNmis,D0
	BSR.S	.hex
	LEA	AutoDelText+20,A1
	MOVE.L	AutoVbls,D0
	BSR.S	.hex
	LEA	AutoDelText,A0
	BSR	AutoPuts
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
.hex:	MOVEQ	#8-1,D1
.h:	ROL.L	#4,D0
	MOVE.W	D0,D2
	AND.W	#$F,D2
	MOVE.B	.dig(PC,D2.W),(A1)+
	DBF	D1,.h
	RTS
.dig:	DC.B	"0123456789ABCDEF"
AutoDelText:	DC.B	"@R NMI 00000000 VBL 00000000",10,0
	CNOP	0,4
AutoNmis:	DC.L	0
AutoVbls:	DC.L	0
	ENDC

	IFD	AUTOPICSUM
; AUTOPICSUM=<last frame>: "@R PIC <frame> <picture> <sprites> <memory> <sound> <palette>" every 50
; frames, running sums over every frame so far, so two builds that give the same lines drew and
; played the same in every one (tools/picab.py). Picture: the background planes in chip RAM
; (PantGfx to Plano5's end); on a ColecoVision without PantGfx's second 32 bytes a line, which only
; mode 4's scroll shows. Sprites: the eight hardware sprites. Memory: VRAM, IRAM, the VDP
; registers and the Z80's PC, SP and registers as saved. Sound: PSG_Tab and the AY's registers.
; LD A,R takes its low bits from the cycles left in the line in these builds, not the beam.
AutoPicFrame:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	IFND	AUTOPICFROM
AUTOPICFROM	=1
	ENDC
	CMP.L	#AUTOPICFROM,AutoFrames	; a new visit (AUTOCYCLE): the sums from 0
	BNE.S	.on
	LEA	AutoPicS,A0
	MOVEQ	#5-1,D0
.z:	CLR.L	(A0)+
	DBF	D0,.z
	MOVE.W	#50,AutoPicN
.on:
	MOVEQ	#1,D7
	IFD	AMG_COLECO
	TST.B	AmgColOn
	BEQ.S	.sega
	MOVEQ	#0,D7
.sega:
	ENDC
	LEA	PantGfx,A0
	MOVE.L	AutoPicS,D1
	MOVE.W	#256*4-1,D2
.g:	MOVEQ	#8-1,D3
.g1:	ROL.L	#1,D1
	ADD.L	(A0)+,D1
	DBF	D3,.g1
	TST.B	D7
	BNE.S	.g2
	LEA	32(A0),A0
	BRA.S	.g4
.g2:	MOVEQ	#8-1,D3
.g3:	ROL.L	#1,D1
	ADD.L	(A0)+,D1
	DBF	D3,.g3
.g4:	DBF	D2,.g
	LEA	Plano5,A0
	MOVE.W	#256-1,D2
.p:	MOVEQ	#16-1,D3
.p1:	ROL.L	#1,D1
	ADD.L	(A0)+,D1
	DBF	D3,.p1
	LEA	256-64(A0),A0
	DBF	D2,.p
	IFD	AMG_RTG			; the RTG program: its own frame
	LEA	AmgRtgFB,A0
	MOVE.L	#AMGR_RTG_W*AMGR_RTG_H/2-1,D2
.r:	ROL.L	#1,D1
	ADD.L	(A0)+,D1
	SUBQ.L	#1,D2
	BPL.S	.r
	ENDC
	MOVE.L	D1,AutoPicS
	LEA	Sprit0,A0
	MOVE.L	#(Sprit1-Sprit0)*8,D2
	LEA	AutoPicS+4,A1
	BSR	.add
	LEA	VRAM,A0
	MOVE.L	#$4000,D2
	LEA	AutoPicS+8,A1
	BSR	.add
	LEA	IRAM,A0
	MOVE.L	#$4000,D2
	BSR	.add
	LEA	VDPRegs,A0
	MOVEQ	#12,D2
	BSR	.add
	LEA	Regs+Bufer,A0		; D0, D3-D7, A0, A1 (the Z80's), then the PC
	MOVE.L	(A0),D0
	BSR	.one
	MOVEQ	#0,D0
	MOVE.B	3*4+3(A0),D0
	BSR	.one
	MOVEQ	#0,D0
	MOVE.W	4*4+2(A0),D0
	BSR	.one
	MOVE.W	5*4+2(A0),D0
	BSR	.one
	MOVE.W	6*4+2(A0),D0
	BSR	.one
	MOVE.W	7*4+2(A0),D0
	BSR	.one
	MOVE.W	8*4+2(A0),D0
	BSR	.one
	MOVE.W	9*4+2(A0),D0
	BSR	.one
	MOVE.L	13*4(A0),D0
	MOVE.L	15*4(A0),A2
	SUB.W	(A2),D0
	EXT.L	D0
	BSR	.one
	LEA	AutoPicS+12,A1
	LEA	PSG_Tab,A0
	MOVEQ	#16,D2
	BSR	.add
	IFD	AMG_CVSGM
	LEA	AyRegs,A0
	MOVE.L	#AyStateEnd-AyRegs,D2	; (its state too)
	BSR	.add
	LEA	AyBuf,A0		; the last frame's samples, and the ring's
	MOVE.L	#261*2-2,D2
	BSR	.add
	LEA	AmgSgmRing,A0
	MOVE.L	#SGM_NB*SGM_RB,D2
	BSR	.add
	ENDC
	LEA	AutoPicS+16,A1
	LEA	Color0,A0
	MOVE.L	#32*4,D2
	BSR	.add
	IFD	AUTOPICDET		; 60 frames from this one: VRAM, IRAM, VDP registers, the Z80's
	MOVE.L	AutoFrames,D0		; registers and PC, each frame's own sums ("@R PIC 0001<frame> ...")
	SUB.L	#AUTOPICDET,D0
	BMI	.nd
	CMP.L	#60,D0
	BCC	.nd
	LEA	AutoPicD,A0
	MOVEQ	#5-1,D0
.dz:	CLR.L	(A0)+
	DBF	D0,.dz
	LEA	VRAM,A0
	MOVE.L	#$4000,D2
	LEA	AutoPicD,A1
	BSR	.add
	LEA	IRAM,A0
	MOVE.L	#$4000,D2
	LEA	AutoPicD+4,A1
	BSR	.add
	LEA	VDPRegs,A0
	MOVEQ	#12,D2
	LEA	AutoPicD+8,A1
	BSR	.add
	LEA	Regs+Bufer,A0
	MOVE.L	(A0),AutoPicD+12
	MOVE.L	4*4(A0),D0
	SWAP	D0
	MOVE.W	3*4+2(A0),D0
	SWAP	D0
	MOVE.L	D0,AutoPicD+16
	LEA	AutoPicT+7,A1
	MOVE.L	AutoFrames,D0
	BSET	#16,D0
	BSR	.hex
	LEA	AutoPicD,A2
	MOVEQ	#5-1,D3
.dl:	ADDQ.L	#1,A1
	MOVE.L	(A2)+,D0
	BSR	.hex
	DBF	D3,.dl
	LEA	AutoPicT,A0
	BSR	AutoPuts
.nd:
	ENDC
	SUBQ.W	#1,AutoPicN
	BNE	.x
	MOVE.W	#50,AutoPicN
	LEA	AutoPicT+7,A1
	MOVE.L	AutoFrames,D0
	BSR	.hex
	LEA	AutoPicS,A2
	MOVEQ	#5-1,D3
.l:	ADDQ.L	#1,A1
	MOVE.L	(A2)+,D0
	BSR	.hex
	DBF	D3,.l
	LEA	AutoPicT,A0
	BSR	AutoPuts
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
.add:	MOVE.L	(A1),D1
	LSR.L	#2,D2
.a:	ROL.L	#1,D1
	ADD.L	(A0)+,D1
	SUBQ.L	#1,D2
	BNE.S	.a
	MOVE.L	D1,(A1)
	RTS
.one:	MOVE.L	(A1),D1
	ROL.L	#1,D1
	ADD.L	D0,D1
	MOVE.L	D1,(A1)
	RTS
.hex:	MOVEQ	#8-1,D1
.h:	ROL.L	#4,D0
	MOVE.W	D0,D2
	AND.W	#$F,D2
	MOVE.B	.dig(PC,D2.W),(A1)+
	DBF	D1,.h
	RTS
.dig:	DC.B	"0123456789ABCDEF"
AutoPicT:	DC.B	"@R PIC 00000000 00000000 00000000 00000000 00000000 00000000",10,0
	CNOP	0,4
AutoPicS:	DS.L	5
AutoPicD:	DS.L	5
AutoPicN:	DC.W	50
	CNOP	0,4
	ENDC

	IFD	AUTOSPEED
; Speed runs: "@R SPD <emulated frames> <CIA-A TOD>" at each stop, all in hex. CIA-A's TOD
; counts the Amiga's vertical syncs, real time in a real-time WinUAE config: the emulated
; frames between two stops over the TOD ticks between them is the share of full speed (60 or
; 50 frames a second, as the Amiga screen). No pause between stops; the last one grabs.
AutoSpdLine:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	IFD	AUTOSGMSYNC
	MOVE.L	AmgSgmInts,D0		; instead: the SGM stream's interrupts and those with voices 2
	LEA	AutoSpdText+7,A1	; and 3 apart; blocks repeated and frames not written
	BSR.S	.hex
	MOVE.L	AmgSgmUnder,D0
	ELSE
	LEA	AutoSpdText+7,A1
	BSR.S	.hex
	MOVEQ	#0,D0
	MOVE.B	$BFEA01,D0		; TOD high: latches the count until the low byte is read
	LSL.L	#8,D0
	MOVE.B	$BFE901,D0
	LSL.L	#8,D0
	MOVE.B	$BFE801,D0
	ENDC
	LEA	AutoSpdText+16,A1
	BSR.S	.hex
	LEA	AutoSpdText,A0
	BSR	AutoPuts
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
.hex:	MOVEQ	#8-1,D1
.h:	ROL.L	#4,D0
	MOVE.W	D0,D2
	AND.W	#$F,D2
	MOVE.B	.dig(PC,D2.W),(A1)+
	DBF	D1,.h
	RTS
.dig:	DC.B	"0123456789ABCDEF"
AutoSpdText:	DC.B	"@R SPD 00000000 00000000",10,0
	CNOP	0,4
	ENDC

	IFD	AUTOCYCLE
; The next cartridge name from the command line into FileNom, and the stops from the start, so
; that the menu loads it as Insert does and powers on again in the same session (black-screen
; hunt). Z clear: one found; Z set: none left.
AUTOCMDMAX=1024
AutoNextRom:
	MOVEM.L	D1-D2/A0-A1,-(SP)
	MOVE.L	AutoCmdPtr,A0
.sk:	MOVE.B	(A0)+,D2
	BEQ.S	.none
	CMP.B	#" ",D2
	BLS.S	.sk
	IFD	AMG_HDRTEST
	IFD	AMG_PALLIST
	CMP.B	#"!",D2			; "!<letter>": a menu action between the cartridges (AutoAct)
	BNE.S	.rom
	MOVE.B	(A0)+,D2
	MOVE.L	A0,AutoCmdPtr
	BSR	AutoAct
	MOVE.L	AutoCmdPtr,A0
	BRA.S	.sk
.rom:
	ENDC
	ENDC
	SUBQ.L	#1,A0
	LEA	FileNom,A1
	MOVE.W	#$100-2,D1
.cp:	MOVE.B	(A0)+,D2
	CMP.B	#" ",D2
	BLS.S	.end
	MOVE.B	D2,(A1)+
	DBF	D1,.cp
.end:	CLR.B	(A1)
	SUBQ.L	#1,A0
	MOVE.L	A0,AutoCmdPtr
	CLR.L	AutoFrames
	MOVE.L	#AutoStops,AutoNext
	MOVEQ	#1,D0
	BRA.S	.ret
.none:	SUBQ.L	#1,A0
	MOVE.L	A0,AutoCmdPtr
	MOVEQ	#0,D0
.ret:	MOVEM.L	(SP)+,D1-D2/A0-A1
	TST.L	D0
	RTS
AutoCmdPtr:	DC.L	0
AutoCmd:	DS.B	AUTOCMDMAX
	CNOP	0,4

	IFD	AMG_HDRTEST
	IFD	AMG_PALLIST
; 2.2 Screen checks (50 Hz list): "!<letter>" words between the cartridges on the command line
; (never the first word: that one is read before the menu opens), done in the menu after the
; previous cartridge's run, each followed by "@H !<letter> F<xx>" and AmghReport's line:
;   !S  Project > Save Prefs, then S:AmiMasterGear.prefs read back: F = its byte $0F (Screen)
;   !P  Screen PAL by hand, !N Screen NTSC by hand: the gadget's value and look as a click sets
;       them (AmghScrSet), then Juan's GADGETUP handler for it from MainMenuPunts, if any
;   !G  Power ON again (the stops from the start)
; With AMG_VLCYCLE also:
;   !A  V.Lines Auto by hand, !L V.Lines 289 by hand (the cycle gadget's value and look, as a
;       click sets them)
;   !C  Continue (the stops from the start)
;   With AMG_SPREAD also !Z Save Frozen to RAM:AmgSp.fzn, !Y Load Frozen from it (as after the
;   requester)
;   and !S then also reports the file's V.Lines word ($128) and marker ($12B): "W<xxxx> K<xx>"
; D2 = the letter.
AutoAct:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.B	D2,AutoActTx+4
	MOVE.B	#"-",AutoActTx+7
	MOVE.B	#"-",AutoActTx+8
	IFD	AMG_VLCYCLE
	LEA	AutoActTx+11,A1
	MOVE.B	#"-",(A1)+
	MOVE.B	#"-",(A1)+
	MOVE.B	#"-",(A1)+
	MOVE.B	#"-",(A1)+
	MOVE.B	#"-",AutoActTx+17
	MOVE.B	#"-",AutoActTx+18
	MOVEQ	#0,D1
	CMP.B	#"A",D2
	BEQ.S	.vl
	MOVEQ	#1,D1
	CMP.B	#"L",D2
	BNE.S	.nvl
.vl:	LEA	MainMenuPunts,A0
	MOVE.W	#GD_Vlines,D2
	MOVE.L	#$8008000F,D0		; GTCY_Active
	JSR	UpdateTag
	BRA	.rep
.nvl:	CMP.B	#"C",D2
	BNE.S	.nc
	LEA	AutoActTx,A0
	JSR	AutoPuts
	CLR.L	AutoFrames
	MOVE.L	#AutoStops,AutoNext
	JSR	Continue
	JSR	AmghReport
	BRA	.x
.nc:
	ENDC
	IFD	AMG_SPREAD
	CMP.B	#"Z",D2
	BEQ.S	.fz
	CMP.B	#"Y",D2
	BNE.S	.nfz
.fz:	MOVE.B	D2,D7
	LEA	FileNom,A0		; the cartridge's name kept
	LEA	AutoFznKeep,A1
	MOVE.W	#($208/4)-1,D0
.k1:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.k1
	LEA	AutoFznName(PC),A0	; as the requester would leave it
	LEA	FileNom,A1
.k2:	MOVE.B	(A0)+,(A1)+
	BNE.S	.k2
	JSR	DisMouse
	CMP.B	#"Z",D7
	BNE.S	.fl
	JSR	AutoFznSaveGo		; Save Frozen after its requester (Menu)
	BRA.S	.fk
.fl:	JSR	AutoFznLoadGo		; Load Frozen likewise
.fk:	LEA	AutoFznKeep,A0
	LEA	FileNom,A1
	MOVE.W	#($208/4)-1,D0
.k3:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.k3
	BRA	.rep
.nfz:
	IFD	AUTOSTNAME
; test (2.2 save states, AmgStates.asm): Save / Load State as after a requester that was left at its
; start: the drawer in prefs $200 (after AMG_DRAWERS' / AmgStDrw's check) and Insert's default name.
;   !W  Save State there, !V Load State from there, !U Load State from there with the name's
;   extension made ".Frozen" (a save made by 2.1 beside it). "@R ST <the name>" first.
	CMP.B	#"W",D2
	BEQ.S	.st
	CMP.B	#"V",D2
	BEQ.S	.st
	CMP.B	#"U",D2
	BNE	.nst
.st:	MOVE.B	D2,D7
	LEA	FileNom,A0		; the cartridge's name kept
	LEA	AutoFznKeep,A1
	MOVE.W	#($208/4)-1,D0
.s1:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.s1
	LEA	FileNom,A1
	LEA	DirPrefs+$200,A0
.s2:	MOVE.B	(A0)+,(A1)+
	BNE.S	.s2
	SUBQ.L	#1,A1
	CMP.L	#FileNom,A1
	BEQ.S	.s3			; no drawer: the name alone
	MOVE.B	-1(A1),D0
	CMP.B	#":",D0
	BEQ.S	.s3
	CMP.B	#"/",D0
	BEQ.S	.s3
	MOVE.B	#"/",(A1)+
.s3:	MOVE.L	A1,A2
	LEA	FileNomFro2,A0
.s4:	MOVE.B	(A0)+,(A1)+
	BNE.S	.s4
	CMP.B	#"U",D7
	BNE.S	.s6
	SUBQ.L	#1,A1
.s5:	CMP.L	A2,A1
	BLS.S	.s6			; no dot: as it is
	CMP.B	#".",-(A1)
	BNE.S	.s5
	LEA	AutoStFro(PC),A0
.s7:	MOVE.B	(A0)+,(A1)+
	BNE.S	.s7
.s6:	LEA	AutoStTx(PC),A0
	JSR	AutoPuts
	LEA	FileNom,A0
	JSR	AutoPuts
	LEA	AutoNL,A0
	JSR	AutoPuts
	JSR	DisMouse
	CMP.B	#"W",D7
	BNE.S	.s8
	JSR	AutoFznSaveGo		; Save State after its requester (Menu)
	BRA.S	.s9
.s8:	JSR	AutoFznLoadGo		; Load State likewise
.s9:	LEA	AutoFznKeep,A0
	LEA	FileNom,A1
	MOVE.W	#($208/4)-1,D0
.s10:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.s10
	BRA	.rep
.nst:
	ENDC
	IFD	AUTOBD2
; test (border round 2, AmgBorder2.asm): "!B" prints "@R BP <prefs $09> <$12B> <CheckId> <SRAM's
; sum> [$200] [$300]"; "!K" Save Battery (made to write: CheckId changed first), "!J" Load
; Battery; both print "@R BT <FileNomSav>" first.
	CMP.B	#"B",D2
	BEQ.S	.bp
	CMP.B	#"K",D2
	BEQ.S	.bt
	CMP.B	#"J",D2
	BNE	.nbt
.bt:	MOVE.B	D2,D7
	LEA	AutoBtTx(PC),A0
	JSR	AutoPuts
	LEA	FileNomSav,A0
	JSR	AutoPuts
	LEA	AutoNL,A0
	JSR	AutoPuts
	CMP.B	#"K",D7
	BNE.S	.bj
	NOT.L	CheckId
	JSR	SaveBatt
	BRA	.rep
.bj:	JSR	ReadBatt
	BRA	.rep
.bp:	LEA	AutoActBuf,A1
	MOVE.L	#"@R B",(A1)+
	MOVE.W	#"P ",(A1)+
	MOVE.B	DirPrefs+$09,D0
	BSR	.hx
	MOVE.B	#" ",(A1)+
	MOVE.B	DirPrefs+$12B,D0
	BSR	.hx
	MOVE.B	#" ",(A1)+
	MOVE.L	CheckId,D3
	BSR	.hx4
	MOVE.B	#" ",(A1)+
	JSR	CalChecksum
	MOVE.L	D2,D3
	BSR	.hx4
	MOVE.B	#" ",(A1)+
	MOVE.B	#"[",(A1)+
	LEA	DirPrefs+$200,A0
.b1:	MOVE.B	(A0)+,(A1)+
	BNE.S	.b1
	MOVE.B	#"]",-1(A1)
	MOVE.B	#" ",(A1)+
	MOVE.B	#"[",(A1)+
	LEA	DirPrefs+$300,A0
.b2:	MOVE.B	(A0)+,(A1)+
	BNE.S	.b2
	MOVE.B	#"]",-1(A1)
	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AutoActBuf,A0
	JSR	AutoPuts
	BRA	.rep
.hx4:	MOVEQ	#4-1,D4			; D3.L in hex
.h4:	ROL.L	#8,D3
	MOVE.B	D3,D0
	BSR	.hx
	DBF	D4,.h4
	RTS
.nbt:
	ENDC
	CMP.B	#"D",D2
	BNE.S	.nd
	BSR	AutoDump		; "!D": the core's state to GB:fzdA.bin, fzdB.bin, ...
	IFD	AUTOA2CHK
	BSR	AutoA2Print		; test: the VDP pointer ring
	ENDC
	BRA	.rep
.nd:
	ENDC
	CMP.B	#"S",D2
	BNE	.scr
	JSR	SavePrefs
	MOVE.L	#NOMPREFS,D1
	MOVE.L	#1005,D2
	JSR	OpenFile
	TST.L	D0
	BEQ	.rep
	MOVE.L	#AutoActBuf,D2
	IFD	AMG_VLCYCLE
	MOVE.L	#$130,D3
	ELSE
	MOVEQ	#16,D3
	ENDC
	JSR	ReadFile
	JSR	CloseFile
	IFD	AMG_VLCYCLE
	LEA	AutoActTx+11,A1
	MOVE.B	AutoActBuf+$128,D0
	BSR.S	.hx
	MOVE.B	AutoActBuf+$129,D0
	BSR.S	.hx
	LEA	AutoActTx+17,A1
	MOVE.B	AutoActBuf+$12B,D0
	BSR.S	.hx
	ENDC
	MOVE.B	AutoActBuf+$0F,D0
	MOVEQ	#$F,D1
	AND.B	D0,D1
	MOVE.B	.dig(PC,D1.W),AutoActTx+8
	LSR.B	#4,D0
	AND.W	#$F,D0
	MOVE.B	.dig(PC,D0.W),AutoActTx+7
	IFD	AMG_VLCYCLE
	BRA	.rep
	ELSE
	BRA.S	.rep
	ENDC
.dig:	DC.B	"0123456789ABCDEF"
	IFD	AMG_VLCYCLE
.hx:	MOVEQ	#0,D1
	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	.dig(PC,D1.W),(A1)+
	MOVEQ	#$F,D1
	AND.B	D0,D1
	MOVE.B	.dig(PC,D1.W),(A1)+
	RTS
	ENDC
.scr:	MOVEQ	#0,D1
	CMP.B	#"P",D2
	BEQ.S	.set
	MOVEQ	#1,D1
	CMP.B	#"N",D2
	BNE.S	.go
.set:	JSR	AmghScrSet
	LEA	MainMenuPunts,A1
.t:	MOVE.L	(A1)+,D0
	MOVE.L	(A1)+,D3
	BEQ.S	.rep
	CMP.L	#GD_ScrMode,D0
	BNE.S	.t
	MOVE.L	D3,A2
	JSR	(A2)
	BRA.S	.rep
.go:	CMP.B	#"G",D2
	BNE.S	.rep
	LEA	AutoActTx,A0
	JSR	AutoPuts
	CLR.L	AutoFrames
	MOVE.L	#AutoStops,AutoNext
	JSR	PowerON
	JSR	AmghReport
	BRA.S	.x
.rep:	LEA	AutoActTx,A0
	JSR	AutoPuts
	JSR	AmghReport
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	IFD	AUTOLOADST
; test: Load State (RAM:AmgSp.fzn) before any Power ON, then Continue
AutoColdLoad:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVEQ	#"Y",D2
	BSR	AutoAct
	TST.B	AutoFailed
	BNE.S	.x
	MOVEQ	#"C",D2
	BSR	AutoAct
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	ENDC
	IFD	AMG_VLCYCLE
AutoActTx:	DC.B	"@H !- F-- W---- K--",10,0
	CNOP	0,4
AutoActBuf:	DS.B	$130
	IFD	AMG_SPREAD
AutoFznName:	DC.B	"RAM:AmgSp.fzn",0
	IFD	AUTOSTNAME
AutoStTx:	DC.B	"@R ST ",0
	IFD	AUTOBD2
AutoBtTx:	DC.B	"@R BT ",0
	EVEN
	ENDC
AutoStFro:	DC.B	".Frozen",0
	ENDC
	CNOP	0,4
AutoFznKeep:	DS.B	$208

; "!D" (follow-up, 7 Dec 2026: Gunstar after Load Frozen): the emulator's state as it is in the
; menu, region by region (an 8-byte header each: tag, length), to GB:fzdA.bin, then B, C, ...
AutoDump:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.L	#AutoDumpName,D1
	MOVE.L	#1006,D2		; MODE_NEWFILE
	JSR	OpenFile
	TST.L	D0
	BEQ.S	.x
	LEA	AutoDumpTab,A2
.n:	MOVE.L	(A2)+,D0
	BEQ.S	.c
	MOVE.L	D0,AutoDumpHdr
	MOVE.L	(A2)+,D4
	MOVE.L	(A2)+,D5
	MOVE.L	D5,AutoDumpHdr+4
	MOVE.L	#AutoDumpHdr,D2
	MOVEQ	#8,D3
	JSR	WriteFile
	MOVE.L	D4,D2
	MOVE.L	D5,D3
	JSR	WriteFile
	BRA.S	.n
.c:	JSR	CloseFile
	ADDQ.B	#1,AutoDumpName+6
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
AutoDumpName:	DC.B	"GB:fzdA.bin",0
	CNOP	0,4
AutoDumpHdr:	DS.L	2
AutoDumpTab:
	DC.L	"A3  ",Regs-$60,$1260	; -$60(A3) to TabRedef's end
	DC.L	"DBG ",Debug,PCReg+4-Debug
	DC.L	"VREG",VDPRegs,$80
	DC.L	"INS ",Ins,$400
	DC.L	"OUTS",Outs,$400
	DC.L	"VPAL",VPAL,$40
	DC.L	"VPOL",VPOL,$40
	DC.L	"VRAM",VRAM,$4000
	DC.L	"IRAM",IRAM,$4000
	DC.L	"PSG ",PSG_Tab,16
	DC.L	"RASC",TabRasRGBcnt,4
	DC.L	"PANT",PantAnt,32*32*2
	DC.L	"HIDE",TabHideSpr,32*32
	DC.L	"BORG",TabBorGfx,32
	DC.L	"GFXF",PantGfxFast,32*256*4*2
	IFD	AMG_FRAME
	DC.L	"FRM ",AmgVPtr,AmgFrmTabs+1-AmgVPtr
	ENDC
	IFD	AMG_AGAL
	DC.L	"AGAL",AmgAgaNext,AmgAgaSeg+4*AMGAL_MAX-AmgAgaNext
	ENDC
	IFD	AMG_AGABK
	DC.L	"BLK ",AmgBlkRegs,AmgBlkOn+1-AmgBlkRegs
	ENDC
	IFD	AMG_RTGHL
	DC.L	"HSL ",AmgRtgHWl,AmgRtgS0+1-AmgRtgHWl
	ENDC
	DC.L	0
	ENDC
	ELSE
AutoActTx:	DC.B	"@H !- F--",10,0
	CNOP	0,4
AutoActBuf:	DS.B	16
	ENDC
	ENDC
	ENDC
	ENDC

	IFD	AUTOSCR
; Display state at each stop (black-screen hunt): "@R SCR" then, in hex, DMACONR, INTENAR,
; VPOSR+VHPOSR, copper interrupts taken (VDPEmul), vertical blanks (IntFpsConta), and sums of
; the copper list's header, the colours, both line lists, the line options and the bitplanes,
; then VDP registers 0-3 and 4-7.
AutoScrLine:
	MOVEM.L	D0-D3/A0-A1,-(SP)
	LEA	AutoScrText+6,A1
	MOVEQ	#0,D0
	MOVE.W	$DFF002,D0		; DMACONR
	BSR	.hex
	MOVE.W	$DFF01C,D0		; INTENAR
	BSR	.hex
	MOVE.L	$DFF004,D0		; VPOSR, VHPOSR
	BSR	.hex
	MOVE.L	AutoCopers,D0
	BSR	.hex
	MOVEQ	#0,D0
	MOVE.W	IntFpsConta,D0
	BSR	.hex
	LEA	MasterCopper,A0
	MOVE.L	#(CopperLine0-MasterCopper)/4,D1
	BSR	.sum
	LEA	Color0,A0
	MOVEQ	#32,D1
	BSR	.sum
	LEA	CopperLine0,A0
	MOVE.L	#(CopperLine1-CopperLine0)/4,D1
	BSR	.sum
	LEA	CopperLine1,A0
	MOVE.L	#(CopperLine1-CopperLine0)/4,D1
	BSR	.sum
	LEA	CopperOpts0,A0
	MOVE.L	#(CopperOpts1-CopperOpts0)*2/4,D1
	BSR	.sum
	LEA	PantGfx,A0
	MOVE.L	#(Plano5-PantGfx)*2/4,D1
	BSR	.sum
	MOVE.L	VDPRegs,D0
	BSR	.hex
	MOVE.L	VDPRegs+4,D0
	BSR	.hex
	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AutoScrText,A0
	BSR	AutoPuts
	MOVEM.L	(SP)+,D0-D3/A0-A1
	RTS
; A0 = start, D1 = longs: an order-sensitive sum into D0, printed
.sum:	MOVEQ	#0,D0
.s:	ROL.L	#1,D0
	ADD.L	(A0)+,D0
	SUBQ.L	#1,D1
	BNE.S	.s
.hex:	MOVE.B	#" ",(A1)+
	MOVEQ	#8-1,D2
.h:	ROL.L	#4,D0
	MOVE.W	D0,D3
	AND.W	#$F,D3
	MOVE.B	.dig(PC,D3.W),(A1)+
	DBF	D2,.h
	RTS
.dig:	DC.B	"0123456789ABCDEF"
AutoScrText:	DC.B	"@R SCR"
	DS.B	14*9+2
	CNOP	0,4
AutoCopers:	DC.L	0
	ENDC

	IFD	AUTOBLANK
; Frames whose picture starts with the display off (VDP register 1 bit 6 clear when
; MiraInterFin sets the palette; v0.8 then shows the whole frame black): "@R BLK" then, in
; hex, all such frames, those from frame 600 on, and the last one's frame number.
AutoBlankCount:
	BTST	#6,VDPRegs+1
	BNE.S	.on
	ADDQ.L	#1,AutoBlanks
	CMP.L	#600,AutoFrames
	BCS.S	.early
	ADDQ.L	#1,AutoBlanks+4
.early:	MOVE.L	AutoFrames,AutoBlanks+8
.on:	RTS
AutoBlankLine:
	MOVEM.L	D0-D3/A0-A2,-(SP)
	LEA	AutoBlankText+6,A1
	LEA	AutoBlanks,A2
	MOVEQ	#3-1,D3
.l:	MOVE.L	(A2)+,D0
	MOVE.B	#" ",(A1)+
	MOVEQ	#8-1,D2
.h:	ROL.L	#4,D0
	MOVE.W	D0,D1
	AND.W	#$F,D1
	MOVE.B	.dig(PC,D1.W),(A1)+
	DBF	D2,.h
	DBF	D3,.l
	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AutoBlankText,A0
	BSR	AutoPuts
	MOVEM.L	(SP)+,D0-D3/A0-A2
	RTS
.dig:	DC.B	"0123456789ABCDEF"
AutoBlankText:	DC.B	"@R BLK"
	DS.B	3*9+2
	CNOP	0,4
AutoBlanks:	DC.L	0,0,0
	ENDC

	IFD	AUTOVLOG
; Test (2.2 BTTF traces): VDPRuts entries 6 and 8 go through a logger that keeps register, value,
; CurLine and the line's Z80 cycles left ((A3) at the OUT) for the writes since the last frame
; step, then runs the entry's own routine. "@R VL rr vv llll cccc ..." at every stop. The entries
; are taken over at the first frame step (Main has set entry 8 by then).
AutoVHook:
	MOVE.L	VDPRuts+6*4,D1
	CMP.L	#AutoVL6,D1
	BEQ.S	.hooked
	MOVE.L	D1,AutoVO6
	MOVE.L	#AutoVL6,VDPRuts+6*4
	MOVE.L	VDPRuts+8*4,AutoVO8
	MOVE.L	#AutoVL8,VDPRuts+8*4
	IFD	AUTOBFLOG
	MOVE.L	Outs+$BF*4,AutoVOBF	; follow-up: every control-port byte too (Space Harrier trace)
	MOVE.L	#AutoVLBF,Outs+$BF*4
	ENDC
.hooked:
	MOVE.L	AutoNext,A0		; a stop frame: kept for AutoVLine, which empties it
	MOVE.L	AutoFrames,D1
	CMP.L	(A0),D1
	BEQ.S	.keep
	MOVE.L	#AutoVBuf,AutoVPtr	; else only this frame's writes
.keep:	RTS

; VDPRuts convention: D1.L = the register, D2's low byte the value, D1 and A4 free, no stack.
	CNOP	0,4
AutoVL6:
	MOVE.L	AutoVPtr,A4
	CMP.L	#AutoVEnd,A4
	BCC.S	.f
	MOVE.B	D1,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)+
	MOVE.L	A4,AutoVPtr
.f:	MOVE.L	AutoVO6,A4
	JMP	(A4)
	CNOP	0,4
AutoVL8:
	MOVE.L	AutoVPtr,A4
	CMP.L	#AutoVEnd,A4
	BCC.S	.f
	MOVE.B	D1,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)+
	MOVE.L	A4,AutoVPtr
.f:	MOVE.L	AutoVO8,A4
	JMP	(A4)

	IFD	AUTOBFLOG
; port $BF (an OUT's handler, JSR'd from the instruction: D1.B the value; A4 free as in EsVDP,
; no stack: A7 is the Z80 page pointer, the JSR's slot is the only one)
	CNOP	0,4
AutoVLBF:
	MOVE.L	AutoVPtr,A4
	CMP.L	#AutoVEnd,A4
	BCC.S	.f
	MOVE.B	#$BF,(A4)+
	MOVE.B	D1,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)+
	MOVE.L	A4,AutoVPtr
.f:	MOVE.L	AutoVOBF,A4
	JMP	(A4)
AutoVOBF:	DC.L	0
	ENDC
; at a stop: the log as "@R VL ..." lines of 8 entries, then emptied
AutoVLine:
	MOVEM.L	D0-D3/A0-A2,-(SP)
	LEA	AutoVBuf,A2
.line:	CMP.L	AutoVPtr,A2
	BCC.S	.done
	LEA	AutoVTx+6,A1
	MOVEQ	#8-1,D3
.ent:	CMP.L	AutoVPtr,A2
	BCC.S	.end
	MOVE.B	(A2)+,D0
	BSR.S	.h2
	MOVE.B	(A2)+,D0
	BSR.S	.h2
	MOVE.W	(A2)+,D0
	BSR.S	.h4
	MOVE.W	(A2)+,D0
	BSR.S	.h4
	DBF	D3,.ent
.end:	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AutoVTx,A0
	BSR	AutoPuts
	BRA.S	.line
.done:	MOVE.L	#AutoVBuf,AutoVPtr
	MOVEM.L	(SP)+,D0-D3/A0-A2
	RTS
.h4:	ROR.W	#8,D0
	BSR.S	.h2n
	ROR.W	#8,D0
.h2:	BSR.S	.h2n
	MOVE.B	#" ",(A1)+
	RTS
.h2n:	MOVE.B	D0,D1
	LSR.B	#4,D1
	BSR.S	.nib
	MOVE.B	D0,D1
.nib:	AND.W	#$F,D1
	MOVE.B	.dig(PC,D1.W),(A1)+
	RTS
.dig:	DC.B	"0123456789ABCDEF"
AutoVTx:	DC.B	"@R VL "
	DS.B	8*16+4
	CNOP	0,4
AutoVO6:	DC.L	0
AutoVO8:	DC.L	0
AutoVPtr:	DC.L	AutoVBuf
AutoVBuf:	DS.B	6*200
AutoVEnd:
	ENDC

	IFD	AUTOPREFS
; Prefs checks: "@R PRF" and DirPrefs $08-$0B, $0C-$0F, $1C-$1F, $1F8-$1FB, $1FC-$1FF in hex,
; at every stop (the prefs as the program uses them after LoadPrefs).
AutoPrefsLine:
	MOVEM.L	D0-D3/A0-A2,-(SP)
	LEA	AutoPrefsText+6,A1
	LEA	.offs(PC),A2
	MOVEQ	#5-1,D3
.l:	MOVE.W	(A2)+,D0
	LEA	DirPrefs,A0
	MOVE.L	(A0,D0.W),D0
	MOVE.B	#" ",(A1)+
	MOVEQ	#8-1,D2
.h:	ROL.L	#4,D0
	MOVE.W	D0,D1
	AND.W	#$F,D1
	MOVE.B	.dig(PC,D1.W),(A1)+
	DBF	D2,.h
	DBF	D3,.l
	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AutoPrefsText,A0
	BSR	AutoPuts
	MOVEM.L	(SP)+,D0-D3/A0-A2
	RTS
.offs:	DC.W	$08,$0C,$1C,$1F8,$1FC
.dig:	DC.B	"0123456789ABCDEF"
AutoPrefsText:	DC.B	"@R PRF"
	DS.B	5*9+2
	CNOP	0,4
	ENDC

AutoFrames:	DC.L	0
AutoNext:	DC.L	AutoStops
	IFD	AUTOSPQUIT
AutoSpArm:	DC.B	0
	CNOP	0,4
	ENDC
	IFD	AUTOSHOW
; Showcase round (7 Dec 2026): AutoStops and AutoPadPlan (with AUTOPAD) from build/showplan.i,
; one plan a game (build/showcase-ev/plans.py; show.py there writes it before each build)
	INCLUDE	"showplan.i"
	ELSE
	IFD	AUTOBTTF
; Back to the Future Part III (Europe) at PAL into gameplay, the story screens passed with button 1
; (with AUTOPAD): the stack fix's check (AMG_SPREAD, docs/timing-research.md section 12)
	IFD	AUTOSPQUIT
; AUTOSPQUIT=<frame>: back to the menu at the first line end from that frame on with SP in ROM
; (the horse upload, Main's MiraInter), then "!Z" / "!Y" / "!C": the first stops after Continue
; show the upload finished from where it stopped; Continue's run quits again at the same frame
AutoStops:	DC.L	1,2,3,30,2500,2600,99999,0	; (99999: the quit ends each run)
	ELSE
AutoStops:	DC.L	1800,2100,2500,2600,2800,3000,0
	ENDC
AutoPadPlan:	DC.L	1900,1905,$10, 2300,2305,$10, 2700,2705,$10, 0
	ELSE
	IFD	AUTOOPT
; RTG option costs (AmgRtg.asm): two stops 150 frames apart; no RTG drawing before AUTOOPT - 50
AutoStops:	DC.L	AUTOOPT,AUTOOPT+150,0
	ELSE
	IFD	AUTOAHI
; RTG AHI (AmgAhi.asm): one stop, then the menu (AMG_AHICYC leaves and comes back before it)
AutoStops:	DC.L	AUTOAHI,0
	ELSE

	IFD	AUTOPREFS
AutoStops:	DC.L	100,0			; prefs checks: one stop
	ELSE
	IFD	AUTOSCR
AutoStops:	DC.L	300,900,0		; black-screen hunt: two grabs a run
	ELSE
	IFD	AUTOOASIS
; Defenders of Oasis (GG) with a battery save next to the cartridge
; "cl" in Mesen: Start twice, Continue, Game 1, walk left into the town, button 2 (search) so
; the message box comes up over the man in white.
AutoStops:	DC.L	4800,5160,5220,5280,5340,5400,0
	ELSE
	IFD	AUTOSPEED
AutoStops:	DC.L	1500,2250,3000,0
	ELSE
	IFD	AUTOPICSUM
AutoStops:	DC.L	AUTOPICSUM,0
	ELSE
	IFD	AUTOCOL
; 3.0, the ColecoVision: tools/cvbase.py's Mesen frames, the keypad plan in AmgColeco.asm
	IFD	AUTOCOLSEQ
; AUTOCOLSEQ=<frame>: 60 frames in a row from there (Spy Hunter's edges, frame by frame)
AutoStops:
AmgSeqN	SET	AUTOCOLSEQ
	REPT	60
	DC.L	AmgSeqN
AmgSeqN	SET	AmgSeqN+1
	ENDR
	DC.L	0
	ELSE
	IFD	AUTOCOLLOGO
AutoStops:	DC.L	120,150,180,210,240,270,300,330,360,390,420,450,480,540,0	; a homebrew's opening logo
	ELSE
	IFD	AUTOCOLEARLY
AutoStops:	DC.L	300,600,700,800,850,900,950,1000,1100,1200,1500,0	; around the first key presses
	ELSE
	IFD	AUTOCOLSGMD
AutoStops:	DC.L	1500,1560,1620,1680,1700,1720,1740,1760,1780,1800,0	; (SGM: Uridium's stop)
	ELSE
	IFD	AUTOCD32
; CD32 keypad keys (ColecoPadKeys): a stop in each press of AutoCd32Plan, then the left shoulder
AutoStops:	DC.L	600,803,1003,1103,1203,1303,1450,1600,0
	ELSE
	IFD	AUTOCOLSHORT
AutoStops:	DC.L	300,1800,0	; real A1200 pass: the title and play (AUTOFILE)
	ELSE
	IFD	AUTOCOLDENSE
AutoStops:	DC.L	1800,2000,2200,2400,2600,2800,3000,3200,3400,3600,0	; a hang's frame
	ELSE
AutoStops:	DC.L	300,1800,3600,0	; (Mesen has 60-3600: cvbase.py)
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ELSE
	IFD	AUTOMM
; Micro Machines into a race, as scratchpad mmrace.lua does in Mesen: from frame 400 every 90
; frames Left for 4 frames and button 1 (with Start) at 45-48; from 1800 button 1 held.
AutoStops:	DC.L	150,300,450,600,750,900,1050,1200,1350,1500,1650,1800,1950,2100,2250
		DC.L	2400,2550,2700,2850,3000,3150,3300,3450,3600,0
	ELSE
	IFD	AUTODEL
AutoStops:	DC.L	200,400,600,800,1000,1200,0
	ELSE
	IFD	AUTOTMS
; TMS9918 modes (Black Sea Treasure Hunters, GG): the start-up menu, then button 1 and Start
; presses (AUTOPAD's plan below) towards the title and the game
AutoStops:	DC.L	300,560,800,1040,1280,1520,0
	ELSE
	IFD	AUTOEARLY
AutoStops:	DC.L	1,2,3,4,8,12,14,16,20,40,80,160,300,0	; start-up traces
	ELSE
	IFD	AUTOWOLFQ
; Wolfchild with Save / Load Frozen (AUTOCYCLE "!Z" / "!Y" / "!C"): the run leaves at frame
; AUTOWOLFQ, in the middle of the logo's build-up; after Continue the first stops show the rest
AutoStops:	DC.L	1,2,3,30,60,AUTOWOLFQ,0
	ELSE
	IFD	AUTOWOLF
; Wolfchild (Europe) (GG): the title logo, built up from frame ~1400 (2.2 read-ahead buffer,
; AmgRdAhead.asm); Mesen's frames for it in build/coach-evidence/wolf (t-f1500 ...)
AutoStops:	DC.L	1440,1500,1800,2100,2400,0
	ELSE
AutoStops:	DC.L	300,600,1200,1800,0
	ENDC
	ENDC				; (AUTOWOLFQ)
	ENDC				; (AUTOCOL)
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC				; (AUTOAHI)
	ENDC				; (AUTOOPT)
	IFD	AUTOPAD
; from, to (frames), bits of port $DC pressed: bit 4 button 1, bit 5 button 2
	IFD	AUTOCAND
; the 50 Hz candidates as tools/timing_cand.lua presses them in Mesen: button 1 for 6 frames
AutoPadPlan:	DC.L	400,406,$10, 700,706,$10, 1000,1006,$10, 1300,1306,$10, 1500,1506,$10, 0
	ELSE
	IFD	AUTOTMS
AutoPadPlan:	DC.L	400,405,$10, 640,645,$10, 880,885,$10, 1120,1125,$10, 1360,1365,$10, 0
	ELSE
	IFD	AUTOOASIS
AutoPadPlan:	DC.L	4800,4805,$20, 4900,4905,$20, 5000,5120,$04, 5130,5135,$20, 5250,5255,$20
		DC.L	5350,5355,$20, 0
	ELSE
	IFD	AUTOMM
	IFD	AUTOMM2
; Micro Machines 2 (GG) into a race, as build/mm2 plan b in Mesen: AUTOMM's presses to the
; "Change name?" question, Right (with button 1) for NO, then button 1 every 90 frames and
; held from 1800.
AutoPadPlan:
		DC.L	400,403,$04, 445,448,$10, 490,493,$04, 535,538,$10, 580,583,$04, 625,628,$10
		DC.L	670,673,$04, 715,718,$10, 760,763,$04, 805,808,$10, 850,853,$04, 895,898,$10
		DC.L	940,943,$04, 985,988,$10, 1030,1033,$04, 1075,1078,$18, 1120,1123,$10, 1210,1213,$10
		DC.L	1300,1303,$10, 1390,1393,$10, 1480,1483,$10, 1570,1573,$10, 1660,1663,$10, 1750,1753,$10
		DC.L	1800,99999,$10
		DC.L	0
	ELSE
AutoPadPlan:
		DC.L	400,403,$04, 445,448,$10, 490,493,$04, 535,538,$10, 580,583,$04, 625,628,$10
		DC.L	670,673,$04, 715,718,$10, 760,763,$04, 805,808,$10, 850,853,$04, 895,898,$10
		DC.L	940,943,$04, 985,988,$10, 1030,1033,$04, 1075,1078,$10, 1120,1123,$04, 1165,1168,$10
		DC.L	1210,1213,$04, 1255,1258,$10, 1300,1303,$04, 1345,1348,$10, 1390,1393,$04, 1435,1438,$10
		DC.L	1480,1483,$04, 1525,1528,$10, 1570,1573,$04, 1615,1618,$10, 1660,1663,$04, 1705,1708,$10
		DC.L	1750,1753,$04, 1795,1798,$10, 1800,99999,$10
		DC.L	0
	ENDC
	ELSE
AutoPadPlan:	DC.L	320,330,$20, 700,710,$10, 0
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC				; (AUTOCAND)
	ENDC				; (AUTOBTTF)
	ENDC				; (AUTOSHOW)
AutoMark:	DC.B	"@F"
AutoDigits:	DC.B	"0000",10,0
AutoStartText:	DC.B	"@START",10,0
AutoEndText:	DC.B	"@END",10,0
AutoErrText:	DC.B	"@ERR ",0
AutoNL:		DC.B	10,0
	IFD	AUTODUMP
AutoIrqs:	DC.L	0
AutoStatRd:	DC.L	0
AutoStat7:	DC.L	0
	IFD	AUTORAM
AutoRamMark:	DC.B	"@M ",0
	ENDC
AutoLine:	DC.B	"@R "
	DS.B	512
	ENDC
AutoFailed:	DC.B	0
	CNOP	0,4
	IFD	AUTOA2CHK
; Test (follow-up job 3, Gunstar's sky after Load Frozen): Load Frozen rebuilds the VDP data
; pointer A2 from DirVRAM. A ring of the last 16 control port writes and the frame steps (each:
; frame, CurLine, (A3), value, kind (00 frame step, 01 $BF write), port $BE's handler mode
; (01 VRAM), A2 - VRAM, DirVRAM; A2 checked before v0.8's handler), printed by "!D" as
; "@R A2 ..." lines, the last one Debug's A2 (as Esc left it).
AutoA2Frame:
	MOVEM.L	D0-D2/A0-A2,-(SP)
	CMP.L	#AutoA2BF,Outs+$BF*4
	BEQ.S	.hk
	MOVE.L	Outs+$BF*4,AutoA2OBF
	MOVE.L	#AutoA2BF,Outs+$BF*4
.hk:	LEA	Regs,A0
	MOVE.L	AutoA2Ptr,A1
	MOVE.L	AutoFrames,(A1)+
	MOVE.W	CurLine(A0),(A1)+
	MOVE.W	(A0),(A1)+
	CLR.B	(A1)+
	CLR.B	(A1)+
	SF	(A1)
	CMP.L	#AmgOutBEa,Outs+$BE*4
	BNE.S	.m
	ST	(A1)
.m:	ADDQ.W	#2,A1
	MOVE.L	Bufer+10*4(A0),D0
	SUB.L	#VRAM,D0
	MOVE.W	D0,(A1)+
	MOVE.W	DirVRAM(A0),(A1)+
	CMP.L	#AutoA2End,A1
	BCS.S	.s
	LEA	AutoA2Ring,A1
.s:	MOVE.L	A1,AutoA2Ptr
	MOVEM.L	(SP)+,D0-D2/A0-A2
	RTS
; port $BF (JSR'd from the OUT: D1.B the value, A4 free, no stack: A7 is the Z80 page pointer)
	CNOP	0,4
AutoA2BF:
	MOVE.L	AutoA2Ptr,A4
	MOVE.L	AutoFrames,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)+
	MOVE.B	D1,(A4)+
	MOVE.B	#1,(A4)+
	SF	(A4)
	CMP.L	#AmgOutBEa,Outs+$BE*4
	BNE.S	.m
	ST	(A4)
.m:	ADDQ.W	#2,A4
	MOVE.L	A2,(A4)
	SUB.L	#VRAM,(A4)
	MOVE.W	2(A4),(A4)+
	MOVE.W	DirVRAM(A3),(A4)+
	CMP.L	#AutoA2End,A4
	BCS.S	.s
	LEA	AutoA2Ring,A4
.s:	MOVE.L	A4,AutoA2Ptr
	MOVE.L	AutoA2OBF,A4
	JMP	(A4)
; "!D": the ring, oldest first, then Debug's A2
AutoA2Print:
	MOVEM.L	D0-D3/A0-A2,-(SP)
	MOVE.L	AutoA2Ptr,A2
	MOVEQ	#16-1,D3
.e:	LEA	AutoA2Tx+6,A1
	MOVE.L	(A2)+,D1
	BSR	AutoA2H8
	MOVE.W	(A2)+,D0
	BSR	AutoA2H4
	MOVE.W	(A2)+,D0
	BSR	AutoA2H4
	MOVE.W	(A2)+,D0
	BSR	AutoA2H4
	MOVE.W	(A2)+,D0
	BSR	AutoA2H4
	MOVE.W	(A2)+,D0
	BSR	AutoA2H4
	MOVE.W	(A2)+,D0
	BSR	AutoA2H4
	BSR	AutoA2Out
	CMP.L	#AutoA2End,A2
	BCS.S	.n
	LEA	AutoA2Ring,A2
.n:	DBF	D3,.e
	LEA	AutoA2Tx+6,A1
	MOVE.L	#$EEEEEEEE,D1
	BSR	AutoA2H8
	LEA	Regs,A0
	MOVE.W	CurLine(A0),D0
	BSR	AutoA2H4
	MOVE.W	(A0),D0
	BSR	AutoA2H4
	MOVEQ	#0,D0
	BSR	AutoA2H4
	MOVE.L	Outs+$BE*4,D1
	BSR	AutoA2H8
	MOVE.L	Debug+10*4,D0
	SUB.L	#VRAM,D0
	BSR	AutoA2H4
	MOVE.W	DirVRAM(A0),D0
	BSR	AutoA2H4
	BSR	AutoA2Out
	MOVEM.L	(SP)+,D0-D3/A0-A2
	RTS
AutoA2Out:
	MOVE.B	#10,(A1)+
	CLR.B	(A1)
	LEA	AutoA2Tx,A0
	BRA	AutoPuts
AutoA2H8:
	SWAP	D1
	MOVE.W	D1,D0
	BSR.S	AutoA2H4
	SWAP	D1
	MOVE.W	D1,D0
AutoA2H4:
	MOVEQ	#4-1,D2
.n:	ROL.W	#4,D0
	MOVE.W	D0,-(SP)
	AND.W	#$F,D0
	MOVE.B	AutoA2Dig(PC,D0.W),(A1)+
	MOVE.W	(SP)+,D0
	DBF	D2,.n
	MOVE.B	#" ",(A1)+
	RTS
AutoA2Dig:	DC.B	"0123456789ABCDEF"
	CNOP	0,4
AutoA2OBF:	DC.L	0
AutoA2Ptr:	DC.L	AutoA2Ring
AutoA2Ring:	DS.B	16*16
AutoA2End:
AutoA2Tx:	DC.B	"@R A2 "
	DS.B	64
	CNOP	0,4
	ENDC

	IFD	AUTOFILE
; test (real A1200): "@N <cartridge>" and the play's buffered lines appended to
; PROGDIR:autolog.txt, then the buffer emptied. OS alive (AmgColDone). All registers kept.
AutoFSave:
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	MOVE.L	_DosBase,A6
	MOVE.L	#AutoFName,D1
	MOVE.L	#1005,D2		; MODE_OLDFILE
	JSR	-30(A6)
	MOVE.L	D0,D4
	BNE.S	.end
	MOVE.L	#AutoFName,D1
	MOVE.L	#1006,D2		; MODE_NEWFILE
	JSR	-30(A6)
	MOVE.L	D0,D4
	BEQ.S	.x
	BRA.S	.w
.end:	MOVE.L	D4,D1
	MOVEQ	#0,D2
	MOVEQ	#1,D3			; OFFSET_END
	JSR	-66(A6)			; Seek
.w:	LEA	FileNom,A0		; "@N <name>"
	MOVE.L	A0,A1
.l:	TST.B	(A1)+
	BNE.S	.l
	SUBQ.L	#1,A1
	MOVE.L	D4,D1
	MOVE.L	#AutoFNTx,D2
	MOVEQ	#3,D3
	JSR	-48(A6)			; Write
	MOVE.L	D4,D1
	MOVE.L	#FileNom,D2
	MOVE.L	A1,D3
	SUB.L	#FileNom,D3
	JSR	-48(A6)
	MOVE.L	D4,D1
	MOVE.L	#AutoFNl,D2
	MOVEQ	#1,D3
	JSR	-48(A6)
	MOVE.L	D4,D1
	MOVE.L	#AutoFBuf,D2
	MOVE.L	AutoFP,D3
	SUB.L	D2,D3
	BEQ.S	.c
	JSR	-48(A6)
.c:	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	MOVE.L	#AutoFBuf,AutoFP
	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	RTS
AutoFP:		DC.L	AutoFBuf
AutoFName:	DC.B	"PROGDIR:autolog.txt",0
AutoFNTx:	DC.B	"@N "
AutoFNl:	DC.B	10
	CNOP	0,4
	SECTION	AutoFileBss,BSS
	IFND	AUTOFILEMAX
AUTOFILEMAX=2000000			; (Spy Hunter's 60 pictures: -DAUTOFILEMAX=14000000)
	ENDC
AutoFBuf:	DS.B	AUTOFILEMAX
AutoFBufE:
	SECTION	AutoTestCode,CODE
	ENDC

	IFD	AUTOCD32
; test: the CD32 byte as AmgReadCD32 gave it (bit 1 Play, 2 left shoulder, 3 forward, 4 green,
; 5 yellow, 6 red, 7 blue) with AutoCd32Plan's buttons ORed in over their frames. D0.B in/out.
AutoCd32In:
	MOVEM.L	D1-D3/A0,-(SP)
	MOVE.B	D0,AutoCd32Raw
	MOVE.L	AutoFrames,D1
	LEA	AutoCd32Plan,A0
.p:	MOVE.L	(A0)+,D2
	BEQ.S	.e
	MOVE.L	(A0)+,D3
	CMP.L	D2,D1
	BCS.S	.n
	CMP.L	D3,D1
	BHI.S	.n
	OR.B	3(A0),D0
.n:	ADDQ.L	#4,A0
	BRA.S	.p
.e:	MOVE.B	D0,AutoCd32Now
	MOVEM.L	(SP)+,D1-D3/A0
	RTS
; from, to, buttons: green (1), yellow (2), Play (*), forward shoulder (#), red, left shoulder
AutoCd32Plan:
	DC.L	800,806,$10
	DC.L	1000,1006,$20
	DC.L	1100,1106,$02
	DC.L	1200,1206,$08
	DC.L	1300,1306,$40
	DC.L	1500,1506,$04
	DC.L	0
; "@R PAD <read> <with the plan> <keypad 1 from pad 1's buttons> <keypad 1's keys>" (hex)
AutoCd32Line:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	LEA	AutoCd32Tx+7,A1
	MOVE.B	AutoCd32Raw,D0
	BSR.S	.h2
	MOVE.B	AutoCd32Now,D0
	BSR.S	.h2
	MOVE.W	AmgColPadB1,D0
	BSR.S	.h4
	MOVE.W	AmgColKeys,D0
	BSR.S	.h4
	MOVE.B	#10,-1(A1)
	CLR.B	(A1)
	LEA	AutoCd32Tx,A0
	BSR	AutoPuts
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
.h4:	ROR.W	#8,D0
	BSR.S	.h2
	SUBQ.L	#1,A1
	ROR.W	#8,D0
.h2:	MOVEQ	#2-1,D2
.d:	ROL.B	#4,D0
	MOVEQ	#15,D1
	AND.B	D0,D1
	MOVE.B	.x(PC,D1.W),(A1)+
	DBF	D2,.d
	MOVE.B	#" ",(A1)+
	RTS
.x:	DC.B	"0123456789ABCDEF"
AutoCd32Raw:	DC.B	0
AutoCd32Now:	DC.B	0
AutoCd32Tx:	DC.B	"@R PAD "
	DS.B	32
	CNOP	0,4
	ENDC
