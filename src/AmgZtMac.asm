; AmgZtMac.asm: AMG_ZTIME: the macros of AmgZtime.asm (its text says what they are for)

; PC back to the ED. Its page is the one A7 stands for, unless the instruction began in the page before
AmgZtBack	MACRO
	SUBQ.L	#1,A5
	CMP.L	Desbor(A7),A5		; the page's start + 1
	BCS.S	\@p
	SUBQ.L	#1,A5
	BRA.S	\@x
\@p:	MOVEQ	#0,D1
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
\@x:
	ENDM

; D1.W = the rounds of 21 cycles that start in this line, less 1 (a count below 0: one, as after EI)
AmgZtQ	MACRO
	MOVEQ	#0,D1
	MOVE.W	(A3),D1
	BPL.S	\@p
	MOVEQ	#0,D1
\@p:	DIVU.W	#21,D1
	ENDM

; the start of LDIR / LDDR: the rounds to do now less 1 in D5, the BC after them in AmgZtBC, all
; but the last round charged
AmgZtLd	MACRO
	MOVE.W	D5,AmgZtBC
	AmgZtQ
	SUBQ.W	#1,D5
	CMP.W	D1,D5
	BLS.S	\@w			; all of them
	MOVE.W	D1,D5
\@w:	SUB.W	D5,AmgZtBC
	SUBQ.W	#1,AmgZtBC
	MOVE.W	D5,D1
	MULU.W	#21,D1
	SUB.W	D1,(A3)
	ENDM

; the end of an I/O round: B down (C stays), then done, the next one, or the line is used up. \1 the loop
AmgZtIo	MACRO
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	\@z
	MOVE.B	D2,D5
	SUB.W	#21,(A3)
	BPL	\1
	AND.B	#$FB,D3			; Z off
	JMP	AmgZtMore
\@z:	MOVE.B	D2,D5
	OR.B	#$04,D3			; Z on
	Otra	16
	ENDM

; the bytes v0.8's handlers take in Main (tools/ztsizes.py)
AMGZ_EXSPHL=	24
AMGZ_INIR=	64
AMGZ_INDR=	64
AMGZ_OTIR=	60
AMGZ_OTDR=	60
AMGZ_LDIR=	108
AMGZ_LDDR=	116
AMGZ_CPIR=	68
AMGZ_CPDR=	68
