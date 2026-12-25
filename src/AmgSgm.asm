; AmgSgm.asm: the Super Game Module (AMG_CVSGM, 3.0: the owner, 16 Dec 2026; docs/plan-coleco.md,
; step 5). INCLUDEd at the end of AmgColeco.asm: the last hunks, so nothing else moves; it is
; reached through same-size hooks only.
;
; Opcode's expansion box: 32K of RAM and an AY-3-8910 (MAME 0.289's sgm.cpp / coleco.cpp and
; Gearcoleco agree on all of it):
;   port $53 out, bit 0: 1 = its 24K at $2000-$7FFF (over the console's 1K and its mirrors)
;   port $7F out, bit 1: 0 = its 8K at $0000-$1FFF in place of the BIOS
;   port $50 out: the AY's register number (a byte with the high nibble not 0 deselects it),
;   $51 out: the register, $52 in: the register read back (AY-3-8910 masks; $FF deselected)
; Exact 8-bit port numbers. Power ON: both off, the AY deselected, its registers 0 (MAME's
; ay8910_reset_ym), the RAM clear. The console's 1K keeps its bytes while the SGM's RAM is over
; it. With the 24K on the RAM there is plain, so the mirror's hooks go out (AmgMrSwap): an SGM
; game pays nothing for them, and they don't write its RAM's bytes into the console's 1K. A
; switch that changes the page the Z80's PC or SP is in moves A5/A7 or A6 with it (Juan's own
; way, as in IN00; AmgStack's AmgSpSet).
; ColecoSGM = 0 in AmiMasterGear.config: no SGM (a bare console: its ports read $FF and do
; nothing). Default 1: fitted. A game that never switches it on runs as on a bare console.
;
; Sound: the AY (AmgAy.asm) on AHI is added to AmgAhiChip's samples (AmgSgmAhiR). On Paula, once
; a game has written the AY (AmgAyUsed), voice 3 plays a stream made here, the AY and the
; SN76489's noise mixed (AmgSgmPaula); the SN76489's tones stay on voices 0-2 as ever. Until
; then, and for every other game, Paula is as before.
; AMG_SGMBOTH (3.1, the owner, 25 Dec 2026: the sound came from the left speaker only, voice 3's
; side): voice 2 (right) plays the same blocks as voice 3, started together with it and at the
; same period, so they stay in step; the SN76489's tone 2, whose voice it was, is mixed into the
; stream (AmgSgmT2). Tones 0 and 1 stay on voice 0 (left) and 1 (right). The bytes of the stream
; are 3.0's while tone 2 is silent.

	IFND	AMG_SPREAD
	FAIL	AMG_CVSGM needs AMG_SPREAD (AmgSpSet)
	ENDC
	IFND	AMG_CVMIRROR
	FAIL	AMG_CVSGM needs AMG_CVMIRROR (AmgMrSwap, AmgMrCv)
	ENDC
	IFND	AMG_CVMEGA
	FAIL	AMG_CVSGM needs AMG_CVMEGA (AmgCmgInit)
	ENDC
	IFND	AMG_AHI
	FAIL	AMG_CVSGM needs AMG_AHI (TocaPSG's AmgAhiToca, AhiLeave)
	ENDC

SGM_PER	=227		; Paula's period for the stream (15.6 kHz on a PAL Amiga)
SGM_RB	=512		; bytes a ring block (N a frame at most)
SGM_NB	=8		; blocks in the ring

	SECTION	AmgSgmCode,CODE

; ---- the config's ColecoSGM line, once (after AmgColCfg has read the file). Keeps every register.
AmgSgmCfg:
	TST.B	AmgSgmCfgDn
	BNE.S	.r
	MOVEM.L	D0-D1/A0-A1,-(SP)
	ST	AmgSgmCfgDn
	LEA	AmgColCfgT,A0
.line:	MOVE.B	(A0),D0
	BEQ.S	.x
	CMP.B	#" ",D0
	BEQ.S	.sk
	CMP.B	#9,D0
	BEQ.S	.sk
	LEA	AmgSgmCfgK,A1
	JSR	AmgColKey
	BEQ.S	.next
	CMP.B	#"0",(A0)
	SNE	AmgSgmOn
.next:	MOVE.B	(A0)+,D0
	BEQ.S	.x
	CMP.B	#10,D0
	BNE.S	.next
	BRA.S	.line
.sk:	ADDQ.L	#1,A0
	BRA.S	.line
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1
.r:	RTS

; ---- AmgColPortMir's JSR AmgColPorts (Power ON): those, then the SGM's ports on a ColecoVision
; with it fitted. The flags as AmgColPorts leaves them.
AmgSgmPorts:
	JSR	AmgColPorts
	BNE.S	.x			; Master System: as it was
	BSR	AmgSgmCfg
	TST.B	AmgSgmOn
	BEQ.S	.z
	MOVE.L	#AmgSgmO50,Outs+($50*4)
	MOVE.L	#AmgSgmO51,Outs+($51*4)
	MOVE.L	#AmgSgmO53,Outs+($53*4)
	MOVE.L	#AmgSgmO7F,Outs+($7F*4)
	MOVE.L	#AmgSgmI52,Ins+($52*4)
.z:	MOVEQ	#0,D0			; Z set: AmgPortMirror returns
.x:	RTS

; ---- Power ON (AmgMrCv): both off, the RAM clear, the AY as reset. Keeps every register.
AmgSgmPower:
	MOVEM.L	D0/A0,-(SP)
	SF	AmgSgmHi
	SF	AmgSgmLo
	LEA	AmgSgmRam,A0
	MOVE.W	#$8000/16-1,D0
.c:	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	DBF	D0,.c
	JSR	AmgAyReset
	MOVEM.L	(SP)+,D0/A0
	RTS

; ---- AmgCmgInit's CMP.L #$8000,D2 (AmgColMapInit, Power ON and Continue, after the pages; A3 =
; Regs, CreaTabPag follows): the SGM's pages over them, the mirror's hooks out under its 24K.
; Then that CMP. Keeps every register.
AmgSgmEnd:
	MOVEM.L	D0/D2/A0,-(SP)
	BSR	AmgSgmPag
	TST.B	AmgSgmHi
	BEQ.S	.x
	MOVEQ	#4,D2
	JSR	AmgMrSwap
.x:	MOVEM.L	(SP)+,D0/D2/A0
	CMP.L	#$8000,D2
	RTS

; PagRead / PagWrite of pages 0-3 from AmgSgmLo / AmgSgmHi (as AmgColMapInit has them when off).
; A3 = Regs. Uses D0/A0.
AmgSgmPag:
	LEA	AmgSgmRam,A0
	MOVE.L	A0,D0			; the block's offset is the Z80 address
	TST.B	AmgSgmLo
	BEQ.S	.l0
	MOVE.L	D0,PagRead+$00(A3)
	MOVE.L	D0,PagWrite+$00(A3)
	BRA.S	.l1
.l0:	MOVE.L	#AmgColBios,PagRead+$00(A3)
	MOVE.L	#NoRAM-$0000,PagWrite+$00(A3)
.l1:	TST.B	AmgSgmHi
	BEQ.S	.h0
	MOVE.L	D0,PagRead+$04(A3)
	MOVE.L	D0,PagRead+$08(A3)
	MOVE.L	D0,PagRead+$0C(A3)
	MOVE.L	D0,PagWrite+$04(A3)
	MOVE.L	D0,PagWrite+$08(A3)
	MOVE.L	D0,PagWrite+$0C(A3)
	RTS
.h0:	MOVE.L	#AmgColFF-$2000,PagRead+$04(A3)
	MOVE.L	#AmgColFF-$4000,PagRead+$08(A3)
	MOVE.L	#IRAM+$2000-$6000,PagRead+$0C(A3)
	MOVE.L	#NoRAM-$2000,PagWrite+$04(A3)
	MOVE.L	#NoRAM-$4000,PagWrite+$08(A3)
	MOVE.L	#IRAM+$2000-$6000,PagWrite+$0C(A3)
	RTS

; A port switch: the pages, then Restas / Desbor of pages 0-3 as CreaTabPag8 makes them. On the
; private stack (A7 saved). Uses D0-D2/A0-A2.
AmgSgmMap:
	BSR	AmgSgmPag
	LEA	PagRead(A3),A0
	LEA	Restas(A3),A1
	LEA	Desbor(A1),A2
	MOVEQ	#0,D1
	MOVEQ	#4-1,D0
.p:	MOVE.L	(A0)+,D2
	MOVE.W	D2,(A1)
	ADDQ.W	#8,A1
	ADD.L	D1,D2
	ADDQ.L	#1,D2
	MOVE.L	D2,(A2)+
	ADD.L	#$1FFF,D2
	MOVE.L	D2,(A2)+
	ADD.L	#$2000,D1
	DBF	D0,.p
	RTS

; ---- the Z80's ports (Juan's JSR, A7 on a Restas entry: (A7) the return, 4(A7) the entry's word;
; A3 = Regs; D1 = the byte): no stack, D0/D2 and the Z80's registers kept; D1, A4 free.

; The PC before a switch (A5 through the old pages: 4(A7) is the old page's word)
SGMPC	MACRO
	MOVE.W	A5,D1
	SUB.W	4(A7),D1
	MOVE.W	D1,AmgSgmPc
	ENDM

; After a switch: the PC's and SP's host addresses through the new pages when they are below \1
; (the top of what changed). Uses D1, A4.
SGMRE	MACRO
	MOVEQ	#0,D1
	MOVE.W	AmgSgmPc,D1
	CMP.W	#\1,D1
	BCC.S	.s\@
	CogePag	D1,A5			; A5 = the PC through its page, D1 = the page
	MOVE.L	(A7),A4
	LEA	Restas-4(A3,D1.W*8),A7
	MOVE.L	A4,(A7)
.s\@:	CMP.W	#\1,D0			; the SP
	BCC.S	.x\@
	MOVE.L	(A7)+,AmgSgmRet		; A7 on its Restas entry: AmgSpSet's JSR slot
	JSR	AmgSpSet
	MOVE.L	AmgSgmRet,-(A7)
.x\@:	MOVEQ	#0,D1
	ENDM

; OUT ($53),r: bit 0, the 24K
AmgSgmO53:
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmAcc		; test: every access to the SGM's ports
	ENDC
	AND.B	#1,D1
	SNE	D1
	CMP.B	AmgSgmHi,D1
	BEQ	.x
	MOVE.B	D1,AmgSgmHi
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmCnt
	ENDC
	SGMPC
	MOVE.L	A7,AmgSgmA7
	LEA	AmgSgmStk,A7
	MOVEM.L	D0/D2/A0-A2,-(A7)
	BSR	AmgSgmMap
	MOVEQ	#0,D2			; off: the mirror's hooks back in
	TST.B	AmgSgmHi
	BEQ.S	.m
	MOVEQ	#4,D2			; on: out
.m:	JSR	AmgMrSwap
	MOVEM.L	(A7)+,D0/D2/A0-A2
	MOVE.L	AmgSgmA7,A7
	SGMRE	$8000
.x:	MOVEQ	#0,D1
	RTS

; OUT ($7F),r: bit 1 clear, the 8K in place of the BIOS
AmgSgmO7F:
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmAcc		; test: every access to the SGM's ports
	ENDC
	AND.B	#2,D1
	SEQ	D1
	CMP.B	AmgSgmLo,D1
	BEQ	.x
	MOVE.B	D1,AmgSgmLo
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmCnt
	ENDC
	SGMPC
	MOVE.L	A7,AmgSgmA7
	LEA	AmgSgmStk,A7
	MOVEM.L	D0/D2/A0-A2,-(A7)
	BSR	AmgSgmMap
	MOVEM.L	(A7)+,D0/D2/A0-A2
	MOVE.L	AmgSgmA7,A7
	SGMRE	$2000
.x:	MOVEQ	#0,D1
	RTS

; OUT ($50),r: the AY's register number (selected while the high nibble is 0)
AmgSgmO50:
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmAcc		; test: every access to the SGM's ports
	ENDC
	MOVE.B	D1,AmgAyLatch
	MOVEQ	#0,D1
	RTS

; OUT ($51),r: the register (only while selected), and into the log with its line (AmgAy.asm)
AmgSgmO51:
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmAcc		; test: every access to the SGM's ports
	ENDC
	MOVE.L	D0,AmgSgmD0
	MOVEQ	#0,D0
	MOVE.B	AmgAyLatch,D0
	CMP.B	#$10,D0
	BCC.S	.x
	LEA	AyRegs,A4
	MOVE.B	D1,(A4,D0.W)
	ST	AmgAyUsed
	MOVE.L	AyLogP,A4
	CMP.L	#AyLogEnd,A4
	BCC.S	.f
	MOVE.W	CurLine(A3),(A4)+
	MOVE.B	D0,(A4)+
	MOVE.B	D1,(A4)+
	MOVE.L	A4,AyLogP
	BRA.S	.x
.f:	ST	AyLogFull		; full: the frame's last writes at its end
.x:	MOVE.L	AmgSgmD0,D0
	MOVEQ	#0,D1
	RTS

; IN r,($52): the register as an AY-3-8910 gives it back
AmgSgmI52:
	IFD	AUTOCOLDBG
	ADDQ.L	#1,AmgSgmAcc		; test: every access to the SGM's ports
	ENDC
	MOVEQ	#0,D1
	MOVE.B	AmgAyLatch,D1
	CMP.B	#$10,D1
	BCC.S	.ff
	LEA	AyRegs,A4
	ADD.L	D1,A4
	MOVE.B	(A4),D1
	AND.B	16(A4),D1		; AyMask
	RTS
.ff:	MOVE.L	#$FF,D1
	RTS

; ---- save states (AmgColFznSave: the CVRM chunk's last byte, its CanviChunk, then this chunk).
; "CVRM"'s last byte: 1 = a "CVSG" chunk follows (0: 3.0 test 1 and 2 states, no SGM). "CVSG":
; its version (1), $53's and $7F's switches, the AY (registers, masks, its model's state), the
; 32K RAM.
AmgSgmFznS:
	MOVE.B	#1,(A1)+
	JSR	CanviChunk
	MOVEM.L	D0/A0,-(SP)
	MOVE.L	#"CVSG",(A1)+
	CLR.L	(A1)+
	MOVE.B	#1,(A1)+
	MOVE.B	AmgSgmHi,(A1)+
	MOVE.B	AmgSgmLo,(A1)+
	CLR.B	(A1)+
	LEA	AyRegs,A0
	MOVE.W	#(AyStateEnd-AyRegs)/2-1,D0
.a:	MOVE.W	(A0)+,(A1)+
	DBF	D0,.a
	LEA	AmgSgmRam,A0
	MOVE.W	#$8000/4-1,D0
.c:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.c
	JSR	CanviChunk
	MOVEM.L	(SP)+,D0/A0
	RTS

; Load (AmgColFznLoad's CMP.L #"CVRM",(A1)): "CVSG" taken, then on to Juan's FznSkip; "CVRM" with
; no CVSG after it (its last byte 0): the SGM as at Power ON; then that CMP.
AmgSgmFznL:
	CMP.L	#"CVSG",(A1)
	BEQ.S	.sg
	CMP.L	#"CVRM",(A1)
	BNE.S	.x
	TST.B	8+$2000+3(A1)
	BNE.S	.x
	BSR	AmgSgmPower		; an older state: no SGM in it
.x:	CMP.L	#"CVRM",(A1)
	RTS
.sg:	ADDQ.L	#8,SP			; not back to AmgColFznLoad or its caller: to FznSkip
	MOVEM.L	D0/A0/A2,-(SP)
	LEA	8(A1),A0
	CMP.B	#1,(A0)+
	BNE.S	.v
	MOVE.B	(A0)+,AmgSgmHi
	MOVE.B	(A0)+,AmgSgmLo
	ADDQ.L	#1,A0
	LEA	AyRegs,A2
	MOVE.W	#(AyStateEnd-AyRegs)/2-1,D0
.a:	MOVE.W	(A0)+,(A2)+
	DBF	D0,.a
	MOVE.L	#AyLog,AyLogP
	SF	AyLogFull
	LEA	AmgSgmRam,A2
	MOVE.W	#$8000/4-1,D0
.c:	MOVE.L	(A0)+,(A2)+
	DBF	D0,.c
.v:	MOVEM.L	(SP)+,D0/A0/A2
	JMP	FznSkip

; ---- AHI (AmgAhi's JSR AmgColAhiRender): the SN76489, then the AY added (once it is used).
; Uses D0-D7/A0-A5.
AmgSgmAhiR:
	TST.B	AmgColOn
	BNE.S	.cv
	JMP	AhiChipRender
.cv:	JSR	AhiChipRenderT		; (D6: the span)
	TST.B	AmgAyUsed
	BEQ.S	.x
	MOVE.W	AhiN,AyN
	BEQ.S	.x
	CMP.W	#AY_MAXN,AyN
	BHI.S	.x
	JSR	AyRender
	LEA	AyBuf,A0
	LEA	AhiBuf,A1
	MOVE.W	AhiN,D7
	SUBQ.W	#1,D7
.l:	MOVEQ	#0,D0
	MOVE.W	(A0)+,D0
	BSR	AmgSgmHp
	MOVE.L	D0,D3
	MOVE.W	(A1),D0
	EXT.L	D0
	ADD.L	D3,D0
	BSR	AmgSgmClip
	MOVE.W	D0,(A1)+
	MOVE.W	(A1),D0
	EXT.L	D0
	ADD.L	D3,D0
	BSR	AmgSgmClip
	MOVE.W	D0,(A1)+
	DBF	D7,.l
.x:	RTS

; the high-pass (as AmgAhiChip's: y -= y / 256 a sample): D0 = in -> out. Uses D1-D2.
AmgSgmHp:
	MOVE.L	AmgSgmDc,D1
	MOVE.L	D1,D2
	ASR.L	#8,D2
	SUB.L	D2,D0
	ADD.L	D0,D1
	MOVE.L	D1,AmgSgmDc
	RTS
; D0 to -32768 .. 32767
AmgSgmClip:
	CMP.L	#32767,D0
	BLE.S	.a
	MOVE.L	#32767,D0
.a:	CMP.L	#-32768,D0
	BGE.S	.b
	MOVE.L	#-32768,D0
.b:	RTS

; ---- TocaPSG (Main's JMP, once a frame after the wait; D0-D1/A6 free as AmgPsgPlay's, the rest
; kept): a ColecoVision game that has written the AY, on Paula: the stream; else as before.
AmgSgmToca:
	IFD	AUTOAYREC
	BSR	AmgSgmSnLog		; test: this frame's SN76489 registers and the ring's state
	ENDC
	TST.B	AmgColOn
	BEQ.S	.std
	TST.B	AmgAyUsed
	BEQ.S	.std
	IFD	AMG_AHI
	TST.B	AhiOn
	BEQ.S	.pa
	TST.B	AhiGone
	BEQ.S	.std
	ENDC
.pa:	BRA	AmgSgmPaula
.std:	TST.B	AmgSgmPaOn
	BEQ.S	.go
	BSR	AmgSgmPaStop
.go:
	IFD	AMG_AHI
	JMP	AmgAhiToca
	ELSE
	JMP	AmgPsgPlay
	ENDC

; ---- Main's AhiLeave's MOVE.B Filtro,D7 (the machine given back to the OS): the stream and its
; interrupt off first. Then that MOVE.
AmgSgmLeave:
	TST.B	AmgSgmPaOn
	BEQ.S	.x
	MOVE.L	A6,-(SP)
	BSR	AmgSgmPaStop
	MOVE.L	(SP)+,A6
.x:	MOVE.B	Filtro,D7
	RTS

; ---- the stream off: AUD3's interrupt and DMA, the level 4 vector back, AmgPsgPlay told that no
; noise sample is on voice 3. Uses A6.
AmgSgmPaStop:
	LEA	$DFF000,A6
	MOVE.W	#$0400,$9A(A6)
	IFD	AMG_SGMBOTH
	MOVE.L	D0,-(SP)		; voice 2 back to its tone wave (InitPSG's), silent till the next frame
	MOVEQ	#6,D0			; (the stream's period is a line)
	BSR	AmgSgmQuiet
	MOVE.L	(SP)+,D0
	MOVE.L	#ONDA,$C0(A6)
	MOVE.W	#1,$C4(A6)
	MOVE.W	#$8004,$96(A6)
	ELSE
	MOVE.W	#$0008,$96(A6)
	ENDC
	MOVE.W	#$0400,$9C(A6)
	MOVE.L	A0,-(SP)
	MOVE.L	VBRPun,A0
	MOVE.L	AmgSgmV70,$70(A0)
	MOVE.L	(SP)+,A0
	SF	AmgSgmPaOn
	MOVE.B	#$FF,AmgPsgMode
	RTS

	IFD	AMG_SGMBOTH
; voices 2 and 3 off and stopped, D0 lines waited. Paula only stops a voice after the second byte
; of a word, and only with its interrupt bit set (the HRM's audio state diagram); the byte playing
; now takes the rest of its period, those after it 124 clocks. A6 = $DFF000. Uses D0.
AmgSgmQuiet:
	MOVE.W	#$000C,$96(A6)
	MOVE.W	#0,$C8(A6)
	MOVE.W	#0,$D8(A6)
	MOVE.W	#124,$C6(A6)
	MOVE.W	#124,$D6(A6)
	MOVE.W	#$8600,$9C(A6)		; (their interrupts are off)
	MOVE.L	D1,-(SP)
.lines:	MOVE.B	$06(A6),D1		; VHPOSR: the line
.line:	CMP.B	$06(A6),D1
	BEQ.S	.line
	DBF	D0,.lines
	MOVE.L	(SP)+,D1
	RTS
	ENDC

; ---- AUD3's interrupt (level 4; AmiMSX's FMXAud, z00p): Paula has just taken the block queued
; last time and plays it; queue the one after it, or the same again if the frame has not written
; it yet (late: a block repeats instead of a jump).
	CNOP	0,4
AmgSgmAud:
	MOVEM.L	D0/A0,-(SP)
	IFD	AUTOSGMSYNC
	MOVE.W	$DFF01E,D0		; test: voices 2 and 3 take their blocks at the same moment?
	AND.W	#$0600,D0		; (both ask for the interrupt here: AutoSpdLine prints the counts)
	CMP.W	#$0600,D0
	BEQ.S	.sync
	ADDQ.W	#1,AmgSgmApart
.sync:	ADDQ.W	#1,AmgSgmInts
	MOVE.W	#$0200,$DFF09C
	ENDC
	BTST	#2,$DFF01F-1		; INTREQR bit 10 (AUD3)?
	BEQ.S	.x
	MOVE.W	#$0400,$DFF09C
	MOVE.W	AmgSgmQd,D0
	MOVE.W	D0,AmgSgmPl
	ADDQ.W	#1,D0
	AND.W	#SGM_NB-1,D0
	CMP.W	AmgSgmWr,D0
	BNE.S	.q
	MOVE.W	AmgSgmPl,D0		; underrun: the same block again
	ADDQ.W	#1,AmgSgmUnder
.q:	MOVE.W	D0,AmgSgmQd
	LEA	AmgSgmLen,A0
	MOVE.W	(A0,D0.W*2),-(SP)
	MULU.W	#SGM_RB,D0
	LEA	AmgSgmRing,A0
	ADD.L	D0,A0
	IFD	AMG_SGMBOTH
	MOVE.L	A0,$DFF0C0		; voice 2 the same
	ENDC
	MOVE.L	A0,$DFF0D0
	MOVE.W	(SP)+,D0
	LSR.W	#1,D0
	IFD	AMG_SGMBOTH
	MOVE.W	D0,$DFF0C4
	ENDC
	MOVE.W	D0,$DFF0D4
.x:	MOVEM.L	(SP)+,D0/A0
	NOP
	RTE

; ---- the stream's frame (from AmgSgmToca). Voices 0-2: the SN76489's tones as AmgPsgPlay sets
; them. Voice 3: AyN samples of the AY plus the SN76489's noise into the next ring block.
AmgSgmPaula:
	MOVEM.L	D2-D7/A0-A5,AmgSgmSv
	LEA	$DFF000,A6
	TST.B	AmgPsgReady
	BNE.S	.rd
	JSR	AmgPsgMakeWhite		; once (AmgPsgAmiga)
.rd:	TST.B	AmgSgmPaOn
	BEQ.S	.st
	BTST	#2,$1C(A6)		; INTENAR bit 10: off since (a menu visit): start again
	BNE.S	.go
.st:	BSR	AmgSgmPaStart
; the tones (AmgPsgPlay's loop)
.go:	MOVEQ	#0,D0
	TST.B	DirPrefs+$0F		; screen: 0 PAL, else NTSC
	BNE.S	.ntsc
	TST.B	Regs+Consola
	BEQ.S	.pal
.ntsc:	MOVEQ	#1,D0
.pal:	OR.B	AmgPsgAmiga,D0
	LEA	AmgPsgK,A0
	MOVE.W	(A0,D0.W*2),AmgPsgKNow
	LEA	PSG_Tab,A0
	LEA	AmgPsgVol,A1
	LEA	$A0(A6),A2
	IFD	AMG_SGMBOTH
	MOVEQ	#2-1,D3			; tone 2: AmgSgmT2
	ELSE
	MOVEQ	#3-1,D3
	ENDC
.tone:	MOVE.W	(A0)+,D0
	AND.W	#$3FF,D0
	MOVEQ	#$0F,D1
	AND.B	(A0),D1
	ADDQ.L	#2,A0
	MOVE.B	(A1,D1.W),D1
	CMP.W	#8,D0
	BCC.S	.aud
	MOVEQ	#0,D1
	MOVEQ	#8,D0
.aud:	MULU.W	AmgPsgKNow,D0
	LSR.L	#8,D0
	MOVE.W	D0,6(A2)
	MOVE.W	D1,8(A2)
	LEA	$10(A2),A2
	DBF	D3,.tone
; N: the blocks ahead of Paula kept at 2-4 (the frame's real length, whatever it is, followed)
	MOVE.W	AmgSgmWr,D0
	SUB.W	AmgSgmPl,D0
	AND.W	#SGM_NB-1,D0
	MOVE.W	AmgSgmN,D1
	CMP.W	#2,D0
	BHI.S	.n1
	ADDQ.W	#1,D1
.n1:	CMP.W	#4,D0
	BLS.S	.n2
	SUBQ.W	#1,D1
.n2:	CMP.W	#SGM_RB,D1
	BLS.S	.n3
	MOVE.W	#SGM_RB,D1
.n3:	CMP.W	#128,D1
	BCC.S	.n4
	MOVE.W	#128,D1
.n4:
	IFD	AUTOAYREC
; test: N as a machine at full speed has it (15625 Hz / 59.92 frames a second = 260.76), so the
; recording keeps the game's tempo however slow the emulation runs (WinUAE's RTG rig: N at 512)
	MOVE.L	AmgSgmRtA,D1
	ADD.L	#26076,D1
	DIVU.W	#100,D1
	SWAP	D1
	MOVE.W	D1,AmgSgmRtA+2
	SWAP	D1
	EXT.L	D1
	ENDC
	IFD	AUTOPICSUM
	MOVE.W	#261,D1		; tests: every frame the same length, and always a free block
	MOVE.W	AmgSgmWr,AmgSgmPl
	ENDC
	MOVE.W	D1,AmgSgmN
	MOVE.W	AmgSgmWr,D2		; a free block?
	ADDQ.W	#1,D2
	AND.W	#SGM_NB-1,D2
	CMP.W	AmgSgmPl,D2
	BEQ	.full
; the AY
	MOVE.W	D1,AyN
	MOVE.L	AmgSgmSpan,D6
	JSR	AyRender
	IFD	AMG_SGMBOTH
	BSR	AmgSgmT2		; the SN76489's tone 2 added
	ENDC
; the noise from PSG_Tab (its rate and level as AmgPsgPlay takes them, once a frame)
	BSR	AmgSgmNzSet
; the mix, high-passed, to bytes
	MOVE.W	AmgSgmWr,D2
	MOVE.W	D2,D0
	MULU.W	#SGM_RB,D0
	LEA	AmgSgmRing,A1
	ADD.L	D0,A1
	LEA	AyBuf,A0
	MOVE.L	AmgSgmSpan,D6
	MOVE.W	AmgSgmN,D7
	SUBQ.W	#1,D7
	IFD	AMG_AYFAST
	JMP	AmgSgmMixF		; 3.1: the same bytes, the noise in runs (AmgAyFast.asm; the same 6 bytes)
	ELSE
.mx:	BSR	AmgSgmNz		; D3 = the noise, 0-8191
	MOVEQ	#0,D0
	ENDC
	MOVE.W	(A0)+,D0
	ADD.L	D3,D0
	BSR	AmgSgmHp
	ASR.L	#6,D0			; an AY channel at full: 128 apart (an SN tone: 255)
	CMP.L	#127,D0
	BLE.S	.c1
	MOVEQ	#127,D0
.c1:	CMP.L	#-128,D0
	BGE.S	.c2
	MOVEQ	#-128,D0
.c2:	MOVE.B	D0,(A1)+
	IFD	AMG_AYFAST
	NOP
	NOP
AmgSgmMixE	EQU	*
	ELSE
	DBF	D7,.mx
	ENDC
	IFD	AUTOAYREC
	MOVE.W	AmgSgmN,D0		; test: the block into the recording too
	SUB.W	D0,A1
	MOVE.L	AmgSgmRecP,A0
	SUBQ.W	#1,D0
.rc:	CMP.L	#AmgSgmRecE,A0
	BCC.S	.rx
	MOVE.B	(A1)+,(A0)+
	DBF	D0,.rc
.rx:	MOVE.L	A0,AmgSgmRecP
	ENDC
	MOVE.W	AmgSgmWr,D2
	LEA	AmgSgmLen,A0
	MOVE.W	AmgSgmN,(A0,D2.W*2)	; (the length first: AmgSgmAud reads it once Wr has moved)
	ADDQ.W	#1,D2
	AND.W	#SGM_NB-1,D2
	MOVE.W	D2,AmgSgmWr
	BRA.S	.out
.full:	ADDQ.W	#1,AmgSgmOver
	MOVE.L	#AyLog,AyLogP		; the frame's AY writes into the registers (not heard)
	SF	AyLogFull
	MOVE.W	Regs+CurLine,AyLine0
.out:	MOVEM.L	AmgSgmSv,D2-D7/A0-A5
	RTS

; the stream on: voice 3 off, the ring silent, block 0 playing, the vector, Paula on.
; A6 = $DFF000. Uses D0-D1/A0.
AmgSgmPaStart:
	MOVE.W	#$0400,$9A(A6)
	IFD	AMG_SGMBOTH
	MOVE.W	#150,D0			; the slowest noise's period: 146 lines (once, as the stream starts)
	BSR	AmgSgmQuiet
	ELSE
	MOVE.W	#$0008,$96(A6)
	ENDC
	LEA	AmgSgmRing,A0
	MOVE.W	#SGM_NB*SGM_RB/4-1,D0
.c:	CLR.L	(A0)+
	DBF	D0,.c
	TST.W	AmgSgmN
	BNE.S	.n
	MOVE.W	#312,AmgSgmN		; a PAL Amiga's frame (it follows the real one from here)
	MOVE.L	#3665,AmgSgmSpan	; the chip's ticks a Paula sample, 24.8: 3579545 x 227 / 16
	TST.B	AmgPsgAmiga		; / Paula's clock
	BEQ.S	.n
	MOVE.W	#262,AmgSgmN
	MOVE.L	#3632,AmgSgmSpan
.n:	CLR.W	AmgSgmPl
	CLR.W	AmgSgmQd
	MOVE.W	#1,AmgSgmWr
	MOVE.W	AmgSgmN,AmgSgmLen
	CLR.L	AmgSgmDc
	IFD	AMG_SGMBOTH
	CLR.L	AmgSgmT2L
	ENDC
	TST.B	AmgSgmPaOn
	BNE.S	.v
	MOVE.L	VBRPun,A0
	MOVE.L	$70(A0),AmgSgmV70
	MOVE.L	#AmgSgmAud,$70(A0)
.v:	MOVE.L	#AmgSgmRing,$D0(A6)
	MOVE.W	AmgSgmN,D0
	LSR.W	#1,D0
	MOVE.W	D0,$D4(A6)
	MOVE.W	#SGM_PER,$D6(A6)
	MOVE.W	#64,$D8(A6)
	IFD	AMG_SGMBOTH
	MOVE.L	#AmgSgmRing,$C0(A6)
	MOVE.W	D0,$C4(A6)
	MOVE.W	#SGM_PER,$C6(A6)
	MOVE.W	#64,$C8(A6)
	MOVE.W	#$0600,$9C(A6)
	MOVE.W	#$800C,$96(A6)		; both in one write: they stay in step
	ELSE
	MOVE.W	#$0400,$9C(A6)
	MOVE.W	#$8008,$96(A6)		; Paula takes block 0 and asks (AUD3) for the next at once
	ENDC
	MOVE.W	#$8400,$9A(A6)
	IFD	AUTOSGMSYNC
	MOVE.W	#$8200,$9A(A6)
	ENDC
	ST	AmgSgmPaOn
	MOVE.L	#AyLog,AyLogP		; the AY's writes up to now: in the registers (AyRender's end)
	RTS

	IFD	AMG_SGMBOTH
; the SN76489's tone 2 added to AyBuf's N samples: PSG_Tab's rate and level, once a frame, as the
; tones on Paula's voices; each sample the fraction of its span the output was 1, x the level (0 to
; 8191, as an AY channel: 128 apart on both sides is a tone's 255 on one). Its half period is that
; of a voice at period 16N x AmgPsgKNow / 4096, so it is in tune with tones 0 and 1. Silent below
; N = 8, as there. A voice swings evenly around 0, this 0 to the level: when the level changes, half
; the change goes into the high-pass's state (y = x - state / 256), so a tone starts without a
; step that it would have to settle (and clip) from. Uses D0-D7/A0-A1.
AmgSgmT2:
	MOVEQ	#0,D4			; D4 = the level
	MOVEQ	#0,D0
	MOVE.W	PSG_Tab+8,D0
	AND.W	#$3FF,D0
	CMP.W	#8,D0
	BCS.S	.lv
	MOVEQ	#$0F,D1
	AND.B	PSG_Tab+10,D1
	LEA	AhiVolLut,A1
	MOVE.W	(A1,D1.W*2),D4
.lv:	MOVE.L	D4,D2
	SUB.L	AmgSgmT2L,D2
	BEQ.S	.sm
	MOVE.L	D4,AmgSgmT2L
	ASL.L	#7,D2			; x 256 / 2
	ADD.L	D2,AmgSgmDc
.sm:	TST.W	D4
	BEQ	.r
	MOVE.L	AmgSgmSpan,D6
	MOVE.W	AmgPsgKNow,D1
	MULU.W	D6,D1
	DIVU.L	#SGM_PER,D1
	MULU.L	D1,D0
	LSR.L	#8,D0
	MOVE.L	D0,D5			; D5 = the half period (24.8 ticks)
	MOVE.L	AmgSgmT2K,D3		; D3 = to the next flip
	MOVEQ	#0,D2			; D2 = the output now, 0 or the level
	TST.B	AmgSgmT2O
	BEQ.S	.o
	MOVE.W	D4,D2
.o:	LEA	AyBuf,A0
	MOVE.W	AmgSgmN,D7
	SUBQ.W	#1,D7
.l:	CMP.L	D6,D3
	BLS.S	.f
	SUB.L	D6,D3
	ADD.W	D2,(A0)+
	DBF	D7,.l
	BRA.S	.e
.f:	MOVE.L	D6,D0			; flips in this sample: D0 = the span left, D1 = the time on
	MOVEQ	#0,D1
.g:	SUB.L	D3,D0
	TST.W	D2
	BEQ.S	.g0
	ADD.L	D3,D1
.g0:	EOR.W	D4,D2
	MOVE.L	D5,D3
	CMP.L	D0,D3
	BLS.S	.g
	SUB.L	D0,D3
	TST.W	D2
	BEQ.S	.g1
	ADD.L	D0,D1
.g1:	MULU.L	D4,D1
	DIVU.L	D6,D1
	ADD.W	D1,(A0)+
	DBF	D7,.l
.e:	MOVE.L	D3,AmgSgmT2K
	TST.W	D2
	SNE	AmgSgmT2O
.r:	RTS
	ENDC

; the SN76489's noise for this frame from PSG_Tab: its period (24.8 ticks a shift) and level.
; Uses D0-D1.
AmgSgmNzSet:
	MOVEQ	#7,D0
	AND.B	PSG_Tab+12,D0
	MOVE.B	D0,AmgSgmNzC
	AND.W	#3,D0
	CMP.W	#3,D0
	BNE.S	.f
	MOVE.W	PSG_Tab+8,D1		; tone 2's N
	AND.L	#$3FF,D1
	BNE.S	.r
	MOVEQ	#1,D1
	BRA.S	.r
.f:	MOVEQ	#$10,D1
	LSL.L	D0,D1
.r:	ADD.L	D1,D1			; the register shifts every second time the timer runs out
	LSL.L	#8,D1
	MOVE.L	D1,AmgSgmNzP
	MOVEQ	#$0F,D0
	AND.B	PSG_Tab+14,D0
	LEA	AhiVolLut,A1
	MOVE.W	(A1,D0.W*2),D0
	MOVE.L	D0,AmgSgmNzL
	RTS

; one sample of the SN76489's noise (the TI chip's 15-bit register, AmgAhiChip's AHINZT): the
; fraction of the span its output was 1, x its level -> D3. D6 = the span. Uses D1-D5.
AmgSgmNz:
	MOVE.L	AmgSgmNzK,D4
	MOVE.W	AmgSgmNzR,D1
	MOVE.L	D6,D2
	MOVEQ	#0,D3
.l:	CMP.L	D2,D4
	BHI.S	.p
	BTST	#0,D1
	BEQ.S	.z
	ADD.L	D4,D3
.z:	SUB.L	D4,D2
	MOVE.W	D1,D5			; a shift: white (bit 2 of the control) bit 0 xor bit 1, else
	BTST	#2,AmgSgmNzC		; periodic bit 0, in at bit 14
	BEQ.S	.pe
	LSR.W	#1,D5
	EOR.W	D1,D5
	BRA.S	.in
.pe:	MOVE.W	D1,D5
.in:	LSR.W	#1,D1
	AND.W	#1,D5
	ROR.W	#2,D5
	OR.W	D5,D1
	MOVE.L	AmgSgmNzP,D4
	BRA.S	.l
.p:	BTST	#0,D1
	BEQ.S	.q
	ADD.L	D2,D3
.q:	SUB.L	D2,D4
	MOVE.L	D4,AmgSgmNzK
	MOVE.W	D1,AmgSgmNzR
	MULU.L	AmgSgmNzL,D3
	DIVU.L	D6,D3
	RTS

	IFD	AUTOAYREC
; test: a 34-byte record a frame for the listening pack's Paula model (tools/cv_paula.py):
; PSG_Tab (16), Wr, Pl, N (words), the stream on, the AY used, AmgPsgKNow (word), AmgPsgMode,
; 7 spare. Keeps every register.
AmgSgmSnLog:
	MOVEM.L	D0/A0-A1,-(SP)
	MOVE.L	AmgSgmSnP,A1
	CMP.L	#AmgSgmSnE,A1
	BCC.S	.x
	LEA	PSG_Tab,A0
	MOVEQ	#4-1,D0
.c:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.c
	MOVE.W	AmgSgmWr,(A1)+
	MOVE.W	AmgSgmPl,(A1)+
	MOVE.W	AmgSgmN,(A1)+
	MOVE.B	AmgSgmPaOn,(A1)+
	MOVE.B	AmgAyUsed,(A1)+
	MOVE.W	AmgPsgKNow,(A1)+
	MOVE.B	AmgPsgMode,(A1)+
	CLR.B	(A1)+
	CLR.L	(A1)+
	CLR.W	(A1)+
	MOVE.L	A1,AmgSgmSnP
.x:	MOVEM.L	(SP)+,D0/A0-A1
	RTS

; test: the recording to PROGDIR:ayrec.raw (8-bit signed, Paula's rate), OS alive (AmgColDone);
; the frame records to PROGDIR:snrec.raw.
AmgSgmRecSave:
	MOVEM.L	D0-D4/A0-A1/A6,-(SP)
	MOVE.L	AmgSgmSnP,D3
	SUB.L	#AmgSgmSn,D3
	BEQ.S	.s
	MOVE.L	_DosBase,A6
	MOVE.L	#AmgSgmSnN,D1
	MOVE.L	#1006,D2
	JSR	-30(A6)
	MOVE.L	D0,D4
	BEQ.S	.s
	MOVE.L	D4,D1
	MOVE.L	#AmgSgmSn,D2
	JSR	-48(A6)
	MOVE.L	D4,D1
	JSR	-36(A6)
.s:
	MOVE.L	AmgSgmRecP,D3
	SUB.L	#AmgSgmRec,D3
	BEQ.S	.x
	MOVE.L	_DosBase,A6
	MOVE.L	#AmgSgmRecN,D1
	MOVE.L	#1006,D2		; MODE_NEWFILE
	JSR	-30(A6)
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVE.L	#AmgSgmRec,D2
	JSR	-48(A6)			; Write (D3 = the length)
	MOVE.L	D4,D1
	JSR	-36(A6)
.x:	MOVEM.L	(SP)+,D0-D4/A0-A1/A6
	RTS
	ENDC

	INCLUDE	"AmgAy.asm"

	SECTION	AmgSgmData,DATA
AmgSgmCfgK:	DC.B	"colecosgm",0
AmgSgmOn:	DC.B	-1		; the config's ColecoSGM (default 1: fitted)
AmgSgmCfgDn:	DC.B	0
AmgSgmHi:	DC.B	0		; -1: the 24K at $2000-$7FFF
AmgSgmLo:	DC.B	0		; -1: the 8K at $0000-$1FFF
AmgSgmPaOn:	DC.B	0		; the Paula stream plays
AmgSgmNzC:	DC.B	0
	EVEN
AmgSgmNzR:	DC.W	$4000
AmgSgmN:	DC.W	0
AmgSgmPl:	DC.W	0
AmgSgmQd:	DC.W	0
AmgSgmWr:	DC.W	0
AmgSgmPc:	DC.W	0
AmgSgmUnder:	DC.W	0
AmgSgmOver:	DC.W	0
	IFD	AUTOSGMSYNC
AmgSgmInts:	DC.W	0
AmgSgmApart:	DC.W	0
	ENDC
AmgSgmLen:	DCB.W	SGM_NB,0
AmgSgmA7:	DC.L	0
AmgSgmRet:	DC.L	0
AmgSgmD0:	DC.L	0
AmgSgmDc:	DC.L	0
AmgSgmSpan:	DC.L	3665
AmgSgmNzK:	DC.L	$2000
AmgSgmNzP:	DC.L	$2000
AmgSgmNzL:	DC.L	0
AmgSgmV70:	DC.L	0
	IFD	AMG_SGMBOTH
AmgSgmT2K:	DC.L	$1000		; tone 2: to its next flip, and its output
AmgSgmT2L:	DC.L	0		; its level in the frame before
AmgSgmT2O:	DC.B	0
	EVEN
	ENDC
	IFD	AUTOCOLDBG
AmgSgmCnt:	DC.L	0		; test: switches
AmgSgmAcc:	DC.L	0
	ENDC
AmgSgmSv:	DS.L	12
	IFD	AUTOAYREC
AmgSgmRecP:	DC.L	AmgSgmRec
AmgSgmRecN:	DC.B	"PROGDIR:ayrec.raw",0
AmgSgmSnN:	DC.B	"PROGDIR:snrec.raw",0
	EVEN
AmgSgmSnP:	DC.L	AmgSgmSn
AmgSgmRtA:	DC.L	0
	EVEN
	ENDC

	SECTION	AmgSgmBss,BSS
AmgSgmRam:	DS.B	$8000
		DS.L	64
AmgSgmStk:

	IFD	AUTOAYREC
AmgSgmRec:	DS.B	1200000
AmgSgmRecE:
AmgSgmSn:	DS.B	34*6000
AmgSgmSnE:
	ENDC

	SECTION	AmgSgmChip,BSS_C
AmgSgmRing:	DS.B	SGM_NB*SGM_RB
