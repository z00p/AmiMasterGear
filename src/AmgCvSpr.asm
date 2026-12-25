; AmgCvSpr.asm: 3.1, AMG_CVSPR - the TMS sprites drawn, and the status register's fifth-sprite
; and collision bits worked out, with less work; the same pixels and the same bits as 3.0
; (AmgTmsSpr and AmgTmsStatus, Amg10.asm).
;
; - The sprites on each line are counted four lines at a time (a byte a line; it starts at $7B, so
;   bit 7 comes on with the fifth), and only a sprite with a line past the fourth looks at them
;   one by one.
; - A sprite's rows are shifted into place first, then drawn by a loop of its own colour: one
;   OR.L or AND.L a plane, in place of a BFEXTU / BFINS pair with the plane's bit looked at.
; - Collisions: only pairs of shown sprites whose boxes meet are compared, row by row, until the
;   first hit; none at all while the bit is already on (it stays until the status is read).
; Magnified sprites (register 1 bit 0) go the 3.0 way.
; Sites (same size, Amg10.asm): AmgTmsSpr's .g2, AmgTmsStatus's LEA AmgStCnt,A0 and its
; collision part's start (AmgTmsSt5B).

	SECTION	AmgCvSprCode,CODE

; ---- the lines past the fourth sprite. A1 = the sprite table, D6.W = a sprite's lines (8 or 16).
; Out: D7 = the sprites in the table, AmgCsHide = a word a sprite (bit n: its line n is past the
; fourth), AmgCsCnt+32+line = $7B + the sprites there, AmgCsFive set if any line has five.
; Uses D0-D5/A0/A2-A4.
	CNOP	0,4
AmgCsCount:
	LEA	AmgCsCnt,A0
	MOVE.L	#$7B7B7B7B,D0
	MOVEQ	#(320/16)-1,D1
.i:	MOVE.L	D0,(A0)+
	MOVE.L	D0,(A0)+
	MOVE.L	D0,(A0)+
	MOVE.L	D0,(A0)+
	DBF	D1,.i
	SF	AmgCsFive
	LEA	AmgCsCnt+32,A0
	LEA	AmgCsHide,A3
	MOVE.L	A1,A4
	MOVE.L	#$01010101,D3
	MOVE.L	#$80808080,D4
	MOVEQ	#0,D7
.s:	MOVEQ	#0,D0
	MOVE.B	(A4),D0
	CMP.B	#$D0,D0
	BEQ	.end			; Y = $D0 ends the table
	ADDQ.L	#4,A4
	ADDQ.W	#1,D0			; its top line (AmgSprTop)
	CMP.W	#$E1,D0
	BCS.S	.ok
	SUB.W	#256,D0
.ok:	LEA	(A0,D0.W),A2
	MOVE.L	(A2),D1
	ADD.L	D3,D1
	MOVE.L	D1,(A2)+
	MOVE.L	(A2),D5
	ADD.L	D3,D5
	MOVE.L	D5,(A2)+
	OR.L	D5,D1
	CMP.W	#8,D6
	BEQ.S	.h8
	MOVE.L	(A2),D5
	ADD.L	D3,D5
	MOVE.L	D5,(A2)+
	OR.L	D5,D1
	MOVE.L	(A2),D5
	ADD.L	D3,D5
	MOVE.L	D5,(A2)+
	OR.L	D5,D1
.h8:	CLR.W	(A3)+
	AND.L	D4,D1
	BNE.S	.five
.n:	ADDQ.W	#1,D7
	CMP.W	#32,D7
	BCS.S	.s
.end:	RTS
.five:	ST	AmgCsFive
	LEA	(A0,D0.W),A2
	MOVEQ	#0,D1
	MOVEQ	#0,D5
.f:	TST.B	(A2)+
	BPL.S	.fn
	BSET	D5,D1
.fn:	ADDQ.W	#1,D5
	CMP.W	D6,D5
	BCS.S	.f
	MOVE.W	D1,-2(A3)
	BRA.S	.n

; ---- AmgTmsSpr's .g2 (Amg10.asm): Graphic I, II and multicolour. All registers free.
	CNOP	0,4
AmgCsSpr:
	BTST	#0,VDPRegs+1
	BEQ.S	.go
	MOVEQ	#8,D0			; magnified: 3.0's
	BTST	#1,VDPRegs+1
	JMP	AmgTmsSprB
.go:	MOVEQ	#8,D6
	BTST	#1,VDPRegs+1
	BEQ.S	.s8
	MOVEQ	#16,D6
.s8:	LEA	VRAM,A1
	MOVEQ	#$7F,D0
	AND.B	VDPRegs+5,D0
	LSL.W	#7,D0
	ADD.L	D0,A1
	BSR	AmgCsCount
	MOVEQ	#$07,D0
	AND.B	VDPRegs+6,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	LEA	VRAM,A0
	ADD.L	D0,A0
	MOVE.L	A0,AmgCsPat
; last to first, each over the ones behind it
.p:	SUBQ.W	#1,D7
	BMI	.done
	MOVE.L	(A1,D7.W*4),D3		; Y, X, pattern, colour
	MOVEQ	#$0F,D4
	AND.B	D3,D4
	BEQ	.p			; colour 0: nothing drawn
	MOVE.L	D3,D5
	SWAP	D5
	AND.L	#$FF,D5			; X
	TST.B	D3
	BPL.S	.ec
	SUB.W	#32,D5			; early clock
.ec:	MOVE.W	D5,D1			; the 32-pixel columns it covers
	ADD.W	D6,D1
	SUBQ.W	#1,D1
	BMI	.p			; all of it left of the screen
	CMP.W	#255,D1
	BLE.S	.x1
	MOVE.W	#255,D1
.x1:	LSR.W	#5,D1
	MOVE.B	#$80,D2
	LSR.B	D1,D2
	MOVE.W	D5,D1
	BPL.S	.x0
	MOVEQ	#0,D1
.x0:	LSR.W	#5,D1
	MOVEQ	#-$80,D0
	LSR.B	D1,D0
	OR.B	D0,D2			; D2 = their flags
	LSR.W	#8,D3			; the pattern
	AND.W	#$00FF,D3
	CMP.W	#8,D6
	BEQ.S	.p8
	AND.B	#$FC,D3
.p8:	MOVE.L	AmgCsPat,A0
	LEA	(A0,D3.W*8),A0		; A0 = its rows
	MOVE.L	(A1,D7.W*4),D0		; its top line
	ROL.L	#8,D0
	AND.L	#$FF,D0
	ADDQ.W	#1,D0
	CMP.W	#$E1,D0
	BCS.S	.tk
	SUB.W	#256,D0
.tk:	LEA	AmgCsHide,A2
	MOVE.W	(A2,D7.W*2),D3		; D3 = its hidden lines
	MOVE.W	D6,D1			; rows
	TST.W	D0
	BPL.S	.t0
	ADD.W	D0,D1			; the ones above the screen left out
	BLE	.p
	NEG.W	D0
	ADD.W	D0,A0
	LSR.W	D0,D3
	MOVEQ	#0,D0
.t0:	CMP.W	#192,D0
	BCC	.p
	MOVE.W	D1,A2
	ADD.W	D0,A2
	CMP.W	#192,A2
	BLE.S	.t1
	MOVE.W	#192,D1			; and the ones below
	SUB.W	D0,D1
.t1:	SUBQ.W	#1,D1
	MOVEM.L	D1/D6-D7/A1,-(SP)
; the rows into place: 32 bits from the word that holds X
	MOVE.W	D5,D7
	AND.W	#15,D7			; the shift
	ASR.W	#4,D5
	ADD.W	D5,D5			; the word
	EXT.L	D5
	LEA	AmgCsRows,A2
	CMP.W	#8,D6
	BEQ.S	.b8
.b16:	MOVEQ	#0,D6
	MOVE.B	(A0),D6
	LSL.W	#8,D6
	MOVE.B	16(A0),D6
	ADDQ.L	#1,A0
	SWAP	D6
	LSR.L	D7,D6
	MOVE.L	D6,(A2)+
	DBF	D1,.b16
	BRA.S	.bd
.b8:	MOVEQ	#0,D6
	MOVE.B	(A0)+,D6
	SWAP	D6
	LSL.L	#8,D6
	LSR.L	D7,D6
	MOVE.L	D6,(A2)+
	DBF	D1,.b8
.bd:	MOVE.L	(SP),D1			; rows - 1
	LEA	TabBorSprA+15,A2
	ADD.W	D0,A2
	MULU.W	#36,D0
	ADD.L	D5,D0
	LEA	PantSprFast+(15*36),A1
	ADD.L	D0,A1
	LEA	AmgCsRows,A0
	JMP	([AmgCsCol.L,D4.W*4])
.back:	MOVEM.L	(SP)+,D1/D6-D7/A1
	BRA	.p
.done:	RTS
AmgCsBack	EQU	.back

; colour \1: a row D1 at A1 in each plane its bit is set in, cut out of the others. D3 = the hidden
; lines, D2 = the column flags at A2, A0 = the rows.
AmgCsPl:	MACRO			; \1 = colour, \2 = plane, \3 = 1: the planes set, 0: the others
	IFEQ	((\1>>\2)&1)-\3
	IFEQ	\3-1
	OR.L	D0,(36*256*\2)(A1)
	ELSE
	AND.L	D0,(36*256*\2)(A1)
	ENDC
	ENDC
	ENDM
AmgCsLoop:	MACRO
	CNOP	0,4
AmgCsC\1:
.l\@:	MOVE.L	(A0)+,D0
	LSR.W	#1,D3
	BCS.S	.n\@
	OR.B	D2,(A2)
	OR.B	D2,TabBorSprBuc(A2)
	AmgCsPl	\1,0,1
	AmgCsPl	\1,1,1
	AmgCsPl	\1,2,1
	AmgCsPl	\1,3,1
	IFNE	\1-15
	NOT.L	D0
	AmgCsPl	\1,0,0
	AmgCsPl	\1,1,0
	AmgCsPl	\1,2,0
	AmgCsPl	\1,3,0
	ENDC
.n\@:	ADDQ.L	#1,A2
	LEA	36(A1),A1
	DBF	D1,.l\@
	JMP	AmgCsBack
	ENDM
	AmgCsLoop 1
	AmgCsLoop 2
	AmgCsLoop 3
	AmgCsLoop 4
	AmgCsLoop 5
	AmgCsLoop 6
	AmgCsLoop 7
	AmgCsLoop 8
	AmgCsLoop 9
	AmgCsLoop 10
	AmgCsLoop 11
	AmgCsLoop 12
	AmgCsLoop 13
	AmgCsLoop 14
	AmgCsLoop 15
	CNOP	0,4
AmgCsCol:	DC.L	0,AmgCsC1,AmgCsC2,AmgCsC3,AmgCsC4,AmgCsC5,AmgCsC6,AmgCsC7
	DC.L	AmgCsC8,AmgCsC9,AmgCsC10,AmgCsC11,AmgCsC12,AmgCsC13,AmgCsC14,AmgCsC15

; ---- AmgTmsStatus's LEA AmgStCnt,A0 (Amg10.asm): the fifth sprite. In: A1 = the sprite table, D6 =
; a sprite's lines on screen. Out, for AmgSt5End / AmgColSt5: D4 = the first line with a fifth
; sprite (192: none), from AmgSt5L on when a status read has covered the lines before (then
; AmgSt5End has nothing left to look for); D5 = 0; D6, D7, A1 as there.
	CNOP	0,4
AmgCsSt:
	BTST	#0,VDPRegs+1
	BEQ.S	.go
	LEA	AmgStCnt,A0		; magnified: 3.0's
	JMP	AmgTmsStB
.go:	BSR	AmgCsCount
	MOVE.W	#192,D4
	TST.B	AmgCsFive
	BEQ.S	.no
	LEA	AmgCsCnt+32,A0
	MOVE.W	AmgSt5L,D0
.l:	CMP.W	D4,D0
	BCC.S	.no
	TST.B	(A0,D0.W)
	BMI.S	.f
	ADDQ.W	#1,D0
	BRA.S	.l
.f:	MOVE.W	D0,D4
.no:	CLR.W	AmgSt5L
	MOVEQ	#0,D5
	JMP	AmgSt5End

; ---- AmgTmsSt5B (Amg10.asm): the collisions, D5 = the bits so far (bit 6), A1 = the sprite table,
; D6 = a sprite's lines, D7 = the sprites, AmgCsHide from AmgCsSt. D3-D7/A2-A5 are on the stack.
; Two shown sprites (whatever their colours) with a pixel on the same spot of the screen: bit 5.
	CNOP	0,4
AmgCsColl:
	BTST	#0,VDPRegs+1
	BEQ.S	.go
	LEA	AmgStCnt,A0		; magnified: 3.0's (the registers as it had them)
	LEA	AmgStIdx,A2
	MOVEQ	#$07,D0
	AND.B	VDPRegs+6,D0
	JMP	AmgTmsStCB
.go:	BTST	#5,AmgVdpSpr		; on already: stays on
	BNE	.end
	MOVE.W	D7,D4
	SUBQ.W	#1,D4
	BLE	.end			; none or one
	MOVEM.L	D5-D6/A6,-(SP)
	LEA	AmgCsY,A3		; each sprite's top line and, 64 bytes on, its X, then its number
	MOVE.L	A1,A4			; (words): only the sprites with a line shown on the screen
	LEA	AmgCsHide,A0		; (games park the others at Y = 224, or all in one place)
	MOVEQ	#-1,D3
	CLR.B	D3
	CMP.W	#8,D6
	BEQ.S	.x0
	MOVEQ	#0,D3			; D3 = the lines a sprite has not got, as hidden ones
.x0:	MOVEQ	#0,D2
.x:	MOVE.L	(A4)+,D0		; Y, X, pattern, colour
	MOVE.W	(A0)+,D1
	OR.W	D3,D1
	ADDQ.W	#1,D1
	BEQ.S	.xn			; all its lines past the fourth sprite
	MOVE.L	D0,D1
	SWAP	D1
	AND.W	#$FF,D1
	TST.B	D0
	BPL.S	.x1
	SUB.W	#32,D1			; early clock
.x1:	MOVE.W	D1,64(A3)
	ROL.L	#8,D0
	AND.W	#$FF,D0
	ADDQ.W	#1,D0			; (AmgSprTop)
	CMP.W	#$E1,D0
	BCS.S	.x2
	SUB.W	#256,D0
	ADD.W	D6,D0
	BLE.S	.xn			; above the screen
	SUB.W	D6,D0
.x2:	CMP.W	#192,D0
	BGE.S	.xn			; below it
	MOVE.W	D2,128(A3)
	MOVE.W	D0,(A3)+
.xn:	ADDQ.W	#1,D2
	SUBQ.W	#1,D7
	BNE.S	.x
	MOVE.L	A3,D4
	SUB.L	#AmgCsY+2,D4
	BLE	.xe			; none or one
	LSR.W	#1,D4
; every pair whose boxes meet: |Y - Y'| and |X - X'| below a sprite's size
	MOVE.W	D6,D5
	SUBQ.W	#1,D5			; size - 1
	MOVE.W	D5,D7
	ADD.W	D7,D7			; twice that
.a:	LEA	AmgCsY,A3		; the list's D4 against every one before it
	LEA	(A3,D4.W*2),A3
	MOVE.W	(A3),D3
	MOVE.W	64(A3),D6
	SUB.W	D5,D3
	SUB.W	D5,D6
	MOVE.L	A3,A4
	MOVE.W	D4,D2
	SUBQ.W	#1,D2
.b:	MOVE.W	-(A4),D0
	SUB.W	D3,D0
	CMP.W	D7,D0
	BHI.S	.bn
	MOVE.W	64(A4),D0
	SUB.W	D6,D0
	CMP.W	D7,D0
	BHI.S	.bn
	BSR.S	AmgCsPair
	BNE.S	.hit
.bn:	DBF	D2,.b
	SUBQ.W	#1,D4
	BNE.S	.a
.xe:	MOVEM.L	(SP)+,D5-D6/A6
	BRA.S	.end
.hit:	MOVEM.L	(SP)+,D5-D6/A6
	BSET	#5,D5
.end:	OR.B	D5,AmgVdpSpr
	MOVEM.L	(SP)+,D3-D7/A2-A5
	RTS

; The sprites at A3 and A4 in AmgCsY, A1 = the sprite table, D5 = size - 1: a pixel of both
; on the same spot of the screen, on a line neither is hidden on? Z clear: yes. Registers kept.
AmgCsPair:
	MOVEM.L	D0-D7/A0-A4,-(SP)
	MOVE.W	128(A3),D4
	MOVE.W	128(A4),D2
	MOVEQ	#$07,D0
	AND.B	VDPRegs+6,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	LEA	VRAM,A0
	ADD.L	D0,A0
	MOVEQ	#0,D0
	MOVE.B	2(A1,D4.W*4),D0		; their patterns
	MOVEQ	#0,D1
	MOVE.B	2(A1,D2.W*4),D1
	CMP.W	#8-1,D5
	BEQ.S	.p8
	AND.B	#$FC,D0
	AND.B	#$FC,D1
.p8:	LEA	(A0,D1.W*8),A2
	LEA	(A0,D0.W*8),A0
	LEA	AmgCsHide,A1
	MOVE.W	(A1,D4.W*2),D6		; their hidden lines
	MOVE.W	(A1,D2.W*2),D7
	MOVE.W	(A3),D0			; the lines both have: from the lower top (not above line 0)
	MOVE.W	(A4),D1
	MOVE.W	D0,D2
	CMP.W	D1,D2
	BGE.S	.t1
	MOVE.W	D1,D2
.t1:	TST.W	D2
	BPL.S	.t2
	MOVEQ	#0,D2
.t2:	MOVE.W	D0,D3			; to the higher one's last (not below line 191)
	CMP.W	D1,D3
	BLE.S	.t3
	MOVE.W	D1,D3
.t3:	ADD.W	D5,D3
	CMP.W	#191,D3
	BLE.S	.t4
	MOVE.W	#191,D3
.t4:	SUB.W	D2,D3			; D3 = lines - 1
	BMI	.none
	MOVE.W	D2,D4
	SUB.W	D0,D4
	ADD.W	D4,A0
	LSR.W	D4,D6
	SUB.W	D1,D2
	ADD.W	D2,A2
	LSR.W	D2,D7
	MOVE.W	64(A3),D0		; their Xs, from the left one's
	MOVE.W	64(A4),D1
	MOVE.W	D0,D2
	CMP.W	D1,D2
	BLE.S	.l
	MOVE.W	D1,D2
.l:	SUB.W	D2,D0
	SUB.W	D2,D1
	MOVEQ	#-1,D4			; the 32 pixels from there that are on the screen
	TST.W	D2
	BPL.S	.m1
	NEG.W	D2
	LSR.L	D2,D4
	BRA.S	.m2
.m1:	SUB.W	#256-32,D2
	BLE.S	.m2
	LSL.L	D2,D4
.m2:	MOVE.L	D4,A3
	MOVE.W	D5,A4
.r:	LSR.W	#1,D6
	BCS.S	.rh			; hidden (or hidden and the other's still to shift)
	LSR.W	#1,D7
	BCS.S	.rn
	MOVEQ	#0,D2
	MOVEQ	#0,D4
	MOVE.B	(A0),D2
	MOVE.B	(A2),D4
	LSL.W	#8,D2
	LSL.W	#8,D4
	CMP.W	#8-1,A4
	BEQ.S	.r8
	MOVE.B	16(A0),D2
	MOVE.B	16(A2),D4
.r8:	SWAP	D2
	SWAP	D4
	LSR.L	D0,D2
	LSR.L	D1,D4
	AND.L	D2,D4
	MOVE.L	A3,D2
	AND.L	D2,D4
	BNE.S	.yes
.rn:	ADDQ.L	#1,A0
	ADDQ.L	#1,A2
	DBF	D3,.r
.none:	MOVEQ	#0,D4
.yes:	MOVEM.L	(SP)+,D0-D7/A0-A4	; (MOVEM leaves the flags)
	RTS
.rh:	LSR.W	#1,D7
	BRA.S	.rn

	SECTION	AmgCvSprBss,BSS
AmgCsCnt:	DS.B	320		; $7B + the sprites on each line, from line -32
AmgCsHide:	DS.W	32
AmgCsY:		DS.W	32
AmgCsX:		DS.W	32		; (64 bytes after AmgCsY)
AmgCsN:		DS.W	32		; (128 bytes after it)
AmgCsRows:	DS.L	16
AmgCsPat:	DS.L	1
AmgCsFive:	DS.B	1
	CNOP	0,4
