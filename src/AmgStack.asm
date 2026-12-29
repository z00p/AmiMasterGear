; AmgStack.asm: 2.2, AMG_SPREAD - the Z80 stack through the mapper (the owner, 3 Dec 2026: "Yes go
; ahead with stack fix"; docs/timing-research.md section 12).
;
; On the console a stack access is a memory access like any other. POP, RET and EX (SP) read
; through the mapper, so with SP in ROM they read the ROM; PUSH, CALL, RST and the interrupt
; write through it, and a write to ROM is lost. Back to the Future Part III uploads its horse
; tiles with SP pointed into banked ROM ($1F29: LD SP,HL, then POP HL + OUTI). v0.8 worked A6
; (SP in Amiga memory) out from the write pages, where ROM is NoRAM, so those POPs read junk.
;
; - A6 comes from the read pages (AmgSpSet, through Main's CogePagS / CogePagP / CogePagPF):
;   LD SP,nn / HL / IX / IY / (nn), INC / DEC SP, the 256-byte crossings of PUSH / POP / CALL /
;   RET / RST, interrupt and NMI entry, Continue (Load Frozen continues through it), Power ON,
;   and a mapper write (Sega or Codemasters) while SP is below $C000, so SP follows the bank as
;   on the console (v0.8 kept the old bank). Work RAM and cartridge RAM are the same page in
;   both tables: nothing changes for a stack in RAM.
; - Layout: each site in Main is v0.8's size (NOPs after the JSR), the mapper hooks go in through
;   Amg10's tables (AmgCmOps, AmgCmSega: the same size), and this is the program's last hunk, so
;   Juan's code, Regs and the other hunks keep their addresses. On the 68030/50 the speed moves
;   by several per cent when they move (a first version that grew the handlers: Micro Machines
;   -6%, Sonic +1-3%, from layout alone).
; - Pushes while SP is in a ROM page: A6 then points into AMG's copy of the ROM, and v0.8's fast
;   push (MOVE -(A6)) would write into it. When SP goes into a ROM page AmgSpSet swaps the 26
;   handlers that write through A6 (PUSH BC/DE/HL/AF/IX/IY, CALL, CALL cc, RST, EX (SP),HL/IX/IY)
;   for the ones below, which move SP and drop the bytes, and puts Juan's back when SP leaves.
;   A push across a 256-byte boundary and the interrupt write byte by byte through the write
;   pages (v0.8's code: a ROM byte goes to NoRAM, a RAM byte is kept), so they need no swap.
; Cost: nothing on the fast paths while SP is in RAM (Juan's handlers, unchanged). An SP
; refresh (the rare paths above) is a JSR, 9 instructions and 2 NOPs instead of v0.8's 3; a
; mapper write about 6 more; a swap 48 table writes (BTTF III: into ROM and back once in every
; 4th frame).
; AmiMSX (Juan's core too) fixed the read side the same way (its CogePagS and MPOP crossing);
; its pushes with SP in ROM still go into its ROM copy. Here they are dropped, as on the console.

	SECTION	AmgStackCode,CODE

; ---- A6 = the Z80 SP (D0.W) in Amiga memory through the read pages, and the push handlers for
; the page's kind. JSR from a handler (A7 on a Restas entry: room for one return address). Out:
; D1 = the SP (upper word 0), the CCR changed, every other register kept.
	CNOP	0,4
AmgSpSet:
	IFD	AMG_RAMMIRROR
	BFEXTU	D0{16:3},D1
	ELSE
	BFEXTU	D0{16:2},D1
	ENDC
	MOVE.L	PagRead(A3,D1.W*4),A6
	CMP.L	PagWrite(A3,D1.W*4),A6	; RAM: the same page both ways; ROM writes go to NoRAM
	SNE	D1			; $FF: SP is in ROM
	CMP.B	AmgSpRom(PC),D1
	BNE.S	AmgSpSwap
AmgSpAdd:
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	ADD.L	D1,A6
	RTS

; ---- A push's last byte: D2.B to the Z80 address in D1.W (upper word 0) through the write
; pages, then A6 for the SP in D0 (Main's CogePagP, CogePagPF, the interrupt). A4 used.
AmgSpPB:
	CogePagE D1,A4
	MOVE.B	D2,(A4)
	BRA.S	AmgSpSet

; SP went into a ROM page (D1.B = $FF) or back into RAM (0): the handlers that write through A6.
AmgSpSwap:
	MOVE.B	D1,AmgSpRom
	IFD	AUTOSPQUIT
	BEQ.S	.nq			; test builds: SP into ROM once AutoTest armed it: back to the
	TST.B	AutoSpArm		; menu after this instruction (Main's AmgIrqFrcGo -> AutoSpQuitGo),
	BEQ.S	.nq			; as a register 0/1 write asks for the interrupt check
	SF	AutoSpArm
	ST	AutoSpGo
	BSET	#7,AmgIrqFrc
	BNE.S	.nq
	MOVE.W	(A3),AmgIrqCnt
	SUB.W	#$4000,(A3)
.nq:
	ENDC
	MOVEM.L	D2/A4-A5,AmgSpRegs
	LEA	AmgSpOps(PC),A4
.op:	MOVE.L	(A4)+,D2		; the table slot (0: the end)
	BEQ.S	.done
	MOVE.L	D2,A5
	MOVE.L	(A4)+,D2		; Juan's handler
	TST.B	D1
	BEQ.S	.put
	MOVE.L	(A4),D2			; the one for SP in ROM
.put:	ADDQ.L	#4,A4
	MOVE.L	D2,(A5)
	BRA.S	.op
.done:	MOVEM.L	AmgSpRegs(PC),D2/A4-A5
	BRA.S	AmgSpAdd

; ---- The handlers while SP is in a ROM page: Juan's (Main's MCALL, MRST, MPUSH, EX (SP)) with
; the fast push (both bytes in SP's page, so both lost) only moving SP. Across a 256-byte
; boundary as Juan's: each byte through the write pages, then A6 again (SP may be in RAM now).

; after SUBQ.B #2,D0 borrowed: the word in \1 (a register) pushed byte by byte; D1, D2 used
AmgSrCross:	MACRO
	SUB.W	#$100,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.W	\1,D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	MOVE.B	D1,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	D2,(A6)
	JSR	AmgSpSet
	ENDM

; CALL nn (\1 = cycles), as MCALL
AmgSrCall:	MACRO
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
\@R:	ROR.W	#8,D1
	MOVE.L	A5,A4
	SUB.W	(A7),A4
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	SUBQ.B	#2,D0
	BCS.S	\@D
	SUBQ.L	#2,A6			; the return address is lost in ROM
	Otra	\1
\@M:	CheckW	D1
	BRA.S	\@R
\@D:	AmgSrCross A4
	Otra	\1
	ENDM

AmgSrCallC:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	ADDQ.W	#2,A5
	Otra	\3
\@:	AmgSrCall \2
	ENDM

; RST \1 (\2 = cycles), as MRST
AmgSrRst:	MACRO
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	LEA	Restas(A3),A7
	MOVE.L	PagRead(A3),A4
	LEA	\1(A4),A5
	SUBQ.B	#2,D0
	BCS.S	\@D
	SUBQ.L	#2,A6
	Otra	\2
\@D:	MOVE.W	D1,A4
	AmgSrCross A4
	Otra	\2
	ENDM

; PUSH \1 (a register, or AF; \2 = cycles), as MPUSH
AmgSrPush:	MACRO
	IFC	"AF","\1"
	BFEXTU	D0{23:8},D1
	MOVE.B	ANA(A3),Flags_DAA(A3,D1.W*4)
	ENDC
	SUBQ.B	#2,D0
	BCS.S	\@D
	SUBQ.L	#2,A6
	Otra	\2
\@D:
	IFC	"AF","\1"
	SUB.W	#$100,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.B	D7,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	Flags_Push(A3,D3.W*4),(A6)
	JSR	AmgSpSet
	ELSE
	AmgSrCross \1
	ENDC
	Otra	\2
	ENDM

	CNOP	0,4
AmgSrCALL:	AmgSrCall	17
AmgSrCALLNZ:	AmgSrCallC	NE,17,10
AmgSrCALLZ:	AmgSrCallC	EQ,17,10
AmgSrCALLNC:	AmgSrCallC	CC,17,10
AmgSrCALLC:	AmgSrCallC	CS,17,10
AmgSrCALLP:	AmgSrCallC	PL,17,10
AmgSrCALLM:	AmgSrCallC	MI,17,10
AmgSrCALLPO:	AmgSrCallC	VC,17,10
AmgSrCALLPE:	AmgSrCallC	VS,17,10

AmgSrRST0:	AmgSrRst	$00,11
AmgSrRST8:	AmgSrRst	$08,11
AmgSrRST10:	AmgSrRst	$10,11
AmgSrRST18:	AmgSrRst	$18,11
AmgSrRST20:	AmgSrRst	$20,11
AmgSrRST28:	AmgSrRst	$28,11
AmgSrRST30:	AmgSrRst	$30,11
AmgSrRST38:	AmgSrRst	$38,11

AmgSrPUSHAF:	AmgSrPush	AF,11
AmgSrPUSHHL:	AmgSrPush	D4,11
AmgSrPUSHBC:	AmgSrPush	D5,11
AmgSrPUSHDE:	AmgSrPush	D6,11
AmgSrPUSHIX:	AmgSrPush	A0,15
AmgSrPUSHIY:	AmgSrPush	A1,15

; EX (SP),HL / IX / IY: the register from the stack, its old value lost in ROM (Juan's cycles)
AmgSrEXSPHL:
	IFD	AMG_ZTIME
	JMP	AmgZtSrEXSPHL		; (AmgZtime.asm; the same 20 bytes)
	DCB.B	20-6,0
	ELSE
	MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	D4,D1
	Otra	4
	ENDC
AmgSrEXSPIX:
	MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	A0,D1
	MOVEQ	#0,D1
	Otra	23
AmgSrEXSPIY:
	MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	A1,D1
	MOVEQ	#0,D1
	Otra	23

; ---- The table slots: the slot, Juan's handler, the one for SP in ROM. The main table's
; entries are two longs, the same (ArrTabInst); the DD and FD tables' one.
AmgSpOp:	MACRO			; \1 = opcode, \2 = Juan's, \3 = SP in ROM (main table)
	DC.L	Instr+(\1*8),\2,\3
	DC.L	Instr+(\1*8)+4,\2,\3
	ENDM

	CNOP	0,4
AmgSpOps:
	AmgSpOp	$C4,CALLNZ,AmgSrCALLNZ
	AmgSpOp	$CC,CALLZ,AmgSrCALLZ
	AmgSpOp	$CD,CALL,AmgSrCALL
	AmgSpOp	$D4,CALLNC,AmgSrCALLNC
	AmgSpOp	$DC,CALLC,AmgSrCALLC
	AmgSpOp	$E4,CALLPO,AmgSrCALLPO
	AmgSpOp	$EC,CALLPE,AmgSrCALLPE
	AmgSpOp	$F4,CALLP,AmgSrCALLP
	AmgSpOp	$FC,CALLM,AmgSrCALLM
	AmgSpOp	$C7,RST0,AmgSrRST0
	AmgSpOp	$CF,RST8,AmgSrRST8
	AmgSpOp	$D7,RST10,AmgSrRST10
	AmgSpOp	$DF,RST18,AmgSrRST18
	AmgSpOp	$E7,RST20,AmgSrRST20
	AmgSpOp	$EF,RST28,AmgSrRST28
	AmgSpOp	$F7,RST30,AmgSrRST30
	AmgSpOp	$FF,RST38,AmgSrRST38
	AmgSpOp	$C5,PUSHBC,AmgSrPUSHBC
	AmgSpOp	$D5,PUSHDE,AmgSrPUSHDE
	AmgSpOp	$E5,PUSHHL,AmgSrPUSHHL
	AmgSpOp	$F5,PUSHAF,AmgSrPUSHAF
	AmgSpOp	$E3,EXSPHL,AmgSrEXSPHL
	DC.L	InsDD+($E5*4),PUSHIX,AmgSrPUSHIX
	DC.L	InsDD+($E3*4),EXSPMIX,AmgSrEXSPIX
	DC.L	InsFD+($E5*4),PUSHIY,AmgSrPUSHIY
	DC.L	InsFD+($E3*4),EXSPMIY,AmgSrEXSPIY
	DC.L	0

; ---- Mapper writes: SP below $C000 follows its slot's new bank (as on the console).
; Sega registers $FFFC-$FFFF: Main's Mapper / Mapper2 JSR these through MapperROM (Amg10's
; AmgCmSega with the switch). One return address fits on A7 (a Restas entry): it is kept aside,
; v0.8's register code returns here, then it goes back on and AmgSpSet returns to the Mapper.
AmgSpReg:	MACRO
	MOVE.L	(A7),AmgSpRet
	MOVE.L	#AmgSpRegEnd,(A7)
	JMP	\1
	ENDM

	CNOP	0,4
AmgSpFFFC:	AmgSpReg FFFC
AmgSpFFFD:	AmgSpReg FFFD
AmgSpFFFE:	AmgSpReg FFFE
AmgSpFFFF:	AmgSpReg FFFF
AmgSpRegEnd:
	MOVE.L	AmgSpRet(PC),-(A7)
	CMP.W	#$C000,D0		; RAM ($C000-$FFFF) is in no slot
	BCS	AmgSpSet
	RTS

	IFD	AMG_CODIES
; Codemasters ($0000 / $4000 / $8000 from LD (nn) / (HL) / (BC) / (DE),A): Amg10's handlers, then
; the same SP check (Amg10's AmgCmOps puts these in with the switch). D1 = the address.
AmgSpCm:	MACRO			; \1 = cycles, \2 = v0.8's handler
	JSR	AmgCmWhich
	BEQ.S	\@n
	IFC	"13","\1"
	ADDQ.W	#2,A5
	ENDC
	JSR	AmgCmBank
	CMP.W	#$C000,D0
	BCC.S	\@r
	JSR	AmgSpSet
\@r:	Otra	\1
\@n:	JMP	\2
	ENDM

	CNOP	0,4
AmgSpCmLDMA:
	MOVE.W	(A5),D1
	ROR.W	#8,D1
	AmgSpCm	13,LDMA
AmgSpCmLDHLA:
	MOVE.W	D4,D1
	AmgSpCm	7,LDHLA
AmgSpCmLDBCA:
	MOVE.W	D5,D1
	AmgSpCm	7,LDBCA
AmgSpCmLDDEA:
	MOVE.W	D6,D1
	AmgSpCm	7,LDDEA
	ENDC

	IFD	AUTOSPQUIT
AutoSpQuitGo:
	SF	AutoSpGo
	SF	AmgIrqFrc
	ADD.W	#$4000,(A3)		; the line's count back, as AmgIrqFrcGo
	JMP	InterSalir		; Esc's way out
AutoSpGo:	DC.B	0
	CNOP	0,4
	ENDC

AmgSpRegs:	DS.L	3
AmgSpRet:	DS.L	1
AmgSpRom:	DC.B	0		; $FF: SP is in a ROM page, the handlers above are in
	CNOP	0,4
