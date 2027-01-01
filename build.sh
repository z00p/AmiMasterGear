#!/bin/sh
# Assemble AmiMasterGear with vasm (Devpac mode). Output: build/AmiMasterGear
#   sh build.sh                          Juan's v0.8, no behaviour changes
#   sh build.sh rel                      the 1.3 program: build/rel/AmiMasterGear
#   sh build.sh rel12                    the 1.2 release program, byte for byte: build/rel12/AmiMasterGear
#   sh build.sh rel11                    the 1.1 release program, byte for byte: build/rel11/AmiMasterGear
#   sh build.sh rel20                    the 2.0 programs: build/rel20/AGA (1.3 + AMG_V20) and build/rel20/RTG
#                                        (1.3 + the RTG switches + AMG_V20, release titles)
#   sh build.sh rel21                    the 2.1 programs: build/rel21/AGA (2.0's + AGA21, 2.1 texts) and
#                                        build/rel21/RTG (the rtg list without build info, release titles)
#   sh build.sh rel22                    the 2.2 programs: build/rel22/AGA (the aga22 list) and build/rel22/RTG
#                                        (the rtg list), both without build info, 2.2 texts (AMG_V22)
#   sh build.sh rel331                   the 3.3.1 programs: build/rel331/AGA and RTG (rel33's; the RTG one + the OS's
#                                        interrupts served in play, AMG_RTGTHAW; 3.3.1 texts: AMG_V331)
#   sh build.sh rel33                    the 3.3 programs: build/rel33/AGA and RTG (rel32's + ports read and
#                                        written at the console's cycle, a bank switch's own cycles, and on AGA
#                                        the 60 Hz picture in the middle; 3.3 texts: AMG_V33)
#   sh build.sh rel32                    the 3.2 programs: build/rel32/AGA and RTG (rel31's + the Z80's own cycles,
#                                        AMG_ZTIME; 3.2 texts: AMG_V32)
#   sh build.sh rel31                    the 3.1 programs: build/rel31/AGA and RTG (rel30's + the 3.1 speed switches
#                                        and Load State's checks; 3.1 texts: AMG_V31)
#   sh build.sh rel30                    the 3.0 programs: build/rel30/AGA and RTG (rel25's + the ColecoVision
#                                        switches of the coleco target; 3.0 texts: AMG_V30)
#   sh build.sh rel25                    the 2.5 programs: build/rel25/AGA and RTG (rel24's + the whole-width
#                                        big menu AMG_WIDEMENU, AMG_WIDELABEL; 2.5 texts: AMG_V25)
#   sh build.sh rel24                    the 2.4 programs: build/rel24/AGA and RTG (snd's, AMG_TMSFULL in,
#                                        no build info, 2.4 texts: AMG_V24); no RTG AHI program
#   sh build.sh rel231                   the 2.3.1 programs: as rel23, 2.3.1 texts, AMG_AHINOPAULA in RTG AHI
#   sh build.sh rel23                    the 2.3 programs: build/rel23/AGA, RTG and RTGAHI (the RTG AHI program),
#                                        no build info, 2.3 texts (AMG_V23); see rel23 below
#   sh build.sh aga21                    the AGA program with the 2.1 fixes that apply to it (2.0 + AGA21):
#                                        build/aga21/AmiMasterGear (its titles still say 2.0)
#   sh build.sh aga22                    the AGA 2.2 test program: 2.1's AGA + REL22, the build in the titles
#                                        (as rtg's): build/aga22/AmiMasterGear
#   sh build.sh rtg                      the RTG test program (1.3 + AMG_RTG, src/AmgRtg.asm; half-1080 game mode, the menu on RTG, AmiMasterGear.config screen options, the build in the titles): build/rtg/AmiMasterGear
#                                        with the big 1080p menu (AMG_BIGMENU, src/AmgMenu.asm)
#   sh build.sh snd                      the Sound menu test programs: build/snd/AGA and RTG (AHI a choice
#                                        in both, AMG_SOUNDMENU; see snd below)
#   sh build.sh coleco                   the 3.0 ColecoVision test programs: snd + AMG_COLECO + AMG_TMSG1,
#                                        build/coleco/AGA and RTG (see coleco below)
#   sh build.sh rtgahi                   the RTG AHI program (2.3): rtg + AMG_AHI + AMG_AHICHIP (AHISTAGE=1: stage 1), build/rtgahi/AmiMasterGear
#   VASMDEFS="-DSWITCH=1" sh build.sh    extra assembler switches (with rel too)
#   VASM=path/to/vasmm68k_mot sh build.sh  another assembler (tested: vasm 2.0f)
#   HP22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Header Pick test program again (no frame timing; the
#                                        saved build/buildinfo.i of that build: no new build number)
#   FT22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program again (110/111: no PALTEMP)
#   PT22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program with PALTEMP again (112/113:
#                                        no VLCYCLE)
#   VL22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program with VLCYCLE again (114/115:
#                                        no SPREAD)
#   SF22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program with SPREAD again (116/117:
#                                        no RDAHEAD)
#   AL22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program with RDAHEAD again (118/119:
#                                        no AGALINE)
#   BT22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program with AGALINE again (120/121:
#                                        no AGAR6, RTGHSL)
#   BA22=1 BUILDINFO=file sh build.sh rtg  a 2.2 Frame Timing test program with AGAR6 + RTGHSL again (122/123:
#                                        no RTGR6)
#   SC22=1 BUILDINFO=file sh build.sh rtg  ... with RTGR6 again (RTG 124 / AGA 123: no AGABLANK)
#   FZ22=1 BUILDINFO=file sh build.sh rtg  ... with AGABLANK again (RTG 124 / AGA 128: no FZNFLAGS)
#   LC22=1 BUILDINFO=file sh build.sh rtg  ... with FZNFLAGS again (no AGALCOL)
#   FA22=1 BUILDINFO=file sh build.sh rtg  ... with AGALCOL again (no FZNADDR)
#   BB22=1 BUILDINFO=file sh build.sh rtg  ... with FZNADDR again (RTG 129 / AGA 130: no GGBORDER,
#                                        BBOFF, STATES)
#   SV22=1 BUILDINFO=file sh build.sh rtg  ... with GGBORDER and BBOFF again (no STATES)
#   BD22=1 BUILDINFO=file sh build.sh rtg  ... with STATES again (RTG 131 / AGA 132: no RTGBORDER,
#                                        AGABDLINE, BBONCE, STFIRST, BATDRW)
#   NV22=1 BUILDINFO=file sh build.sh rtg  ... with all five again (RTG 133 / AGA 134: no NOISEVISIT)
# Without VASM: tools/vasmm68k_mot.exe, else vasmm68k_mot on the PATH.
cd "$(dirname "$0")" && mkdir -p build || exit 1
root=$(pwd)
if [ -z "$VASM" ]; then
  VASM=vasmm68k_mot
  [ -f "$root/tools/vasmm68k_mot.exe" ] && VASM=$root/tools/vasmm68k_mot.exe
fi
# The 1.1 release: every change from v0.8, each behind its own AMG_ switch (src/Amg10.asm)
REL="ANYSIZE BITMAP CODIES FROZERR IXMAP PALFULL SRAM2 TITLES DRAWERS PADS NTSC VDPCODE2 RASTERPAL
TMSMODES PORTMIRROR RAMMIRROR VDPSTATUS PORTLABELS PAUSEEDGE PADMAP PSG"
# 1.2 adds these (also in src/Amg10.asm)
REL12="M224 DELPAUSE PADDEF HELP V12 SPRPRI BGPRI P2PAD NOISELVL OLDPREFS"
# 1.3 adds these (src/Amg10.asm; NAMECAP's hook in src/AmiMasterGear_Menu.asm)
REL13="NOISESTOP NAMECAP V13"
# the RTG program's switches (src/AmgRtg.asm, src/AmgMenu.asm)
RTG="RTG RTGHALF RTGMENU BIGMENU RTGCFG RTGDBUF RTGSCAN DBUFDEF"
# 2.1 adds these to the RTG test program (rtg only; rel20 / rtgrel stay the 2.0 programs)
RTG21="BIGGADS RTGMODE RTGTMS NOSPRROW BIGCOMPACT DISPMENU TICKFIX BIGLAYOUT MODEROW CFGBIG SYSROW COLONS V21"
# 2.1's fixes in Juan's code that the AGA program shares (sh build.sh aga21; not in rel20)
AGA21="TICKFIX SYSROW"
# 2.2 adds these to both programs: HDRPICK and PALLIST (src/AmgHdr.asm, hooks in Juan's Insert / prefs /
# Cartridges menu); VBLONCE and FRAME, the frame timing (src/AmgFrame.asm, hooks in Juan's line loop,
# V counter, VDP registers 0/1, EI, V.Lines gadget and prefs):
# sh build.sh rtg and aga22 (rel21 stays the 2.1 programs). HP22=1 leaves the frame timing out: the
# 2.2 Header Pick test programs, byte for byte with BUILDINFO=<their saved build/buildinfo.i>.
# PALTEMP (src/AmgHdr.asm, hooks in Juan's SavePrefs and the Screen gadget): the 50 Hz list's PAL
# is temporary, Save Prefs keeps the user's own Screen. FT22=1 leaves it out: the 2.2 Frame Timing
# test programs (110/111) again
# VLCYCLE (src/AmgFrame.asm, the GadToolsBox gadget, hooks in Juan's ActuPrefs and the big menu's
# layout check): V.Lines is a cycle gadget, Auto / 289. PT22=1 (and FT22=1, HP22=1) leave it out:
# the Frame Timing test programs with PALTEMP (112/113) again
# SPREAD (src/AmgStack.asm, hooks in Juan's stack handlers, LD SP, Continue / Power ON, the interrupt
# entry and the mapper writes): the Z80 stack through the read pages, pushes into ROM lost (BTTF
# III's horse). VL22=1 (and PT22=1, FT22=1, HP22=1) leave it out: the V.Lines cycle test programs
# (114/115) again
# RDAHEAD (src/AmgRdAhead.asm, the port tables and $BE's handler switches in Juan's OUTBF, Power
# ON and Frozen): the VDP's read-ahead buffer (Wolfchild GG's title). SF22=1 (and VL22=1, PT22=1,
# FT22=1, HP22=1) leave it out: the stack fix test programs (116/117) again
# AGALINE (src/AmgAgaLine.asm, hooks in Juan's EscribeSpr, VDPRuts entry 5, EsContinue and Amg10's
# AmgM224Set; the AGA program only, the RTG program does not change): the AGA picture drawn after
# the visible lines (Game Gear 168, Master System 192) and the sprites per register 5 segment
# (Gunstar Heroes). AL22=1 (and SF22=1, VL22=1, PT22=1, FT22=1, HP22=1) leave it out: the read-ahead
# test programs (118/119) again
# AGAR6 (src/AmgAgaLine.asm, VDPRuts entry 6 in Juan's Main; the AGA program only): register 6
# (sprite patterns) per segment too, from the line the console's pattern fetch takes it (BTTF III's
# title). RTGHSL (src/AmgRtgHsl.asm, the VDP8 / VDPx set-up in Juan's Main, two sites in
# AmgRtg.asm; the RTG program only): a line's horizontal scroll as at its start (BTTF III's horse).
# BT22=1 (and AL22=1, SF22=1, VL22=1, PT22=1, FT22=1, HP22=1) leave both out: the AGA line test
# programs (120/121) again
# RTGR6 (needs RTGHSL; src/AmgRtgHsl.asm, VDPRuts entry 6 in Juan's Main, one site in AmgRtg.asm;
# the RTG program only): the sprite pass's pattern base as the console fetches it (BTTF III's
# title arrow, last two rows). BA22=1 (and BT22=1 and the rest) leave it out: 122/123 again
# AGABLANK (needs AGALINE; src/AmgAgaBlank.asm, PonePaletaMS's LEA VPAL and VDPRuts entry 1 in
# Juan's Main; the AGA program only): the picture's lines with the display off are the backdrop
# colour, per line through the raster palette log (Sushi Nights GG's title). SC22=1 (and BA22=1
# and the rest) leave it out: RTG 124 / AGA 123 again
# FZNFLAGS (the owner, 7 Dec 2026: in 2.2; Juan's Menu, Load Frozen's DAA loop, same size, both
# programs): Load Frozen puts each saved DAA byte back in its own entry of the flag tables (v0.8
# writes the 256 bytes in a row over entries 0-64 of the four tables). FZ22=1 (and SC22=1 and the
# rest) leave it out: RTG 124 / AGA 128 again
# AGALCOL (needs AGALINE; src/AmgAgaLcol.asm, PoneSystem's start in Juan's Main; the AGA program
# only): the Master System's masked left column and the border are the backdrop colour (BPLCON4
# bitplane XOR: the picture in colours 32-63, COLOR00 the backdrop). LC22=1 (and FZ22=1 and the
# rest) leave it out
# FZNADDR (Juan's Menu, Load Frozen's Outs chunk, same size; src/AmgFznAddr.asm, both programs):
# Load Frozen puts the VDP data pointer back at the saved address (v0.8 took it from UpdateTag's
# tag list: VRAM $0000; Gunstar Heroes' sky after Load Frozen). FA22=1 (and LC22=1 and the rest)
# leave it out
# GGBORDER (needs AGALCOL; src/AmgAgaLcol.asm's Game Gear path, same size; the AGA program only):
# the Game Gear's border black whatever Black Border (its LCD shows nothing outside the window;
# v0.8 showed the palette's entry 0 there with Black Border off). BBOFF (Juan's Menu, DirPrefs
# $09; both programs): Black Border off by default (the owner, 8 Dec 2026, accuracy: the Master
# System's border and blanked column as the console's backdrop); a prefs file keeps its own.
# BB22=1 (and FA22=1 and the rest) leave both out: RTG 129 / AGA 130 again
# STATES (Juan's Menu and GadToolsBox strings at their old sizes, Insert's default name, prefs
# $200; src/AmgStates.asm, AmgDrawers' hook; both programs): "Frozen" becomes "save state" (Load
# State / Save State, .state files, the States drawer, an existing Frozen drawer still used).
# SV22=1 (and BB22=1 and the rest) leave it out
# RTGBORDER (src/AmgBorder2.asm, AmgRtgLine's start and the end of AmgRtgCopy / AmgRtgCopyS in
# AmgRtg.asm, same size; the RTG program only): with Black Border off, the RTG screen round the
# Master System picture is the backdrop colour, per line, written only where it changed.
# AGABDLINE (needs AGALCOL; ActCopperLine's AcCoRutRGBfin in Juan's Main, same size; the AGA program
# only): the border's COLOR00 follows the backdrop inside the picture (Space Harrier's horizon).
# BBONCE (AmgFrame.asm's AmgFrmPrefsUp, same size; both): a prefs file without 2.2's marker loads
# with Black Border off once. STFIRST (AmgStates.asm, same size; both): States first, then an
# existing Frozen drawer. BATDRW (AmgDrawers' JSR in Amg10.asm; both): the Save VRAM requester's
# drawer (prefs $300) as Juan's default "Battery", else PROGDIR:. BD22=1 (and SV22=1 and the rest)
# leave all five out: RTG 131 / AGA 132 again
# NOISEVISIT (src/AmgNoiseVisit.asm, InitPSG's AUD3 write in Juan's Main, same size; both): after a
# menu visit (Continue, Power ON, Load Frozen) the Paula noise channel plays the game's own noise
# again, not v0.8's Ruido sample (9 Dec 2026). NV22=1 (and BD22=1 and the rest) leave
# it out: RTG 133 / AGA 134 again
REL22="HDRPICK PALLIST"
[ -z "$HP22" ] && REL22="$REL22 VBLONCE FRAME"
[ -z "$HP22" ] && [ -z "$FT22" ] && REL22="$REL22 PALTEMP"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && REL22="$REL22 VLCYCLE"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && REL22="$REL22 SPREAD"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && REL22="$REL22 RDAHEAD"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && REL22="$REL22 AGALINE"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && REL22="$REL22 AGAR6 RTGHSL"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && REL22="$REL22 RTGR6"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && REL22="$REL22 AGABLANK"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && REL22="$REL22 FZNFLAGS"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && [ -z "$LC22" ] && REL22="$REL22 AGALCOL"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && [ -z "$LC22" ] && [ -z "$FA22" ] && REL22="$REL22 FZNADDR"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && [ -z "$LC22" ] && [ -z "$FA22" ] && [ -z "$BB22" ] && REL22="$REL22 GGBORDER BBOFF"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && [ -z "$LC22" ] && [ -z "$FA22" ] && [ -z "$BB22" ] && [ -z "$SV22" ] && REL22="$REL22 STATES"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && [ -z "$LC22" ] && [ -z "$FA22" ] && [ -z "$BB22" ] && [ -z "$SV22" ] && [ -z "$BD22" ] && REL22="$REL22 RTGBORDER AGABDLINE BBONCE STFIRST BATDRW"
[ -z "$HP22" ] && [ -z "$FT22" ] && [ -z "$PT22" ] && [ -z "$VL22" ] && [ -z "$SF22" ] && [ -z "$AL22" ] && [ -z "$BT22" ] && [ -z "$BA22" ] && [ -z "$SC22" ] && [ -z "$FZ22" ] && [ -z "$LC22" ] && [ -z "$FA22" ] && [ -z "$BB22" ] && [ -z "$SV22" ] && [ -z "$BD22" ] && [ -z "$NV22" ] && REL22="$REL22 NOISEVISIT"
# 2.3 (both RTG programs, the rtg list): PANCOP (AmgRtgPan, src/AmgRtg.asm): the copper interrupt
# held off while ScrollVPort busy-waits for the blank, taken right after (Juan's pad and keyboard
# read landing in the wait made the pan miss 3-4 blanks every 1.38 s on the A1200; docs/ahi-log.md).
# PC23=1 leaves it out (the 2.2 programs: sh tools/ahigate.sh)
# RAMLABEL (Juan's GadToolsBox menu strings; all three 2.3 programs): Project > Save Graphics' third
# item is "RAM as Binary", what it saves (SaveRAM: the cartridge RAM and the console RAM, 32K, as
# binary); v0.8 labelled it "VRAM as IFF". RL23=1 leaves it out: the 2.3 Hitch Fix test programs
# (RTG 143, RTG AHI 144) again; PC23=1 leaves it out too
[ -z "$PC23" ] && REL23="PANCOP"
[ -z "$PC23" ] && [ -z "$RL23" ] && REL23="$REL23 RAMLABEL" && AGA23="RAMLABEL"
# 2.3: the RTG AHI program (AHI framework step 4: src/AmgAhi.asm, the module in src/ahi): the rtg
# list plus AMG_AHI, build/rtgahi/AmiMasterGear. The AGA and RTG programs do not change
# (sh tools/ahigate.sh)
if [ "$1" = rtgahi ]; then
  # AHISTAGE=1: stage 1 (the Paula program's sound through AHI); else stage 2 (the chip, AMG_AHICHIP)
  ahi="-DAMG_AHI=1"; [ "$AHISTAGE" != 1 ] && ahi="$ahi -DAMG_AHICHIP=1"
  OUT=${OUT:-build/rtgahi/AmiMasterGear} VASMDEFS="$VASMDEFS $ahi" AMG_VER=${AMG_VER:-2.3}     BUILDNAME=${BUILDNAME:-RTG AHI} sh "$0" rtg
  exit $?
fi
# rel20 builds both 2.0 programs: AGA (the 1.3 program with the 2.0 texts) and RTG (no build info)
if [ "$1" = aga22 ]; then
  for s in $AGA21 V21 $REL22 BUILDINFO; do VASMDEFS="$VASMDEFS -DAMG_$s=1"; done
  OUT=${OUT:-build/aga22/AmiMasterGear} VASMDEFS="$VASMDEFS" AGA22=1 sh "$0" rel
  exit $?
fi
if [ "$1" = aga21 ]; then
  for s in $AGA21; do VASMDEFS="$VASMDEFS -DAMG_$s=1"; done
  OUT=${OUT:-build/aga21/AmiMasterGear} VASMDEFS="$VASMDEFS -DAMG_V20=1" sh "$0" rel
  exit $?
fi
# rel21 builds both 2.1 programs: AGA (2.0's program + AGA21, 2.1 texts) and RTG (the rtg list, no
# build info, release titles)
if [ "$1" = rel21 ]; then
  agadefs="$VASMDEFS"
  for s in $AGA21; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel21/AGA VASMDEFS="$agadefs -DAMG_V21=1" sh "$0" rel || exit 1
  OUT=build/rel21/RTG sh "$0" rtgrel21
  exit $?
fi
# rel23 builds the three 2.3 programs, no build info, 2.3 texts (AMG_V23): build/rel23/AGA (the
# rel22 AGA list + RAMLABEL), build/rel23/RTG (the rel22 RTG list + PANCOP, RAMLABEL) and
# build/rel23/RTGAHI (that + AMG_AHI, AMG_AHICHIP: as rtgahi). RELVER=V22 PC23=1: the 2.2 texts and
# no 2.3 switch, so AGA and RTG are the 2.2 release programs byte for byte
if [ "$1" = rel23 ]; then
  rv=${RELVER:-V23}
  agadefs="$VASMDEFS"
  for s in $AGA21 V21 $REL22 $AGA23 $rv; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel23/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel23/RTG RELVER=$rv sh "$0" rtgrel23 || exit 1
  OUT=build/rel23/RTGAHI RELVER=$rv VASMDEFS="$VASMDEFS -DAMG_AHI=1 -DAMG_AHICHIP=1" sh "$0" rtgrel23
  exit $?
fi
# rel231 builds the three 2.3.1 programs into build/rel231: rel23 with the 2.3.1 texts (AMG_V231)
# and, in RTG AHI only, AMG_AHINOPAULA (an AHI Paula-driver mode plays on Paula direct).
# AGA and RTG are the 2.3.1 release byte for byte; RTG AHI (and rel23's) carries src/ahi, updated
# since (3643938, 5634d81), so 2.3.1's and 2.3's RTG AHI build byte for byte from v2.3.1 / v2.3
if [ "$1" = rel231 ]; then
  agadefs="$VASMDEFS"
  for s in $AGA21 V21 $REL22 $AGA23 V231; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel231/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel231/RTG RELVER=V231 sh "$0" rtgrel23 || exit 1
  OUT=build/rel231/RTGAHI RELVER=V231 VASMDEFS="$VASMDEFS -DAMG_AHI=1 -DAMG_AHICHIP=1 -DAMG_AHINOPAULA=1" sh "$0" rtgrel23
  exit $?
fi
# snd: the Sound menu (AMG_SOUNDMENU, src/AmgSndMenu.asm): the 2.3.1 AGA and RTG programs with AHI
# built in (AMG_AHI, AMG_AHICHIP, AMG_AHINOPAULA) and chosen in a Sound menu (Sound Output Paula /
# AHI, AHI Mode); no RTG AHI program. Test builds: the build in the titles ("AmiMasterGear
# <AMG_VER, 2.4> - Sound Menu AGA|RTG - test build <n>"), into build/snd/AGA and build/snd/RTG
# (SNDOUT=dir: elsewhere, e.g. AUTOTEST builds with VASMDEFS). The AGA program serves the 030 too
# (no 030 build): AHI is greyed there at run time (AttnFlags). sh build.sh rel231 is unchanged.
# AMG_TMSFULL: Graphic II's whole redraw (a register change, a new TMS mode) draws every cell
# (2.3.1 drew only the cells in written blocks). SNDFIX= (empty) builds snd without it.
# AMG_WIDEMENU (15 Dec, the owner: "widen the screen in the menu and use the full real estate"): the big
# RTG menu across the whole width of a widescreen mode (no side borders; Y, the pictures and the
# font as the 4:3 area's); "Menu = 4:3" in AmiMasterGear.config gives the 4:3 area. WIDE= leaves
# it out. (Only the big menu uses it: the AGA program is the same either way.)
# AMG_WIDELABEL (15 Dec, the owner: "left align the labels but keep the selection text centered"): at
# the full width System: and V.Lines start at ROM:'s x. WLABEL= leaves it out; WIDE= both.
SND="AHI AHICHIP AHINOPAULA SOUNDMENU GAMESDIR SUBFIT ${SNDFIX-TMSFULL} ${WIDE-WIDEMENU ${WLABEL-WIDELABEL}}"
if [ "$1" = snd ]; then
  d=${SNDOUT:-build/snd}
  sv=${AMG_VER:-2.5}
  sn=${BUILDNAME:-Sound Menu}
  snddefs=""
  for s in $SND; do snddefs="$snddefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $snddefs"
  for s in $AGA21 V21 $REL22 $AGA23 V231 BUILDINFO; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=$d/AGA VASMDEFS="$agadefs" AGA22=1 AMG_VER=$sv BUILDNAME="$sn AGA" sh "$0" rel || exit 1
  OUT=$d/RTG VASMDEFS="$VASMDEFS $snddefs -DAMG_V231=1" AMG_VER=$sv BUILDNAME="$sn RTG" sh "$0" rtg
  exit $?
fi
# coleco: 3.0, the ColecoVision (AMG_COLECO, src/AmgColeco.asm) with Graphic I and multicolour
# (AMG_TMSG1): the snd programs with both, test builds titled "AmiMasterGear 3.0 - Coleco AGA|RTG -
# test build <n>", into build/coleco/AGA and RTG (COLOUT=dir: elsewhere). snd and rel231 unchanged.
# AMG_COLIFF2: LD A,I / LD A,R give the Z80's IFF2 in ColecoVision plays (docs/z80-fix-ledger.md).
# AMG_CVDIRTY: a TMS cell is drawn again only when its bytes changed (docs/plan-coleco.md, Galaxian).
# AMG_CVMEGA: MegaCart banking for carts over 32K, on by default since 16 Dec 2026 (Sonic and GG
# Aleste II the same speed with and without); COLMEGA= (empty) builds without it.
# AMG_CVMIRROR: the 1K RAM seen 8 times over $6000-$7FFF (the owner, 16 Dec 2026); COLMIR= builds without it.
# AMG_CVSGM: the Super Game Module (src/AmgSgm.asm, AmgAy.asm; ColecoSGM in the config); COLSGM= without.
# AMG_CVST5: the fifth-sprite flag line by line (src/AmgSt5.asm, Uridium); COLST5= without.
# AMG_CVMRFOLD: the mirror's plain stores done in one go in the hooks (docs/plan-coleco.md); COLFOLD= without.
if [ "$1" = coleco ]; then
  SNDOUT=${COLOUT:-build/coleco} AMG_VER=${AMG_VER:-3.0} BUILDNAME=${BUILDNAME:-Coleco} \
    VASMDEFS="$VASMDEFS -DAMG_COLECO=1 -DAMG_TMSG1=1 -DAMG_COLIFF2=1 -DAMG_CVDIRTY=1 ${COLMEGA--DAMG_CVMEGA=1} ${COLMIR--DAMG_CVMIRROR=1} ${COLSGM--DAMG_CVSGM=1} ${COLST5--DAMG_CVST5=1} ${COLFOLD--DAMG_CVMRFOLD=1}" sh "$0" snd
  exit $?
fi
# rel24 builds the two 2.4 programs into build/rel24: snd's switches with AMG_TMSFULL always in
# (SNDFIX is not read), no build info, the 2.4 texts (AMG_V24). AGA: the rel231 AGA list + the
# Sound menu switches; RTG: rtgrel23 (rtg's list without BUILDINFO) + the same. The tested snd
# builds 207 (AGA) / 208 (RTG) + AMG_TMSFULL differ from these in the version texts only.
REL24="AHI AHICHIP AHINOPAULA SOUNDMENU GAMESDIR SUBFIT TMSFULL"
if [ "$1" = rel24 ]; then
  reldefs=""
  for s in $REL24; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V24; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel24/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel24/RTG RELVER=V24 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# rel25 builds the two 2.5 programs into build/rel25: rel24's switches + the whole-width big RTG
# menu (AMG_WIDEMENU, AMG_WIDELABEL; WIDE and WLABEL are not read), no build info, the 2.5 texts
# (AMG_V25). The tested snd builds 251 (AGA) / 252 (RTG) differ from these in the version texts
# only, checked hunk by hunk. The AGA program has no big menu: the two switches change nothing in it.
REL25="$REL24 WIDEMENU WIDELABEL"
if [ "$1" = rel25 ]; then
  reldefs=""
  for s in $REL25; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V25; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel25/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel25/RTG RELVER=V25 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# rel30 builds the two 3.0 programs into build/rel30: rel25's switches + the coleco target's
# (ColecoVision, MegaCart, the RAM mirror, the Super Game Module, the fifth sprite line by line; COLMEGA,
# COLMIR, COLSGM, COLST5 and COLFOLD are not read), no build info, the 3.0 texts (AMG_V30). The
# tested coleco builds 257 (AGA) / 258 (RTG) differ from these in the version texts only, checked
# hunk by hunk.
REL30="$REL25 COLECO TMSG1 COLIFF2 CVDIRTY CVMEGA CVMIRROR CVSGM CVST5 CVMRFOLD"
if [ "$1" = rel30 ]; then
  reldefs=""
  for s in $REL30; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V30; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel30/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel30/RTG RELVER=V30 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# opt31 builds two test programs into build/opt31: rel30 + the 3.1 speed switches and Load State's
# checks (docs/review31.md; "SW31=... sh build.sh opt31" for some of them only). Still the 3.0 texts.
SW31=${SW31-IDLE CVFAST CVSPR AYFAST CVMRF2 FZNCON}
if [ "$1" = opt31 ]; then
  reldefs=""
  for s in $REL30 $SW31; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V30; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/opt31/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/opt31/RTG RELVER=V30 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# rel31 builds the two 3.1 programs into build/rel31: opt31's with the 3.1 texts (AMG_V31) and the
# Speed label's space in the full-width menu (AMG_WIDESPEED; the AGA program has no big menu), and
# the SGM's sound on Paula from both speakers (AMG_SGMBOTH)
if [ "$1" = rel31 ]; then
  reldefs=""
  for s in $REL30 $SW31 WIDESPEED SGMBOTH; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V31; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel31/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel31/RTG RELVER=V31 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# rel32 builds the two 3.2 programs into build/rel32: rel31's switches + AMG_ZTIME, with the 3.2 texts
# (AMG_V32). The tested builds 298 (AGA) and 299 (RTG) differ from these in the version texts only.
if [ "$1" = rel32 ]; then
  reldefs=""
  for s in $REL30 $SW31 WIDESPEED SGMBOTH ZTIME; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V32; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel32/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel32/RTG RELVER=V32 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# zt32 builds two test programs into build/zt32: rel31 + the Z80 cycles v0.8 had wrong (AMG_ZTIME,
# src/AmgZtime.asm). Still the 3.1 texts; VASMDEFS=-D... for a test build's. With BUILDNAME ("Z80
# Timing"): test builds for the owner, with the name, a build number and the date in the titles (AMG_VER 3.2).
SW32=${SW32-ZTIME}
if [ "$1" = zt32 ]; then
  reldefs=""
  for s in $REL30 $SW31 WIDESPEED SGMBOTH $SW32; do reldefs="$reldefs -DAMG_$s=1"; done
  bn=$BUILDNAME; nf="$(cd "$(git rev-parse --git-common-dir)/.." && pwd)/build/buildno"
  up() { [ -n "$bn" ] && echo $(($(cat "$nf") + 1)) > "$nf"; }
  [ -n "$bn" ] && reldefs="$reldefs -DAMG_BUILDINFO=1" && export AMG_VER=${AMG_VER:-3.2}
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 V31; do agadefs="$agadefs -DAMG_$s=1"; done
  up; OUT=build/zt32/AGA BUILDNAME="${bn:+$bn AGA}" VASMDEFS="$agadefs" sh "$0" rel || exit 1
  up; OUT=build/zt32/RTG BUILDNAME="${bn:+$bn RTG}" RELVER=V31 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# rel33 builds the two 3.3 programs into build/rel33: rel32's switches + AMG_IOEND, AMG_MAPCYC and AMG_OUTEND,
# AGA also AMG_VPOS and AMG_MENUPOS, with the 3.3 texts (AMG_V33). The tested builds differ from these in the version texts only.
if [ "$1" = rel33 ]; then
  reldefs=""
  for s in $REL30 $SW31 WIDESPEED SGMBOTH ZTIME IOEND MAPCYC OUTEND; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 VPOS MENUPOS V33; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel33/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel33/RTG RELVER=V33 VASMDEFS="$VASMDEFS $reldefs" sh "$0" rtgrel23
  exit $?
fi
# rel331 builds the two 3.3.1 programs into build/rel331: rel33's switches with the 3.3.1 texts (AMG_V331), the RTG one
# + AMG_RTGTHAW (src/AmgAhi.asm). Test build 306 (RTG) differs from it in the version texts only; the AGA one is 3.3's
# but for the texts.
if [ "$1" = rel331 ]; then
  reldefs=""
  for s in $REL30 $SW31 WIDESPEED SGMBOTH ZTIME IOEND MAPCYC OUTEND; do reldefs="$reldefs -DAMG_$s=1"; done
  agadefs="$VASMDEFS $reldefs"
  for s in $AGA21 V21 $REL22 $AGA23 VPOS MENUPOS V331; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel331/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel331/RTG RELVER=V331 VASMDEFS="$VASMDEFS $reldefs -DAMG_RTGTHAW=1" sh "$0" rtgrel23
  exit $?
fi
# rel22 builds both 2.2 programs: AGA (the aga22 list) and RTG (the rtg list), no build info, 2.2 texts
if [ "$1" = rel22 ]; then
  agadefs="$VASMDEFS"
  for s in $AGA21 V21 $REL22 V22; do agadefs="$agadefs -DAMG_$s=1"; done
  OUT=build/rel22/AGA VASMDEFS="$agadefs" sh "$0" rel || exit 1
  OUT=build/rel22/RTG sh "$0" rtgrel22
  exit $?
fi
if [ "$1" = rel20 ]; then
  OUT=build/rel20/AGA VASMDEFS="$VASMDEFS -DAMG_V20=1" sh "$0" rel || exit 1
  OUT=build/rel20/RTG VASMDEFS="$VASMDEFS -DAMG_V20=1" sh "$0" rtgrel
  exit $?
fi
if [ "$1" = rel ] || [ "$1" = rel12 ] || [ "$1" = rel11 ] || [ "$1" = rtg ] || [ "$1" = rtgrel ] || [ "$1" = rtgrel21 ] || [ "$1" = rtgrel22 ] || [ "$1" = rtgrel23 ]; then
  [ "$1" != rel11 ] && REL="$REL $REL12"
  [ "$1" = rel ] && REL="$REL $REL13"
  [ "$1" = rtg ] && REL="$REL $REL13 $RTG $RTG21 $REL22 $REL23 BUILDINFO"
  [ "$1" = rtgrel ] && REL="$REL $REL13 $RTG"
  [ "$1" = rtgrel21 ] && REL="$REL $REL13 $RTG $RTG21"
  [ "$1" = rtgrel22 ] && REL="$REL $REL13 $RTG $RTG21 $REL22 V22"
  [ "$1" = rtgrel23 ] && REL="$REL $REL13 $RTG $RTG21 $REL22 $REL23 ${RELVER:-V23}"
  for s in $REL; do VASMDEFS="$VASMDEFS -DAMG_$s=1"; done
  mkdir -p build/$1 "$(dirname "${OUT:-build/$1/x}")"
  OUT=${OUT:-build/$1/AmiMasterGear}
fi
out=${OUT:-build/AmiMasterGear}
# AMG_BUILDINFO: the build in the menu's titles (src/Amg10.asm), from build/buildinfo.i, as the other
# emulators' test builds: "AmiMasterGear <AMG_VER> - <BUILDNAME> - test build <n> <dd.mm.yyyy hh:mm>",
# e.g. BUILDNAME="Sync Log" sh build.sh rtg. <n> counts the rtg and aga22 builds, shared by all
# worktrees (<main checkout>/build/buildno). AMG_VER defaults to 2.2 on this branch (rtg, aga22).
case "$1" in rtg) ver=${AMG_VER:-2.2}; name=${BUILDNAME:-RTG dev} ;; *) ver=${AMG_VER:-1.2}; name=${BUILDNAME:-dev} ;; esac
[ -n "$AGA22" ] && ver=${AMG_VER:-2.2} && name=${BUILDNAME:-AGA dev}
nf="$(cd "$(git rev-parse --git-common-dir 2>/dev/null || echo .git)/.." && pwd)/build/buildno"
n=$(cat "$nf" 2>/dev/null || echo 0)
if [ -n "$BUILDINFO" ]; then
  # an earlier test build again: its saved build/buildinfo.i (no new build number)
  cp "$BUILDINFO" build/buildinfo.tmp && mv build/buildinfo.tmp build/buildinfo.i || exit 1
else
if [ "$1" = rtg ] || [ -n "$AGA22" ]; then n=$((n + 1)); mkdir -p "$(dirname "$nf")"; echo $n > "$nf"; fi
printf 'AMGBUILD\tMACRO\n\tDC.B\t"AmiMasterGear %s - %s - test build %s %s"\n\tENDM\n' \
  "$ver" "$name" "$n" "$(date '+%d.%m.%Y %H:%M')" > build/buildinfo.i
printf 'AMGVERS\tMACRO\n\tDC.B\t"AmiMasterGear %s"\n\tENDM\n' "$ver" >> build/buildinfo.i  # the credit and About boxes
fi
( cd src && "$VASM" -devpac -nocase -m68020 -Fhunkexe -nosym -maxerrors=0 -I../build $VASMDEFS \
    -o "../$out" AmiMasterGear_Main.asm ) > build/build.log 2>&1
rc=$?
grep -E "^(error|fatal)" build/build.log | head -20
echo "vasm exit $rc ($out); $(grep -c '^warning' build/build.log) warnings"
exit $rc
