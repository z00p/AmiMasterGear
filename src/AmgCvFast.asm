; AmgCvFast.asm: 3.1, AMG_CVFAST - the TMS picture (Graphic I and II) worked out from what changed
; in VRAM, down to the pixel line, and only the changed lines copied to chip RAM. The picture is
; the same as 3.0's bit for bit; only work whose result is already on screen is left out.
;
; 3.0 (AMG_CVDIRTY) went through all 768 cells of every row that might have changed, some 40
; instructions a cell, and copied each group of 4 cells with a changed cell whole and twice
; (the second time 32 bytes on, for mode 4's horizontal scroll). Galaxian writes its name table
; and alien patterns every frame: 0.57 of a 50 MHz 68030's frame, for about 70 cells.
; Here (entering a mode still draws everything the 3.0 way):
;  1. Only the 32-byte blocks written since the last drawing (v0.8's TabRedef) are looked at, and
;     their bytes compared with VRAM as last drawn (AmgCvVdr). That gives one byte for each
;     pattern number (AmgCfD, a third at a time in Graphic II): its pattern or colours differ.
;  2. A cell is drawn when its name differs or its pattern number is marked, and in it only
;     the lines whose pattern or colour byte differs from the ones it was drawn from.
;  3. The lines drawn are marked for each group of 4 cells (AmgCfLn) and AmgCfChip copies those
;     lines only, once: a ColecoVision game can't scroll (its VDP has registers 0 to 7), so the
;     second copy is never on screen. A Master System game in these modes, and any
;     drawing after a whole one, keeps v0.8's copy (ImprimeGfx2).
; Registers 2 to 4 changed (a game flipping between two name tables, or animating by the pattern
; table's place): the same comparison, with the tables the picture was drawn from (AmgCfO) on
; one side and the new ones (AmgCfN) on the other. All names, or all patterns and colours, count
; as written, and a new table goes into AmgCvVdr whole.
; Multicolour and text: as 3.0.
; Sites (same size): AmgColTmsGfx, twice (AmgColeco.asm), ImprimeGfx2's first instruction (Main).

	SECTION	AmgCvFastCode,CODE

; ---- AmgColTmsGfx, in place of MOVE.B AmgTmsFull,AmgCvFull. D7 = the mode (2 Graphic II, 3
; Graphic I, 4 multicolour).
	CNOP	0,4
AmgCvF:
	CMP.B	#3,D7
	BHI.S	.old
	TST.B	AmgTmsFull
	BEQ	AmgCfNew
	CMP.B	#1,AmgTmsOn		; the last drawing was here, in this mode?
	BNE.S	.old
	CMP.B	AmgCfM,D7
	BEQ	AmgCfNew
.old:	SF	AmgCfOn			; 3.0's drawing, v0.8's copy
	ST	AmgCfPend
	MOVE.B	#1,AmgTmsOn		; (3.0 has it $FF: AmgTmsEnter, AmgCfText)
	MOVE.B	D7,AmgCfM
	BSR.S	AmgCfTab
	MOVE.B	AmgTmsFull,AmgCvFull
	JMP	AmgCvFB

; AmgColTmsGfx's JMP AmgTmsText: the picture is the text's now
AmgCfText:
	ST	AmgTmsOn
	JMP	AmgTmsText

; The tables' places from the registers into AmgCfN; the ones before into AmgCfO. D7 = the mode.
; D0-D1/A0-A1 used.
AmgCfTab:
	LEA	AmgCfN,A0
	LEA	AmgCfO,A1
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVEQ	#$0F,D0
	AND.B	VDPRegs+2,D0
	LSL.W	#8,D0
	LSL.W	#2,D0
	MOVE.L	D0,AmgCfN+AmgCfNam	; the name table
	CMP.B	#3,D7
	BEQ.S	.g1
; Graphic II: as AmgCvG2 has them
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+4,D0
	MOVE.L	D0,D1
	AND.W	#$04,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	MOVE.L	D0,AmgCfN+AmgCfPatB
	AND.W	#$03,D1
	LSL.W	#8,D1
	LSL.W	#3,D1
	OR.W	#$07FF,D1
	MOVE.W	D1,AmgCfN+AmgCfPatM
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+3,D0
	MOVE.L	D0,D1
	AND.W	#$80,D0
	LSL.W	#6,D0
	MOVE.L	D0,AmgCfN+AmgCfColB
	AND.W	#$7F,D1
	LSL.W	#6,D1
	OR.W	#$003F,D1
	MOVE.W	D1,AmgCfN+AmgCfColM
	RTS
; Graphic I: 256 patterns, a colour byte for each 8
.g1:	MOVEQ	#$07,D0
	AND.B	VDPRegs+4,D0
	LSL.W	#8,D0
	LSL.W	#3,D0
	MOVE.L	D0,AmgCfN+AmgCfPatB
	MOVEQ	#0,D0
	MOVE.B	VDPRegs+3,D0
	LSL.W	#6,D0
	MOVE.L	D0,AmgCfN+AmgCfColB
	CLR.L	AmgCfN+AmgCfPatM	; (no masks)
	RTS

; D0.L = a VRAM offset, D1.W + 1 = 32-byte blocks: all into the list at A6
AmgCfAll:
	MOVE.W	D0,(A6)+
	ADD.W	#32,D0
	DBF	D1,AmgCfAll
	RTS

; The blocks at VRAM offset D0.L against the drawn ones: D1.W + 1 longs of flags (4 blocks each),
; a byte a pattern number set at (A3)+ where its 8 bytes differ. A changed block goes into the list
; at A6 (its VRAM offset, word). D2.B = $FF if any differed, else as it was. D0-D1/D3-D4/
; A0-A3/A6 used.
AmgCfScan:
	LEA	VRAM,A1
	ADD.L	D0,A1
	LEA	AmgCvVdr,A2
	ADD.L	D0,A2
	MOVE.L	D0,D3
	LSR.W	#5,D3
	LEA	Regs+TabRedef,A0
	ADD.W	D3,A0
.q:	TST.L	(A0)+
	BNE.S	.four
	LEA	128(A1),A1
	LEA	128(A2),A2
	LEA	16(A3),A3
	DBF	D1,.q
	RTS
.four:	SUBQ.L	#4,A0
	MOVEQ	#4-1,D4
.b:	TST.B	(A0)+
	BEQ	.n
	MOVEQ	#0,D3
	MOVEM.L	D5-D7,-(SP)
	MOVEM.L	(A1),D0/D5-D7
	CMP.L	(A2),D0
	BNE.S	.0
	CMP.L	4(A2),D5
	BEQ.S	.0e
.0:	ST	(A3)
	ST	D3
.0e:	CMP.L	8(A2),D6
	BNE.S	.1
	CMP.L	12(A2),D7
	BEQ.S	.1e
.1:	ST	1(A3)
	ST	D3
.1e:	MOVEM.L	16(A1),D0/D5-D7
	CMP.L	16(A2),D0
	BNE.S	.2
	CMP.L	20(A2),D5
	BEQ.S	.2e
.2:	ST	2(A3)
	ST	D3
.2e:	CMP.L	24(A2),D6
	BNE.S	.3
	CMP.L	28(A2),D7
	BEQ.S	.3e
.3:	ST	3(A3)
	ST	D3
.3e:	MOVEM.L	(SP)+,D5-D7
	TST.B	D3
	BEQ.S	.n
	MOVEQ	#-1,D2
	MOVE.L	A1,D0
	SUB.L	#VRAM,D0
	MOVE.W	D0,(A6)+
.n:	LEA	32(A1),A1
	LEA	32(A2),A2
	ADDQ.L	#4,A3
	DBF	D4,.b
	DBF	D1,.q
	RTS

; ---- the drawing
	CNOP	0,4
AmgCfNew:
	MOVE.B	D7,AmgCfM
	LEA	AmgCfList,A6
	SF	AmgTmsFull
	BSR	AmgCfTab
	CLR.L	AmgCfAny
	MOVE.L	#AmgCfCellG1,AmgCfCell
	CMP.B	#3,D7
	BEQ.S	.same
	MOVE.L	#AmgCfCellG2,AmgCfCell
.same:	MOVEM.L	AmgCfN+AmgCfPatB,D0-D2	; the patterns or the colours from somewhere else?
	CMP.L	AmgCfO+AmgCfPatB,D0
	BNE.S	.moved
	CMP.L	AmgCfO+AmgCfColB,D1
	BNE.S	.moved
	CMP.L	AmgCfO+AmgCfPatM,D2
	BEQ.S	.here
.moved:	LEA	AmgCfD,A3		; every cell looked at, line by line
	MOVE.W	#768/16-1,D3
	MOVEQ	#-1,D4
.mv:	MOVE.L	D4,(A3)+
	MOVE.L	D4,(A3)+
	MOVE.L	D4,(A3)+
	MOVE.L	D4,(A3)+
	DBF	D3,.mv
	MOVE.L	D4,AmgCfAny
	MOVE.L	D1,D2			; and both tables into AmgCvVdr
	CMP.B	#3,D7
	BEQ.S	.mv1
	MOVE.W	#192-1,D1
	BSR	AmgCfAll
	MOVE.L	D2,D0
	MOVE.W	#192-1,D1
	BSR	AmgCfAll
	BRA	.rows
.mv1:	MOVEQ	#64-1,D1
	BSR	AmgCfAll
	MOVE.W	D2,(A6)+
	BRA	.rows
.here:	CMP.B	#3,D7
	BEQ	.g1
; Graphic II
	MOVE.W	AmgCfN+AmgCfColM,D1
	AND.W	AmgCfN+AmgCfPatM,D1
	CMP.W	#$1FFF,D1
	BNE	.part
; every third its own patterns and colours: both into AmgCfD straight away
	LEA	AmgCfD,A3
	LEA	AmgCfAny,A4
	MOVEQ	#0,D7
.t:	MOVEQ	#0,D2
	MOVE.L	D7,D0
	ADD.L	AmgCfN+AmgCfPatB,D0
	MOVEQ	#64/4-1,D1
	BSR	AmgCfScan
	LEA	-256(A3),A3
	MOVE.L	D7,D0
	ADD.L	AmgCfN+AmgCfColB,D0
	MOVEQ	#64/4-1,D1
	BSR	AmgCfScan
	MOVE.B	D2,(A4)+
	ADD.W	#$800,D7
	CMP.W	#$1800,D7
	BCS.S	.t
	BRA	.rows
; registers 3 or 4 share them between thirds: each on its own, then AmgCfD through the masks
.part:	MOVEQ	#0,D2
	LEA	AmgCfDP,A3
	MOVE.L	AmgCfN+AmgCfPatB,D0
	MOVEQ	#192/4-1,D1
	BSR	AmgCfScan
	LEA	AmgCfDC,A3
	MOVE.L	AmgCfN+AmgCfColB,D0
	MOVEQ	#192/4-1,D1
	BSR	AmgCfScan
	TST.B	D2
	BEQ	.rows
	MOVE.L	#$FFFFFF00,AmgCfAny
	MOVE.W	AmgCfN+AmgCfPatM,D3	; four pattern numbers a long: (n x 8 AND mask) / 8
	LSR.W	#3,D3
	MOVE.W	AmgCfN+AmgCfColM,D4
	LSR.W	#3,D4
	LEA	AmgCfDP,A0
	LEA	AmgCfDC,A1
	LEA	AmgCfD,A3
	MOVEQ	#0,D5
.m:	MOVE.W	D5,D0
	AND.W	D3,D0
	MOVE.L	(A0,D0.W),D1
	MOVE.W	D5,D0
	AND.W	D4,D0
	OR.L	(A1,D0.W),D1
	MOVE.L	D1,(A3)+
	ADDQ.W	#4,D5
	CMP.W	#768,D5
	BCS.S	.m
	LEA	AmgCfDP,A0
	MOVE.W	#768*2/4-1,D0
.mc:	CLR.L	(A0)+
	DBF	D0,.mc
	BRA	.rows
; Graphic I
.g1:	MOVE.L	AmgCfN+AmgCfPatB,D0
	MOVEQ	#0,D2
	LEA	AmgCfD,A3
	MOVEQ	#64/4-1,D1
	BSR	AmgCfScan
	MOVE.L	AmgCfN+AmgCfColB,D0
	MOVE.W	D0,D1
	LSR.W	#5,D1
	LEA	Regs+TabRedef,A0
	TST.B	(A0,D1.W)
	BEQ.S	.g1n
	LEA	VRAM,A1
	ADD.L	D0,A1
	LEA	AmgCvVdr,A2
	ADD.L	D0,A2
	LEA	AmgCfD,A3
	MOVEQ	#32-1,D1
.gc:	CMPM.B	(A1)+,(A2)+
	BEQ.S	.gs
	MOVEQ	#-1,D2
	MOVE.L	D2,(A3)
	MOVE.L	D2,4(A3)
.gs:	ADDQ.L	#8,A3
	DBF	D1,.gc
	MOVE.W	D0,(A6)+		; (its block copied, changed or not)
.g1n:	MOVE.B	D2,AmgCfAny
	MOVE.B	D2,AmgCfAny+1
	MOVE.B	D2,AmgCfAny+2

; the rows. A0 = the third's marks, A1 / A3 = the names now / drawn, A2 = the plane buffer,
; A4 = the row's block flag, A6 = the list
.rows:	LEA	VRAM,A1
	LEA	AmgCvVdr,A3
	MOVE.L	AmgCfN+AmgCfNam,D0
	ADD.L	D0,A1
	MOVE.L	AmgCfO+AmgCfNam,D1
	ADD.L	D1,A3
	LEA	AmgCfOnes,A4		; another name table: every row counts as written
	CMP.L	D0,D1
	BNE.S	.rn
	LEA	Regs+TabRedef,A4
	LSR.W	#5,D0
	ADD.W	D0,A4
.rn:
	LEA	PantGfxFast,A2
	LEA	AmgCfD,A0
	MOVEQ	#0,D7			; row 0-23
.row:	MOVE.W	D7,D0
	LSR.W	#3,D0
	MOVE.W	D0,D1
	LSL.W	#8,D1
	MOVE.W	D1,AmgTmsThird
	LEA	AmgCfAny,A5
	TST.B	(A5,D0.W)
	BNE.S	.each
	TST.B	(A4)+			; no pattern or colour of this third differs
	BNE.S	.names
	LEA	32(A1),A1
	LEA	32(A3),A3
	ADD.W	#2048,A2
.next:	ADDQ.W	#1,D7
	CMP.W	#24,D7
	BCS.S	.row
	BRA	.sync
; only names: four at a time while they are the same
.names:	MOVE.L	A1,D0
	SUB.L	#VRAM,D0
	MOVE.W	D0,(A6)+
	MOVEQ	#32-1,D6
.n4:	MOVE.L	(A1)+,D0
	CMP.L	(A3)+,D0
	BNE.S	.nc
.n4n:	ADDQ.L	#4,A2
	SUBQ.W	#4,D6
	BPL.S	.n4
	ADD.W	#2048-32,A2
	BRA.S	.next
.nc:	SUBQ.L	#4,A1
	SUBQ.L	#4,A3
	MOVEQ	#4-1,D5
	MOVEQ	#0,D0
.n1:	MOVE.B	(A1)+,D0
	CMP.B	(A3)+,D0
	BEQ.S	.n1n
	JSR	([AmgCfCell])
.n1n:	ADDQ.L	#1,A2
	SUBQ.W	#1,D6
	DBF	D5,.n1
	TST.W	D6
	BPL.S	.n4
	ADD.W	#2048-32,A2
	BRA.S	.next
; some pattern number of the third marked: name and mark, cell by cell
.each:	TST.B	(A4)+
	BEQ.S	.e0
	MOVE.L	A1,D0
	SUB.L	#VRAM,D0
	MOVE.W	D0,(A6)+
.e0:	LEA	AmgCfD,A0
	CMP.B	#3,AmgCfM
	BEQ.S	.e1
	ADD.W	D1,A0
.e1:	MOVEQ	#0,D0
	MOVEQ	#32-1,D6
.c:	MOVE.B	(A1)+,D0
	CMP.B	(A3)+,D0
	BNE.S	.d
	TST.B	(A0,D0.W)
	BNE.S	.d
.cn:	ADDQ.L	#1,A2
	DBF	D6,.c
	ADD.W	#2048-32,A2
	BRA	.next
.d:	JSR	([AmgCfCell])
	BRA.S	.cn

; what was drawn: the changed blocks into AmgCvVdr, the marks cleared
.sync:	LEA	AmgCfList,A5
	LEA	VRAM,A0
	LEA	AmgCvVdr,A1
	MOVEQ	#0,D7
	BRA.S	.sn
.s:	MOVE.W	(A5)+,D7
	MOVEM.L	(A0,D7.L),D0-D6/A2
	MOVEM.L	D0-D6/A2,(A1,D7.L)
.sn:	CMP.L	A6,A5
	BCS.S	.s
	TST.L	AmgCfAny
	BEQ.S	.nd
	LEA	AmgCfD,A0
	MOVE.W	#768/16-1,D0
.cl:	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	DBF	D0,.cl
; the copy: ours on a ColecoVision, with the last drawing's copy done; else v0.8's, by TabBorGfx
.nd:	TST.B	AmgColOn
	BEQ.S	.v08
	TST.B	AmgCfPend
	BNE.S	.v08
	ST	AmgCfOn
	RTS
.v08:	SF	AmgCfOn
	LEA	AmgCfLn,A0
	MOVEQ	#192/4-1,D0
.l0:	CLR.L	(A0)+
	DBF	D0,.l0
	RTS

; ---- a cell drawn: D0.W = its name, the drawn one at -1(A3), A2 = its place, D7 = the row, D6 =
; 31 - the column. Out: D0's bits 8-31 0. Every other register kept.
; One line (\1): its pattern and colour bytes the same as the drawn ones: nothing.
AmgCfRow2:	MACRO
	MOVE.B	\1(A3),D0
	MOVE.B	\1(A4),D1
	CMP.B	\1(A5),D0
	BNE.S	.d\@
	CMP.B	\1(A6),D1
	BEQ.S	.n\@
.d\@:	MOVE.L	(A0,D0.W*4),D2		; AmgTmsRowM
	AND.L	(A1,D1.W*8),D2
	MOVE.L	4(A1,D1.W*8),D3
	EOR.L	D3,D2
	MOVE.B	D2,(\1*256)+192(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(\1*256)+128(A2)
	SWAP	D2
	MOVE.B	D2,(\1*256)+64(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(\1*256)(A2)
	OR.B	#$80>>\1,D5
.n\@:
	ENDM

	CNOP	0,4
AmgCfCellG2:
	MOVEM.L	D1-D5/A0-A1/A3-A6,-(SP)
	MOVEQ	#0,D3			; the drawn one's
	MOVE.B	-1(A3),D3
	ADD.W	AmgTmsThird,D3
	LSL.W	#3,D3
	MOVE.L	D3,D4
	AND.W	AmgCfO+AmgCfPatM,D3
	ADD.L	AmgCfO+AmgCfPatB,D3
	AND.W	AmgCfO+AmgCfColM,D4
	ADD.L	AmgCfO+AmgCfColB,D4
	ADD.W	AmgTmsThird,D0		; the new one's
	LSL.W	#3,D0
	MOVE.L	D0,D1
	AND.W	AmgCfN+AmgCfPatM,D0
	ADD.L	AmgCfN+AmgCfPatB,D0
	AND.W	AmgCfN+AmgCfColM,D1
	ADD.L	AmgCfN+AmgCfColB,D1
	LEA	VRAM,A4
	LEA	(A4,D0.L),A3
	ADD.L	D1,A4
	LEA	AmgCvVdr,A6
	LEA	(A6,D3.L),A5
	ADD.L	D4,A6
	LEA	AmgTmsRep,A0
	LEA	AmgTmsXY,A1
	MOVEQ	#0,D0
	MOVEQ	#0,D1
	MOVEQ	#0,D5
	AmgCfRow2 0
	AmgCfRow2 1
	AmgCfRow2 2
	AmgCfRow2 3
	AmgCfRow2 4
	AmgCfRow2 5
	AmgCfRow2 6
	AmgCfRow2 7
AmgCfMark:
	TST.B	D5
	BEQ.S	.x
	MOVEQ	#31,D1			; its group: the lines, and v0.8's flag
	SUB.W	D6,D1
	LSR.W	#2,D1
	MOVE.B	#$80,D2
	LSR.B	D1,D2
	LEA	TabBorGfx,A0
	OR.B	D2,(A0,D7.W)
	LEA	AmgCfLn,A0
	LEA	(A0,D7.W*8),A0
	OR.B	D5,(A0,D1.W)
.x:	MOVEM.L	(SP)+,D1-D5/A0-A1/A3-A6
	MOVEQ	#0,D0
	RTS

; Graphic I: one colour byte for the cell. D3 / D4 = AmgTmsXY's X and Y for it.
AmgCfDraw1:	MACRO			; a line drawn: D0 = its pattern byte
	MOVE.L	(A0,D0.W*4),D2
	AND.L	D3,D2
	EOR.L	D4,D2
	MOVE.B	D2,(\1*256)+192(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(\1*256)+128(A2)
	SWAP	D2
	MOVE.B	D2,(\1*256)+64(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(\1*256)(A2)
	ENDM
AmgCfRow1:	MACRO
	MOVE.B	\1(A3),D0
	CMP.B	\1(A5),D0
	BEQ.S	.n\@
	AmgCfDraw1 \1
	OR.B	#$80>>\1,D5
.n\@:
	ENDM
AmgCfRowA:	MACRO
	MOVE.B	\1(A3),D0
	AmgCfDraw1 \1
	ENDM

	CNOP	0,4
AmgCfCellG1:
	MOVEM.L	D1-D5/A0-A1/A3-A6,-(SP)
	MOVEQ	#0,D3
	MOVE.B	-1(A3),D3		; the drawn name
	LEA	VRAM,A4
	MOVE.L	A4,A3
	ADD.L	AmgCfN+AmgCfPatB,A3
	LEA	(A3,D0.W*8),A3		; the new pattern
	ADD.L	AmgCfN+AmgCfColB,A4
	LSR.W	#3,D0
	MOVEQ	#0,D1
	MOVE.B	(A4,D0.W),D1		; and colours
	LEA	AmgCvVdr,A6
	MOVE.L	A6,A5
	ADD.L	AmgCfO+AmgCfPatB,A5
	LEA	(A5,D3.W*8),A5		; the drawn ones
	ADD.L	AmgCfO+AmgCfColB,A6
	LSR.W	#3,D3
	CMP.B	(A6,D3.W),D1
	SNE	D5
	LEA	AmgTmsXY,A1
	MOVE.L	(A1,D1.W*8),D3
	MOVE.L	4(A1,D1.W*8),D4
	LEA	AmgTmsRep,A0
	MOVEQ	#0,D0
	TST.B	D5
	BNE	.all
	AmgCfRow1 0
	AmgCfRow1 1
	AmgCfRow1 2
	AmgCfRow1 3
	AmgCfRow1 4
	AmgCfRow1 5
	AmgCfRow1 6
	AmgCfRow1 7
	BRA	AmgCfMark
.all:	AmgCfRowA 0
	AmgCfRowA 1
	AmgCfRowA 2
	AmgCfRowA 3
	AmgCfRowA 4
	AmgCfRowA 5
	AmgCfRowA 6
	AmgCfRowA 7
	BRA	AmgCfMark

AmgCfCopy:	MACRO			; line \1 of a group, if bit 7 of D2
	ADD.B	D2,D2
	BCC.S	.y\@
	MOVE.L	(\1*256)+192(A1),(\1*256)+192(A5)
	MOVE.L	(\1*256)+128(A1),(\1*256)+128(A5)
	MOVE.L	(\1*256)+64(A1),(\1*256)+64(A5)
	MOVE.L	(\1*256)(A1),(\1*256)(A5)
.y\@:
	ENDM

; ---- ImprimeGfx2's start (Main), in place of TST.B DirPrefs+$1D: v0.8's copy goes on (Z from
; that TST), or ours, then back to ImprimeGfx2's caller. (The background priority mask needs
; nothing: in these modes it hides no sprite anywhere, AmgTmsEnter, and the last whole drawing set it.)
	CNOP	0,4
AmgCfChip:
	TST.B	AmgCfOn
	BNE.S	.ours
	SF	AmgCfPend
	TST.B	DirPrefs+$1D
	RTS
.ours:	ADDQ.L	#4,SP
	SF	AmgCfOn
	LEA	TabBorGfx,A0
	LEA	AmgCfLn,A4
	LEA	PantGfxFast,A1
	LEA	PantGfx,A5
	MOVEQ	#24-1,D0
.row:	TST.B	(A0)+
	BNE.S	.do
	ADDQ.L	#8,A4
	ADD.W	#2048,A1
	ADD.W	#2048,A5
	DBF	D0,.row
	RTS
.do:	CLR.B	-1(A0)
	MOVEQ	#8-1,D1
.grp:	MOVE.B	(A4)+,D2
	BEQ	.none
	CLR.B	-1(A4)
	AmgCfCopy 0
	AmgCfCopy 1
	AmgCfCopy 2
	AmgCfCopy 3
	AmgCfCopy 4
	AmgCfCopy 5
	AmgCfCopy 6
	AmgCfCopy 7
.none:	ADDQ.L	#4,A1
	ADDQ.L	#4,A5
	DBF	D1,.grp
	ADD.W	#2048-32,A1
	ADD.W	#2048-32,A5
	DBF	D0,.row
	RTS

AmgCfNam	=0			; in AmgCfN and AmgCfO: the name table's VRAM offset,
AmgCfPatB	=4			; the patterns' and the colours' (longs),
AmgCfColB	=8
AmgCfPatM	=12			; Graphic II's masks (words)
AmgCfColM	=14
AmgCfOnes:	DCB.B	24,$FF
	CNOP	0,4

	SECTION	AmgCvFastBss,BSS
AmgCfD:		DS.B	768		; a byte a pattern number (and third): it differs
AmgCfDP:	DS.B	768		; the same for the patterns and the colours alone, when registers 3
AmgCfDC:	DS.B	768		; or 4 share them between thirds
AmgCfLn:	DS.B	24*8		; the lines drawn in each group of 4 cells (bit 7 the top one)
AmgCfList:	DS.W	192+192+24+8	; the changed blocks' VRAM offsets
AmgCfN:		DS.L	4		; where the tables are (AmgCfNam ...)
AmgCfO:		DS.L	4		; and where the picture on screen was drawn from
AmgCfCell:	DS.L	1
AmgCfAny:	DS.B	4		; a third has marks
AmgCfM:		DS.B	1		; the mode
AmgCfOn:	DS.B	1		; the next copy is AmgCfChip's
AmgCfPend:	DS.B	1		; a drawing v0.8's copy has not taken yet
