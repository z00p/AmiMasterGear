; AmgMenuPos.asm: AMG_MENUPOS (after 3.2, the AGA program): the menu's screen in the middle of the display.
;
; Juan opens his 640x212 screen at 0,0, Amiga line $2C. The chipset shows lines 22-261 at 60 Hz and 26-311
; at 50 Hz, and hires pixels -71 to 684 counted from the screen's left edge (the border has the screen's
; colour 0, so its size shows). The middle is 14 pixels left, and 8 lines up at 60 Hz or 19 down at 50 Hz.
;
; The screen is PAL, but a game leaves BEAMCON0 as its Screen setting had it, and the menu stays at that
; rate. When the screen opens the rate comes from the beam. Before a game the Screen setting gives it: the
; screen is moved then, not on the way back, because moving a screen can make the OS set the rate again.
; AmiPC-Engine does the same, with the same numbers.
;
; Sites, same sizes: SetupScreen's LEA ScreenTags,A1 and MOVE.L D0,Scr; ContinueCon's MOVE.W D1,$DFF1DC.

	SECTION	AmgMenuPosCode,CODE

AMGMP_X = -14
AMGMP_Y60 = -8
AMGMP_Y50 = 19

	CNOP	0,4
AmgMpTags:
	LEA	AmgMpTagL(PC),A1
	RTS

; D0 = the new screen, or 0; A6 = Intuition. D0 kept
AmgMpOpen:
	MOVE.L	D0,Scr
	BEQ.S	.x
	BSR.S	AmgMpPlace
	TST.L	D0
.x:	RTS

; ---- the screen has just opened
AmgMpPlace:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	BSR	AmgMpBeam
	MOVEQ	#AMGMP_Y60,D3
	CMP.W	#270,D0
	BCS.S	.y
	BSR.S	AmgMp50
.y:	BSR	AmgMpTo
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; ---- before a game: D1.W = BEAMCON0 for it (0 = 60 Hz), written last. All registers kept
AmgMpGame:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVEQ	#AMGMP_Y60,D3
	TST.W	D1
	BEQ.S	.y
	BSR.S	AmgMp50
.y:	BSR	AmgMpTo
	BNE.S	.x
	MOVEQ	#4,D1			; the OS's own rate change done first
	MOVE.L	_DosBase,A6
	JSR	-198(A6)		; Delay
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	MOVE.W	D1,$DFF1DC
	RTS

; ---- D3 = the line at 50 Hz: AMGMP_Y50, or 0 with another chipset screen open (an AGA Workbench), as
;      that would show in the lines left free above the menu
AmgMp50:
	MOVEQ	#0,D3
	LEA	AmgMpGfxN,A1
	MOVEQ	#39,D0
	MOVE.L	4.W,A6
	JSR	-552(A6)		; OpenLibrary
	MOVE.L	D0,D7
	BEQ.S	.x
	MOVE.L	_IntuitionBase,A6
	MOVEQ	#0,D0
	JSR	-414(A6)		; LockIBase
	MOVE.L	D0,-(SP)
	MOVEQ	#AMGMP_Y50,D3
	MOVE.L	60(A6),A2		; ib_FirstScreen
.s:	MOVE.L	A2,D0
	BEQ.S	.e
	CMP.L	Scr,D0
	BEQ.S	.n
	LEA	44(A2),A0		; sc_ViewPort
	MOVE.L	D7,A6
	JSR	-792(A6)		; GetVPModeID
	CMP.L	#$00100000,D0		; the chipset's modes are below; graphics cards' far above
	BCC.S	.n
	IFND	AUTOMENUC		; test: placed as with nothing behind
	MOVEQ	#0,D3
	ENDC
	BRA.S	.e
.n:	MOVE.L	(A2),A2			; sc_NextScreen
	BRA.S	.s
.e:	MOVE.L	(SP)+,A0
	MOVE.L	_IntuitionBase,A6
	JSR	-420(A6)		; UnlockIBase
	MOVE.L	D7,A1
	MOVE.L	4.W,A6
	JMP	-414(A6)		; CloseLibrary
.x:	RTS

; ---- the screen to line D3, and left, if it is not there. Z set: moved
AmgMpTo:
	MOVE.L	Scr,D0
	BEQ.S	.n
	MOVE.L	D0,A0
	CMP.W	10(A0),D3		; sc_TopEdge
	BNE.S	.go
	CMP.W	#AMGMP_X,8(A0)		; sc_LeftEdge
	BEQ.S	.n
.go:	MOVE.L	_IntuitionBase,A6
	CMP.W	#39,20(A6)
	BCS.S	.n
	MOVEQ	#5,D0			; SPOS_ABSOLUTE, SPOS_FORCEDRAG
	MOVEQ	#AMGMP_X,D1
	MOVE.L	D3,D2
	MOVEQ	#0,D3
	MOVEQ	#0,D4
	JSR	-792(A6)		; ScreenPosition (V39)
	MOVEQ	#0,D0
	RTS
.n:	MOVEQ	#1,D0
	RTS

; ---- D0.W = the last line of a field, after two whole ones (a new rate starts with a field)
AmgMpBeam:
	MOVE.L	4.W,A6
	JSR	-132(A6)		; Forbid
	MOVEQ	#0,D0			; the last field's highest line
	MOVEQ	#0,D1			; this field's
	MOVEQ	#4,D4			; fields to go
	MOVE.L	#400000,D5		; (no beam: give up)
.p:	MOVE.L	$DFF004,D2
	LSR.L	#8,D2
	AND.W	#$7FF,D2
	CMP.W	D1,D2
	BCC.S	.up
	MOVE.W	D1,D0
	MOVEQ	#0,D1
	SUBQ.W	#1,D4
	BEQ.S	.e
	BRA.S	.n
.up:	MOVE.W	D2,D1
.n:	SUBQ.L	#1,D5
	BNE.S	.p
.e:	MOVE.W	D0,-(SP)
	JSR	-138(A6)		; Permit
	MOVE.W	(SP)+,D0
	RTS

	CNOP	0,4
AmgMpTagL:
	DC.L	$80000033,AmgMpClip	; SA_DClip: room to move the screen up and left
	DC.L	$8000003E,0		; SA_Draggable FALSE: else Intuition brings the screen back to 0,0 while its menu bar is open
	DC.L	2,ScreenTags		; TAG_MORE
AmgMpClip:
	DC.W	-60,-40,699,300
AmgMpGfxN:	DC.B	"graphics.library",0
	EVEN
