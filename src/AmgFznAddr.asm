; AmgFznAddr.asm: 2.2, AMG_FZNADDR - Load Frozen puts the VDP's data pointer back at the saved
; address. Follow-up round, 7 Dec 2026 (docs/timing-research.md section 17): Gunstar Heroes (GG)
; showed rows of wrong tiles across the sky for about a second after Save Frozen + Load Frozen +
; Continue, on both displays (Continue alone was clean).
;
; Cause (v0.8, Juan's Menu): Load Frozen reads the file's chunks in order, Regs before Outs. The
; Regs chunk's handler (FznRegs) ends with UpdateTag (the System cycle gadget), which points A3 at
; its tag list (LEA .tagData(PC),A3) and leaves it there. The Outs chunk's handler (FznOuts) then
; rebuilds A2, the VDP data pointer, as VRAM + DirVRAM(A3): with A3 on the tag list that word is
; 0, so after every Load Frozen in VRAM mode the next data writes went to VRAM $0000 on, not to
; the saved address. The console's VDP keeps its address register: a game that was in the middle
; of an upload (Gunstar Heroes streams its patterns across frames) carries on where it was. In
; AMG the rest of the upload overwrote the first tiles' patterns (the sky's), until the game
; uploaded them again. State dumps before Save and after Load (AutoTest "!D") differed only in A2.
; CRAM mode was right (A2 = VPAL, the address in DirVRAM).
;
; Site: FznOuts (Menu), MOVEQ #0,D1 + MOVE.W DirVRAM(A3),D1 (6 bytes) become JMP AmgFznAddr; the
; word is read from Regs itself. Both programs. Frozen files do not change.

	SECTION	AmgFznAddr,CODE

AmgFznAddr:
	MOVEQ	#0,D1
	MOVE.W	Regs+DirVRAM,D1
	JMP	AmgFznAddrR
