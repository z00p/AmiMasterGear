; AmiMasterGear 3.0, the ColecoVision: the TMS9918's fifth-sprite flag line by line
; (AMG_CVST5, INCLUDEd at AmgColeco.asm's end; its own hunks).
;
; The VDP looks at the sprite table line by line as it draws. On a line with a fifth sprite it
; sets status bit 6 and puts that sprite's number in bits 4-0, unless bit 6 is already set. A
; status read clears bit 6. AMG works the status bits out once a frame, at the end of the picture
; (AmgTmsStatus, Amg10.asm), so a read during the picture never sees a fifth sprite there.
; Uridium (the SGM version) times its sprite split on it. In its NMI handler it reads the status
; until a fifth sprite numbered $1C or more shows, then until one numbered $1D or more shows,
; then moves the sprite table. Here the second never came: the handler ran forever, and each
; frame's NMI pushed 14 more bytes until the stack ran into the game's data (a blank screen
; about 400 frames into play).
;
; Now a status read during the picture (CurLine 0-191, picture on, not text) first does the
; lines since the last such read: the first of them with a fifth sprite sets bit 6 and the number;
; with none, the number is the last sprite looked at, as AmgColSt5 has it. The end-of-picture
; pass then flags only the lines no read has covered. AmgSt5Tab holds each line's fifth sprite
; ($FF: none), built from the sprite table at the frame's first such read, and again when
; register 1's size bits or register 5 change. A VRAM write to the sprite table during the
; picture is not seen until the next frame.
;
; Only a ColecoVision cartridge gets here: the Master System's mode 4 never reaches these hooks
; (AmgVdpStatRd and AmgTmsStatus take the TMS9918 path only with M4 clear), and a Sega cartridge
; in a TMS mode skips straight on (AmgColOn clear: AmgSt5L stays 0, so AmgSt5End changes nothing).
; Hooks (Amg10.asm, same size): AmgTmsStatus's JMP AmgColSt5 -> AmgSt5End, AmgVdpStatRd's
; JMP AmgColStatRd -> AmgSt5Rd.

	SECTION	AmgSt5Code,CODE

; AmgVdpStatRd, the TMS modes: a port read (A7 on a Restas entry: no stack of the Z80's used,
; a private one here). D1 = the status so far. A3 = Regs.
AmgSt5Rd:
	TST.B	AmgColOn
	BEQ.S	.x			; a Sega cartridge (an SG-1000 mode game): as before
	CMP.W	#192,CurLine(A3)
	BCC.S	.x			; not in the picture: the end-of-picture pass has these
	BTST	#6,VDPRegs+1
	BEQ.S	.x			; picture off: no sprites
	BTST	#4,VDPRegs+1
	BNE.S	.x			; text: no sprites
	IFD	AMG_CVSPR
	BRA.S	.go
.x:	JMP	AmgColStatRd
.go:	MOVEM.L	D0/D2-D3/A0,AmgSt5Sv	; 3.1: AmgSt5Mid's usual case at once (a game polling the status
	MOVE.W	CurLine(A3),D2		; reads it a few times a line): the table built, a line or two new
	MOVE.W	AmgSt5L,D3
	CMP.W	D3,D2
	BEQ.S	.r			; no new line
	BCS.S	.slow			; the next frame
	BTST	#6,AmgVdpSpr
	BNE.S	.rl			; a fifth not read yet: bit 6 and its number stay
	TST.B	AmgSt5Ok
	BEQ.S	.slow
	MOVEQ	#$03,D0
	AND.B	VDPRegs+1,D0
	CMP.B	AmgSt5K1,D0
	BNE.S	.slow
	MOVE.B	VDPRegs+5,D0
	CMP.B	AmgSt5K5,D0
	BNE.S	.slow
	MOVE.W	D2,AmgSt5L
	LEA	AmgSt5Tab,A0
	ADD.W	D3,A0
	SUB.W	D3,D2
	SUBQ.W	#1,D2
.fl:	MOVE.B	(A0)+,D0
	CMP.B	#$FF,D0
	BNE.S	.ff
	DBF	D2,.fl
	MOVE.B	AmgSt5Last,AmgVdp5N
	BRA.S	.r
.ff:	MOVE.B	D0,AmgVdp5N
	BSET	#6,AmgVdpSpr
	BRA.S	.r
.rl:	MOVE.W	D2,AmgSt5L
.r:	MOVEM.L	AmgSt5Sv,D0/D2-D3/A0
	JMP	AmgColStatRd
.slow:	MOVEM.L	AmgSt5Sv,D0/D2-D3/A0
	ENDC
	MOVE.L	A7,AmgSt5A7
	LEA	AmgSt5Stk,A7
	MOVEM.L	D0-D7/A0-A2,-(A7)
	BSR.S	AmgSt5Mid
	MOVEM.L	(A7)+,D0-D7/A0-A2
	MOVE.L	AmgSt5A7,A7
	IFND	AMG_CVSPR
.x:
	ENDC
	JMP	AmgColStatRd

; the lines from AmgSt5L up to CurLine (A3 = Regs)
AmgSt5Mid:
	MOVE.W	CurLine(A3),D2
	MOVE.W	AmgSt5L,D3
	CMP.W	D3,D2
	BCC.S	.same
	MOVEQ	#0,D3			; a line before the last read's: the next frame (no pass since)
	SF	AmgSt5Ok
.same:	MOVE.W	D2,AmgSt5L
	CMP.W	D3,D2
	BLS.S	.x			; no new line
	BTST	#6,AmgVdpSpr
	BNE.S	.x			; a fifth not read yet: bit 6 and its number stay
	MOVEQ	#$03,D0
	AND.B	VDPRegs+1,D0		; sprite size and magnification
	MOVE.B	VDPRegs+5,D4
	TST.B	AmgSt5Ok
	BEQ.S	.bld
	CMP.B	AmgSt5K1,D0
	BNE.S	.bld
	CMP.B	AmgSt5K5,D4
	BEQ.S	.have
.bld:	MOVE.B	D0,AmgSt5K1
	MOVE.B	D4,AmgSt5K5
	ST	AmgSt5Ok
	BSR.S	AmgSt5Bld
.have:	LEA	AmgSt5Tab,A0
.l:	MOVE.B	(A0,D3.W),D0
	CMP.B	#$FF,D0
	BNE.S	.f
	ADDQ.W	#1,D3
	CMP.W	D2,D3
	BCS.S	.l
	MOVE.B	AmgSt5Last,AmgVdp5N
.x:	RTS
.f:	MOVE.B	D0,AmgVdp5N
	BSET	#6,AmgVdpSpr
	RTS

; AmgSt5Tab from the sprite table now: each line's fifth sprite ($FF: none), and AmgSt5Last
; (the $D0 entry's number, or 31)
AmgSt5Bld:
	LEA	AmgSt5Tab,A0
	LEA	AmgSt5Cnt,A2
	MOVEQ	#-1,D0
	MOVEQ	#0,D1
	MOVEQ	#(192/4)-1,D2
.clr:	MOVE.L	D0,(A0)+
	MOVE.L	D1,(A2)+
	DBF	D2,.clr
	LEA	AmgSt5Tab,A0
	LEA	AmgSt5Cnt,A2
	MOVEQ	#8,D6			; a sprite's lines
	BTST	#1,VDPRegs+1
	BEQ.S	.s8
	MOVEQ	#16,D6
.s8:	BTST	#0,VDPRegs+1
	BEQ.S	.m1
	ADD.W	D6,D6			; magnified
.m1:	LEA	VRAM,A1
	MOVEQ	#$7F,D0
	AND.B	VDPRegs+5,D0
	LSL.W	#7,D0
	ADD.L	D0,A1			; the sprite table
	MOVEQ	#0,D7
.s:	MOVEQ	#0,D0
	MOVE.B	(A1,D7.W*4),D0
	CMP.B	#$D0,D0
	BEQ.S	.end			; Y = $D0 ends the table
	ADDQ.W	#1,D0			; its top line (AmgSprTop)
	CMP.W	#$E1,D0
	BCS.S	.ok
	SUB.W	#256,D0
.ok:	MOVE.W	D6,D5
	SUBQ.W	#1,D5
.r:	TST.W	D0
	BMI.S	.n
	CMP.W	#192,D0
	BCC.S	.n
	ADDQ.B	#1,(A2,D0.W)
	CMP.B	#5,(A2,D0.W)
	BNE.S	.n
	MOVE.B	D7,(A0,D0.W)		; this line's fifth
.n:	ADDQ.W	#1,D0
	DBF	D5,.r
	ADDQ.W	#1,D7
	CMP.W	#32,D7
	BCS.S	.s
	MOVEQ	#31,D7
.end:	MOVE.B	D7,AmgSt5Last
	RTS

; AmgTmsStatus's sprite pass done (end of the picture): D4 = the first line with a fifth sprite
; (192: none), AmgStCnt each line's count (5: a fifth there). Lines a read has covered this frame
; are done: the first line from AmgSt5L on with a fifth instead. Then the next frame starts
; afresh. On to AmgColSt5.
AmgSt5End:
	MOVE.W	AmgSt5L,D0
	BEQ.S	.x
	LEA	AmgStCnt,A0
.sc:	CMP.W	#192,D0
	BCC.S	.sf
	CMP.B	#5,(A0,D0.W)
	BEQ.S	.sf
	ADDQ.W	#1,D0
	BRA.S	.sc
.sf:	MOVE.W	D0,D4
.x:	CLR.W	AmgSt5L
	SF	AmgSt5Ok
	JMP	AmgColSt5

	SECTION	AmgSt5Data,DATA
AmgSt5L:	DC.W	0		; the lines before this one are done this frame (0: none)
AmgSt5A7:	DC.L	0
AmgSt5Ok:	DC.B	0		; AmgSt5Tab built this frame
AmgSt5K1:	DC.B	0		; with register 1's bits 1-0
AmgSt5K5:	DC.B	0		; and register 5
AmgSt5Last:	DC.B	0		; the number with no fifth sprite
	EVEN

	SECTION	AmgSt5Bss,BSS
AmgSt5Tab:	DS.B	192
AmgSt5Cnt:	DS.B	192
	DS.L	16
AmgSt5Stk:
	IFD	AMG_CVSPR
AmgSt5Sv:	DS.L	4
	ENDC
