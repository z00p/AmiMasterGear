; AmgRdAhead.asm: 2.2, AMG_RDAHEAD - the VDP's read-ahead buffer (the owner, 4 Dec 2026: "let's get
; it out of the way"; docs/timing-research.md section 13).
;
; The SMS / GG VDP never hands the CPU a VRAM byte straight from VRAM: the data port returns a
; one-byte buffer, which the VDP fills ahead of time (Charles MacDonald's "Sega Master System
; VDP documentation" section 4, and Mesen's SmsVdp::WritePort / ReadPort, which follow it):
; - control port, second byte, code 0 (VRAM read): buffer = VRAM[address], address + 1 (14 bits);
;   codes 1, 2 and 3 do not read
; - data port read: the buffer is returned, then buffer = VRAM[address], address + 1
; - data port write, VRAM or CRAM: the value written goes into the buffer as well
; v0.8 has no buffer: a code 0 set-up was taken as a code 1 one (no read, no step) and a data read
; returned VRAM[address] itself. Wolfchild (Europe) (GG) builds its title logo with code 0 set-ups
; at odd addresses followed by data WRITES, so on the console every name-table entry lands on the
; next whole entry, in AMG one byte early (red and white blobs instead of the logo).
; Also as on the console (and Mesen): a data port read clears the control port's first-byte flag,
; as v0.8's data writes and status reads already did.
;
; Layout: the handlers below replace v0.8's OUTBF / OUTBEa / INBE in the port tables (Main's Ins
; and Outs, Amg10's port mirrors) and in the immediates that switch port $BE between VRAM and CRAM
; (Main's Power ON, OUTBFb, EsVDP, EsVPAL; the Frozen load and save in Menu). Those sites keep
; their size, and this is the program's last hunk, so Juan's code keeps its addresses (the 68030's
; caches make the speed depend on them; see AmgStack.asm).
; Cost: a VRAM data write is v0.8's OUTBEa plus one byte store; a CRAM data write one store and a
; JMP; a code 0 set-up three instructions more than v0.8's; a data read one store and one clear
; more. Codes 1-3 go on to v0.8's OUTBFb after one compare.
; Save states: the buffer is a byte in the Z80 variables that Save Frozen already writes whole
; ($480-$49F, the "Regs" chunk), so states carry it with no format change; older states load it
; as 0 (v0.8 never wrote that byte, and Power ON clears it).
; Not modelled: a data read in CRAM mode (code 3) still reads CRAM (v0.8's INBEb); on the console
; it returns the buffer and reads VRAM, but v0.8 keeps only the palette bits of the address there.

AmgRdBuf=$48C			; (A3): the read-ahead buffer (Power ON clears $480-$7FF)

	SECTION	AmgRdAheadCode,CODE

; ---- control port ($BF and its mirrors): v0.8's OUTBF with code 0 done here
	CNOP	0,8
AmgOutBF:
	NOT.B	IOBF(A3)
	BEQ.S	AmgOutBF2
	SWAP	D2			; the first byte: kept in D2's upper word, as v0.8
	MOVE.B	D1,D2
	SWAP	D2
	RTS
AmgOutBF2:
	CMP.B	#$40,D1
	BCC.S	AmgOutBF13
	SWAP	D2			; code 0, VRAM read: buffer = VRAM[address], address + 1
	MOVE.L	#AmgInBE,Ins+($BE*4)
	MOVE.L	#AmgOutBEa,Outs+($BE*4)
	LSL.W	#8,D1
	MOVE.B	D2,D1
	MOVE.B	(VRAM.L,D1.W),AmgRdBuf(A3)
	ADDQ.W	#1,D1
	AND.W	#$3FFF,D1
	MOVE.W	D1,DirVRAM(A3)
	LEA	(VRAM.L,D1.W),A2
	SWAP	D2
	RTS
AmgOutBF13:
	JMP	OUTBFb			; codes 1-3: v0.8's (its immediates name the handlers below)

; ---- data port write, VRAM: v0.8's OUTBEa, the value into the buffer too
	CNOP	0,8
AmgOutBEa:
	SF	IOBF(A3)
	MOVE.B	D1,AmgRdBuf(A3)
	MOVE.B	D1,(A2)+
	MOVE.W	DirVRAM(A3),D1
	LSR.W	#5,D1
	ST	(TabRedef.W,A3,D1.W)
	ADDQ.B	#1,DirVRAM+1(A3)
	BEQ.S	AmgOutBEaCon
	RTS
AmgOutBEaCon:
	MOVE.W	DirVRAM(A3),D1
	ADD.W	#$0100,D1
	AND.W	#$3FFF,D1
	MOVE.W	D1,DirVRAM(A3)
	LEA	(VRAM.L,D1.W),A2
	RTS

; ---- data port write, CRAM: the value into the buffer, then v0.8's OUTBEb
AmgOutBEb:
	MOVE.B	D1,AmgRdBuf(A3)
	JMP	OUTBEb

; ---- data port read, VRAM: the buffer, then buffer = VRAM[address], address + 1 (v0.8's INBE
; returned VRAM[address] itself)
	CNOP	0,8
AmgInBE:
	SF	IOBF(A3)
	MOVE.B	AmgRdBuf(A3),D1
	MOVE.B	(A2)+,AmgRdBuf(A3)
	ADDQ.B	#1,DirVRAM+1(A3)
	BEQ.S	AmgInBECon
	RTS
AmgInBECon:
	ADDQ.B	#1,DirVRAM(A3)
	CMP.W	#$4000,DirVRAM(A3)
	BCC.S	AmgInBECon2
	RTS
AmgInBECon2:
	CLR.W	DirVRAM(A3)
	LEA	VRAM,A2
	RTS
	CNOP	0,4
