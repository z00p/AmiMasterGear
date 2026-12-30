; AmgVPos.asm: AMG_VPOS (after 3.2, the AGA program): the picture centred on a 60 Hz screen, and the
; show-fps strip above it blank like the rest of the border (the owner, 30 Dec 2026).
;
; v0.8 starts the 192 lines at Amiga line $3B on 50 and 60 Hz. A 60 Hz field shows lines 22-261, so
; the picture was 14 lines low there. It starts at $2D now; 50 Hz and the 224-line picture ($1B) stay.
; Everything else follows AmgTop and AmgDiwTop (Amg10.asm, AmgM224Set: the copper list's waits, the
; Game Gear's window, the sprites' first line); the window's end is set here.
;
; The strip's BPLCON3 ($1040) had no BRDRBLNK, and its window was open with no bitplanes on: ten lines
; of colour 0 across the screen, the rest of the border blank. Both are black, but a display with
; raised blacks shows the difference. Now it takes Black Border's bit from the picture's BPLCON3, and
; with the fps off its window stays shut.
;
; Sites (AmgM224Set, same sizes): MOVE.W AmgTop,D1 and MOVE.W D2,Plano1+18.

	SECTION	AmgVPosCode,CODE

AMGVP_UP = 14

; D1.W = AmgTop. D2 used; D0 kept
AmgVpTop:
	MOVE.W	#$FBA1,Bordes+6		; the window's end (the Game Gear's is set after this)
	TST.B	AmgM224On
	BNE.S	.s
	TST.B	DirPrefs+$0F		; Screen: 0 = 50 Hz
	BEQ.S	.s
	SUB.W	#AMGVP_UP,AmgTop
	SUB.W	#AMGVP_UP*$100,AmgDiwTop
	SUB.W	#AMGVP_UP*$100,Bordes+6
.s:	MOVE.W	BpCon3+2,D2
	AND.W	#$0020,D2		; BRDRBLNK: Black Border
	TST.B	Regs+Consola
	BEQ.S	.m
	MOVEQ	#$20,D2			; the Game Gear's border: black always (AMG_GGBORDER)
.m:	OR.W	#$1040,D2
	MOVE.W	D2,BpCon3Fps+2
	MOVE.W	AmgTop,D1
	RTS

; D2.W = the strip's DIWSTRT
AmgVpWin:
	MOVE.W	D2,Plano1+18
	TST.B	DirPrefs+$12		; Show Fps
	BNE.S	.x
	MOVE.W	AmgDiwTop,Plano1+18	; off: open from the picture on
.x:	RTS
