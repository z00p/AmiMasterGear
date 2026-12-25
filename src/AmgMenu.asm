; AmgMenu.asm: AmiMasterGear's big RTG menu (AMG_BIGMENU), AmiGameBoy 2.5's big menu
; (src/hybrid/bigmenu.s there) brought over: Juan's GadToolsBox menu opened in the output-sized
; Picasso96 mode, 1920x1080 (then 1280x720), with the shared kit rtgmenu.s (MIT, rtgmenu.LICENSE):
; his 640x212 layout in a 4:3 area (1440x1080 / 960x720) at the top, straight under the title bar,
; positions and sizes scaled by X 9/4, Y 9/2 at 1080 (X 3/2, Y 3 at 720); frames, bevels and text
; drawn at the screen's own size in the Pixel font (rmfont_18x36 / rmfont_12x24, rtg-framework
; tools/menufont.py, z00p); the logo and the four Joy type pictures redrawn at that resolution
; (src/data/hires_*.bin: the logo by tools/bigmenu_art.py, the Joy type pictures are AmiGameBoy's,
; Juan drew the same four for both). The menu's tick and Amiga key are drawn to the font's size.
; Intuition and GadTools still draw and run everything: before Juan's SetupScreen this file makes
; his numbers and his font bigger (the screen tags, the 10 window tables, the NewGadget tables, the
; IntuiText chains, the ASL requesters' place, the font, the pictures); the 47 GadToolsBox bevels
; go through RmnBevel (RmnPatchBevels). Only the menu: the game keeps its own screen (AmgRtg.asm).
;
; Layout (big menu only): the main window 24 lines taller (Juan's lines, before scaling): Screen
; Options and Cartridge longer, Screen Options' rows 14 lines apart (Juan's 16) with the Scanlines
; selector (Off / On) and the Scanline style list (bm_chpre: an OS 3.2 chooser.gadget pop-up, else
; a cycle gadget; labelled "Style") as its fourth and fifth rows, the Cartridge box's second and
; third rows spread down, the Emulation Speed / Joy-Control row and the buttons 24 lower. The selectors are trimmed to the text's
; height (RmnTrimCycles: test feedback, 26 Nov 2026, "less padding above and below the text").
; AMG_NOSPRROW (2.1, A1200 test feedback 30 Nov 2026: "remove mode under screen option and spr refresh"):
; no SPR Refresh row (bm_skip: GadToolsBox does not make it; its value stays in Juan's prefs and
; MainMenuValues as before), Screen Options in four rows, Screen to Style as Cartridge's Insert to
; system rows, spaced evenly at the screen's size after scaling (bm_even). The RTG play mode is in
; the Display pull-down menu only (AmgRtgMode.asm).
; AMG_BIGCOMPACT (2.1, A1200 photos of test build 46, 30 Nov 2026: the rows in Cartridge and
; Screen Options spread too far apart): both boxes one row (16 lines) taller than Juan's, not 24;
; Screen Options' four rows 16 apart as his, Cartridge's three rows as his (BM_CROW lower, so
; they sit in the middle of the taller box); the 8 lines left over go 2 each above the middle
; boxes, above the Emulation Speed / Joy-Control row, above the buttons and under them.
; AMG_BIGLAYOUT (2.1, A1200 photos of test build 52, 30 Nov 2026): Screen Options' labels in one
; left-aligned column (padded to "GFX Refresh"'s 11 characters: the Pixel font is fixed width) and
; its four selectors at one x and one width, wide enough for "Blended strong" at 720; the box reaches
; 30 of Juan's pixels further left (Cartridge 30 narrower) and 4 further right (to the About box's
; edge, Joy-Control too) for that. Cartridge's rows at the top of the
; box on Screen, GFX Refresh and Scanlines' lines, the spare lines at its foot. No Game Gear /
; Master System selector (bm_skip: Insert's MiraTipoCart still picks it from the extension into
; prefs $16; the classic menu keeps it); ROM: and RAM: with wider fields in that row, lined up
; with Read RAM-Batt and Save RAM-Batt; the cartridge name 29 characters (Juan's 33) to fit its
; narrower field.
; AMG_MODEROW (2.1, A1200 test of build 61, 30 Nov 2026): the Game Gear / Master System selector
; back, as Cartridge's fourth row (on Style's line, the four rows level with Screen Options'),
; labelled "System:" (padded so it starts under ROM:), over the name field's x and width. Juan's
; handling as in the classic menu: Insert's MiraTipoCart sets it from the extension, a pick
; overrides it, Power ON's ActuPrefs puts it in prefs $16.
; AMG_COLONS (2.1, A1200 test of build 61, 30 Nov 2026): Screen Options' labels all end in a
; colon (GFX Refresh:, Scanlines:, Style:), as Insert:, ROM:, RAM: and System:; the column one
; character wider (12): the selectors 2 further right, same width (470-606), the box 4 further
; left (364-611, Cartridge 24-356; its rows end at 350).
;
; Settings in PROGDIR:AmiMasterGear.config (plain text, lines "Key = Value", any case; unknown lines
; are kept when this file rewrites it):
;   Menu = Classic	the menu as before (AMG_RTGMENU's 640x270 / 640x256, else the AGA menu)
;   Menu = 4:3		AMG_WIDEMENU (15 Dec 2026): the 4:3 area as before; without it the big menu
;			spans the whole width (RmnSetup D6 = 3: X = width / 640; Y, the picture
;			blocks and the font as the 4:3 area's; Centrar's texts centred again, bm_recen)
;   Scanlines = On | Off	the Scanlines selector, and
;   ScanlineStyle = 25 | 50 | 75 | blendlight | blend | blendstrong	the Scanline style list
;			(Hard 25/50/75%, Blended light / Blended / strong, Arnold's order and
;			words); both lines written as soon as either changes (the game screen,
;			AmgRtgCfg.asm, reads the same lines). With AMG_RTGCFG the selectors start
;			from AmgCfgScan and AmgCfgStyle (the config, then the ToolTypes, where
;			Arnold's single words such as "Scanlines = blend" also work) and set them,
;			so the next Power ON follows them
; No 1920x1080 or 1280x720 P96 mode, or a screen of it that cannot open, or Juan's tables not as
; expected: the menu as before, untouched.
;
; Hooks (AmiMasterGear_Menu.asm, under IFD AMG_BIGMENU): bm_init in Programa after LoadPrefs and
; AmgRtgMenuMode, before SetupScreen (Juan's start-up code has taken the Workbench start-up message
; by then: no DOS call before that, AmiGameBoy's lesson, alert 87000004 when started from an icon);
; his three DrawImage calls go through bm_drawimage; Quitar calls bm_exit; his gadget table gets
; GD_Scan and GD_ScanSty (and Control finds 18). GadToolsBox/AmiMasterGear.s: the 17th and 18th
; gadgets (made only when bm_lay: bm_mmcnt), the chooser hooks bm_chpre .. bm_chfree.
; AMG_BIGDBG (test): PROGDIR:bigmenu.log rewritten at each step (step, ModeID, width, height,
; depth, X and Y scales, font height): 0 entered, 1 config read, 2 libraries, 3 mode, 4 scales,
; 5 test screen, 6 bevels, 7 font, 8 tables scaled, $10 first picture drawn, $20 Quit.

	IFD	AMG_WIDEMENU
RMN_WIDE	=1			; rtgmenu.s: RmnSetup's full width (D6 = 3), RmnFontW
	ENDC
	IFD	AMG_WIDELABEL
	IFND	AMG_WIDEMENU
	FAIL	"AMG_WIDELABEL needs AMG_WIDEMENU"
	ENDC
RMN_WIDEFLAG	=1			; rtgmenu.s: RmnWide
	ENDC
BMSTEP	MACRO
	IFD	AMG_BIGDBG
	move.l	#\1,bm_dbg
	jsr	bm_dbgw
	ENDC
	ENDM

BM_DY		=24			; the main window's extra height (Juan's lines)
BM_LH		=212+BM_DY		; the layout's height for RmnSetup
	IFD	AMG_BIGCOMPACT
	IFND	AMG_NOSPRROW
	FAIL	"AMG_BIGCOMPACT needs AMG_NOSPRROW (four rows in Screen Options)"
	ENDC
BM_CMID		=2			; the middle boxes (and the frame round them) this much lower
BM_CGROW	=16			; the middle boxes this much taller (Screen Options' fourth row)
	IFND	BM_CROW
BM_CROW		=8			; Cartridge's rows this much lower again (the middle of the box)
	ENDC
BM_CEMU		=BM_CMID+BM_CGROW+2	; the Emulation Speed / Joy-Control row
BM_CBTN		=BM_CEMU+2		; the buttons (BM_DY-BM_CBTN more under them than Juan's)
	ENDC
	IFD	AMG_BIGLAYOUT
	IFND	AMG_BIGCOMPACT
	FAIL	"AMG_BIGLAYOUT needs AMG_BIGCOMPACT"
	ENDC
	IFD	AMG_COLONS
BM_SOX		=470			; the 12-character labels: 2 further right, the same width (to 606,
BM_SOW		=136			; "Blended strong" at 720 needs it; the box 4 further left too)
	ELSE
BM_SOX		=468			; Screen Options' selectors: x and width (Juan's 473/502/448,
BM_SOW		=136			; 124/95/149)
	ENDC
BM_NAMEL	=29			; the cartridge name's characters in its field
	ENDC
	IFD	AMG_COLONS
	IFND	AMG_BIGLAYOUT
	FAIL	"AMG_COLONS needs AMG_BIGLAYOUT"
	ENDC
	ENDC
	IFD	AMG_MODEROW
	IFND	AMG_BIGLAYOUT
	FAIL	"AMG_MODEROW needs AMG_BIGLAYOUT"
	ENDC
	ENDC
	IFD	AMG_CFGBIG
	IFND	AMG_RTGCFG
	FAIL	"AMG_CFGBIG needs AMG_RTGCFG"
	ENDC
	ENDC
	IFD	AMG_CFGTEST
	IFND	AMG_MENUTEST
	FAIL	"AMG_CFGTEST needs AMG_BIGTEST and AMG_MENUTEST (the input helpers)"
	ENDC
	IFND	AMG_MODEROW
	FAIL	"AMG_CFGTEST needs AMG_MODEROW (the System row)"
	ENDC
	IFND	AMG_RTGMODE
	FAIL	"AMG_CFGTEST needs AMG_RTGMODE"
	ENDC
	ENDC
BM_BEVELS	=47			; GadToolsBox bevels in MainMenuRender .. ClearRender
BM_MBEVELS	=17			; of them in MainMenuRender
BM_DBGN		=8			; AMG_BIGDBG: longs in the log line
BM_WINS		=(ClearHeight+2-MainMenuLeft)/8	; window Left/Top/Width/Height, contiguous
	IFNE	(ClearHeight+2-MainMenuLeft)-BM_WINS*8
	FAIL	"window table not contiguous"
	ENDC
	IFNE	GD_Scan-MainMenu_CNT
	FAIL	"GD_Scan is not the gadget after Juan's last"
	ENDC

	SECTION	AmgBigCode,CODE
bm_init:
	movem.l	d0-d7/a0-a6,-(sp)
	sf	bm_on
	BMSTEP	0
	bsr	bm_config		; "Menu = Classic"? "Scanlines = On"?
	BMSTEP	1
	tst.b	bm_classic
	bne	.x
	move.l	4.w,a6
	lea	bm_gfxn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)		; OpenLibrary
	move.l	d0,RmnGfx
	beq	.close
	lea	bm_intn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)
	move.l	d0,RmnInt
	beq	.close
	lea	bm_p96n(pc),a1
	moveq	#2,d0
	jsr	-552(a6)
	move.l	d0,RmnP96
	beq	.close
	BMSTEP	2
	IFD	AMG_BIG720
	move.l	#720,d0			; test: the 720 fallback straight away
	ELSE
	move.l	#1080,d0
	ENDC
.trysz:	move.l	d0,bm_want		; 1080, then 720 when 1080 has no mode or no screen
	jsr	RmnFind			; d0 ModeID, d1/d2 size, d3 depth
	movem.l	d0-d3,bm_mode
	tst.l	d0
	beq	.nosize
	BMSTEP	3
	move.w	#640,d4
	move.w	#BM_LH,d5
	moveq	#2,d6			; the 4:3 area
	IFD	AMG_WIDEMENU
	tst.b	bm_43			; "Menu = 4:3": the 4:3 area, else the full width
	bne.s	.r43
	moveq	#3,d6
.r43:
	ENDC
	jsr	RmnSetup
	tst.l	d0
	beq	.nosize
	BMSTEP	4
	movem.l	bm_mode,d0-d3
	jsr	RmnTryOpen		; enough board memory?
	tst.l	d0
	bne	.nosize
	BMSTEP	5
	lea	MainMenuRender,a0	; Juan's bevels where we expect them?
	lea	OpenClearWindow,a1
	move.l	#BM_BEVELS,d0
	moveq	#0,d1			; count only
	jsr	RmnPatchBevels
	cmp.l	#BM_BEVELS,d0
	bne	.close
	BMSTEP	6
	bsr	bm_font			; every topaz 8 of the menu is the Pixel font
	tst.l	d0
	beq	.close
	BMSTEP	7
; from here on the menu is big
	st	bm_on
	bsr	bm_marks		; the menu's tick and Amiga key at the font's size
	bsr	bm_layout		; the taller main window and the Scanlines selector (Juan's numbers)
	IFD	AMG_BIGGADS
	jsr	bm_tbinit		; full-size close and depth gadgets: the window flags, the titles
	ENDC
	move.w	RmnFontH,d0
	move.w	d0,bm_fy		; the font's height
	addq.w	#3,d0
	move.w	d0,RmnBar1		; window tops: under the big screen title bar
	move.w	#11,RmnBar0
	move.w	DriPens+6,RmnShine	; SHINEPEN, SHADOWPEN
	move.w	DriPens+8,RmnShadow
	movem.l	bm_mode,d0-d3		; the screen
	move.l	d1,ScreenTags+20	; SA_Width
	move.l	d2,ScreenTags+28	; SA_Height
	move.l	d3,ScreenTags+36	; SA_Depth
	move.l	d0,ScreenTags+68	; SA_DisplayID
	lea	MainMenuLeft,a0		; the windows
	moveq	#BM_WINS,d0
	moveq	#8,d1
	moveq	#1,d2
	jsr	RmnRects
	lea	bm_ngads(pc),a2		; the gadgets
	moveq	#30,d1
	moveq	#0,d2
.ng:	move.l	(a2)+,d0
	beq.s	.ngx
	move.l	d0,a0
	move.l	(a2)+,d0
	jsr	RmnRects
	bra.s	.ng
.ngx:	lea	MainMenuNGads,a0	; the main window's selectors: no taller than the text needs
	lea	MainMenuGTypes,a1
	moveq	#0,d0
	move.w	bm_mmcnt,d0
	moveq	#30,d1
	jsr	RmnTrimCycles
	IFD	AMG_NOSPRROW
	bsr	bm_even			; Screen Options' four rows evenly spaced
	ENDC
	lea	bm_itexts(pc),a0	; the texts
	jsr	RmnITexts
	IFD	AMG_WIDEMENU
	lea	DirInfoText,a0		; Centrar's texts centred again for the font (full width)
	bsr	bm_recen
	IFD	AMG_TITLES
	lea	AmgBoxList,a0
	bsr	bm_recen
	ENDC
	ENDC
	lea	InsTags,a0		; the ASL requesters (Juan's tags)
	bsr	bm_asl
	lea	FroTags,a0
	bsr	bm_asl
	lea	SavTags,a0
	bsr	bm_asl
	lea	bm_imgs(pc),a2		; the pictures
.im:	move.l	(a2)+,d0
	beq.s	.imx
	move.l	d0,a0
	movem.w	(a2)+,d0-d2
	bsr	bm_hires		; a redrawn copy for this size?
	bne.s	.im
	jsr	RmnImage		; else Juan's in blocks
	bra.s	.im
.imx:	lea	MainMenuRender,a0	; the bevels
	lea	OpenClearWindow,a1
	move.l	#BM_BEVELS,d0
	moveq	#1,d1
	jsr	RmnPatchBevels
	BMSTEP	8
	bra.s	.x
.nosize:
	cmp.l	#1080,bm_want
	bne.s	.close
	move.l	#720,d0
	bra	.trysz
.close:	bsr	bm_libs			; classic: nothing changed
.x:
	IFD	AMG_BIGDBG
	bsr	bm_dbgw
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- the menu's font (Juan's topaz8 TextAttr pointed at it) -> D0 = 1 done, 0 none (classic)
bm_font:
	movem.l	d1/a0-a2,-(sp)
	moveq	#8,d0			; the Pixel font made for this cell
	jsr	RmnScY
	lea	bm_pix24,a2
	cmp.w	#36,d0
	bcs.s	.p
	lea	bm_pix36,a2
.p:	lea	topaz8,a0
	lea	bm_pixn(pc),a1
	jsr	RmnFontBlob
	movem.l	(sp)+,d1/a0-a2
	rts

; ---- the menu's checkmark and Amiga-key images for the font's cell (RmnMarks), given to the
; main window (WA_Checkmark, WA_AmigaKey) and to LayoutMenus (GTMN_Checkmark, GTMN_AmigaKey) by a
; TAG_MORE in Juan's two tag lists. Ink BARDETAILPEN, paper BARBLOCKPEN (Juan's DriPens).
; Anything unexpected: the system's.
bm_marks:
	movem.l	d0-d2/a0-a1,-(sp)
	cmp.l	#$80080031,MTags1	; GTMN_TextAttr, Juan's LayoutMenus tags as built
	bne	.x
	cmp.l	#$80000093,MainMenuSC+8	; WA_NewLookMenus, the main window's last tag
	bne	.x
	tst.l	MainMenuSC+16
	bne	.x
	moveq	#8,d0
	jsr	RmnScY
	lea	bm_mk24,a0
	cmp.w	#36,d0
	bcs.s	.s
	lea	bm_mk36,a0
.s:	move.w	DriPens+18,d0		; BARDETAILPEN
	move.w	DriPens+20,d1		; BARBLOCKPEN
	lea	bm_mkbuf,a1
	move.w	#BMK_BUFSZ,d2
	jsr	RmnMarks
	tst.l	d0
	beq	.x
	move.l	MTags1+4,bm_mtags+4
	move.l	#2,MTags1		; TAG_MORE
	move.l	#bm_mtags,MTags1+4
	move.l	MainMenuSC+12,bm_wtags+4
	move.l	#2,MainMenuSC+8
	move.l	#bm_wtags,MainMenuSC+12
.x:	movem.l	(sp)+,d0-d2/a0-a1
	rts

; ---- the taller main window, in Juan's 640x212 numbers before they are scaled. His numbers it
; moves are checked first; anything unexpected: his layout, no Scanlines selector (bm_lay clear).
; A place (x, y) moves down by bm_ydown; a box that spans the moved rows (its top above line 90, its
; foot below line 120: Cartridge, Screen Options, the outer frame) grows by BM_DY.
bm_layout:
	movem.l	d0-d4/a0-a2,-(sp)
	cmp.w	#190,MainMenuHeight
	bne	.x
	cmp.w	#11,MainMenuTop
	bne	.x
	lea	MainMenuNGads,a0
	cmp.l	#(385<<16)|143,30*GD_JoyType(a0)
	bne	.x
	IFD	AMG_VLCYCLE
	cmp.l	#(AMGVL_X<<16)|143,30*GD_Vlines(a0)	; 2.2: the V.Lines cycle gadget (AmgFrame.asm)
	ELSE
	cmp.l	#(98<<16)|142,30*GD_Vlines(a0)
	ENDC
	bne	.x
	cmp.l	#(35<<16)|113,30*GD_EmuType(a0)
	bne	.x
	cmp.l	#(502<<16)|112,30*GD_SprRefresh(a0)
	bne	.x
	cmp.l	#(502<<16)|96,30*GD_GfxRefresh(a0)
	bne	.x
	cmp.l	#(473<<16)|80,30*GD_ScrMode(a0)
	bne	.x
	cmp.l	#(34<<16)|97,30*GD_ReadBatt(a0)
	bne	.x
	IFD	AMG_BIGLAYOUT
	cmp.l	#(158<<16)|97,30*GD_SaveBatt(a0)
	bne	.x
	cmp.l	#(282<<16)|97,30*GD_ClearBatt(a0)
	bne	.x
	cmp.l	#(448<<16)|136,30*GD_ScanSty(a0)
	bne	.x
	cmp.l	#(413<<16)|69,MainMenuText1+4
	bne	.x
	cmp.l	#(183<<16)|115,MainMenuText8+4
	bne	.x
	cmp.l	#(276<<16)|115,MainMenuText9+4
	bne	.x
	cmp.l	#(224<<16)|115,MainMenuText10+4
	bne	.x
	cmp.l	#(317<<16)|115,MainMenuText11+4
	bne	.x
	cmp.b	#" ",tNomFileCart+BM_NAMEL
	bne	.x
	cmp.b	#" ",MainMenuIText12+BM_NAMEL
	bne	.x
	ENDC
	cmp.w	#7,MainMenuGTypes+2*GD_SprRefresh
	bne	.x
	moveq	#0,d1			; the main window's bevels: count
	bsr	bm_mbevs
	cmp.w	#BM_MBEVELS,d0
	bne	.x
; as expected: change it
	moveq	#1,d1
	bsr	bm_mbevs		; the bevels
	lea	MainMenuNGads,a0	; the gadgets
	moveq	#MainMenu_CNT-1,d4
.g:	move.w	(a0),d0
	move.w	2(a0),d1
	bsr	bm_ydown
	add.w	d2,2(a0)
	lea	30(a0),a0
	dbf	d4,.g
	lea	MainMenuText0,a0	; the main window's texts
.t:	move.w	4(a0),d0
	move.w	6(a0),d1
	bsr	bm_ydown
	add.w	d2,6(a0)
	move.l	16(a0),d0		; it_NextText
	move.l	d0,a0
	bne.s	.t
	add.w	#BM_DY,MainMenuHeight
	lea	MainMenuNGads,a0	; Screen Options: five rows 14 apart
	move.w	#94,30*GD_GfxRefresh+2(a0)
	move.w	#108,30*GD_SprRefresh+2(a0)
	IFD	AMG_NOSPRROW
	move.w	#99,30*GD_GfxRefresh+2(a0)	; four rows (no SPR Refresh): Screen 80, GFX, Scanlines,
	move.w	#117,30*GD_Scan+2(a0)		; Style 136 (bm_even: exact thirds once scaled)
	ENDC
	IFD	AMG_BIGCOMPACT
	move.w	#96+BM_CMID,30*GD_GfxRefresh+2(a0)	; Juan's 16 apart: Screen (80+BM_CMID), GFX,
	move.w	#112+BM_CMID,30*GD_Scan+2(a0)	; Scanlines, Style
	move.w	#128+BM_CMID,30*GD_ScanSty+2(a0)
	ENDC
	IFD	AMG_BIGLAYOUT
	bsr	bm_hlay
	ENDC
	IFD	AMG_RTGCFG		; the game screen's options (AmgRtgCfg.asm: config, then ToolTypes)
	tst.b	AmgCfgScan
	sne	d0
	neg.b	d0
	move.b	d0,bm_scan
	move.b	AmgCfgStyle,bm_style
	ENDC
	moveq	#0,d0			; the selectors as the config says
	move.b	bm_scan,d0
	move.l	d0,bm_scantags+12
	move.b	bm_style,d0
	cmp.b	#5,d0
	bls.s	.sy
	moveq	#1,d0
	move.b	d0,bm_style
.sy:	move.l	d0,bm_stytags+12
	move.w	#MainMenu_CNT+2,bm_mmcnt	; GadToolsBox makes them too
	st	bm_lay
.x:	movem.l	(sp)+,d0-d4/a0-a2
	rts

	IFD	AMG_NOSPRROW
; ---- GadToolsBox's gadget loop, gadget D3 (D0 = its kind): NE = not made (the SPR Refresh row in
; the big menu's layout). Keeps every register.
bm_skip:
	tst.b	bm_lay
	beq.s	.x			; EQ: made
	cmp.w	#GD_SprRefresh,d3
	beq.s	.no
	IFD	AMG_BIGLAYOUT
	IFND	AMG_MODEROW
	cmp.w	#GD_EmuType,d3		; nor the Game Gear / Master System selector
	beq.s	.no
	ENDC
	ENDC
	cmp.w	d3,d3			; EQ
	rts
.no:	tst.b	bm_lay			; NE
.x:	rts

; ---- Screen Options' four rows once scaled and trimmed: GFX Refresh and Scanlines at a third and
; two thirds from Screen to Style (84 lines apart at 1080, 56 at 720). Keeps every register.
bm_even:
	tst.b	bm_lay
	beq.s	.x
	movem.l	d0-d1/a0,-(sp)
	lea	MainMenuNGads,a0
	move.w	30*GD_ScanSty+2(a0),d0
	move.w	30*GD_ScrMode+2(a0),d1
	sub.w	d1,d0
	ext.l	d0
	divs.w	#3,d0
	add.w	d0,d1
	move.w	d1,30*GD_GfxRefresh+2(a0)
	add.w	d0,d1
	move.w	d1,30*GD_Scan+2(a0)
	movem.l	(sp)+,d0-d1/a0
.x:	rts
	ENDC

	IFD	AMG_BIGLAYOUT
; ---- the big layout's widths (Juan's numbers, before scaling; bm_layout has checked them):
; Screen Options' selectors and labels, Cartridge's buttons, the ROM: / RAM: texts, the box title,
; the cartridge name's length. The boxes and fields: bm_xbev. A0 = MainMenuNGads.
bm_hlay:
	move.w	#BM_SOX,30*GD_ScrMode(a0)
	move.w	#BM_SOW,30*GD_ScrMode+4(a0)
	move.l	#bm_lscr,30*GD_ScrMode+8(a0)
	move.w	#BM_SOX,30*GD_GfxRefresh(a0)
	move.w	#BM_SOW,30*GD_GfxRefresh+4(a0)
	IFD	AMG_COLONS
	move.l	#bm_lgfx,30*GD_GfxRefresh+8(a0)	; Juan's "GFX Refresh" with a colon
	ENDC
	move.w	#BM_SOX,30*GD_Scan(a0)
	move.w	#BM_SOW,30*GD_Scan+4(a0)
	move.l	#bm_lscan,30*GD_Scan+8(a0)
	move.w	#BM_SOX,30*GD_ScanSty(a0)
	move.w	#BM_SOW,30*GD_ScanSty+4(a0)
	move.l	#bm_lsty,30*GD_ScanSty+8(a0)
	move.w	#111,30*GD_ReadBatt+4(a0)	; Read 34-145, Save 150-261, Clear RAM 266-350
	move.w	#150,30*GD_SaveBatt(a0)
	move.w	#111,30*GD_SaveBatt+4(a0)
	move.w	#266,30*GD_ClearBatt(a0)
	move.w	#84,30*GD_ClearBatt+4(a0)
	move.w	#383,MainMenuText1+4	; " Screen Options " as far into its box as Juan's
	move.w	#36,MainMenuText8+4	; ROM: under Read RAM-Batt, its field 72-145
	move.w	#88,MainMenuText10+4	; (5 characters in the middle)
	move.w	#152,MainMenuText9+4	; RAM: under Save RAM-Batt, its field 188-350
	move.w	#241,MainMenuText11+4	; (7 characters in the middle)
	clr.b	tNomFileCart+BM_NAMEL	; Juan's PONOM fills and cuts the name to this length
	clr.b	MainMenuIText12+BM_NAMEL
	IFD	AMG_MODEROW
	move.w	#105,30*GD_EmuType(a0)	; System: the fourth row, Style's line, the name field's
	move.w	#128+BM_CMID,30*GD_EmuType+2(a0)	; x and width (105-350)
	move.w	#245,30*GD_EmuType+4(a0)
	move.l	#bm_lsys,30*GD_EmuType+8(a0)
	move.l	#$21,30*GD_EmuType+18(a0)	; its label on the left, highlighted as the others
	ENDC
	rts

; ---- bm_mbevs: a bevel (A0 = its code) of the table gets its new x and width. Keeps every register.
bm_xbev:
	movem.l	d0/a1,-(sp)
	lea	bm_xtab(pc),a1
.l:	move.l	(a1)+,d0
	beq.s	.x
	cmp.w	14(a0),d0		; Juan's width
	bne.s	.n
	swap	d0
	cmp.w	2(a0),d0		; and x
	bne.s	.n
	move.w	(a1),2(a0)
	move.w	2(a1),14(a0)
	bra.s	.x
.n:	addq.l	#4,a1
	bra.s	.l
.x:	movem.l	(sp)+,d0/a1
	rts
	IFD	AMG_COLONS
bm_xtab:	dc.w	24,366,24,332		; Cartridge (24-356: its rows end at 350; outer, inner)
	dc.w	26,362,26,328
	dc.w	398,209,364,247		; Screen Options (364-611: room for the 12-character labels)
	dc.w	400,205,366,243
	ELSE
bm_xtab:	dc.w	24,366,24,336		; Cartridge (24-360; outer, inner)
	dc.w	26,362,26,332
	dc.w	398,209,368,243		; Screen Options (368-611, the About box's right edge)
	dc.w	400,205,370,239
	ENDC
	dc.w	296,311,296,315		; Joy-Control the same (Juan's 607)
	dc.w	298,307,298,311
	dc.w	105,274,105,245		; the cartridge name's field (to 350)
	dc.w	219,51,72,73		; ROM:'s field
	dc.w	312,67,188,162		; RAM:'s field
	dc.w	0,0
	ENDC

	IFD	AMG_LAYTEST
; ---- test (AutoGrab 1, the menu): the command line's cartridge loaded as Insert does, its path as
; the name (the test has no file requester for Juan's PONOM), the prefs read back as Power ON does
; (ActuPrefs: MiraTipoCart's console into prefs $16), "@L" and the console (GG / SMS), ROM:, RAM:
; and the name on the serial port, the menu grabbed (3). With AMG_MODEROW and AMG_BIGTEST then the
; override: System: clicked once (the other console), Exit and Juan's Control take the pick, the
; same report and grab (4). Juan's test flow then goes on (help page, the cartridge again, Power
; ON, the stops).
bm_laytest:
	movem.l	d0-d7/a0-a6,-(sp)
	jsr	InsertAuto
	lea	FileNom,a0
	lea	tNomFileCart,a1
	jsr	PONOM
	move.l	_IntuitionBase,a6
	move.l	MainMenuWnd,a0
	move.b	54(a0),d0
	ext.w	d0
	move.b	55(a0),d1
	ext.w	d1
	move.l	50(a0),a0
	lea	MainMenuText10,a1
	jsr	PrintIText(a6)
	moveq	#3,d0
	bsr.s	.rep
	IFD	AMG_MODEROW
	IFD	AMG_BIGTEST
	tst.l	MainMenuGadgets+GD_EmuType*4
	beq.s	.nov
	bsr	bm_inopen
	beq.s	.nov
	move.l	MainMenuGadgets+GD_EmuType*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	moveq	#25,d1
	bsr	bm_delay
	move.l	MainMenuGadgets+GD_Exit*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	lea	MainMenuPunts,a1
	jsr	Control
	bsr	bm_inclose
	moveq	#4,d0
	bsr.s	.rep
.nov:
	ENDC
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts
; D0 = the grab: ActuPrefs, "@L ...", the grab
.rep:	movem.l	d0-d7/a0-a6,-(sp)
	jsr	ActuPrefs
	lea	bm_lttxt+3,a1
	move.b	#"S",(a1)+
	move.b	#"M",(a1)+
	move.b	#"S",(a1)+
	tst.b	DirPrefs+$16
	beq.s	.ms
	subq.l	#3,a1
	move.b	#"G",(a1)+
	move.b	#"G",(a1)+
	move.b	#" ",(a1)+
.ms:	move.b	#" ",(a1)+
	move.l	MainMenuText10+$C,a0
	bsr.s	.cp
	move.b	#"|",(a1)+
	move.l	MainMenuText11+$C,a0
	bsr.s	.cp
	move.b	#"|",(a1)+
	move.l	MainMenuText12+$C,a0
	bsr.s	.cp
	move.b	#10,(a1)+
	clr.b	(a1)
	lea	bm_lttxt,a0
	jsr	AutoPuts
	move.l	(sp),d0
	jsr	AutoGrab
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.cp:	moveq	#40-1,d0
.c:	move.b	(a0)+,(a1)+
	dbeq	d0,.c
	subq.l	#1,a1
	rts
	ENDC

; D0/D1 = a place in the main window (Juan's x, y) -> D2.w = how far it moves down
	IFD	AMG_BIGCOMPACT
bm_ydown:	moveq	#BM_CBTN,d2
	cmp.w	#165,d1			; the buttons
	bge.s	.x
	moveq	#BM_CEMU,d2
	cmp.w	#132,d1			; the Emulation Speed / Joy-Control row
	bge.s	.x
	moveq	#0,d2
	cmp.w	#60,d1			; the logo and the About box stay
	blt.s	.x
	moveq	#BM_CMID,d2		; the frame, the boxes, their titles, Screen Options' rows
	cmp.w	#390,d0
	bge.s	.x
	cmp.w	#75,d1
	blt.s	.x
	IFD	AMG_BIGLAYOUT
	cmp.w	#90,d1			; Cartridge's first row on Screen's line,
	blt.s	.x
	moveq	#BM_CMID-1,d2		; its others on GFX Refresh's and Scanlines' (Juan's 97, 113)
	ELSE
	moveq	#BM_CMID+BM_CROW,d2	; Cartridge's rows
	ENDC
.x:	rts
	ELSE
bm_ydown:	moveq	#BM_DY,d2
	cmp.w	#132,d1			; the Emulation Speed / Joy-Control row, the buttons
	bge.s	.x
	moveq	#0,d2
	cmp.w	#390,d0			; Screen Options keeps its rows
	bge.s	.x
	cmp.w	#90,d1			; Cartridge: the first row stays,
	blt.s	.x
	moveq	#BM_DY/2,d2		; the second half way,
	cmp.w	#110,d1
	blt.s	.x
	moveq	#BM_DY,d2		; the third all the way
.x:	rts
	ENDC

; Juan's bevels in MainMenuRender (the pattern RmnPatchBevels looks for): D1 = 0 count them,
; 1 move them (bm_ydown) and grow the long ones -> D0 = how many
bm_mbevs:
	movem.l	d1-d4/a0-a1,-(sp)
	moveq	#0,d4
	lea	MainMenuRender,a0
	lea	HelpPageRender,a1
	move.w	d1,d3
.s:	lea	24(a0),a0
	cmp.l	a1,a0
	bhi.s	.e
	lea	-24(a0),a0
	cmp.w	#$303C,(a0)		; move.w #x,d0 / add.w d4,d0 / move.w #y,d1 / add.w d5,d1 /
	bne.s	.n			; move.w #w,d2 / move.w #h,d3 / jsr DrawBevelBoxA(a6)
	cmp.l	#$D044323C,4(a0)
	bne.s	.n
	cmp.l	#$D245343C,10(a0)
	bne.s	.n
	cmp.w	#$363C,16(a0)
	bne.s	.n
	cmp.l	#$4EAEFF88,20(a0)
	bne.s	.n
	addq.w	#1,d4
	tst.w	d3
	beq.s	.nx
	move.w	2(a0),d0		; x, y
	move.w	8(a0),d1
	cmp.w	#90,d1			; a long box: grows
	bge.s	.m
	move.w	d1,d2
	add.w	18(a0),d2
	cmp.w	#120,d2
	ble.s	.m
	IFD	AMG_BIGCOMPACT
	cmp.w	#160,d2			; the outer frame: to the Emulation Speed row's new foot
	ble.s	.gb
	add.w	#BM_CEMU-BM_CMID,18(a0)
	bra.s	.m
.gb:	add.w	#BM_CGROW,18(a0)		; Cartridge, Screen Options: one row
	ELSE
	add.w	#BM_DY,18(a0)
	ENDC
.m:	bsr	bm_ydown
	add.w	d2,8(a0)
	IFD	AMG_BIGLAYOUT
	bsr	bm_xbev
	ENDC
.nx:	lea	24(a0),a0
	IFD	AMG_BIGLAYOUT
	bra.w	.s			; (bm_xbev's call: out of a short branch's reach)
.n:	addq.l	#2,a0
	bra.w	.s
	ELSE
	bra.s	.s
.n:	addq.l	#2,a0
	bra.s	.s
	ENDC
.e:	moveq	#0,d0
	move.w	d4,d0
	movem.l	(sp)+,d1-d4/a0-a1
	rts

	IFD	AMG_WIDELABEL
; ---- AMG_WIDELABEL (15 Dec 2026, the owner: "left align the labels but keep the selection text
; centered"): at the full width (RmnWide) the labels GadTools puts left of System and V.Lines start
; at ROM:'s x, the left column's (Screen Options' labels are one left-aligned column already, Speed
; sits after V.Lines in its row). Only the labels' IntuiTexts move (LeftEdge, relative to the gadget)
; and only to the left; the gadgets and their centred values stay. GadToolsBox/AmiMasterGear.s calls
; it after making the main window's gadgets. The 4:3 area: as before. Keeps every register.
;  AMG_WIDESPEED (3.1, the owner: more space between Speed and its box): GadTools puts the label 8
; pixels from the box, which touches at this size. It moves left by a third of the free room between
; V.Lines' box and the label. At 4:3 (and on AGA) there is no room to share: as before.
	IFD	AMG_WIDESPEED
	IFND	AMG_VLCYCLE
	FAIL	"AMG_WIDESPEED needs AMG_VLCYCLE"
	ENDC
	ENDC
bm_wlabel:
	movem.l	d0-d1/a0-a2,-(sp)
	tst.b	RmnWide
	beq.s	.x
	move.l	MainMenuGadgets+GD_Insert*4,d0	; d1 = ROM:'s x in the window: the Insert gadget's
	beq.s	.x
	move.l	d0,a0
	move.w	4(a0),d1		; x less its NewGadget's (the border) + ROM:'s
	sub.w	MainMenuNGads+GD_Insert*30,d1
	add.w	MainMenuText8+4,d1
	lea	bm_wlgads(pc),a2
.g:	move.w	(a2)+,d0
	IFD	AMG_WIDESPEED
	bmi.s	.spd
	ELSE
	bmi.s	.x
	ENDC
	lsl.w	#2,d0
	lea	MainMenuGadgets,a0
	move.l	(a0,d0.w),d0
	beq.s	.g
	move.l	d0,a0
	move.l	26(a0),d0		; gg_GadgetText
	beq.s	.g
	move.l	d0,a1
	move.w	4(a1),d0		; it_LeftEdge: left of the gadget only
	bpl.s	.g
	add.w	4(a0),d0		; d0 = where it starts now
	cmp.w	d0,d1			; only to the left
	bge.s	.g
	move.w	d1,d0
	sub.w	4(a0),d0
	move.w	d0,4(a1)
	bra.s	.g
.x:	movem.l	(sp)+,d0-d1/a0-a2
	rts
	IFD	AMG_WIDESPEED
.spd:	move.l	MainMenuGadgets+GD_CPUspd*4,d0
	beq.s	.x
	move.l	d0,a0
	move.l	26(a0),d0		; gg_GadgetText
	beq.s	.x
	move.l	d0,a1
	move.l	MainMenuGadgets+GD_Vlines*4,d0
	beq.s	.x
	move.l	d0,a2
	moveq	#0,d0
	move.w	4(a0),d0		; the room: from V.Lines' right edge to the label's start
	add.w	4(a1),d0
	sub.w	4(a2),d0
	sub.w	8(a2),d0
	ble.s	.x
	divu.w	#3,d0
	sub.w	d0,4(a1)
	bra.s	.x
	ENDC
bm_wlgads:
	dc.w	GD_EmuType,GD_Vlines,-1
	ENDC

	IFD	AMG_WIDEMENU
; ---- a Centrar table (A0: IntuiText, width longs, ended by a 0 IntuiText) whose texts Juan's Centrar
; centred in his 8-pixel characters before RmnITexts scaled them: at the full width the Pixel font's
; characters (RmnFontW) are narrower than 8 scaled, so each text moves right by half the difference
; (in the 4:3 area they are the same: nothing moves). Keeps every register.
bm_recen:
	movem.l	d0-d2/a0-a2,-(sp)
	move.w	RmnFontW,d2
	beq.s	.x
.e:	move.l	(a0),d0
	beq.s	.x
	move.l	d0,a1
	move.l	12(a1),a2		; it_IText
	moveq	#0,d1
.n:	tst.b	(a2)+
	beq.s	.l
	addq.w	#1,d1
	bra.s	.n
.l:	move.w	d1,d0
	lsl.w	#3,d0
	jsr	RmnScX			; d0 = the text's scaled width
	mulu.w	d2,d1			; d1 = its width in the font
	sub.w	d1,d0
	asr.w	#1,d0
	add.w	d0,4(a1)		; it_LeftEdge
	addq.l	#8,a0
	bra.s	.e
.x:	movem.l	(sp)+,d0-d2/a0-a2
	rts
	ENDC

; ---- an ASL tag list of Juan's (A0): the left, top, width and height it gives, scaled as a
; window's (into the 4:3 area, the top under the big title bar)
bm_asl:	movem.l	d0-d1/a0,-(sp)
.t:	move.l	(a0)+,d1
	beq.s	.x
	move.l	(a0)+,d0
	cmp.l	#$80080003,d1		; ASLFR_InitialLeftEdge
	bne.s	.t1
	jsr	RmnScX
	add.w	RmnOX,d0
	bra.s	.put
.t1:	cmp.l	#$80080004,d1		; ASLFR_InitialTopEdge: under the bar as the windows
	bne.s	.t2
	sub.w	RmnBar0,d0
	bpl.s	.t1a
	moveq	#0,d0
.t1a:	jsr	RmnScY
	add.w	RmnBar1,d0
	add.w	RmnOY,d0
	bra.s	.put
.t2:	cmp.l	#$80080005,d1		; ASLFR_InitialWidth
	bne.s	.t3
	jsr	RmnScX
	bra.s	.put
.t3:	cmp.l	#$80080006,d1		; ASLFR_InitialHeight
	bne.s	.t
	jsr	RmnScY
.put:	move.l	d0,-4(a0)
	bra.s	.t
.x:	movem.l	(sp)+,d0-d1/a0
	rts

; ---- the Scanlines selector (Juan's gadget table): D2.w = 0 Off, 1 On. Both scanline lines
; written to the config at once.
bm_gscan:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	bm_lay
	beq.s	.x
	tst.w	d2
	sne	d7
	neg.b	d7
	cmp.b	bm_scan,d7
	beq.s	.x
	move.b	d7,bm_scan
	IFD	AMG_RTGCFG
	move.b	d7,AmgCfgScan		; the game screen takes it at the next Power ON (AmgRtgLayout)
	ENDC
	moveq	#0,d0
	move.b	d7,d0
	move.l	d0,bm_scantags+12	; GTCY_Active, for the next time the window opens
	bsr	bm_cfgscan
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- the Scanline style selector: the chooser's CHOOSER_Selected, or (the cycle gadget when
; chooser.gadget did not open) D2.w: 0-2 Hard 25/50/75%, 3-5 Blended light / Blended / strong.
; The style is kept while Scanlines is Off. Both lines written to the config at once.
bm_gsty:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	bm_lay
	beq.s	.x
	move.l	bm_chobj,d0
	beq.s	.cy
	move.l	d0,a0
	lea	bm_chsel,a1
	move.l	#$85001005,d0		; CHOOSER_Selected
	move.l	_IntuitionBase,a6
	jsr	-654(a6)		; GetAttr
	move.l	bm_chsel,d2
.cy:	cmp.l	#5,d2
	bhi.s	.x
	cmp.b	bm_style,d2
	beq.s	.x
	move.b	d2,bm_style
	IFD	AMG_RTGCFG
	move.b	d2,AmgCfgStyle		; the next Power ON
	ENDC
	moveq	#0,d0
	move.b	d2,d0
	move.l	d0,bm_stytags+12	; GTCY_Active / the chooser's setting next time
	bsr	bm_cfgscan
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; "Scanlines = On|Off" and "ScanlineStyle = <word>" into the config. Keeps every register.
bm_cfgscan:
	movem.l	d0/a2-a3,-(sp)
	lea	bm_kscan(pc),a3
	lea	bm_von(pc),a2
	tst.b	bm_scan
	bne.s	.w
	lea	bm_voff(pc),a2
.w:	bsr	bm_cfgset
	IFD	AMG_CFGBIG
	tst.l	bm_cfgerr		; not written: the style line not tried, one message
	bne.s	.m
	ENDC
	lea	bm_ksty(pc),a3
	moveq	#0,d0
	move.b	bm_style,d0
	cmp.b	#5,d0
	bls.s	.s
	moveq	#1,d0
.s:	move.l	bm_stywd(pc,d0.w*4),a2
	bsr	bm_cfgset
	IFD	AMG_CFGBIG
.m:	bsr	bm_cfgmsg
	ENDC
	movem.l	(sp)+,d0/a2-a3
	rts
bm_stywd:	dc.l	bm_w25,bm_w50,bm_w75,bm_wbl,bm_wbn,bm_wbs

; ---- The Scanline style as an OS 3.2 chooser.gadget pop-up list (AmiPCEngine's way, Menu.asm
; ChooserPre and the rest): GadToolsBox makes the window's gadgets in turn; for GD_ScanSty
; bm_chpre makes a chooser in the cycle gadget's box (trimmed and scaled as the other selectors)
; and GadTools makes a text gadget one pixel wide that only draws the label. MainMenuGadgets
; holds the chooser, so Juan's GADGETUP lookup finds it (bm_gsty). No chooser.gadget (OS 3.1)
; or no object: the 6-entry cycle gadget.

; D0 = the gadget's kind, D3 = its number, A4 = its tags, BufNewGad = its box -> D0 = the kind
; GadTools makes (TEXT_KIND when a chooser was made). Keeps the other registers.
bm_chpre:
	cmp.w	#GD_ScanSty,d3
	bne	.r
	tst.b	bm_lay
	beq	.r
	movem.l	d1-d4/a0-a2/a6,-(sp)
	move.l	bm_chbase,d1
	bne.s	.lib
	move.l	4.w,a6
	lea	bm_chn(pc),a1
	moveq	#44,d0
	jsr	-552(a6)		; OpenLibrary
	move.l	d0,bm_chbase
	beq	.no
.lib:	lea	bm_chlist,a0		; the list of chooser nodes
	lea	4(a0),a1		; NewList
	move.l	a1,(a0)
	clr.l	4(a0)
	move.l	a0,8(a0)
	move.l	a0,bm_chtags+44		; CHOOSER_Labels
	lea	bm_stylab,a2
.n:	move.l	(a2)+,d0
	beq.s	.nd
	move.l	d0,bm_cnatags+4
	lea	bm_cnatags,a0
	move.l	bm_chbase,a6
	jsr	-36(a6)			; AllocChooserNodeA
	tst.l	d0
	beq.s	.nd
	lea	bm_chlist,a0
	move.l	d0,a1
	move.l	4.w,a6
	jsr	-246(a6)		; AddTail
	bra.s	.n
.nd:	lea	BufNewGad,a1
	move.w	(a1),d0
	ext.l	d0
	move.l	d0,bm_chtags+4		; GA_Left
	move.w	2(a1),d0
	ext.l	d0
	move.l	d0,bm_chtags+12		; GA_Top
	move.w	4(a1),d0
	ext.l	d0
	move.l	d0,bm_chtags+20		; GA_Width
	move.w	6(a1),d0
	ext.l	d0
	move.l	d0,bm_chtags+28		; GA_Height
	moveq	#0,d0
	move.w	16(a1),d0
	move.l	d0,bm_chtags+36		; GA_ID
	moveq	#0,d0
	move.b	bm_style,d0
	move.l	d0,bm_chtags+52		; CHOOSER_Selected
	move.l	bm_chbase,a6
	jsr	-30(a6)			; CHOOSER_GetClass
	move.l	d0,a0
	sub.l	a1,a1
	lea	bm_chtags,a2
	move.l	_IntuitionBase,a6
	jsr	-636(a6)		; NewObjectA
	move.l	d0,bm_chobj
	beq.s	.no			; none: the cycle gadget
	move.w	#1,BufNewGad+4		; the GadTools gadget: the label only
	movem.l	(sp)+,d1-d4/a0-a2/a6
	moveq	#13,d0			; TEXT_KIND
	rts
.no:	movem.l	(sp)+,d1-d4/a0-a2/a6
	moveq	#7,d0			; CYCLE_KIND
.r:	rts

; A0 = MainMenuGadgets' entry for gadget D3: the chooser there when there is one. Keeps every
; register but D0.
bm_chpost:
	cmp.w	#GD_ScanSty,d3
	bne.s	.x
	move.l	bm_chobj,d0
	beq.s	.x
	move.l	d0,(a0)
.x:	rts

; the chooser into the open main window, drawn. Keeps every register.
bm_chadd:
	movem.l	d0-d1/a0-a2/a6,-(sp)
	move.l	bm_chobj,d0
	beq.s	.x
	move.l	MainMenuWnd,d1
	beq.s	.x
	move.l	_IntuitionBase,a6
	move.l	d1,a0
	move.l	d0,a1
	moveq	#-1,d0
	jsr	-42(a6)			; AddGadget
	move.l	bm_chobj,a0
	move.l	MainMenuWnd,a1
	sub.l	a2,a2
	moveq	#1,d0
	jsr	-432(a6)		; RefreshGList
.x:	movem.l	(sp)+,d0-d1/a0-a2/a6
	rts

; the chooser out of the window before it closes. Keeps every register.
bm_chrem:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	bm_chobj,d0
	beq.s	.x
	move.l	MainMenuWnd,d1
	beq.s	.x
	move.l	_IntuitionBase,a6
	move.l	d1,a0
	move.l	d0,a1
	jsr	-228(a6)		; RemoveGadget
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; the chooser and its list freed (after the window and the GadTools gadgets). Keeps every register.
bm_chfree:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	bm_chobj,d0
	beq.s	.l
	clr.l	bm_chobj
	move.l	d0,a0
	move.l	_IntuitionBase,a6
	jsr	-642(a6)		; DisposeObject
.l:	tst.l	bm_chlist		; never made: nothing in it
	beq.s	.x
.f:	lea	bm_chlist,a0
	move.l	4.w,a6
	jsr	-258(a6)		; RemHead
	tst.l	d0
	beq.s	.x
	move.l	d0,a0
	move.l	bm_chbase,a6
	jsr	-42(a6)			; FreeChooserNode
	bra.s	.f
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

	IFD	AMG_BIGTEST
; test (AutoTest.asm AutoGrab, after the menu's grab): the two selectors used with real mouse
; events (input.device), then Juan's Control loop takes the messages as in play, so the config
; file is written (the PC reads it after the run): a click on Scanlines (it flips), a press on the
; Scanline style (its list opens: grab 3), the release on the list's third entry (Hard 75%), a
; click on Exit (Control returns). Then grab 4 and "@S <Scanlines> <style>" on the serial port.
bm_autotest:
	movem.l	d0-d7/a0-a6,-(sp)
	tst.b	bm_lay
	beq	.x
	bsr	bm_inopen
	beq	.x
	move.l	MainMenuGadgets+GD_Scan*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	moveq	#25,d1
	bsr	bm_delay
	move.l	MainMenuGadgets+GD_ScanSty*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	moveq	#50,d1
	bsr	bm_delay
	moveq	#3,d0
	jsr	AutoGrab		; the list open
	move.l	Scr,a0			; the list: a window on the menu's screen not Juan's
	move.l	4(a0),d0		; sc_FirstWindow
.w:	tst.l	d0
	beq.s	.up
	move.l	d0,a0
	cmp.l	MainMenuWnd,d0
	bne.s	.lw
	move.l	(a0),d0			; NextWindow
	bra.s	.w
.lw:	move.w	4(a0),d0		; x: the middle
	move.w	8(a0),d2
	lsr.w	#1,d2
	add.w	d2,d0
	moveq	#0,d2			; y: the third of six rows
	move.w	10(a0),d2
	moveq	#0,d3
	move.b	55(a0),d3		; BorderTop
	sub.w	d3,d2
	moveq	#0,d4
	move.b	57(a0),d4		; BorderBottom
	sub.w	d4,d2
	mulu	#5,d2
	divu	#12,d2
	add.w	d3,d2
	add.w	6(a0),d2
	move.w	d2,d1
	bsr	bm_inmove
	moveq	#10,d1
	bsr	bm_delay
.up:	bsr	bm_inup
	moveq	#50,d1
	bsr	bm_delay
	move.l	MainMenuGadgets+GD_Exit*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	bsr	bm_inclose
	lea	MainMenuPunts,a1	; Juan's loop: the three GADGETUPs, Exit returns
	jsr	Control
	moveq	#4,d0
	jsr	AutoGrab
	lea	bm_attxt+3,a1
	move.b	bm_scan,d0
	add.b	#"0",d0
	move.b	d0,(a1)+
	addq.l	#1,a1
	move.b	bm_style,d0
	add.b	#"0",d0
	move.b	d0,(a1)
	lea	bm_attxt,a0
	jsr	AutoPuts
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; A0 = a gadget of the main window -> D0/D1 = its middle on the screen
bm_gmid:
	move.l	MainMenuWnd,a1
	move.w	4(a1),d0
	add.w	4(a0),d0
	move.w	8(a0),d2
	lsr.w	#1,d2
	add.w	d2,d0
	move.w	6(a1),d1
	add.w	6(a0),d1
	move.w	10(a0),d2
	lsr.w	#1,d2
	add.w	d2,d1
	rts

; input.device for the test's mouse events -> NE: open
bm_inopen:
	movem.l	d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	jsr	-666(a6)		; CreateMsgPort
	move.l	d0,bm_inport
	beq.s	.x
	move.l	d0,a0
	moveq	#48,d0
	jsr	-654(a6)		; CreateIORequest
	move.l	d0,bm_inreq
	beq.s	.x
	lea	bm_inname(pc),a0
	moveq	#0,d0
	move.l	bm_inreq,a1
	moveq	#0,d1
	jsr	-444(a6)		; OpenDevice
	tst.l	d0
	seq	d0
	ext.w	d0
	ext.l	d0
.x:	movem.l	(sp)+,d1/a0-a1/a6
	tst.l	d0
	rts
bm_inclose:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	move.l	bm_inreq,a1
	jsr	-450(a6)		; CloseDevice
	move.l	bm_inreq,a0
	jsr	-660(a6)		; DeleteIORequest
	move.l	bm_inport,a0
	jsr	-672(a6)		; DeleteMsgPort
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
; the pointer to D0/D1 on the menu's screen (IECLASS_NEWPOINTERPOS, IESUBCLASS_PIXEL)
bm_inmove:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	Scr,bm_inpix
	move.w	d0,bm_inpix+4
	move.w	d1,bm_inpix+6
	move.l	#$13010000,d0		; class, subclass, code 0
	moveq	#0,d1			; qualifier
	move.l	#bm_inpix,d2
	bsr.s	bm_inev
	moveq	#2,d1
	bsr	bm_delay
	movem.l	(sp)+,d0-d2/a0-a1
	rts
bm_indown:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#$02000068,d0		; IECLASS_RAWMOUSE, IECODE_LBUTTON
	move.l	#$C000,d1		; IEQUALIFIER_RELATIVEMOUSE | LEFTBUTTON
	bra.s	bm_inbut
bm_inup:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#$020000E8,d0		; the button up
	move.l	#$8000,d1
bm_inbut:
	moveq	#0,d2
	bsr.s	bm_inev
	moveq	#5,d1
	bsr	bm_delay
	movem.l	(sp)+,d0-d2/a0-a1
	rts
; D0 = class.b subclass.b code.w, D1.w = qualifier, D2 = ie_EventAddress (or X/Y) -> written
bm_inev:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	lea	bm_inevt,a0
	clr.l	(a0)			; ie_NextEvent
	move.l	d0,4(a0)
	move.w	d1,8(a0)
	move.l	d2,10(a0)
	clr.l	14(a0)
	clr.l	18(a0)
	move.l	bm_inreq,a1
	move.w	#11,28(a1)		; IND_WRITEEVENT
	move.l	#22,36(a1)
	move.l	a0,40(a1)
	move.l	4.w,a6
	jsr	-456(a6)		; DoIO
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
; D1 = ticks
bm_delay:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	_DosBase,a6
	jsr	-198(a6)		; Delay
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
bm_inname:	dc.b	"input.device",0
	even

	IFD	AMG_MENUTEST
; test (with AMG_BIGTEST, instead of bm_autotest; 2.1): the pull-downs opened with real mouse
; events: Options (grab 3), Display with the pointer on RTG mode (grab 4), Video Emulation (5) and
; Screen mode on exit (6), the button let go on Black Border (a pick: its tick flips); then
; Display > RTG mode > Automatic picked. Exit clicked, Juan's Control takes the two MENUPICKs and
; the Exit; Juan's SavePrefs (S:AmiMasterGear.prefs); "@V <prefs bytes $08-$1F>" on the serial
; port (grab 7).
bm_menutest:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	bm_inopen
	beq	.x
	moveq	#2,d0			; Options
	bsr	bm_mtmenu
	beq	.cl
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#40,d1
	bsr	bm_delay
	moveq	#3,d0
	jsr	AutoGrab
	moveq	#AMGD_MENU,d0			; Display (the button still down)
	bsr	bm_mtmenu
	beq	.up
	bsr	bm_mttitle
	moveq	#25,d1
	bsr	bm_delay
	moveq	#0,d0			; RTG mode
	bsr	bm_mtitem
	moveq	#4,d0
	jsr	AutoGrab
	moveq	#4,d0			; Video Emulation
	bsr	bm_mtitem
	moveq	#5,d0
	jsr	AutoGrab
	moveq	#5,d0			; Screen mode on exit
	bsr	bm_mtitem
	moveq	#6,d0
	jsr	AutoGrab
	moveq	#2,d0			; Black Border: picked
	bsr	bm_mtitem
.up:	bsr	bm_rup
	moveq	#50,d1
	bsr	bm_delay
	moveq	#AMGD_MENU,d0			; Display > RTG mode > Automatic
	bsr	bm_mtmenu
	beq.s	.ex
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#25,d1
	bsr	bm_delay
	moveq	#0,d0
	bsr	bm_mtitem
	moveq	#1,d0
	bsr	bm_mtsub
	bsr	bm_rup
	moveq	#50,d1
	bsr	bm_delay
.ex:	move.l	MainMenuGadgets+GD_Exit*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	lea	MainMenuPunts,a1	; Juan's loop: the MENUPICKs, then Exit returns
	jsr	Control
	jsr	SavePrefs
	lea	bm_mttxt+3,a1
	lea	DirPrefs+8,a2
	moveq	#24-1,d2
.b:	move.b	(a2)+,d0
	bsr.s	.hex
	dbf	d2,.b
	lea	bm_mttxt,a0
	jsr	AutoPuts
	moveq	#7,d0
	jsr	AutoGrab
.cl:	bsr	bm_inclose
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
.hex:	move.b	d0,d1
	lsr.b	#4,d1
	bsr.s	.nib
	move.b	d0,d1
.nib:	and.w	#15,d1
	move.b	.dig(pc,d1.w),(a1)+
	rts
.dig:	dc.b	"0123456789ABCDEF"
	even
; D0 = a menu's number -> A2 = it (NE), EQ: none
bm_mtmenu:
	move.l	MainMenuWnd,a2
	move.l	28(a2),a2		; wd_MenuStrip
	bra.s	.t
.n:	move.l	(a2),a2
.t:	move.l	a2,d1
	beq.s	.x
	dbf	d0,.n
	move.l	a2,d1
.x:	rts
; A2 = a menu: the pointer on its title. D5 = the screen's bar height
bm_mttitle:
	move.l	Scr,a1
	moveq	#0,d5
	move.b	30(a1),d5		; sc_BarHeight
	move.w	4(a2),d0
	move.w	8(a2),d2
	lsr.w	#1,d2
	add.w	d2,d0
	move.w	d5,d1
	lsr.w	#1,d1
	bra	bm_inmove
; A2 = the open menu, D0 = an item's number: the pointer a quarter into it (its submenu opens);
; A3 = the item, D6/D7 = its box's left and top on the screen
bm_mtitem:
	move.l	18(a2),a3		; mu_FirstItem
	bra.s	.t
.n:	move.l	(a3),a3
.t:	dbf	d0,.n
	move.w	4(a2),d6
	add.w	4(a3),d6
	move.w	d5,d7
	addq.w	#1,d7
	add.w	6(a3),d7
	move.w	d6,d0
	move.w	8(a3),d2
	lsr.w	#2,d2
	add.w	d2,d0
	move.w	d7,d1
	move.w	10(a3),d2
	lsr.w	#1,d2
	add.w	d2,d1
	bsr	bm_inmove
	moveq	#40,d1
	bra	bm_delay
; A3 = the item (D6/D7 its place), D0 = a sub-item's number: the pointer on it
bm_mtsub:
	move.l	28(a3),a4		; mi_SubItem
	bra.s	.t
.n:	move.l	(a4),a4
.t:	dbf	d0,.n
	move.w	d6,d0
	add.w	4(a4),d0
	move.w	8(a4),d2
	lsr.w	#1,d2
	add.w	d2,d0
	move.w	d7,d1
	add.w	6(a4),d1
	move.w	10(a4),d2
	lsr.w	#1,d2
	add.w	d2,d1
	bsr	bm_inmove
	moveq	#40,d1
	bra	bm_delay
	IFD	AMG_STTEST
; test (with AMG_BIGTEST and AMG_MENUTEST, before bm_menutest; 2.2 save states, AmgStates.asm):
; the Cartridges menu open with the pointer on Load State (grab 11) and on Save State (grab 13),
; then Options > xpk for save open (grab 12); the button let go off the menus each time.
bm_sttest:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	bm_inopen
	beq	.x
	moveq	#1,d0			; Cartridges
	bsr	bm_mtmenu
	beq	.cl
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#40,d1
	bsr	bm_delay
	moveq	#3,d0			; Load State
	bsr	bm_mtitem
	moveq	#11,d0
	jsr	AutoGrab
	moveq	#4,d0			; Save State
	bsr	bm_mtitem
	moveq	#13,d0
	jsr	AutoGrab
	bsr.s	.off
	moveq	#2,d0			; Options
	bsr	bm_mtmenu
	beq.s	.cl
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#25,d1
	bsr	bm_delay
	IFD	AMG_DISPMENU
	moveq	#9,d0			; xpk for save
	ELSE
	moveq	#14,d0
	ENDC
	bsr	bm_mtitem
	moveq	#25,d1
	bsr	bm_delay
	moveq	#12,d0
	jsr	AutoGrab
	bsr.s	.off
.cl:	bsr	bm_inclose
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
.off:	move.l	MainMenuGadgets+GD_Exit*4,a0	; the button let go off the menus
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_rup
	moveq	#25,d1
	bra	bm_delay
	ENDC
	IFD	AMG_TICKTEST
; test (with AMG_BIGTEST and AMG_MENUTEST, instead of bm_menutest; 2.1 tick fix): three rounds of
; picks with real mouse events, each then Exit and Juan's Control (his handlers set the radio
; ticks): 1 Force to NTSC + Japanese, 2 Force to PAL + European, 3 No Change + Background
; Priorities. Before and after each round "@T <exit> <country> <xpk> <video> <$18> <$19>" (each
; sub-item '1' ticked, '0' not, '-' a bar; prefs bytes in hex). Grabs: after round 1 the four
; submenus open (3 exit, 4 country, 5 xpk, 6 video), after round 3 exit, country, video (7-9);
; then Juan's SavePrefs, "@V <prefs $08-$1F>", grab 10.
bm_ticktest:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	bm_inopen
	beq	.x
	bsr	bm_tkdump
	moveq	#0,d0			; round 1: Force to NTSC, Japanese
	moveq	#2,d1
	bsr	bm_tkpick
	moveq	#1,d0
	moveq	#1,d1
	bsr	bm_tkpick
	bsr	bm_tkexit
	bsr	bm_tkdump
	moveq	#0,d0
	moveq	#3,d1
	bsr	bm_tkopen
	moveq	#1,d0
	moveq	#4,d1
	bsr	bm_tkopen
	moveq	#2,d0
	moveq	#5,d1
	bsr	bm_tkopen
	moveq	#3,d0
	moveq	#6,d1
	bsr	bm_tkopen
	moveq	#0,d0			; round 2: Force to PAL, European
	moveq	#1,d1
	bsr	bm_tkpick
	moveq	#1,d0
	moveq	#0,d1
	bsr	bm_tkpick
	bsr	bm_tkexit
	bsr	bm_tkdump
	moveq	#0,d0			; round 3: No Change, Background Priorities
	moveq	#0,d1
	bsr	bm_tkpick
	moveq	#3,d0
	moveq	#1,d1
	bsr	bm_tkpick
	bsr	bm_tkexit
	bsr	bm_tkdump
	moveq	#0,d0
	moveq	#7,d1
	bsr	bm_tkopen
	moveq	#1,d0
	moveq	#8,d1
	bsr	bm_tkopen
	moveq	#3,d0
	moveq	#9,d1
	bsr	bm_tkopen
	jsr	SavePrefs
	lea	bm_mttxt+3,a1
	lea	DirPrefs+8,a2
	moveq	#24-1,d2
.b:	move.b	(a2)+,d0
	bsr	bm_tkhex
	dbf	d2,.b
	lea	bm_mttxt,a0
	jsr	AutoPuts
	moveq	#10,d0
	jsr	AutoGrab
	bsr	bm_inclose
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
; D0.b -> two hex digits at (A1)+. Keeps D2-D7/A0/A2-A6
bm_tkhex:
	move.b	d0,d1
	lsr.b	#4,d1
	bsr.s	.nib
	move.b	d0,d1
.nib:	and.w	#15,d1
	move.b	.dig(pc,d1.w),(a1)+
	rts
.dig:	dc.b	"0123456789ABCDEF"
	even
; D0 = a group (0 Screen mode on exit, 1 Country Code, 2 xpk for save, 3 Video Emulation) ->
; D0 = its menu, D4 = its item
bm_tkgrp:
	lea	bm_tkgt(pc),a0
	add.w	d0,d0
	add.w	d0,d0
	move.w	2(a0,d0.w),d4
	move.w	(a0,d0.w),d0
	rts
	IFD	AMG_DISPMENU
bm_tkgt:	dc.w	3,5,2,10,2,9,3,4
	ELSE
bm_tkgt:	dc.w	2,16,2,15,2,14,2,12
	ENDC
; D0 = a group, D1 = a sub-item: picked (menu opened, item, sub-item, the button let go there)
bm_tkpick:
	movem.l	d0-d7/a0-a4,-(sp)
	move.w	d1,d3
	bsr.s	bm_tkgrp
	bsr	bm_mtmenu
	beq.s	.x
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#25,d1
	bsr	bm_delay
	move.w	d4,d0
	bsr	bm_mtitem
	move.w	d3,d0
	bsr	bm_mtsub
	bsr	bm_rup
	moveq	#25,d1
	bsr	bm_delay
.x:	movem.l	(sp)+,d0-d7/a0-a4
	rts
; D0 = a group, D1 = a grab: its submenu open, grabbed, the button let go off the menus
bm_tkopen:
	movem.l	d0-d7/a0-a4,-(sp)
	move.l	d1,d3
	bsr.s	bm_tkgrp
	bsr	bm_mtmenu
	beq.s	.x
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#25,d1
	bsr	bm_delay
	move.w	d4,d0
	bsr	bm_mtitem
	moveq	#25,d1
	bsr	bm_delay
	move.l	d3,d0
	jsr	AutoGrab
	move.l	MainMenuGadgets+GD_Exit*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_rup
	moveq	#25,d1
	bsr	bm_delay
.x:	movem.l	(sp)+,d0-d7/a0-a4
	rts
; Exit clicked, Juan's Control: the picks' handlers, then Exit returns
bm_tkexit:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	MainMenuGadgets+GD_Exit*4,a0
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	lea	MainMenuPunts,a1
	jsr	Control
	movem.l	(sp)+,d0-d7/a0-a6
	rts
; "@T ..." on the serial port: the four submenus' ticks, prefs $18 and $19
bm_tkdump:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	bm_tktxt+3,a1
	moveq	#0,d3
.g:	move.l	d3,d0
	bsr	bm_tkgrp
	bsr	bm_mtmenu
	beq.s	.n
	move.l	18(a2),a3		; mu_FirstItem
	bra.s	.t
.in:	move.l	(a3),a3
.t:	dbf	d4,.in
	move.l	28(a3),d0		; mi_SubItem
	beq.s	.n
.s:	move.l	d0,a4
	moveq	#"-",d1
	move.w	12(a4),d2		; mi_Flags
	btst	#1,d2			; ITEMTEXT (a bar has none)
	beq.s	.p
	moveq	#"0",d1
	btst	#8,d2			; CHECKED
	beq.s	.p
	moveq	#"1",d1
.p:	move.b	d1,(a1)+
	move.l	(a4),d0
	bne.s	.s
.n:	move.b	#" ",(a1)+
	addq.w	#1,d3
	cmp.w	#4,d3
	bne.s	.g
	move.b	DirPrefs+$18,d0
	bsr	bm_tkhex
	move.b	#" ",(a1)+
	move.b	DirPrefs+$19,d0
	bsr	bm_tkhex
	move.b	#10,(a1)+
	clr.b	(a1)
	lea	bm_tktxt,a0
	jsr	AutoPuts
	movem.l	(sp)+,d0-d7/a0-a6
	rts
	ENDC
bm_rdown:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#$02000069,d0		; IECLASS_RAWMOUSE, IECODE_RBUTTON
	move.l	#$A000,d1		; IEQUALIFIER_RELATIVEMOUSE | RBUTTON
	bra	bm_inbut
bm_rup:
	movem.l	d0-d2/a0-a1,-(sp)
	move.l	#$020000E9,d0		; the button up
	move.l	#$8000,d1
	bra	bm_inbut
	ENDC
	ENDC

	IFD	AMG_CFGTEST
; ---- test (with AMG_BIGTEST and AMG_MENUTEST, at the menu's grab 1, instead of bm_menutest; 2.1
; prefs fix): "@C" with the state the menu started with (a restart's check), then the command
; line's cartridge put in as Insert does (System from its extension) and "@C" again.
; AMG_CFGTEST=1: then with real mouse events System clicked once (the override), Scanlines clicked
; (it flips), the Style list's row AMG_STYROW (1-6, default 4: Blended light) picked, Display >
; RTG mode > Automatic picked, Exit clicked; Juan's Control takes them all (the config written at
; once). AMG_CFGTEST=2: no clicks. Then Juan's SavePrefs, "@C", grab 3.
; "@C <Scanlines> <style> <prefs $16 System: 0 SMS, 1 GG> <AmgModeCur, the RTG mode's ModeID>
; <the System row: 0 SMS, 1 GG>"
	IFND	AMG_STYROW
AMG_STYROW	=4
	ENDC
bm_cfgtest:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	bm_ctrep
	tst.b	FileNom
	beq.s	.nc
	jsr	InsertAuto
	lea	FileNom,a0
	lea	tNomFileCart,a1
	jsr	PONOM
	move.l	_IntuitionBase,a6
	move.l	MainMenuWnd,a0
	move.b	54(a0),d0
	ext.w	d0
	move.b	55(a0),d1
	ext.w	d1
	move.l	50(a0),a0
	lea	MainMenuText10,a1
	jsr	PrintIText(a6)
	jsr	ActuPrefs		; MiraTipoCart's System into prefs $16
	bsr	bm_ctrep
.nc:
	IFEQ	AMG_CFGTEST-1
	bsr	bm_inopen
	beq	.sv
	move.l	MainMenuGadgets+GD_EmuType*4,a0	; System: the other console
	bsr	bm_ctclick
	move.l	MainMenuGadgets+GD_Scan*4,a0	; Scanlines flips
	bsr	bm_ctclick
	move.l	MainMenuGadgets+GD_ScanSty*4,a0	; Style: the list opens
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	moveq	#50,d1
	bsr	bm_delay
	move.l	Scr,a0			; the list: a window on the menu's screen not Juan's
	move.l	4(a0),d0		; sc_FirstWindow
.w:	tst.l	d0
	beq.s	.up
	move.l	d0,a0
	cmp.l	MainMenuWnd,d0
	bne.s	.lw
	move.l	(a0),d0			; NextWindow
	bra.s	.w
.lw:	move.w	4(a0),d0		; x: the middle
	move.w	8(a0),d2
	lsr.w	#1,d2
	add.w	d2,d0
	moveq	#0,d2			; y: the middle of row AMG_STYROW of six
	move.w	10(a0),d2
	moveq	#0,d3
	move.b	55(a0),d3		; BorderTop
	sub.w	d3,d2
	moveq	#0,d4
	move.b	57(a0),d4		; BorderBottom
	sub.w	d4,d2
	mulu	#AMG_STYROW*2-1,d2
	divu	#12,d2
	add.w	d3,d2
	add.w	6(a0),d2
	move.w	d2,d1
	bsr	bm_inmove
	moveq	#10,d1
	bsr	bm_delay
.up:	bsr	bm_inup
	moveq	#50,d1
	bsr	bm_delay
	moveq	#AMGD_MENU,d0			; Display > RTG mode > Automatic
	bsr	bm_mtmenu
	beq.s	.ex
	bsr	bm_mttitle
	bsr	bm_rdown
	moveq	#25,d1
	bsr	bm_delay
	moveq	#0,d0
	bsr	bm_mtitem
	moveq	#1,d0
	bsr	bm_mtsub
	bsr	bm_rup
	moveq	#50,d1
	bsr	bm_delay
.ex:	move.l	MainMenuGadgets+GD_Exit*4,a0
	bsr	bm_ctclick
	lea	MainMenuPunts,a1	; Juan's loop: the GADGETUPs and the MENUPICK, Exit returns
	jsr	Control
	bsr	bm_inclose
	ENDC
.sv:	jsr	SavePrefs
	bsr	bm_ctrep
	moveq	#3,d0
	jsr	AutoGrab
	movem.l	(sp)+,d0-d7/a0-a6
	rts
; A0 = a gadget of the main window: clicked
bm_ctclick:
	bsr	bm_gmid
	bsr	bm_inmove
	bsr	bm_indown
	bsr	bm_inup
	moveq	#25,d1
	bra	bm_delay
; "@C ..." on the serial port. Keeps every register.
bm_ctrep:
	movem.l	d0-d2/a0-a1,-(sp)
	lea	bm_cttxt+3,a1
	move.b	bm_scan,d0
	add.b	#"0",d0
	move.b	d0,(a1)+
	addq.l	#1,a1
	move.b	bm_style,d0
	add.b	#"0",d0
	move.b	d0,(a1)+
	addq.l	#1,a1
	move.b	DirPrefs+$16,d0
	and.b	#1,d0
	add.b	#"0",d0
	move.b	d0,(a1)+
	addq.l	#1,a1
	move.l	AmgModeCur,d0
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.w	d0,d2
	and.w	#15,d2
	move.b	.dig(pc,d2.w),(a1)+
	dbf	d1,.h
	addq.l	#1,a1			; the System row's value (MainMenuValues, as ActuPrefs reads it)
	lea	MainMenuValues,a0
.v:	move.w	(a0)+,d0
	bmi.s	.vx
	move.w	(a0)+,d2
	cmp.w	#GD_EmuType,d0
	bne.s	.v
	add.b	#"0",d2
	move.b	d2,(a1)
.vx:	lea	bm_cttxt,a0
	jsr	AutoPuts
	movem.l	(sp)+,d0-d2/a0-a1
	rts
.dig:	dc.b	"0123456789ABCDEF"
	even
	ENDC

; ---- A0 = one of Juan's pictures (planar data) -> NE: its redrawn copy for this size is
; RmnDrawImage's (RmnImageUse); EQ: none (RmnImage then). Keeps every register.
bm_hires:
	movem.l	d0-d1/a0-a2,-(sp)
	moveq	#4,d1			; 1080: 2 x 4 blocks
	cmp.l	#$00020004,RmnBX	; RmnBX, RmnBY
	beq.s	.sz
	moveq	#8,d1			; 720: 1 x 2
	cmp.l	#$00010002,RmnBX
	bne.s	.no
.sz:	lea	bm_hrtab,a2
.f:	move.l	(a2),d0
	beq.s	.no
	cmp.l	a0,d0
	beq.s	.use
	lea	12(a2),a2
	bra.s	.f
.use:	move.l	(a2,d1.w),a1
	jsr	RmnImageUse
	tst.l	d0
	bra.s	.x
.no:	moveq	#0,d0
.x:	movem.l	(sp)+,d0-d1/a0-a2
	rts

; close the libraries (classic menu, or at the end)
bm_libs:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	lea	RmnGfx,a0
	moveq	#4-1,d1			; RmnGfx, RmnInt, RmnP96, RmnDisk
.l:	move.l	(a0),d0
	beq.s	.n
	clr.l	(a0)
	move.l	a0,-(sp)
	move.l	d0,a1
	jsr	-414(a6)		; CloseLibrary
	move.l	(sp)+,a0
.n:	addq.l	#4,a0
	dbf	d1,.l
	move.l	bm_chbase,d0		; chooser.gadget (the Scanline style)
	beq.s	.nc
	clr.l	bm_chbase
	move.l	d0,a1
	jsr	-414(a6)		; CloseLibrary
.nc:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; ---- Juan's DrawImage calls (hooks for JSR/JMP -114(A6), A6 = Intuition): A0 = RastPort, A1 =
; Image, D0 = x in the window, D1 = y in the window + the screen font's height (his convention).
; Big: the picture's redrawn (or scaled) copy at the scaled place inside the window's border; the
; 4:3 side borders drawn again (cheap); the menu strip's labels in one column (RmnMenuAlign).
bm_drawimage:
	tst.b	bm_on
	bne.s	.big
	jmp	-114(a6)		; DrawImage
.big:	movem.l	d0-d3/a0-a2,-(sp)
	move.l	MainMenuWnd,d0
	beq.s	.na
	move.l	d0,a0
	move.l	MainMenuMenus,d0
	beq.s	.na
	move.l	d0,a1
	jsr	RmnMenuAlign
.na:	movem.l	(sp),d0-d3/a0-a2	; Juan's arguments again
	tst.b	bm_lay			; the Joy type picture in the main window: the row moved down
	beq.s	.nj
	cmp.l	#DatsJoyTypePic,a1
	bne.s	.nj
	move.l	MainMenuWnd,d2
	beq.s	.nj
	move.l	d2,a2
	cmp.l	50(a2),a0		; wd_RPort
	bne.s	.nj
	IFD	AMG_BIGCOMPACT
	add.w	#BM_CEMU,d1
	ELSE
	add.w	#BM_DY,d1
	ENDC
.nj:
	IFD	AMG_BIGDBG
	cmp.l	#$10,bm_dbg
	bcc.s	.logd
	BMSTEP	$10
.logd:
	ENDC
	move.l	Scr,a0
	jsr	RmnBorders
	moveq	#0,d2
	move.b	36(a0),d2		; sc_WBorLeft = the window's BorderLeft
	moveq	#0,d3
	move.b	35(a0),d3		; sc_WBorTop
	add.w	bm_fy,d3
	addq.w	#1,d3			; the window's BorderTop (title bar)
	sub.w	d2,d0			; x inside the border
	sub.w	d3,d1			; y inside it: y + font = y + 8 at 1x, so y - 1 - WBorTop
	move.l	16(sp),a0		; the RastPort
	jsr	RmnDrawImage
	movem.l	(sp)+,d0-d3/a0-a2
	rts

; ---- after Juan's CloseDownScreen (hook in Quitar): the pictures, the font, the libraries
bm_exit:
	tst.b	bm_on
	beq.s	.x
	BMSTEP	$20
	IFD	AMG_BIGGADS
	jsr	bm_tbfree		; the gadgets' image class
	ENDC
	jsr	RmnFreeAll
	bsr	bm_libs
	sf	bm_on
.x:	rts

; ---- PROGDIR:AmiMasterGear.config -> bm_classic ("Menu = Classic"), bm_43 ("Menu = 4:3",
; AMG_WIDEMENU), bm_scan ("Scanlines = On").
; No file, no line: the big menu, Scanlines Off.
bm_config:
	movem.l	d0-d4/a0-a2/a6,-(sp)
	sf	bm_classic
	IFD	AMG_WIDEMENU
	sf	bm_43
	ENDC
	sf	bm_scan
	bsr	bm_cfgread		; d3 = bytes in bm_buf
	ble	.x
	lea	bm_buf,a0
	clr.b	(a0,d3.l)		; the end
.line:	move.b	(a0),d0			; a line: blanks, the key, blanks, "=", blanks, the value
	beq	.x
	cmp.b	#" ",d0
	beq.s	.sk
	cmp.b	#9,d0
	bne.s	.key
.sk:	addq.l	#1,a0
	bra.s	.line
.key:	move.l	a0,a2
	lea	bm_kmenu(pc),a1
	bsr.s	.word
	beq.s	.k2
	move.b	(a0),d0			; "Classic"
	or.b	#$20,d0
	IFD	AMG_WIDEMENU
	cmp.b	#"4",d0			; "4:3"
	bne.s	.n43
	st	bm_43
	bra.s	.next
.n43:
	ENDC
	cmp.b	#"c",d0
	bne.s	.next
	st	bm_classic
	bra.s	.next
.k2:	move.l	a2,a0
	lea	bm_kscan(pc),a1
	bsr.s	.word
	beq.s	.next
	move.b	(a0),d0			; "On"
	or.b	#$20,d0
	cmp.b	#"o",d0
	bne.s	.next
	move.b	1(a0),d0
	or.b	#$20,d0
	cmp.b	#"n",d0
	bne.s	.next
	move.b	#1,bm_scan
.next:	move.b	(a0)+,d0		; to the next line
	beq.s	.x
	cmp.b	#10,d0
	bne.s	.next
	bra.s	.line
.x:	movem.l	(sp)+,d0-d4/a0-a2/a6
	rts
; A0 at a line's first word, A1 = a key -> NE: it is the key, A0 after "=" and blanks
.word:	move.b	(a1)+,d1
	beq.s	.wend
	or.b	#$20,d1
	move.b	(a0),d0
	or.b	#$20,d0
	cmp.b	d1,d0
	bne.s	.wno
	addq.l	#1,a0
	bra.s	.word
.wend:	bsr.s	.blank
	cmp.b	#"=",(a0)
	bne.s	.wno
	addq.l	#1,a0
	bsr.s	.blank
	moveq	#1,d0
	rts
.wno:	moveq	#0,d0
	rts
.blank:	cmp.b	#" ",(a0)
	beq.s	.b1
	cmp.b	#9,(a0)
	bne.s	.b2
.b1:	addq.l	#1,a0
	bra.s	.blank
.b2:	rts

; the config file into bm_buf -> D3 = its bytes (0: none, empty, or unreadable; -1: there but too
; big to hold or unreadable, leave it alone; AMG_CFGBIG: -1 unreadable, -2 too big). No requesters
; (pr_WindowPtr -1). Keeps D0-D2/A0-A6.
bm_cfgread:
	movem.l	d0-d2/d4-d5/a0-a1/a5-a6,-(sp)
	bsr	bm_noreq
	moveq	#0,d5
	move.l	_DosBase,d0
	beq.s	.x
	move.l	d0,a6
	move.l	#bm_cfgn,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	-30(a6)			; Open
	move.l	d0,d4
	bne.s	.rd
	jsr	-132(a6)		; IoErr
	cmp.l	#205,d0			; ERROR_OBJECT_NOT_FOUND: no file, fine
	beq.s	.x
	moveq	#-1,d5
	bra.s	.x
.rd:	move.l	d4,d1
	move.l	#bm_buf,d2
	move.l	#BM_BUFSZ,d3
	jsr	-42(a6)			; Read
	move.l	d0,d5
	move.l	d4,d1
	jsr	-36(a6)			; Close
	cmp.l	#BM_BUFSZ,d5		; full: maybe more, too big
	bcs.s	.x
	IFD	AMG_CFGBIG
	cmp.l	#-1,d5			; Read's error: unreadable (-1); full: too big (-2)
	beq.s	.x
	moveq	#-2,d5
	ELSE
	moveq	#-1,d5
	ENDC
.x:	bsr	bm_req
	move.l	d5,d3
	movem.l	(sp)+,d0-d2/d4-d5/a0-a1/a5-a6
	rts

; ---- the line "<A3> = <A2>" (A2 a value with a blank first, " On") into PROGDIR:AmiMasterGear.config:
; the line with that key gets the new value, every other line is kept as it is; no such line: it
; is added at the end; no file: one is made. Keeps every register.
; AMG_CFGBIG (2.1): the file read whole up to 16383 bytes (2.0's 2048-byte buffer skipped every
; write once the config reached 2048 bytes, and 2.1's own config is 2449), and a file it cannot
; read, a file too big, a file it cannot open for writing (write- or delete-protected, a locked
; volume) or a short Write leave the message in bm_cfgerr for the caller's bm_cfgmsg.
;
; Who owns what (no key is written by both, so the two never undo each other):
;   PROGDIR:AmiMasterGear.config, written here at once when the setting changes (bm_cfgscan,
;     AmgModeSave): Scanlines, ScanlineStyle, RtgMode. Read only (by AmgCfgRead and bm_config,
;     edited by hand or set by ToolTypes): Screen (Sharp/Bigger), Buffering, Menu.
;   S:AmiMasterGear.prefs, written only by Juan's Project > Save Prefs (SavePrefs: DirPrefs, the
;     whole BucPrefs block after ActuPrefs): Juan's options, among them prefs $0F Screen mode
;     (PAL/NTSC: the "Screen" row, not the config's Screen), $10 GFX Refresh, $11 SPR Refresh,
;     $16 System (Game Gear / Master System), Black Border, Show fps, the pads, the paths.
;   Save Prefs never opens the config, and nothing here touches S:AmiMasterGear.prefs.
bm_cfgset:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	bm_cfgread		; d3 = bytes
	tst.l	d3
	IFD	AMG_CFGBIG
	bmi	.rerr
	ELSE
	bmi	.x
	ENDC
	move.l	d3,d5
	lea	bm_buf,a0		; copy, line by line; a0 in, a1 its end, a4 out, d6 = found
	lea	(a0,d5.l),a1
	lea	bm_out,a4
	moveq	#0,d6
.line:	cmp.l	a1,a0
	bcc.s	.end
	move.l	a0,a5			; the line
.bl:	cmp.l	a1,a5			; over blanks
	bcc.s	.copy
	cmp.b	#" ",(a5)
	beq.s	.bl1
	cmp.b	#9,(a5)
	bne.s	.key
.bl1:	addq.l	#1,a5
	bra.s	.bl
.key:	move.l	a3,a6			; the key, any case, a whole word
.k1:	move.b	(a6)+,d0
	beq.s	.kend
	cmp.l	a1,a5
	bcc.s	.copy
	move.b	(a5)+,d1
	eor.b	d0,d1
	and.b	#$df,d1
	bne.s	.copy
	bra.s	.k1
.kend:	cmp.l	a1,a5			; then blanks and "="
	bcc.s	.copy
	move.b	(a5)+,d0
	cmp.b	#" ",d0
	beq.s	.kend
	cmp.b	#9,d0
	beq.s	.kend
	cmp.b	#"=",d0
	bne.s	.copy
.eq:	move.b	(a0)+,(a4)+		; the line up to its "=", then the value
	cmp.l	a5,a0
	bcs.s	.eq
	bsr	.value
	moveq	#1,d6
.rest:	cmp.l	a1,a0			; the old value: to the end of the line
	bcc.s	.end
	cmp.b	#13,(a0)
	beq.s	.copy
	cmp.b	#10,(a0)
	beq.s	.copy
	addq.l	#1,a0
	bra.s	.rest
.copy:	cmp.l	a1,a0			; the rest of the line as it is, with its LF
	bcc.s	.end
	move.b	(a0)+,d0
	move.b	d0,(a4)+
	cmp.b	#10,d0
	bne.s	.copy
	bra.s	.line
.end:	tst.b	d6
	bne.s	.write
	lea	bm_out,a0		; none: add the line, after an LF if the file lacks one
	cmp.l	a0,a4
	beq.s	.add
	cmp.b	#10,-1(a4)
	beq.s	.add
	move.b	#10,(a4)+
.add:	move.l	a3,a0
.a1:	move.b	(a0)+,(a4)+
	bne.s	.a1
	subq.l	#1,a4
	move.b	#" ",(a4)+
	move.b	#"=",(a4)+
	bsr	.value
	move.b	#10,(a4)+
.write:	bsr	bm_noreq
	move.l	_DosBase,a6
	move.l	#bm_cfgn,d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	-30(a6)
	move.l	d0,d4
	IFD	AMG_CFGBIG
	beq.s	.werr			; protected, or the volume locked
	ELSE
	beq.s	.wx
	ENDC
	move.l	d4,d1
	move.l	#bm_out,d2
	move.l	a4,d3
	sub.l	d2,d3
	jsr	-48(a6)			; Write
	IFD	AMG_CFGBIG
	move.l	d0,d5			; the bytes written (-1: an error)
	ENDC
	move.l	d4,d1
	jsr	-36(a6)			; Close
	IFD	AMG_CFGBIG
	cmp.l	d3,d5			; all written? (Write is unbuffered; Close's result not checked)
	beq.s	.wx
.werr:	move.l	#bm_ecfgw,bm_cfgerr
	ENDC
.wx:	bsr	bm_req
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
	IFD	AMG_CFGBIG
.rerr:	move.l	#bm_ecfgw,bm_cfgerr	; unreadable (d3 -1) or too big (-2): not written
	cmp.l	#-2,d3
	bne.s	.x
	move.l	#bm_ecfgb,bm_cfgerr
	bra.s	.x
	ENDC
.value:	move.l	a2,a6			; " On" / " Off"
.v1:	move.b	(a6)+,(a4)+
	bne.s	.v1
	subq.l	#1,a4
	rts

; no DOS requesters while the config is read or written (pr_WindowPtr -1), then as it was
bm_noreq:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)		; FindTask
	move.l	d0,a0
	move.l	$b8(a0),bm_winptr	; pr_WindowPtr
	moveq	#-1,d0
	move.l	d0,$b8(a0)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
bm_req:	movem.l	d0-d1/a0-a1/a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)
	move.l	d0,a0
	move.l	bm_winptr,$b8(a0)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

	IFD	AMG_CFGBIG
; ---- after a config write (bm_cfgscan, AmgModeSave, from Juan's Control: a gadget or a menu
; pick): one that failed (bm_cfgerr: the text) shown in Juan's error window, as his "Preferences
; not saved!" (ImpError; test builds: "@ERR <text>" on the serial port). Keeps every register.
bm_cfgmsg:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	bm_cfgerr,d0
	beq.s	.x
	clr.l	bm_cfgerr
	move.l	d0,a0
	jsr	ImpError
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
	ENDC

	IFD	AMG_BIGDBG
; test: PROGDIR:bigmenu.log = step, ModeID, width, height, depth, X, Y, font height (hex)
bm_dbgw:
	movem.l	d0-d7/a0-a6,-(sp)
	movem.l	bm_mode,d0-d3
	movem.l	d0-d3,bm_dbg+4
	move.l	RmnSXn,bm_dbg+4*5	; SXn, SXd
	move.l	RmnSYn,bm_dbg+4*6	; SYn, SYd
	moveq	#0,d0
	move.w	RmnFontH,d0
	move.l	d0,bm_dbg+4*7
	lea	bm_dbg,a0
	lea	bm_dbgt,a1
	moveq	#BM_DBGN-1,d2
.l:	move.l	(a0)+,d0
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d3
	and.b	#15,d3
	add.b	#"0",d3
	cmp.b	#"9",d3
	bls.s	.d
	addq.b	#7,d3
.d:	move.b	d3,(a1)+
	dbf	d1,.h
	move.b	#" ",(a1)+
	dbf	d2,.l
	move.b	#10,-1(a1)
	move.l	_DosBase,a6
	move.l	#bm_dbgname,d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	-30(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#bm_dbgt,d2
	moveq	#BM_DBGN*9,d3
	jsr	-48(a6)			; Write
	move.l	d4,d1
	jsr	-36(a6)
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
bm_dbgname:	dc.b	"PROGDIR:bigmenu.log",0
	even
	ENDC

bm_ngads:
	dc.l	MainMenuNGads,MainMenu_CNT+2,HelpPageNGads,HelpPage_CNT	; (+ Scanlines, Style)
	dc.l	MC68020NGads,MC68020_CNT,AskSaveBattNGads,AskSaveBatt_CNT
	dc.l	QuitNGads,Quit_CNT,CheatNGads,Cheat_CNT
	dc.l	ImpErrorNGads,ImpError_CNT,AboutNGads,About_CNT
	dc.l	PrefsNGads,Prefs_CNT,ClearNGads,Clear_CNT,0
bm_itexts:
	dc.l	MainMenuText0,HelpPageText0,MC68020Text0,AskSaveBattText0,QuitText0
	dc.l	CheatText0,ImpErrorText0,AboutText0,PrefsText0,ClearText0,0
bm_imgs:				; planar data, width, height, depth
	dc.l	GGLogo
	dc.w	325,51,3
	dc.l	GBTeclado
	dc.w	47,16,3
	dc.l	GBJoyStick
	dc.w	47,16,3
	dc.l	GBJoypad
	dc.w	47,16,3
	dc.l	GBCD32
	dc.w	47,16,3
	dc.l	0
bm_gfxn:	dc.b	"graphics.library",0
bm_intn:	dc.b	"intuition.library",0
bm_p96n:	dc.b	"Picasso96API.library",0
bm_pixn:	dc.b	"rmpixel.font",0	; the Pixel font, made at run time (never on disk)
bm_cfgn:	dc.b	"PROGDIR:AmiMasterGear.config",0
	IFD	AMG_CFGBIG
bm_ecfgw:	dc.b	"AmiMasterGear.config not saved",0	; Juan's 30 characters
bm_ecfgb:	dc.b	" AmiMasterGear.config too big ",0
	ENDC
bm_kmenu:	dc.b	"Menu",0		; the config's words
bm_kscan:	dc.b	"Scanlines",0
bm_ksty:	dc.b	"ScanlineStyle",0
bm_von:		dc.b	" On",0
bm_voff:	dc.b	" Off",0
bm_w25:		dc.b	" 25",0		; the style words (Arnold's)
bm_w50:		dc.b	" 50",0
bm_w75:		dc.b	" 75",0
bm_wbl:		dc.b	" blendlight",0
bm_wbn:		dc.b	" blend",0
bm_wbs:		dc.b	" blendstrong",0
bm_chn:		dc.b	"gadgets/chooser.gadget",0
	even
	include	"rtgmenu.s"

	IFD	AMG_BIGGADS
	IFND	AMG_BIGMENU
	FAIL	"AMG_BIGGADS needs AMG_BIGMENU"
	ENDC
; ---- The title bars' close and depth gadgets (AMG_BIGGADS, 2.1; Arnold's amiga_bigmenu.c,
; 28 Nov 2026, brought over). Intuition's own (sysiclass) are as tall as the big font's title bar
; but keep their normal width: thin slivers beside the Pixel font. On the big screen Juan's ten
; windows open without them (bm_tbinit clears WFLG_DEPTHGADGET and WFLG_CLOSEGADGET in his tag
; lists) and get their own instead (bm_tbadd, after each OpenWindowTagList): buttongclass gadgets
; of the system types (GA_SysGType GTYP_CLOSE / GTYP_WDEPTH, V39), so Intuition still sends
; IDCMP_CLOSEWINDOW and still sends the window back or forward, with an image class drawn here
; to the title bar's size: 1.25 x its height wide, a raised bevel, the close square, the depth
; pair; FILLPEN while the window is active, BACKGROUNDPEN when not (Arnold's look). Only the
; windows that had them get them. The titles of the windows with a close gadget get leading
; spaces. bm_tbrem takes them out before CloseWindow and frees them; bm_tbfree (bm_exit) the class.
BM_TBSLOTS	=4			; windows open at once with gadgets (main + 2 deep is the most)
BM_TBTITMAX	=100			; a title with its spaces
BM_TBWINS	=10

	SECTION	AmgTbCode,CODE
; at bm_init once the menu is big: Juan's tag lists changed (flags noted per window), titles spaced
bm_tbinit:
	movem.l	d0-d6/a0-a4,-(sp)
	move.w	RmnFontH,d0		; the window title bar: about the font's height + 3
	addq.w	#3,d0
	move.w	d0,d1
	lsr.w	#2,d1
	add.w	d1,d0			; the close gadget's width
	moveq	#0,d1
	move.w	RmnFontH,d1
	lsr.w	#1,d1			; the Pixel font's width (half its height)
	beq	.x
	and.l	#$FFFF,d0
	divu	d1,d0
	addq.w	#1,d0
	move.w	d0,d5			; d5 = spaces in front of a title
	cmp.w	#8,d5
	bls.s	.sp
	moveq	#8,d5
.sp:	lea	bm_tbwtab,a2
	lea	bm_tbflg,a3
	lea	bm_tbtit,a4
.w:	tst.l	(a2)
	beq	.x
	move.l	4(a2),a0		; the window's tag list
	addq.l	#8,a2
	clr.b	(a3)
	sub.l	a1,a1			; the title's tag data
.t:	move.l	(a0)+,d0
	beq.s	.te
	cmp.l	#2,d0			; TAG_MORE: the rest is not Juan's
	beq.s	.te
	cmp.l	#$8000006B,d0		; WA_Flags
	bne.s	.ti
	move.l	(a0),d1
	and.b	#$0C,d1			; WFLG_DEPTHGADGET, WFLG_CLOSEGADGET
	move.b	d1,(a3)
	and.l	#~$0C,(a0)
	bra.s	.tn
.ti:	cmp.l	#$8000006E,d0		; WA_Title
	bne.s	.tn
	move.l	a0,a1
.tn:	addq.l	#4,a0
	bra.s	.t
.te:	btst	#3,(a3)			; had a close gadget: the title starts after ours
	beq.s	.nx
	move.l	a1,d0
	beq.s	.nx
	move.l	(a1),d0
	beq.s	.nx
	move.l	d0,a0			; the title
	move.l	a4,(a1)			; -> our copy
	move.l	a4,a1
	move.w	d5,d1
	bra.s	.s1
.s0:	move.b	#" ",(a1)+
.s1:	dbf	d1,.s0
	move.w	#BM_TBTITMAX-2,d1
	sub.w	d5,d1
.c:	move.b	(a0)+,(a1)+
	dbeq	d1,.c
	clr.b	(a1)
.nx:	addq.l	#1,a3
	lea	BM_TBTITMAX(a4),a4
	bra	.w
.x:	movem.l	(sp)+,d0-d6/a0-a4
	rts

; after Juan's OpenWindowTagList (GadToolsBox hooks): D0 = the window. Keeps every register.
bm_tbadd:
	tst.b	bm_on
	beq	.r
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	d0,a4			; a4 = the window
	lea	bm_tbwtab,a2		; which of Juan's windows (his pointer is set already)
	lea	bm_tbflg,a3
.f:	move.l	(a2),d1
	beq	.x
	addq.l	#8,a2
	move.l	d1,a0
	cmp.l	(a0),a4
	beq.s	.got
	addq.l	#1,a3
	bra.s	.f
.got:	move.b	(a3),d7			; $08 close, $04 depth
	beq	.x
	lea	bm_tbslot,a3		; a free slot: window, close gadget, depth gadget, their images
	moveq	#BM_TBSLOTS-1,d1
.s:	tst.l	(a3)
	beq.s	.sg
	lea	20(a3),a3
	dbf	d1,.s
	bra	.x
.sg:	move.l	RmnInt,a6
	tst.l	bm_tbcls
	bne.s	.cl
	sub.l	a0,a0			; MakeClass(NULL, "imageclass", NULL, 0, 0)
	lea	bm_tbimgc(pc),a1
	sub.l	a2,a2
	moveq	#0,d0
	moveq	#0,d1
	jsr	-678(a6)		; MakeClass
	move.l	d0,bm_tbcls
	beq	.x
	move.l	d0,a0
	move.l	#bm_tbdisp,8(a0)	; cl_Dispatcher.h_Entry
.cl:	move.l	a4,(a3)
	moveq	#0,d5
	move.b	55(a4),d5		; wd_BorderTop: the title bar's height
	move.l	d5,d6
	lsr.w	#2,d6
	add.w	d5,d6			; the width: 1.25 x
	btst	#3,d7
	beq.s	.dp
	moveq	#0,d4
	bsr	bm_tbmake
.dp:	btst	#2,d7
	beq.s	.x
	moveq	#1,d4
	bsr	bm_tbmake
.x:	movem.l	(sp)+,d0-d7/a0-a6
.r:	rts

; D4 = 0 close, 1 depth; D5/D6 = height, width; A3 = the slot, A4 = the window, A6 = Intuition
bm_tbmake:
	lea	bm_tbitags,a2
	move.l	d6,4(a2)		; IA_Width
	move.l	d5,12(a2)		; IA_Height
	move.l	bm_tbcls,a0
	sub.l	a1,a1
	jsr	-636(a6)		; NewObjectA
	move.l	d4,d1
	lsl.l	#2,d1
	move.l	d0,12(a3,d1.l)		; the image
	beq.s	.x
	lea	bm_tbgtags,a2
	move.l	#$80030001,(a2)		; GA_Left 0 (close) ...
	moveq	#0,d1
	tst.w	d4
	beq.s	.l
	move.l	#$80030002,(a2)		; ... GA_RelRight -(w - 1) (depth)
	moveq	#1,d1
	sub.l	d6,d1
.l:	move.l	d1,4(a2)
	move.l	d6,20(a2)		; GA_Width
	move.l	d5,28(a2)		; GA_Height
	move.l	d0,36(a2)		; GA_Image
	move.l	#$80,d1			; GTYP_CLOSE
	tst.w	d4
	beq.s	.t
	moveq	#$40,d1			; GTYP_WDEPTH
.t:	move.l	d1,60(a2)		; GA_SysGType
	sub.l	a0,a0
	lea	bm_tbbutc(pc),a1
	jsr	-636(a6)		; NewObjectA
	move.l	d4,d1
	lsl.l	#2,d1
	move.l	d0,4(a3,d1.l)		; the gadget
	bne.s	.add
	move.l	12(a3,d1.l),a0		; none: its image goes too
	clr.l	12(a3,d1.l)
	jmp	-642(a6)		; DisposeObject
.add:	move.l	a4,a0
	move.l	d0,a1
	moveq	#0,d0			; in front of the drag bar
	moveq	#1,d1
	sub.l	a2,a2
	jsr	-438(a6)		; AddGList
	move.l	d4,d1
	lsl.l	#2,d1
	move.l	4(a3,d1.l),a0
	move.l	a4,a1
	sub.l	a2,a2
	moveq	#1,d0
	jsr	-432(a6)		; RefreshGList
.x:	rts

; before Juan's CloseWindow (GadToolsBox hooks): A0 = the window. Keeps every register.
bm_tbrem:
	movem.l	d0-d3/a0-a3/a6,-(sp)
	move.l	a0,d2
	beq.s	.x
	lea	bm_tbslot,a3
	moveq	#BM_TBSLOTS-1,d1
.s:	cmp.l	(a3),d2
	beq.s	.got
	lea	20(a3),a3
	dbf	d1,.s
	bra.s	.x
.got:	move.l	RmnInt,a6
	clr.l	(a3)+
	moveq	#2-1,d3			; (D3: the calls may change D1)
.g:	move.l	(a3),d0			; the gadget out of the window, then freed
	beq.s	.i
	clr.l	(a3)
	move.l	d0,-(sp)
	move.l	d2,a0
	move.l	d0,a1
	jsr	-228(a6)		; RemoveGadget
	move.l	(sp)+,a0
	jsr	-642(a6)		; DisposeObject
.i:	move.l	8(a3),d0		; its image
	beq.s	.n
	clr.l	8(a3)
	move.l	d0,a0
	jsr	-642(a6)
.n:	addq.l	#4,a3
	dbf	d3,.g
.x:	movem.l	(sp)+,d0-d3/a0-a3/a6
	rts

; at bm_exit, every window closed: the image class
bm_tbfree:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	bm_tbcls,d0
	beq.s	.x
	move.l	d0,a0
	move.l	RmnInt,a6
	jsr	-714(a6)		; FreeClass
	tst.l	d0
	beq.s	.x
	clr.l	bm_tbcls
.x:	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; the image class's dispatcher (a hook): A0 = the class, A2 = the object, A1 = the message.
; IM_DRAW / IM_DRAWFRAME drawn here, anything else to imageclass.
bm_tbdisp:
	move.l	(a1),d0
	cmp.l	#$202,d0		; IM_DRAW
	beq.s	.d
	cmp.l	#$206,d0		; IM_DRAWFRAME
	beq.s	.d
	move.l	24(a0),a0		; cl_Super
	move.l	8(a0),-(sp)		; its h_Entry, A0-A2 as they were for it
	rts
.d:	bsr.s	bm_tbdraw
	moveq	#0,d0
	rts

; IM_DRAW: A1 = impDraw (RastPort +4, offset +8/+10, state +12, DrawInfo +16), A2 = the Image
TB_X0	=-2
TB_Y0	=-4
TB_X1	=-6
TB_Y1	=-8
TB_W	=-10
TB_H	=-12
TB_LX	=-14
TB_LY	=-16
TB_BG	=-18
TB_HI	=-20			; the raised bevel's top/left pen (pressed: bottom/right)
TB_LO	=-22
TB_INK	=-24
TB_PAP	=-26			; inside the glyph's front part
TB_SEL	=-28
TB_CX	=-30
TB_CY	=-32
bm_tbdraw:
	movem.l	d0-d7/a0-a6,-(sp)
	link	a5,#-32
	move.l	16(a1),d0		; DrawInfo
	beq	.x
	move.l	d0,a0
	move.l	4(a0),a4		; dri_Pens
	move.l	4(a1),a3		; the RastPort
	move.l	12(a1),d7		; the state
	move.w	8(a1),d0
	add.w	(a2),d0
	move.w	d0,TB_X0(a5)
	move.w	10(a1),d1
	add.w	2(a2),d1
	move.w	d1,TB_Y0(a5)
	move.w	4(a2),d2
	move.w	d2,TB_W(a5)
	move.w	6(a2),d3
	move.w	d3,TB_H(a5)
	add.w	d2,d0
	subq.w	#1,d0
	move.w	d0,TB_X1(a5)
	add.w	d3,d1
	subq.w	#1,d1
	move.w	d1,TB_Y1(a5)
	move.w	d3,d0			; bevel lines: (h + 6) / 16 across, (h + 1) / 20 down, at least 1
	addq.w	#6,d0
	lsr.w	#4,d0
	bne.s	.lx
	moveq	#1,d0
.lx:	move.w	d0,TB_LX(a5)
	moveq	#0,d0
	move.w	d3,d0
	addq.w	#1,d0
	divu	#20,d0
	tst.w	d0
	bne.s	.ly
	moveq	#1,d0
.ly:	move.w	d0,TB_LY(a5)
	clr.w	TB_SEL(a5)
	cmp.l	#1,d7			; IDS_SELECTED
	beq.s	.sel
	cmp.l	#6,d7			; IDS_INACTIVESELECTED
	bne.s	.ns
.sel:	move.w	#1,TB_SEL(a5)
.ns:	move.w	10(a4),d0		; FILLPEN while active
	cmp.l	#5,d7			; IDS_INACTIVENORMAL
	beq.s	.ia
	cmp.l	#6,d7
	bne.s	.ac
.ia:	move.w	14(a4),d0		; BACKGROUNDPEN
.ac:	move.w	d0,TB_BG(a5)
	move.w	6(a4),d1		; SHINEPEN
	move.w	8(a4),d2		; SHADOWPEN
	move.w	d1,TB_HI(a5)
	move.w	d2,TB_LO(a5)
	move.w	d2,TB_INK(a5)
	move.w	d1,TB_PAP(a5)
	tst.w	TB_SEL(a5)
	beq.s	.pn
	move.w	d2,TB_HI(a5)		; pressed: sunk
	move.w	d1,TB_LO(a5)
	move.w	d1,TB_INK(a5)
	move.w	d0,TB_PAP(a5)
.pn:	move.w	TB_BG(a5),d0		; the face
	move.w	TB_X0(a5),d1
	move.w	TB_Y0(a5),d2
	move.w	TB_X1(a5),d3
	move.w	TB_Y1(a5),d4
	bsr	bm_tbrect
	move.w	TB_HI(a5),d0		; top
	move.w	TB_Y0(a5),d4
	add.w	TB_LY(a5),d4
	subq.w	#1,d4
	bsr	bm_tbrect
	move.w	TB_X0(a5),d3		; left
	add.w	TB_LX(a5),d3
	subq.w	#1,d3
	move.w	TB_Y1(a5),d4
	bsr	bm_tbrect
	move.w	TB_LO(a5),d0		; bottom
	move.w	TB_Y1(a5),d2
	sub.w	TB_LY(a5),d2
	addq.w	#1,d2
	move.w	TB_X1(a5),d3
	bsr	bm_tbrect
	move.w	TB_X1(a5),d1		; right
	sub.w	TB_LX(a5),d1
	addq.w	#1,d1
	move.w	TB_Y0(a5),d2
	bsr	bm_tbrect
	move.w	TB_W(a5),d0
	lsr.w	#1,d0
	add.w	TB_X0(a5),d0
	move.w	d0,TB_CX(a5)
	move.w	TB_H(a5),d0
	lsr.w	#1,d0
	add.w	TB_Y0(a5),d0
	move.w	d0,TB_CY(a5)
	moveq	#0,d6			; close or depth: the close gadget's image is a slot's first
	lea	bm_tbslot,a0
	moveq	#BM_TBSLOTS-1,d1
.wh:	cmp.l	12(a0),a2
	beq.s	.close
	lea	20(a0),a0
	dbf	d1,.wh
; depth: a window behind (outline) and one in front (filled), each w*2/5 x h*2/5, offset w/8, h/8
	move.w	TB_W(a5),d6
	add.w	d6,d6
	ext.l	d6
	divu	#5,d6			; d6 = bw
	move.w	TB_H(a5),d7
	add.w	d7,d7
	ext.l	d7
	divu	#5,d7			; d7 = bh
	move.w	TB_CX(a5),d1		; ax = cx - bw/2 - ox/2 - lx
	move.w	d6,d0
	lsr.w	#1,d0
	sub.w	d0,d1
	move.w	TB_W(a5),d0
	lsr.w	#4,d0			; ox / 2 = w / 16
	sub.w	d0,d1
	sub.w	TB_LX(a5),d1
	move.w	TB_CY(a5),d2		; ay = cy - bh/2 - oy/2 - ly
	move.w	d7,d0
	lsr.w	#1,d0
	sub.w	d0,d2
	move.w	TB_H(a5),d0
	lsr.w	#4,d0
	sub.w	d0,d2
	sub.w	TB_LY(a5),d2
	move.w	TB_BG(a5),d5		; the back one: inside the face colour
	bsr.s	bm_tbbox
	move.w	TB_W(a5),d0		; ax += ox + lx, ay += oy + ly
	lsr.w	#3,d0
	add.w	TB_LX(a5),d0
	add.w	d0,d1
	move.w	TB_H(a5),d0
	lsr.w	#3,d0
	add.w	TB_LY(a5),d0
	add.w	d0,d2
	move.w	TB_PAP(a5),d5
	bsr.s	bm_tbbox
	bra.s	.x
; close: a square 2s across (s = h * 3/10), dark frame, light inside
.close:	move.w	TB_H(a5),d6
	mulu	#3,d6
	divu	#10,d6
	move.w	TB_CX(a5),d1
	sub.w	d6,d1
	move.w	TB_CY(a5),d2
	sub.w	d6,d2
	add.w	d6,d6			; bw = bh = 2s
	move.w	d6,d7
	move.w	TB_PAP(a5),d5
	bsr.s	bm_tbbox
.x:	unlk	a5
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; a framed box: D1/D2 = left, top, D6/D7 = width, height, D5 = the inside's pen (frame TB_INK,
; lines TB_LX / TB_LY), A5 = bm_tbdraw's frame. Keeps D1/D2/D5-D7.
bm_tbbox:
	movem.l	d1-d2,-(sp)
	move.w	TB_INK(a5),d0
	move.w	d1,d3
	add.w	d6,d3
	subq.w	#1,d3
	move.w	d2,d4
	add.w	d7,d4
	subq.w	#1,d4
	bsr.s	bm_tbrect
	move.w	d5,d0
	add.w	TB_LX(a5),d1
	add.w	TB_LY(a5),d2
	sub.w	TB_LX(a5),d3
	sub.w	TB_LY(a5),d4
	bsr.s	bm_tbrect
	movem.l	(sp)+,d1-d2
	rts

; RectFill in pen D0.w from (D1.w, D2.w) to (D3.w, D4.w), A3 = the RastPort; nothing when empty.
; Keeps every register.
bm_tbrect:
	cmp.w	d1,d3
	blt.s	.r
	cmp.w	d2,d4
	blt.s	.r
	movem.l	d0-d4/a0-a1/a6,-(sp)
	move.l	RmnGfx,a6
	move.l	a3,a1
	and.l	#$FFFF,d0
	jsr	-342(a6)		; SetAPen
	move.w	1*4+2(sp),d0		; x0 (the low words of the saved D1-D4)
	move.w	2*4+2(sp),d1		; y0
	move.w	3*4+2(sp),d2		; x1
	move.w	4*4+2(sp),d3		; y1
	ext.l	d0
	ext.l	d1
	ext.l	d2
	ext.l	d3
	move.l	a3,a1
	jsr	-306(a6)		; RectFill
	movem.l	(sp)+,d0-d4/a0-a1/a6
.r:	rts

bm_tbimgc:	dc.b	"imageclass",0
bm_tbbutc:	dc.b	"buttongclass",0
	even

	IFD	AMG_TBTEST
	IFND	AMG_BIGTEST
	FAIL	"AMG_TBTEST needs AMG_BIGTEST (the input helpers)"
	ENDC
; test (AutoTest.asm AutoGrab, at the help page's grab 2): the title bar gadgets used with real
; mouse events: the help window's depth gadget (grab 5: the main window in front), the main
; window's (grab 6: the help page in front again), then every message both windows got as
; "@T M|H <class> <code>" (a depth gadget sends none), then the help window's close gadget and
; its messages again (expected: one IDCMP_CLOSEWINDOW, $200, to the help window).
	SECTION	AmgTbTest,CODE
bm_tbtest:
	movem.l	d0-d7/a0-a6,-(sp)
	jsr	bm_inopen
	beq	.x
	move.l	HelpPageWnd,a0
	moveq	#1,d2
	bsr	bm_tbclick
	moveq	#5,d0
	jsr	AutoGrab
	move.l	MainMenuWnd,a0
	moveq	#1,d2
	bsr	bm_tbclick
	moveq	#6,d0
	jsr	AutoGrab
	bsr	bm_tbmsgs
	move.l	HelpPageWnd,a0
	moveq	#0,d2
	bsr	bm_tbclick
	bsr	bm_tbmsgs
	jsr	bm_inclose
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
; A0 = a window, D2 = 0 its close gadget, 1 its depth gadget: a click in its middle
bm_tbclick:
	moveq	#0,d3
	move.b	55(a0),d3		; BorderTop
	move.w	d3,d4
	lsr.w	#2,d4
	add.w	d3,d4			; the gadget's width
	lsr.w	#1,d4
	move.w	4(a0),d0
	add.w	d4,d0			; close: x + w/2
	tst.w	d2
	beq.s	.c
	move.w	4(a0),d0		; depth: x + width - w/2
	add.w	8(a0),d0
	sub.w	d4,d0
.c:	move.w	6(a0),d1
	lsr.w	#1,d3
	add.w	d3,d1
	jsr	bm_inmove
	jsr	bm_indown
	jsr	bm_inup
	moveq	#25,d1
	jmp	bm_delay
; every message waiting at the main and help windows, on the serial port
bm_tbmsgs:
	moveq	#"M",d2
	move.l	MainMenuWnd,a0
	bsr.s	.one
	moveq	#"H",d2
	move.l	HelpPageWnd,a0
.one:	move.l	a0,d0
	beq.s	.r
	move.l	$56(a0),a3		; UserPort
.m:	move.l	a3,a0
	move.l	_GadToolsBase,a6
	jsr	-$48(a6)		; GT_GetIMsg
	tst.l	d0
	beq.s	.r
	move.l	d0,a1
	move.l	$14(a1),d4		; class
	move.w	$18(a1),d5		; code
	jsr	-$4E(a6)		; GT_ReplyIMsg
	lea	bm_tbtxt+3,a0
	move.b	d2,(a0)+
	addq.l	#1,a0
	move.l	d4,d0
	moveq	#8-1,d1
	bsr.s	.hex
	addq.l	#1,a0
	moveq	#0,d0
	move.w	d5,d0
	swap	d0
	moveq	#4-1,d1
	bsr.s	.hex
	lea	bm_tbtxt,a0
	jsr	AutoPuts
	bra.s	.m
.r:	rts
.hex:	rol.l	#4,d0
	move.b	d0,d3
	and.w	#15,d3
	move.b	.dg(pc,d3.w),(a0)+
	dbf	d1,.hex
	rts
.dg:	dc.b	"0123456789ABCDEF"
	SECTION	AmgTbTestD,DATA
bm_tbtxt:	dc.b	"@T X 00000000 0000",10,0
	even
	ENDC

	SECTION	AmgTbData,DATA
	cnop	0,4
bm_tbwtab:	dc.l	MainMenuWnd,MainMenuWindowTags	; Juan's windows: his pointer, his tag list
	dc.l	HelpPageWnd,HelpPageWindowTags
	dc.l	MC68020Wnd,MC68020WindowTags
	dc.l	AskSaveBattWnd,AskSaveBattWindowTags
	dc.l	QuitWnd,QuitWindowTags
	dc.l	CheatWnd,CheatWindowTags
	dc.l	ImpErrorWnd,ImpErrorWindowTags
	dc.l	AboutWnd,AboutWindowTags
	dc.l	PrefsWnd,PrefsWindowTags
	dc.l	ClearWnd,ClearWindowTags
	dc.l	0
bm_tbitags:	dc.l	$80020003,0		; IA_Width
	dc.l	$80020004,0		; IA_Height
	dc.l	0
bm_tbgtags:	dc.l	$80030001,0		; GA_Left (close) or GA_RelRight (depth)
	dc.l	$80030003,0		; GA_Top
	dc.l	$80030005,0		; GA_Width
	dc.l	$80030007,0		; GA_Height
	dc.l	$8003000A,0		; GA_Image
	dc.l	$8003001A,1		; GA_TopBorder
	dc.l	$80030016,1		; GA_RelVerify
	dc.l	$8003001E,0		; GA_SysGType
	dc.l	0
bm_tbcls:	dc.l	0		; the image class (MakeClass, private)
bm_tbslot:	dcb.l	BM_TBSLOTS*5,0	; window, close gadget, depth gadget, close image, depth image
bm_tbflg:	dcb.b	BM_TBWINS,0	; per window: the WA_Flags close/depth bits it had
	even

	SECTION	AmgTbBss,BSS
bm_tbtit:	ds.b	BM_TBWINS*BM_TBTITMAX	; the titles with their spaces
	ENDC

	SECTION	AmgBigData,DATA
bm_on:		dc.b	0		; the menu is big
bm_classic:	dc.b	0		; "Menu = Classic"
	IFD	AMG_WIDEMENU
bm_43:		dc.b	0		; "Menu = 4:3": the centred 4:3 area (default: the full width)
	ENDC
bm_scan:	dc.b	0		; "Scanlines = On"
bm_style:	dc.b	1		; the Scanline style: 0-2 Hard 25/50/75%, 3-5 Blended light/-/strong
bm_lay:		dc.b	0		; the taller main window and the Scanlines selector are on
	even
	IFD	AMG_CFGBIG
bm_cfgerr:	dc.l	0		; a failed config write: its message (bm_cfgmsg)
	ENDC
bm_fy:		dc.w	8		; the menu font's height
bm_mmcnt:	dc.w	MainMenu_CNT	; the main window's gadgets GadToolsBox makes
	cnop	0,4
bm_mode:	dc.l	0,0,0,0		; ModeID, width, height, depth
bm_want:	dc.l	0		; the height asked: 1080, then 720
bm_winptr:	dc.l	0
	include	"rtgmenu_data.s"
	cnop	0,4
bm_pix36:	incbin	"data/rmfont_18x36.bin"	; rtg-framework tools/menufont.py (z00p)
	cnop	0,4
bm_pix24:	incbin	"data/rmfont_12x24.bin"
	cnop	0,4
bm_mk36:	incbin	"data/rmmark_18x36.bin"	; the menu's tick and Amiga key (menufont.py)
	cnop	0,4
bm_mk24:	incbin	"data/rmmark_12x24.bin"
bm_mtags:	dc.l	$80080031,0		; GTMN_TextAttr (Juan's)
	dc.l	$80080041,RmnChkImg	; GTMN_Checkmark
	dc.l	$80080042,RmnKeyImg	; GTMN_AmigaKey
	dc.l	0
bm_wtags:	dc.l	$80000093,0		; WA_NewLookMenus (Juan's)
	dc.l	$8000006D,RmnChkImg	; WA_Checkmark
	dc.l	$80000094,RmnKeyImg	; WA_AmigaKey
	dc.l	0
bm_scantags:	dc.l	$8008000E,bm_scanlab	; GTCY_Labels
	dc.l	$8008000F,0		; GTCY_Active (bm_layout, bm_gscan)
	dc.l	0
bm_scanlab:	dc.l	bm_toff,bm_ton,0
bm_stytags:	dc.l	$8008000E,bm_stylab	; GTCY_Labels (the cycle gadget without chooser.gadget)
	dc.l	$8008000F,1		; GTCY_Active (bm_layout, bm_gsty)
	dc.l	0
bm_stylab:	dc.l	bm_s25,bm_s50,bm_s75,bm_sbl,bm_sbn,bm_sbs,0
bm_chtags:	dc.l	$80030001,0		; GA_Left (bm_chpre)
	dc.l	$80030003,0		; GA_Top
	dc.l	$80030005,0		; GA_Width
	dc.l	$80030007,0		; GA_Height
	dc.l	$80030010,0		; GA_ID
	dc.l	$85001004,0		; CHOOSER_Labels
	dc.l	$85001005,0		; CHOOSER_Selected
	dc.l	$80030016,1		; GA_RelVerify
	dc.l	$80030028,topaz8	; GA_TextAttr (the menu's font)
	dc.l	$85001001,1		; CHOOSER_PopUp
	dc.l	$8500100D,1		; CHOOSER_Justification: centred, as the cycle gadgets
	dc.l	0
bm_cnatags:	dc.l	$85001501,0,0		; CNA_Text
bm_chbase:	dc.l	0		; chooser.gadget (closed by bm_libs)
bm_chobj:	dc.l	0		; the chooser while the main window is made
bm_chsel:	dc.l	0
bm_chlist:	dc.l	0,0,0		; its nodes (a List header)
	IFD	AMG_BIGTEST
bm_inport:	dc.l	0
bm_inreq:	dc.l	0
bm_inpix:	dc.l	0,0		; IEPointerPixel: screen, x, y
bm_inevt:	ds.b	22		; an InputEvent
bm_attxt:	dc.b	"@S 0 0",10,0
	IFD	AMG_MENUTEST
bm_mttxt:	dc.b	"@V 000000000000000000000000000000000000000000000000",10,0
	IFD	AMG_TICKTEST
bm_tktxt:	dc.b	"@T "
	ds.b	40
	ENDC
	IFD	AMG_CFGTEST
bm_cttxt:	dc.b	"@C 0 0 0 00000000 ?",10,0
	ENDC
	ENDC
	ENDC
bm_scantext:	dc.b	"Scanlines",0	; the selectors' labels
bm_stytext:	dc.b	"Style",0
	IFD	AMG_BIGLAYOUT
	IFD	AMG_COLONS		; 2.1: every Screen Options label with a colon, as Insert:,
bm_lscr:	dc.b	"Screen:     ",0	; ROM:, RAM: and System: (one column, 12 characters)
bm_lgfx:	dc.b	"GFX Refresh:",0
bm_lscan:	dc.b	"Scanlines:  ",0
bm_lsty:	dc.b	"Style:      ",0
	ELSE
bm_lscr:	dc.b	"Screen:    ",0	; in one column: GFX Refresh's 11 characters
bm_lscan:	dc.b	"Scanlines  ",0
bm_lsty:	dc.b	"Style      ",0
	ENDC
	ENDC
	IFD	AMG_MODEROW
bm_lsys:	dc.b	"System: ",0	; (one space: it starts under ROM:)
	ENDC
	IFD	AMG_LAYTEST
bm_lttxt:	dc.b	"@L "
	ds.b	140
	ENDC
bm_toff:	dc.b	"Off",0
bm_ton:		dc.b	"On",0
bm_s25:		dc.b	"Hard 25%",0	; Arnold's settings (bar Off), his order
bm_s50:		dc.b	"Hard 50%",0
bm_s75:		dc.b	"Hard 75%",0
bm_sbl:		dc.b	"Blended light",0
bm_sbn:		dc.b	"Blended",0
bm_sbs:		dc.b	"Blended strong",0
	cnop	0,4
bm_hrtab:				; Juan's picture, its redraw at 1080, at 720
	dc.l	GGLogo,bm_hlogo1,bm_hlogo7
	dc.l	GBTeclado,bm_hkey1,bm_hkey7
	dc.l	GBJoyStick,bm_hstick1,bm_hstick7
	dc.l	GBJoypad,bm_hpad1,bm_hpad7
	dc.l	GBCD32,bm_hcd1,bm_hcd7
	dc.l	0
	cnop	0,4			; tools/bigmenu_art.py; rtg-framework tools/agbart (z00p)
bm_hlogo1:	incbin	"data/hires_amglogo_1080.bin"
bm_hkey1:	incbin	"data/hires_teclado_1080.bin"
bm_hstick1:	incbin	"data/hires_joystick_1080.bin"
bm_hpad1:	incbin	"data/hires_joypad_1080.bin"
bm_hcd1:	incbin	"data/hires_cd32_1080.bin"
bm_hlogo7:	incbin	"data/hires_amglogo_720.bin"
bm_hkey7:	incbin	"data/hires_teclado_720.bin"
bm_hstick7:	incbin	"data/hires_joystick_720.bin"
bm_hpad7:	incbin	"data/hires_joypad_720.bin"
bm_hcd7:	incbin	"data/hires_cd32_720.bin"
	even

	SECTION	AmgBigBss,BSS
	IFD	AMG_BIGDBG
bm_dbg:		ds.l	BM_DBGN
bm_dbgt:	ds.b	BM_DBGN*9
	ENDC
	IFD	AMG_CFGBIG
BM_BUFSZ	=16384			; the config, up to 16383 bytes (2.1's own is 2449)
	ELSE
BM_BUFSZ	=2048			; (2.0: a config of 2048 bytes or more never written)
	ENDC
bm_buf:		ds.b	BM_BUFSZ+2
bm_out:		ds.b	BM_BUFSZ*2+64
	SECTION	AmgBigChip,BSS_C
BMK_BUFSZ	=1024			; the tick and Amiga key, 2 planes each (720 bytes at 1080)
bm_mkbuf:	ds.b	BMK_BUFSZ
