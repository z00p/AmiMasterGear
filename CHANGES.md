# Changes from Juan's v0.8

AmiMasterGear 3.3.1 is built from the sources of AmiMasterGear v0.8 (12 December 1999) by Juan
Antonio Gómez Gálvez. This file lists what changed for the user, grouped. Every change sits
behind its own assembler switch (`AMG_` names in `src/Amg10.asm`); without them the source
builds Juan's v0.8 byte for byte.

## 3.3.1 (1 January 2027)

`sh build.sh rel331` builds the two 3.3.1 programs (`build/rel331/AGA` and `RTG`): 3.3's switches, the
one below (RTG only) and the 3.3.1 texts (`AMG_V331`). `sh build.sh rel33` still builds 3.3's programs
byte for byte.

### RTG on a PiStorm
- Black screen fixed: with version 2.0 of Emu68's graphics driver (`VideoCore.card`), RTG games with
  the sound on Paula stopped on a black screen before their first picture, and the Amiga had to be
  reset. They now play (`AMG_RTGTHAW`, `src/AmgAhi.asm`).
- Cause: the new driver waits for its own interrupt when the picture changes. AmiMasterGear switched
  that interrupt off while a game was running. The RTG program now leaves it on, as it already did
  with AHI.
- 3.3 and older with that driver: `INTERRUPT=NO` in the tooltypes of `DEVS:Monitors/VideoCore` should
  avoid it. 3.3.1 doesn't need it.

### AGA
- Only the version number and dates have changed.

## 3.3 (30 December 2026)

`sh build.sh rel33` builds the two 3.3 programs (`build/rel33/AGA` and `RTG`): 3.2's switches, the
ones below and the 3.3 texts (`AMG_V33`). `sh build.sh rel32` still builds 3.2's programs byte for
byte.

### Timing
- Games read the video chip's line counter and status at the moment they do on the console, at the
  end of the instruction. Up to 3.2 it was at the start, 11 or 12 Z80 cycles early (`AMG_IOEND`,
  `src/AmgIoEnd.asm`).
- A processor waiting for an interrupt (`HALT`) wakes up in steps of 4 cycles, as the real one does.
- Switching a cartridge's memory bank takes as long as it does on the console: 7 to 20 cycles. Up to
  3.2 it always took 4 (`AMG_MAPCYC`, `src/AmgMapCyc.asm`).
- A sideways scroll set just as a line starts now shows from the right line. Up to 3.2 it could show
  a line early: on Gunstar Heroes' stage select (Game Gear) the last line of the middle room flickered
  (`AMG_OUTEND`, `src/AmgOutEnd.asm`).

How often the whole video memory is the same as in the Mesen emulator, in the same frame:

```
                                                      3.2    3.3
115 Master System and Game Gear games, no buttons     89%    91%
29 of them, with buttons pressed                      85%    89%
56 ColecoVision games                                 57%    57%
```

The 3.2 column is higher than in 3.2's own notes. The comparison started the two emulators at
different points of the first line, and that has been put right.

3.2's notes said that the video chip's interrupt came about 14 cycles too early. That was wrong: the
interrupt was in the right place, and the difference came from the first and third points above.

### Picture and menu (AGA, `AMG_VPOS`, `AMG_MENUPOS`)
- At 60 Hz the picture is in the middle of the screen. It was 14 lines too low. 50 Hz and the
  224-line games are where they were.
- The strip above the picture, where Show fps. puts its numbers, is blank like the rest of a black
  border. It was a different kind of black, which some displays show as a dark grey band.
- The menu is in the middle of the screen, at 50 and at 60 Hz (`src/AmgMenuPos.asm`). It was a little
  too far right, too high at 50 Hz, and too low after a 60 Hz game. With an AGA Workbench it stays at
  the top at 50 Hz, as the Workbench would show above it. The menu's screen can no longer be dragged
  down by its title bar.

### Speed
On a 68030/50 (AGA program, in WinUAE) Sonic and GG Aleste run as fast as in 3.2, Out Run 1 to 2%
slower and one of the ColecoVision games tried 2 to 3% slower.

### Checked
- On an A1200 with a PiStorm, with the test builds the release was made from. RTG: Power Strike II,
  Astro Force, Out Run and Gunstar Heroes. AGA: Sonic, R-Type, R-Type SGM (ColecoVision) and GG Shinobi II.
- On a PC, against Mesen: the games in the table, and small test cartridges that read the status and
  set the scroll one cycle later each time.
- Not on a real 68030, 68040 or 68060.

## 3.2 (29 December 2026)

`sh build.sh rel32` builds the two 3.2 programs (`build/rel32/AGA` and `RTG`): 3.1's switches,
`AMG_ZTIME` and the 3.2 texts (`AMG_V32`). `sh build.sh rel31` still builds 3.1's programs byte for
byte.

### Timing
`AMG_ZTIME`, `src/AmgZtime.asm` and `src/AmgZtMac.asm`. All three consoles, both programs. These Z80
instructions took too little time up to 3.1. Now they take as long as on the console:

```
                              up to 3.1         3.2
LDIR, LDDR                    1 a byte          21 a byte
CPIR, CPDR                    16 in all         21 a byte
INIR, INDR, OTIR, OTDR        16 a byte         21 a byte
EX (SP),HL                    4                 19
RRD, RLD                      12                18
taking an interrupt           7                 13
```

(In Z80 cycles. A repeat's last byte takes 16.)

- A long copy or search now goes on across the picture's lines, and an interrupt can come in the
  middle of it, as on the real Z80. Up to 3.1 it was all done at once.
- Games keep in step with a real console much better. How often the whole video memory is the same
  as in the Mesen emulator, in the same frame:

```
                                                      3.1    3.2
115 Master System and Game Gear games, no buttons     61%    85%
29 of them, with buttons pressed                      56%    80%
56 ColecoVision games                                 56%    57%
```

- The speed is the same as 3.1's on a 68030/50 (seven games, AGA program, in WinUAE).

### Checked
- The repeats against a model of the Z80: 6336 of them with random values, in both programs, with the
  registers, flags and cycles checked at the end of every line.
- In WinUAE: the menu and Sonic (AGA and RTG), Donkey Kong (AGA), GG Aleste 3 and Smurf Rescue (RTG).
- Not on a real 68030, 68040 or 68060.

## 3.1 (25 December 2026)

`sh build.sh rel31` builds the two 3.1 programs (`build/rel31/AGA` and `RTG`): 3.0's switches, the
ones below and the 3.1 texts (`AMG_V31`). `sh build.sh rel30` still builds 3.0's programs byte for
byte.

### Speed
Apart from the Super Game Module on Paula (below), games look, play and sound as in 3.0.

- ColecoVision background (`AMG_CVFAST`, `src/AmgCvFast.asm`): only what changed is drawn again, down
  to the pixel line, also when a game flips between two screens or moves its patterns. 3.0 drew all
  768 cells again then.
- ColecoVision sprites, with the fifth-sprite and collision flags (`AMG_CVSPR`, `src/AmgCvSpr.asm`):
  the same result with less work.
- Super Game Module (`AMG_AYFAST`, `src/AmgAyFast.asm`): the AY-3-8910 is worked out from one change
  of its output to the next, not sample by sample. The samples are the same.
- Waiting loops (`AMG_IDLE`, `src/AmgIdle.asm`): when a game waits for the next line or frame in a
  loop that changes nothing, the rest of the loop's rounds are done in one step. All three consoles.
- The RAM mirror (`AMG_CVMRF2`, `src/AmgCvFold.asm`): `RST`, `PUSH AF` and `EX (SP),HL` / `IX` / `IY`
  cost less.

Share of full speed on a 68030/50, AGA program, without the frame limit (WinUAE):

```
                      3.0    3.1
Donkey Kong           127%   129%
Galaxian               75%   127%
Alcazar                88%   120%
Knightmare SGM         66%   170%
R-Type SGM             59%   144%
Uridium SGM            35%    66%
Zanac SGM              57%    86%
Sonic                 171%   230%
GG Aleste II          178%   177%
```

### Sound
- The Super Game Module on Paula plays from both speakers (`AMG_SGMBOTH`). In 3.0 it came from the
  left one only. The console's third tone is mixed in with it while a game uses the module. AHI is
  as before.

### Save states
`AMG_FZNCON`, `src/AmgFznCon.asm`:

- A ColecoVision state loaded straight after Insert, without Power ON, carries on as a ColecoVision
  game. 3.0 ran it as a Master System game.
- A ColecoVision state is refused while the System row shows Master System or Game Gear, and the
  other way round: "State of another console!". The running game is not touched. In 3.0 the state was
  loaded over it and the game went on as junk.
- A state that needs the Super Game Module's RAM is refused with `ColecoSGM = 0`: "State needs
  ColecoSGM = 1!".
- A cut-off state file is refused: "Save state is incomplete!".
- States saved by older versions load as before.

### Menu
- RTG: more space between Speed and its box when the big menu fills a widescreen mode
  (`AMG_WIDESPEED`).

### Checked
- 198 cartridges (77 ColecoVision, the rest Master System and Game Gear), 2400 frames each, 3.0
  against 3.1's speed switches with the program's code run on a PC: every frame's picture, sprites,
  memory, sound and palette the same. Nine games again in WinUAE, AGA and RTG: the same.
- The sound from both speakers changes only the three games of the 77 that use the console's third
  tone together with the module.
- On an A1200 with a PiStorm (Emu68), with these two programs: Knightmare SGM with its sound on Paula
  from both speakers, Operation Wolf and Uridium.
- Not on a real 68030, 68040 or 68060.

## 3.0 (17 December 2026)

`sh build.sh rel30` builds the two 3.0 programs (`build/rel30/AGA` and `RTG`): 2.5's switches,
the ColecoVision (`AMG_COLECO`, `src/AmgColeco.asm`) and its parts below, and the 3.0 texts
(`AMG_V30`). `sh build.sh rel25` still builds 2.5's programs byte for byte, and
`sh build.sh coleco` builds the ColecoVision test programs. A Master System or Game Gear
cartridge runs through the same code as in 2.5: every ColecoVision hook in an existing file is
the same size as what it replaces, so all of 2.5's code stays where it was, and Sonic and GG
Aleste II run at 2.5's speed.

### ColecoVision
- Both programs play ColecoVision cartridges. A `.col` file, or a `.rom` / `.bin` file that
  starts like a ColecoVision cartridge and has no Sega header, sets the System row to
  ColecoVision. It can also be set there by hand.
- The BIOS (8 KB, not included): `coleco.rom` in the program's drawer, `ColecoBIOS = <path>` in
  AmiMasterGear.config, or a `BIOS=` ToolType (which wins). Without it: "ColecoVision BIOS not
  found!" and a black screen, Esc back to the menu.
- The console's 1 KB of RAM is seen eight times over $6000-$7FFF, as on the real machine
  (`AMG_CVMIRROR`, `AMG_CVMRFOLD`). Sydney Hunter and the Sacred Tribe writes to one copy and
  reads from another; Spelunker's RAM test now fails on a console without the Super Game
  Module, as it does on real hardware.
- MegaCart cartridges over 32 KB, banked by reads of $FFC0-$FFFF (`AMG_CVMEGA`). Tried up to
  512 KB (R-Type SGM).
- The TMS9918's Graphic I and multicolour modes on AGA and RTG (`AMG_TMSG1`), the TMS9918's own
  colours for a ColecoVision (Sega games keep theirs), four sprites a line, the fifth sprite's
  number and the collision flag.
- The fifth-sprite flag is worked out line by line, so a game that reads the status during the
  picture sees the lines drawn so far (`AMG_CVST5`, Uridium's split screen).
- The video chip's interrupt goes to the Z80's NMI. `LD A,I` and `LD A,R` give IFF2, as the Z80
  does, in ColecoVision games (`AMG_COLIFF2`; Wonder Boy's title). Sega games keep Juan's
  handlers.
- AGA: a picture cell is drawn again only when its bytes changed (`AMG_CVDIRTY`). Galaxian
  rewrites its whole screen every frame with the same values; on a 68030/50 it went from 44% to
  81% of full speed, Alcazar from 43% to 97% (measured before the RAM mirror, which costs some
  of it back: see Checked).
- Sound: the SN76489 with the noise of Texas Instruments' own chip (a 15-bit shift register), on
  Paula and through AHI.
- Keypads: keypad 1 on the top row (1-0, - for *, = for #) and the numeric pad (* and . for *
  and #); `ColecoNumpad = 2` puts the numeric pad on keypad 2. On a CD32 pad red and blue are
  the fire buttons and green, yellow, Play and the forward shoulder keypad keys 1, 2, * and #
  (`ColecoPadKeys` in the config changes them). The left shoulder goes back to the menu.
- Save states keep the RAM, the MegaCart bank, the pad mode, the NMI line and the Super Game
  Module. Load State puts the System row back to ColecoVision.

### Super Game Module
- The SGM (`AMG_CVSGM`, `src/AmgSgm.asm`): 8 KB of RAM over the BIOS (port $7F) and 24 KB at
  $2000-$7FFF (port $53), and an AY-3-8910 on ports $50-$52. Fitted by default; `ColecoSGM = 0`
  in AmiMasterGear.config gives a console without it. Games that don't use it never touch its
  ports.
- The AY-3-8910 (`src/AmgAy.asm`) follows MAME 0.289's model: its volume levels, the 16-step
  envelope and the register read-back masks.
- Paula: while a game uses the AY, its three tones, noise and envelope are mixed with the
  SN76489's noise into one stream at 15.6 kHz on voice 3; the SN76489's tones stay on voices
  0-2. A game that never uses the AY plays on Paula exactly as before.
- AHI: the AY goes into AHI's mix with the SN76489.
- While the SGM's 24 KB is switched on, the RAM mirror's extra work on writes is switched off, so
  SGM games don't pay for the mirror.

### Checked
- In WinUAE (RTG pictures against Mesen 2 and MAME 0.289): the 30 classics, 39 homebrew titles
  (all 21 that need the SGM) and 5 enhanced classics of the test set reach their titles and play.
- On a 68030/50 (WinUAE, AGA program, share of full speed): Donkey Kong about 125%, Galaxian
  about 75%, Alcazar about 85%, Knightmare SGM about 70%. Sonic and GG Aleste II as in 2.5.
- On an A1200 with a PiStorm (Emu68), test builds 257 (AGA) and 258 (RTG): Donkey Kong Junior
  at normal speed on both; King's Valley SGM on AGA with Paula (with one of AHI's own Paula modes
  chosen, the program plays on Paula itself) and on RTG through Emu68's HDMI audio (16 bit, 48
  kHz); Spy Hunter on RTG with clean screen edges; a CD32 pad's green button as keypad key 1,
  starting a game. The Super Game Module's sound on Paula was also compared by ear with MAME's.
- The release programs are test builds 257 (AGA) and 258 (RTG) with the 3.0 titles, About and
  version string, checked hunk by hunk.

## 2.5 (16 December 2026)

`sh build.sh rel25` builds the two 2.5 programs (`build/rel25/AGA` and `RTG`): 2.4's switches,
the whole-width menu switches `AMG_WIDEMENU` and `AMG_WIDELABEL`, and the 2.5 texts (`AMG_V25`).
`sh build.sh rel24` still builds 2.4's programs byte for byte. `sh build.sh snd` builds the
test programs with the whole-width menu (`WIDE=` leaves it out, `WLABEL=` the labels at the
left).

### Big RTG menu
- On a widescreen mode (1920x1080 or 1280x720) the big menu fills the whole width of the screen,
  with no dark sides (`AMG_WIDEMENU`). The boxes get wider; the height, the logo, the pad
  pictures and the Pixel font stay as they were in the 4:3 area, so nothing is stretched, and
  each text and picture sits in the middle of its wider box.
- In a group the labels start at the left: System: and V.Lines line up under ROM:, as Screen
  Options' labels already did. The values stay centred in their boxes (`AMG_WIDELABEL`).
- `Menu = 4:3` in AmiMasterGear.config gives the old layout: the 4:3 area in the middle with
  dark sides. `Menu = Classic` still gives the small menu.
- The AGA program is unchanged apart from its version texts.
- The menu kit (`src/rtgmenu.s`) has the full-width layout as a new option (RmnSetup D6 = 3).

### Checked
- On an A1200 with a PiStorm (Emu68), HDMI 1080p, test build 252 (RTG): the whole-width menu
  with the labels at the left; Sound > AHI Mode with the longest mode name ("Emu68 HDMI:HiFi 24
  bit stereo 48 kHz (low latency)") in full; Alex Kidd through AHI and back to the menu, the
  title bar showing "Sound: AHI: Emu68 HDMI:16 bit stereo 48 kHz (low latency)".
- In WinUAE at 1920x1080 and 1280x720: the menu, Insert's requester dragged about and
  cancelled, Pick AHI Mode... dragged and cancelled, the Sound pull-downs, `Menu = 4:3`, and two
  cartridges started from the menu.
- The release programs are test builds 251 (AGA) and 252 (RTG) with the 2.5 titles, About and
  version string, checked hunk by hunk. The AGA program differs from 2.4's in those texts only.
- Not tried on hardware: the 1280x720 menu and `Menu = 4:3` (WinUAE only).

## 2.4 (15 December 2026)

`sh build.sh rel24` builds the two 2.4 programs (`build/rel24/AGA` and `RTG`): the Sound menu
switches `AMG_SOUNDMENU`, `AMG_AHI`, `AMG_AHICHIP`, `AMG_AHINOPAULA`, `AMG_GAMESDIR` and
`AMG_SUBFIT`, the Graphic II fix `AMG_TMSFULL`, and the 2.4 texts (`AMG_V24`). There is no RTG
AHI program any more. `sh build.sh rel231` and `rel23` still build 2.3.1's and 2.3's AGA and RTG
byte for byte; their RTG AHI now carries the newer AHI module, so those RTG AHI programs build
byte for byte from tags v2.3.1 and v2.3. `sh build.sh snd` builds the Sound menu test programs
(the build number in the titles).

### Sound menu
- A Sound menu in both programs (classic and big menu), after Options and before Display, as in
  AmiMSX 6.1. AHI is now a choice in both programs, so the separate RTG AHI program has gone.
  - Sound Output: Paula, the Amiga's own sound chip, as always and the default; or AHI, on an
    AHI sound card or the PiStorm's HDMI audio. AHI is greyed below a 68040.
  - AHI Mode: a line with the mode in use ("AHI: UAE :16 bit HIFI Stereo++", or "AHI default"),
    Pick AHI Mode... and Automatic (AHI Prefs' default mode). Greyed while Sound Output is
    Paula. The submenu is as wide as its text, and long mode names show in full.
  - Pick AHI Mode... opens AHI's mode requester in the middle of the menu, in the menu's font,
    with the mode in use and 48 kHz already selected. Picking a mode also sets Sound Output to
    AHI; Cancel changes nothing.
  - Changes take effect at the next Power ON or Continue. Save Prefs keeps them (prefs bytes
    $130-$13B: a "Snd1" marker, the output and the mode ID). An older prefs file loads as Paula.
  - AHIMODE=OFF|AUTO|<ID>, as a ToolType or a Shell word, wins over the saved setting for that
    run; a choice in the menu replaces it until the program quits.
  - After a game that should have used AHI, the menu's title bar says what played: "Sound: AHI:
    <mode name>" or "Sound: Paula (<reason>)": no ahi.device, the AHI mode didn't open, AHI
    stopped, AHI mode too slow (pick a low latency mode), AHI needs a 68040 or 68060, or an AHI
    Paula mode.
- Through AHI both programs play the sound chip as 2.3's RTG AHI did: modelled as in Mesen 2, in
  16-bit stereo at 48 kHz, with the Game Gear's stereo. AHI's own Paula modes play on Paula
  direct, as in 2.3.1.
- AHI on the AGA screen is untested. With the PiStorm's HDMI audio (Emu68 HDMI modes) it's only
  heard if the AGA picture also goes out through that HDMI; other AHI drivers (WinUAE, sound
  cards) play as normal. With an Emu68 HDMI mode the AGA program shows an "AHI on the AGA screen"
  requester when Sound Output is switched to AHI or a mode is picked (not at start-up), and while
  AHI is the choice the menu title reads "Sound: AHI (AGA: heard only with the AGA picture on the
  PiStorm HDMI)". The RTG program has no warning.
- The AHI module (`src/ahi/`) is ahi-framework's newer copy (sndahi adff81b, sndmode 74f1b99),
  for the requester's size, place and preselection, and a stall check sized from the AHI mode.

### Insert
- If the drawer Insert's requester remembers has gone (a folder deleted since the prefs were
  saved), the requester opens in the program's own drawer instead of the list of volumes
  (`AMG_GAMESDIR`). A GAMES=<folder> ToolType in the program's icon names another folder.

### Fixed
- AGA, the TMS9918 Graphic II mode: a register change, or a switch into the mode, now draws the
  whole picture again (`AMG_TMSFULL`). Before, only the cells whose video memory had been written
  that frame were drawn, and the rest waited for the game's next write to them. Found while
  testing other TMS9918 software. The RTG program draws these modes a line at a time and never
  had it.

### Package
- Two programs, AGA and RTG, and their icons. RTG AHI has gone (AHI is in the Sound menu).
  Unpacking over 2.3 or 2.3.1 leaves RTG AHI in the drawer; delete it and its icon, or keep it.
- The sample AmiMasterGear.config's notes name the RTG program only.

### Checked
- On an A1200 with a PiStorm (Emu68), HDMI 1080p60, the Sound menu test builds (13-15 Dec): the
  menu in both programs, Paula and AHI, Sonic through Emu68's HDMI audio on RTG, AHI and the mode
  kept by Save Prefs across a restart, Pick AHI Mode... on the classic and the big menu, the AGA
  warning requester, AGA with AHI's Paula 14 bit mode, and a long mode name ("Emu68 HDMI:16 bit
  stereo 48 kHz (low latency)") in full in the AHI Mode submenu (test build 208).
- The release programs are test builds 207 (AGA) and 208 (RTG) plus the Graphic II fix (one byte
  in each) and the 2.4 titles, About and version string, checked hunk by hunk.
- The Graphic II fix: of 674 Master System and Game Gear titles run in Mesen 2 (2400 frames
  each), only F-16 Fighting Falcon uses a TMS mode. In WinUAE, F-16 and
  Black Sea Treasure Hunters (Game Gear homebrew) give the same AGA and RTG pictures with and
  without the fix, and F-16's match Mesen's. Games in the Master System's own mode don't reach
  the changed byte: Sonic, Out Run and GG Aleste II run at the same speed with and without it,
  within run-to-run noise (WinUAE 030/50 rig).
- Not tried on hardware: AHI heard on the AGA screen, and Insert's requester when the drawer it
  remembers has gone.

### Fixed
- AGA, TMS9918 Graphic II: a register change, or a switch into the mode, now draws the whole
  picture again (`AMG_TMSFULL`, on in `sh build.sh snd`). Before, the drawing marked no row as
  new in that case, so only cells whose VRAM had been written that frame were drawn and the rest
  waited for the game's next write to them. Found with the ColecoVision work (coleco30), where it
  left stale cells in Zaxxon. The RTG program draws these modes a line at a time and never had it.

### Checked
- The fix is one byte in each program (`MOVEQ #0` to `MOVEQ #-1`); `SNDFIX= sh build.sh snd`
  builds snd without it, byte for byte as 450db91, and rel231 is unchanged.
- Mesen 2 over the 674 Master System and Game Gear titles in the LaunchBox set (first 2400
  frames, button 1 and Start pressed every 240 frames): only F-16 Fighting Falcon uses a TMS mode
  (Graphic II from frame 930, after a Mode 4 Sega logo). With Black Sea Treasure Hunters (GG
  homebrew, text and Graphic II): WinUAE AGA pictures with and without the fix are the same at
  every stop (F-16 300 / 600 / 1200 / 1800, Black Sea 300-1520), and F-16's match Mesen's; RTG
  pictures the same with and without. Neither title hits the case at those stops.
- Mode 4 doesn't reach the changed byte. 030/50 rig, AGA, emulated frames per Amiga frame,
  without / with: Sonic 130.0 / 167.0 and 128.9 / 167.4, Out Run 103.2 / 108.2
  and 103.9 / 106.2, GG Aleste II 175.6 / 250.0 and 177.7 / 253.4 (run to run noise); Sonic's
  AGA and RTG pictures the same with and without.

## 2.3.1 (13 December 2026)

`sh build.sh rel231` builds the three 2.3.1 programs (`build/rel231/AGA`, `RTG` and `RTGAHI`);
`sh build.sh rel23` still builds the 2.3 ones byte for byte.

### Fixed
- RTG AHI with one of AHI's own Paula modes (paula.audio) as the AHI mode no longer hangs at
  Continue (`AMG_AHINOPAULA`, RTG AHI only). Cause: while a game runs the program holds off the
  Amiga's interrupts, Paula's audio interrupts among them, and paula.audio needs those, so AHI
  starved, gave up, and the next visit's reopen of the same driver hung. After opening AHI the
  program now asks which driver the mode uses; for paula.audio it closes AHI again and plays on
  Paula direct, as AHIMODE=OFF. Other AHI modes (Emu68's HDMI audio among them) are unchanged.

### Checked
- On an A1200 with a PiStorm (13 Dec, the fix's test build): RTG AHI with AHIMODE=$00020009
  (Paula 8 bit stereo), Out Run with sound from Paula, Esc and Continue several times, no hang;
  RTG AHI from its icon (Emu68's HDMI audio), R-Type with sound through the HDMI, Esc and
  Continue.
- In WinUAE: the 2.3 program hangs at the first Continue with that mode; the fix's build ran
  both visits to frame 600 and quit cleanly.
- The release programs differ from that test build (RTG AHI) and from 2.3's (AGA, RTG) only in
  the title, About and version strings.

## 2.3 (12 December 2026)

`sh build.sh rel23` builds the three 2.3 programs (`build/rel23/AGA`, `RTG` and `RTGAHI`, the
RTG AHI program); `sh build.sh rel22` still builds the 2.2 ones byte for byte. Every change is
behind its own switch.

### RTG AHI, a new program
- A third program, RTG AHI: the RTG program with the sound through AHI instead of Paula
  (`AMG_AHI`, `src/AmgAhi.asm`, with ahi-framework's sound module in `src/ahi/`, MIT). On a
  PiStorm A1200 with Emu68's HDMI audio driver as AHI's default mode, the sound comes out of
  the HDMI with the picture. Its icon has the ToolType `AHIMODE=AUTO`.
- The console's sound chip, the SN76489, modelled as the Mesen 2 emulator models it
  (`AMG_AHICHIP`, `src/AmgAhiChip.asm`): the three tones and the noise channel's 16-bit shift
  register (white and periodic noise, tone 2's rate), the 2 dB volume steps, each write to the
  chip at its line in the frame, a silent channel's timer still running. Mixed in 16-bit stereo
  at 48 kHz, each channel averaged over each output sample, then Mesen's output filter (a
  one-pole high-pass, about 30 Hz). The AGA and RTG programs play the tones as Paula squares and
  the noise from samples, with fixed sides.
- Game Gear stereo (port $06): each channel left, right or both, as the game sets it (Gunstar
  Heroes); the Master System plays every channel in the middle. Set to both sides at every
  Power ON, as the console's reset does; kept across Continue and Load State.
- `AHIMODE=AUTO|<mode ID>|OFF`, as a ToolType or a Shell word: AUTO (the default) is AHI
  Prefs' default mode, `$<ID>` or `0x<ID>` a mode, OFF Paula. The AGA display, no
  ahi.device, a mode that won't open or a driver that stops answering play on Paula, as the
  RTG program.
- Play runs under Forbid and gives the system the CPU only in the wait at the end of each
  frame, on the task's own stack, since the Z80 core keeps A7 for its own use (ahi-framework's
  T-yield); AHI's interrupts (INTEN, EXTER, SOFTINT) stay on through the takeover.
- On an A1200 with a PiStorm the sound mixing takes 1.7-1.9% of a frame.

### RTG: no stall every 1.4 seconds
- Both RTG programs (`AMG_PANCOP`, `src/AmgRtg.asm`): Juan's copper interrupt (the pads and
  keyboard, once a chipset frame) is held off while the page flip waits for the display's
  blank, and taken straight after. On a PiStorm A1200 with HDMI at 60 Hz the chipset frame
  (59.28 Hz) and the display met every 1.38 s; the interrupt then landed in the flip's wait and
  the flip missed 3-4 blanks (55-72 ms stalls). The pads are still read every chipset frame, at
  most one flip's wait (about 5 ms) later.

### Menu
- Project > Save Graphics' third item is "RAM as Binary", what it saves: the cartridge RAM and
  the console RAM, 32 KB, as a binary file (`AMG_RAMLABEL`; its NewMenu entry points at the new
  label, in a hunk of its own). Since 0.8 it was labelled "VRAM as IFF". All three programs.
- Titles, About and the version string say 2.3 (`AMG_V23`).

### Checked
- On an A1200 with a PiStorm (Emu68), HDMI 1080p60, Emu68's HDMI audio driver at 48 kHz: RTG AHI
  test builds, 30 s of Gunstar Heroes, Out Run, Sonic and Streets of Rage 2 each, recorded from
  the HDMI: no grit, within 0.7 dB of Mesen 2 in every band from 63 Hz to 16 kHz, Gunstar
  Heroes' stereo as Mesen's (L/R correlation 0.59 / 0.59), mixing 1.73-1.87% of a frame. The
  stall fix in an RTG test program: pans over 25 ms in 30 s of Sonic, Gunstar Heroes and Out Run
  22-23 before, 0 after (every stall had started with the beam at lines 184-186); RTG AHI with
  it: 0 (Gunstar Heroes).
- Played on the same A1200 (12 Dec, the release programs): RTG AHI with Out Run, Sonic, Gunstar
  Heroes and Streets of Rage 2, the sound through the HDMI, Esc and Continue; RTG and AGA with
  Sonic and Out Run, no stall; Save Graphics and About. An occasional sound stutter in RTG AHI
  before the machine had been restarted after a long uptime; none after the restart.
- In WinUAE: against Mesen 2 during the work (Sonic, Out Run, Streets of Rage 2, Gunstar Heroes,
  Ristar: every band within 0.6 dB), menu visits and cartridge changes with AHI playing; the
  release programs (menu, Power ON, Esc, Continue).
- The release programs differ from the 2.3 test builds 143 (RTG) and 144 (RTG AHI) only in the
  title, About and version strings and the menu label; `AGA` from 2.2's only in those.

### Known differences
- Not modelled: the 8-sprites-a-line limit (all sprites are drawn), the VRAM window and register
  1 changed partway down the screen (Micro Machines' top rows, The New Zealand Story's score at
  60 Hz), register 0 changed partway down the screen.
- Border: a backdrop change in the bottom border's own lines; AGA takes the backdrop register's
  value once a frame.
- AGA: an occasional one-frame black flicker during play was seen on an A1200 in 1.2 (Micro
  Machines); not seen since, cause never found.
- RTG, Double with the display at 50 Hz: about 4% of frames miss the blank (a small judder), as
  in 2.0. At 60 Hz it is clean. Workaround: Single, or 60 Hz output.
- RTG AHI: no FM sound unit (as the other programs); the menu does not show whether AHI or Paula
  is playing.
- RTG AHI with one of AHI's own Paula modes (paula.audio) as the AHI mode: the sound moves to
  Paula after a second or so, then Continue from the menu hangs on a black screen (WinUAE, Paula
  8 bit stereo, 2 of 2 runs). Not seen with Emu68's HDMI audio driver. Workaround: AHIMODE=OFF,
  or the RTG program. Fixed in 2.3.1.

## 2.2 (9 December 2026)

Both programs. Every item is behind its own switch; `sh build.sh rel22` builds the two 2.2
programs, `sh build.sh rel21` still the 2.1 ones byte for byte.

### Frame timing
- One frame interrupt a frame, on the line the console raises it (`AMG_VBLONCE`,
  `src/AmgFrame.asm`). The interrupt line is level-triggered as on the console: checked every
  line, one instruction after EI, and on a write to register 0 or 1.
- With V.Lines Auto, the new default, the Z80 runs the console's own frame (`AMG_FRAME`): 228
  cycles a line, 262 lines at 60 Hz and 313 at 50 Hz, with the console's V counter. Screen is
  the console's region; the Game Gear is always the 60 Hz console. Speed Fast stays outside the
  new timing.
- V.Lines is a selector like Speed beside it, Auto or 289 (`AMG_VLCYCLE`); 289 is the 2.1 frame
  exactly. Prefs from older versions load as Auto. It takes effect at Power ON and Continue.

### Settings from the cartridge
- At Insert the console and Country Code come from the cartridge (`AMG_HDRPICK`,
  `src/AmgHdr.asm`): Cartridges > Auto-Detect Settings, on by default, kept by Save Prefs. Black
  Sea Treasure Hunters (.gg) runs as the Master System game it is; Sukeban Deka II as Japanese.
- A short list of Master System games that need the 50 Hz console gets Screen PAL at Insert
  (`AMG_PALLIST`): Back to the Future Part III (Europe). That PAL is the game's (`AMG_PALTEMP`):
  Save Prefs keeps your own Screen, and the next Insert puts it back. A Screen picked by hand is
  yours.

### Accuracy
- The Z80 stack is read through the cartridge's banks, and a push onto ROM is lost, as on the
  console (`AMG_SPREAD`, `src/AmgStack.asm`). Back to the Future Part III's horse and Doc draw
  right (2.1: horse missing, dark blocks).
- The VDP's read-ahead buffer (`AMG_RDAHEAD`, `src/AmgRdAhead.asm`): a VRAM read set-up fetches
  the first byte and steps the address, reads return the buffered byte, writes fill it too.
  Wolfchild's (GG) title logo draws right (2.1: red and white blobs).
- AGA: the picture is taken at the end of the visible lines (line 168 on the Game Gear, 192 on
  the Master System), and a sprite table moved partway down the screen takes effect from the
  next line (`AMG_AGALINE`, `src/AmgAgaLine.asm`). Gunstar Heroes (GG) draws right on AGA (2.1:
  garbled sprites and status bar).
- AGA: the sprite pattern base (register 6) changed partway down the screen takes effect on the
  line the console fetches it (`AMG_AGAR6`). Back to the Future Part III's title draws in full.
- RTG: the horizontal scroll takes effect on the line the console latches it (`AMG_RTGHSL`,
  `src/AmgRtgHsl.asm`), and the sprite pattern base as on AGA (`AMG_RTGR6`). Back to the Future
  Part III: the horse's legs stay whole at the track's edge, the title's arrow draws in full.
- AGA: lines drawn with the display switched off are the backdrop colour, as on RTG
  (`AMG_AGABLANK`, `src/AmgAgaBlank.asm`). Sushi Nights (GG): no half-built title with a block of
  wrong tiles.
- Noise after a menu visit: after Esc and Continue, a new Power ON or Load State, the noise
  channel plays the game's own noise again (`AMG_NOISEVISIT`, `src/AmgNoiseVisit.asm`). 2.0 and
  2.1 played a duller, louder hiss until the game switched its noise type (Out Run's engine and
  skids).

### Border
- Black Border is off by default (`AMG_BBOFF`). On a Master System the border and the column
  some games blank at the left edge are the backdrop colour, as on a TV: on AGA
  (`AMG_AGALCOL`, `src/AmgAgaLcol.asm`) and on RTG (`AMG_RTGBORDER`, `src/AmgBorder2.asm`),
  line by line (`AMG_AGABDLINE` on AGA). Space Harrier's border turns from sky blue to green at
  the horizon. On RTG only the border lines whose colour changed are redrawn: about 1% of a
  frame at 640x480, 2% at 1080 (WinUAE).
- The Game Gear stays black round its window, whatever Black Border (`AMG_GGBORDER`).
- Black Border (Display menu, Amiga-B) still gives a black border. A prefs file from before 2.2
  loads with Black Border off once (`AMG_BBONCE`); Save Prefs keeps the choice from then on.

### Save states
- "Frozen" is now "save state" (`AMG_STATES`, `src/AmgStates.asm`): Cartridges > Load State and
  Save State, the requester titles and messages to match, "States" in the prefs window. New
  saves are .state files with the same contents; .Frozen files load as before.
- The requester opens in a States drawer, then a Frozen drawer if there is one, then the
  program's drawer (`AMG_STFIRST`). Since 0.8 it never opened in Frozen (the drawer name was
  read one field out), so older saves are most likely in the AmiMasterGear drawer itself.
- Load State puts the VDP's address back where it was saved (`AMG_FZNADDR`,
  `src/AmgFznAddr.asm`): a state saved while a game was loading graphics no longer writes over
  the first tiles (Gunstar Heroes: rows of wrong tiles in the sky). It also restores the Z80's
  flag tables correctly (`AMG_FZNFLAGS`): 0.8 corrupted them, so later arithmetic could go
  wrong until the program was quit.
- Project > Save Graphics' requester opens in a Battery drawer next to the program if there is
  one, else next to the program (`AMG_BATDRW`; 0.8 looked the drawer name up one field out). Battery
  saves (.sav) are unchanged and stay next to the cartridge.
- Titles, About and the version string say 2.2 (`AMG_V22`).

### Checked
- On an A1200 with a PiStorm (Emu68), HDMI 1080p60 for RTG and the native output for AGA, test
  builds 137 (RTG) and 138 (AGA), which differ from the release programs only in the title and
  version strings: the border in Power Strike II, Shinobi World, Phantasy Star, Micro Machines
  and Space Harrier, with Black Border on and off; the Game Gear black round its window; Save
  State and Load State in each drawer; a battery save loaded from next to the cartridge; Out
  Run's noise after a menu visit; the RTG border at 1280x720, 1920x1200 and Automatic, with Hard
  and Blended scanlines; settings from the cartridge (Black Sea Treasure Hunters, Wolfchild, GG
  Aleste 3, Sukeban Deka II, Back to the Future Part III at 50 and 60 Hz, Sonic at 60 and 50 Hz,
  V.Lines Auto and 289); Back to the Future Part III's horse and title, Wolfchild's logo, Gunstar
  Heroes on AGA; on AGA, Micro Machines at 50 Hz with Black Border off (titles, a boat race, the
  Qualified screen).
- In WinUAE, against Mesen 2 during the work: the showcase set of Master System games, the
  115-game baseline at NTSC and PAL, the border line by line; a 2.1 prefs file loading with Black Border off once;
  a .Frozen file from 2.1 loading; the release programs (menu, Power ON, Esc, Continue).
- Space Harrier: the band under the horizon that stays sky blue in every fourth frame is the
  game's own (its line interrupt runs late while it loads graphics with interrupts off); Mesen
  and a TV show it too.
- `sh build.sh rel21` and `rel20` still build the 2.1 and 2.0 programs byte for byte.

### Known differences
- Not modelled: the 8-sprites-a-line limit (all sprites are drawn), the VRAM window and register
  1 changed partway down the screen (Micro Machines' top rows, The New Zealand Story's score at
  60 Hz), register 0 changed partway down the screen.
- Border: a backdrop change in the bottom border's own lines; AGA takes the backdrop register's
  value once a frame.
- AGA: an occasional one-frame black flicker during play was seen on an A1200 in 1.2 (Micro
  Machines); not seen in 2.2's tests, cause never found. The thin line at the picture's left
  edge on bright screens (since 1.1) is gone: the column and border are the backdrop now.
- RTG on a PiStorm A1200: a short stall about every 1.4 seconds (55-72 ms), seen with every RTG
  program we tried, so most likely on the graphics driver's side.
- RTG, Double with the display at 50 Hz: about 4% of frames miss the blank (a small judder), as
  in 2.0. At 60 Hz it is clean. Workaround: Single, or 60 Hz output.

## 2.1 (1 December 2026)

### The RTG program
- The screen mode the game plays in can be chosen (`AMG_RTGMODE`, `src/AmgRtgMode.asm`, with
  rtg-framework's `src/rtgmode.s`). Display > RTG mode > Pick mode... opens the ASL screen mode
  requester with the usable modes only (a 16-bit format the program draws, at least 256x224);
  Automatic goes back to the Screen setting (Sharp or Bigger). The choice is written to
  `AmiMasterGear.config` as `RtgMode` at once and used from the next Power ON. `RTGMODE=AUTO`,
  `RTGMODE=<w>x<h>` or `RTGMODE=$<ModeID>` as a ToolType of the RTG icon or a Shell word wins
  over it. A saved mode the board no longer has is passed over (the config keeps it). The
  picture goes in the middle of the mode at the largest whole-number scale that fits. A chosen
  mode that does not open: the automatic one is used for the rest of the run and the menu's
  title says so ("RTG 800x600 did not open: Automatic used."). The menu keeps its own size.
- The TMS9918 picture modes are drawn (`AMG_RTGTMS`, `src/AmgRtgTms.asm`): the text mode,
  Graphic II and the TMS sprites, the modes the AGA program draws, a line at a time as the VDP
  does, in the TMS's fixed colours. Black Sea Treasure Hunters plays on RTG (2.0: black).
- Display menu (`AMG_DISPMENU`), in the big and the classic menu: RTG mode, then Black Border
  (Amiga-B), Show fps., Video Emulation and Screen mode on exit, moved from Options. The same
  keys, ticks and prefs as before. The submenus open at their item's right edge, clear of its
  text.
- Big menu:
  - Full-size close and depth gadgets in the title bars (`AMG_BIGGADS`); in 2.0 they were thin
    slivers under the tall title bar.
  - Screen Options in four rows, Screen:, GFX Refresh:, Scanlines:, Style:, the labels in one
    column and the selectors at one x and width (`AMG_NOSPRROW`, `AMG_BIGLAYOUT`,
    `AMG_COLONS`). SPR Refresh is no longer shown there: its value stays in the prefs and is
    saved as before, and the classic menu still shows it.
  - Cartridge: its rows level with Screen Options', ROM: and RAM: in wider fields, and the Game
    Gear / Master System selector as the fourth row, labelled System: (`AMG_MODEROW`). Insert
    still sets it from the file's extension. The cartridge name is cut at 29 characters (33).
  - Cartridge and Screen Options one row (16 lines) taller than Juan's boxes, not 24 lines,
    their rows at his spacing; the space saved goes between the groups (`AMG_BIGCOMPACT`).
- Config writes (`AMG_CFGBIG`): the menu writes Scanlines, ScanlineStyle and RtgMode into
  `AmiMasterGear.config`, reading the whole file first. 2.0 read at most 2047 bytes and skipped
  the write without a word when the file was longer: its sample config (2002 bytes) worked, but
  a few added lines stopped Scanlines and Style being kept. Both readers (the menu's and the
  start-up one, 4095 bytes in 2.0) now take up to 16383 bytes. When the file can't be read, is
  too long or can't be written (write-protected, locked), Juan's error window says
  "AmiMasterGear.config not saved" or "AmiMasterGear.config too big". A missing config is made
  with the line, as before. The sample config has an `RtgMode = Auto` line (2556 bytes).

### Both programs
- Submenu ticks follow the pick (`AMG_TICKFIX`). Since v0.8, Screen mode on exit (No Change /
  Force to PAL / Force to NTSC) and Country Code (European / Japanese) set their ticks one item
  early, in Country Code and in xpk for save, so ticks piled up and the wrong choice showed;
  Force to NTSC also set a bit at address 12 (low memory) through an item that does not exist.
  Each submenu now ticks its own choice, and a missing item is skipped.
- The Game Gear / Master System selector starts at the choice saved with Save Prefs
  (`AMG_SYSROW`); v0.8 always started it at Game Gear, and Power ON read that back over the
  saved choice. Without prefs it starts at Game Gear as before. Insert still sets it from the
  extension (.sms, .gg), so the saved choice decides only for other extensions.
- Titles, About and the version string say 2.1 (`AMG_V21`); About says "(December 2026)".

### Checked
- On an A1200 with a PiStorm (Emu68), HDMI 1080p60, the RTG program: Black Sea Treasure Hunters
  in the TMS modes, and in a mode picked with Pick mode... (the board's modes listed); the
  Display menu and its ticks; the big menu's layout; Silver Valley (.sms) and GG Aleste 3 (.gg,
  run as a Game Gear from its extension); Scanlines On and Blended kept across a restart; System
  set to Master System with Save Prefs, kept after a restart; Sonic the Hedgehog; the 2.1 titles.
  The AGA program: the 2.1 titles and About.
- In WinUAE: Black Sea Treasure Hunters on RTG against Mesen 2 with the same presses, every LCD
  pixel the same colour (start-up menu, title, intro, game with sprites); the RTGMODE= word, the
  saved mode and Auto in each order; the ticks in the big menu, the classic menu and the AGA
  program's Options (three rounds of picks); config writes (a read-only and a 19249-byte file
  give the message and stay unchanged, a missing file is made); the System selector across
  restarts; the big menu at 1920x1080 and 1280x720.
- `sh build.sh rel20` still builds the 2.0 programs byte for byte.

### Known differences (RTG)
- Double with the display at 50 Hz: about 4% of frames miss the blank and show a frame late (a
  small judder), as in 2.0. At 60 Hz it is clean. Workaround: Single, or 60 Hz output.

## 2.0 (28 November 2026)

Two programs: **AGA** (the 1.3 program, titles saying 2.0: `AMG_V20`) and **RTG**, new. The old
single program was called AmiMasterGear.

### The RTG program
- The game on a 16-bit Picasso96 screen, for PiStorm-class machines (`AMG_RTG`, `src/AmgRtg.asm`).
  The program draws the Master System's picture mode line by line as the emulated beam leaves
  each line, from the video RAM, registers and palette as they are then, so mid-frame changes
  show where the game makes them; only lines that changed since the last frame are copied. None
  of the AGA drawing runs.
- Speed from a CIA-B timer at the console's rate (59.92 Hz NTSC, 49.70 Hz PAL), never from the
  display's refresh. Frame skip as in the AGA program.
- Screen: Sharp (default) opens 960x540, exactly half of 1080p, with the Master System at 2x and
  the Game Gear at 3x (`AMG_RTGHALF`); Bigger opens the mode the picture fills best and leaves
  the rest to the graphics board's scaler.
- Scanlines (`AMG_RTGSCAN`): the seven settings of Arnold, in its order and words: Off, Hard
  25%, Hard 50%, Hard 75%, Blended light, Blended, Blended strong. Hard darkens the lower half of
  each game line's rows; Blended averages the line with the next one, then darkens (rounded
  down, as Arnold). Hard costs 2-5% of a frame, Blended 7-11% (WinUAE).
- Buffering (`AMG_RTGDBUF`, `AMG_DBUFDEF`): Double, the default, draws each frame to a hidden
  page and shows it with a pan timed 5 ms before the display's next vertical blank (its period
  and phase measured at open; every pan's return re-anchors it). Single draws straight to the
  screen.
- Settings in `AmiMasterGear.config` in the program's drawer (`Screen`, `Scanlines`,
  `ScanlineStyle`, `Buffering`, `Menu`), or the RTG icon's ToolTypes `RTGSCREEN=`,
  `SCANLINES=`, `SCANLINESTYLE=`, `BUFFERING=`, which win (`AMG_RTGCFG`, `src/AmgRtgCfg.asm`).
  A sample config is in the drawer.
- Without a usable Picasso96 mode the program runs as the AGA program.

### Big menu
- The menu opens at 1920x1080 (else 1280x720) on the graphics board (`AMG_BIGMENU`,
  `src/AmgMenu.asm`): Juan's GadTools menu scaled at open time, drawn in a pixel font at the
  screen's own size, with the logo and the pad pictures redrawn, and the selectors trimmed to
  the text's height. Without those modes: 640x270, else 640x256 (`AMG_RTGMENU`); `Menu = Classic`
  in the config asks for that one.
- Screen Options has Scanlines (Off / On) and Style (an OS 3.2 chooser pop-up, else a cycle
  gadget). A change is written to the config at once (other lines in the file are kept).

### Also in the RTG program
- Everything from 1.3 (`AMG_NOISESTOP`, `AMG_NAMECAP`).

### Checked
- On an A1200 with a PiStorm (Emu68), HDMI 1080p60: Micro Machines NTSC and PAL with Double (no
  tearing), Sonic with Scanlines On, Hard 50%, the big menu, the scanline settings kept in the
  config. At 1080p50: the frame timing logged in Micro Machines with Single and with Double.
- In WinUAE (uaegfx): every scanline setting matched a model of the maths pixel for pixel (56
  pictures); both release programs started from their icons to the menu (RTG: the big menu);
  the RTG program's release switches in a test build ran Sonic the Hedgehog on the Master
  System and the Game Gear, with Single and Double.
- `sh build.sh rel` still builds 1.3 byte for byte, `rel12` 1.2; the AGA program differs from 1.3
  only in its version texts (13 bytes).

### Known differences (RTG)
- Double with the display at 50 Hz: about 4% of frames miss the blank and show a frame late (a
  small judder). At 60 Hz it is clean. Workaround: Single, or 60 Hz output.
- The TMS9918 picture modes (Black Sea Treasure Hunters) are not drawn yet: black.

## 1.3 (27 November 2026)

### Sound
- The noise channel now restarts cleanly on a real Amiga when a game switches it between white
  noise (drums) and periodic noise (bass) (`AMG_NOISESTOP`). Paula only stops a channel at the
  end of the word it is playing, at the period it holds then. 1.2 set the new, much slower bass
  period before the stop, so the stop often came too late and the old white noise played on at
  the bass pitch: Jumping Jack'son's bass sounded rough and buzzy on the A1200. Now the channel
  is only restarted after Paula has really stopped: the fastest period goes in before the stop,
  the new one just before the restart, and the wait is the old period plus two lines (no longer
  capped at 40 lines; only on a white/periodic change). Heard on a real A1200. WinUAE stops a
  channel at once, so there it sounds as 1.2 did.

### Menu and files
- Picking a cartridge whose file name is 65 characters or longer no longer corrupts the
  program (`AMG_NAMECAP`). Juan's BuscaExt copied the end of the name into a 72-byte buffer
  with no limit, so a long name wrote over the code behind it: the next Insert crashed
  (80000004 on the A1200) or hung. The bug dates from the original 0.8. Only the last 64
  characters are looked at now (the extension is all it needs); the hook takes the same 14
  bytes as before, so nothing in Juan's code moves. The same fix as AmiGameBoy 2.5.1.
- Titles say "AmiMasterGear 1.3" (`AMG_V13`).

### Checked
- On an A1200 with a PiStorm (AGA, Paula): Jumping Jack'son's bass recorded by line-in with the
  noise fix, and the 1.3 candidate run.
- In WinUAE: two cartridges in one session, the first with a 69-character name. 1.2 never
  loaded the second; 1.3 ran both. Noise recorded from 1.2 and 1.3 in five Master System games
  (Jumping Jack'son, Sonic the Hedgehog, Streets of Rage, R-Type, Power Strike II): overall
  level within 0.05 dB in every band, no more different than two takes of 1.2.
- `sh build.sh rel12` still builds the 1.2 release byte for byte.

## 1.2 (25 November 2026)

### Picture
- The Master System II and Game Gear's 224-line picture (Mode 4 with M1 and M2 set) is shown:
  224 lines, the name table at $x700 with 32 rows, the vertical scroll wrapping at 256, sprites
  down to line 224 with no $D0 end marker, and the frame interrupt after line 224. Micro
  Machines (Master System and Game Gear) and Micro Machines 2 (Game Gear) race in it; in 1.1
  their track wrapped. The tall picture starts 32 lines higher on the Amiga screen, so its
  bottom edge, and every 192-line game, stay where they were. PAL and NTSC.
- Overlapping sprites are drawn as the console draws them: where two overlap, the one earlier
  in the sprite table shows. v0.8 and 1.1 mixed the two sprites' colour numbers, so the cars
  and boats in Micro Machines (Master System and Game Gear) came out grey; they now have their
  colours. This is v0.8's own "Sprites Priorities" (Options,
  Video Emulation), now on by default.
- Background tiles marked "in front of sprites" now cover the sprites, as on the console:
  Defenders of Oasis' dialogue boxes no longer have townspeople or pictures drawn over their
  text, and its title menu's highlighted line is readable. This is v0.8's own "Background
  Priorities" (Options, Video Emulation), now on by default.
- A prefs file saved by 0.8 or 1.1 gets both priority options switched on when it is loaded;
  everything else in it is kept. 1.2 marks the files it saves (in bytes 0.8 and 1.1 leave
  alone, so they still load them), and a 1.2 file keeps the user's choice, off included.

### Pads and keyboard
- Without a prefs file Port 2 starts on CD32 Joypad (1.1: Keyboard Only). Saved prefs still
  win; the keyboard works in every mode.
- Del gives one Pause per press. 1.1 gave two, whatever the Joy-Control setting: the game
  paused and carried straight on.
- Player 2: setting Joy-Control's Port 1 to CD32 Joypad or KTRL CD32+ turns player 2 on (Master
  System). In 1.1 port 1 was read only with "JoyStick 2 ON" ticked in the Options menu, so a
  CD32 pad in port 1 did nothing. With Amiga JoyStick or Keyboard Only on port 1, "JoyStick 2
  ON" is still needed (the mouse lives in port 1).

### Sound
- Periodic noise (the kick drum and bass in many homebrew games, such as Jumping Jack'son) is
  about 5.5 dB louder, back in balance with the tunes and the white noise as on the console
  (fully from the chip's third volume step down; the two loudest steps as far as Paula allows).

### Menu
- The Help page shows the CD32 buttons as they are since 1.1 (red = 1, blue = 2, green =
  Pause, yellow = Start, Play = Pause and Start, shoulders = back to the menu; KTRL CD32+:
  forward = Pause and Start, reverse = back to the menu) and the keyboard's buttons.
- Titles say "AmiMasterGear 1.2".

## 1.1 (pre-release, 23 November 2026)

The first community version, by Juan Antonio Gómez Gálvez and z00p.

### Cartridges
- Cartridges of any size up to 4 MB load. v0.8 refused any size that was not a multiple of
  32 KB ("Invalid Cartridge size!!"): 16 KB and 48 KB homebrew cartridges, Jumping Jack'son
  (208 KB).
- Codemasters cartridges: Micro Machines (Master System and Game Gear) and Micro Machines 2
  (Game Gear) run. v0.8 showed a black screen or garbage.
- Bank switching written through the IX and IY registers, and with the SET and RES
  instructions, now reaches the cartridge's mapper, as on the console. Many newer homebrew
  games switch banks that way: Electronic Dreams and Razing Core (black screen in v0.8), The
  Sword of Stone (wrong tiles on every screen) and Frontier Force (green bars) now run
  properly.
- Two banks of cartridge RAM instead of one. Shining Force: The Sword of Hajya starts (black
  screen in v0.8). Its battery file keeps both banks (32 KB); other games' files stay 16 KB.
  Defenders of Oasis and Royal Stone can now switch their battery RAM on and off.
- The console's 8 KB of RAM is mirrored at $E000-$FFFF, and the I/O ports answer over the
  whole range the console decodes, as on the console. Black Sea Treasure Hunters needs both.

### Picture
- Master System colours at full brightness: white is white (v0.8 drew it at 80%). Game Gear
  colours are unchanged.
- The TMS9918 text mode and Graphic II mode, with their sprites, are drawn. Black Sea Treasure
  Hunters plays (its menu was garbage in v0.8).
- The VDP status flags behave as on the console (v0.8 returned a made-up line flag and
  toggled the collision flag on each read). Black Sea Treasure Hunters no longer restarts.
- Writes to the VDP's registers also set its address, as on the console: no stray marks down
  the left edge of Ax Battler's intro.
- Realtime Palette Refresh is on by default, so colour changes partway down the screen show:
  the lower colour band of GG Aleste II's title is back.
- The screen is NTSC (60 Hz) by default: most games, and the Game Gear, are 60 Hz. PAL is the
  other Screen choice. Saved prefs still win.

### Sound
- The sound chip is followed as it works: a short "low bits only" note update no longer
  swallows the next command, so notes stay on pitch and the noise channel is no longer
  scrambled (Jumping Jack'son's music).
- Volumes in the chip's 2 dB steps (v0.8 had a straight line). The sound is a little louder.
- The noise channel plays at its own rate, and "periodic" noise (the bass in many homebrew
  games) has its own sound instead of hiss.
- Pitch checked against the Mesen emulator, in NTSC and PAL.

### Pads
- CD32 pads are read as in the other community emulators (a longer latch wait and a reader
  tested with KTRL pads): "CD32 Joypad".
- The fourth Joy-Control setting, v0.8's "Standard Joypad" (the same read as Amiga
  JoyStick), is now "KTRL CD32+": a slower read for the KTRL CD32+ and a Mega Multi adapter.
- CD32 buttons: red = button 1, blue = button 2, green = Pause, yellow = Start (Game Gear),
  Play = Pause and Start, either shoulder = back to the menu. On KTRL CD32+ the forward
  shoulder is Pause and Start and only the left shoulder goes back. v0.8 had Play = back to
  the menu and the shoulders as buttons 1 and 2.
- Pause gives one pause per press. v0.8 paused and unpaused on every frame while the pad's
  Pause button was held.
- Player 2's Play and green buttons pause too (v0.8 ignored player 2's Pause).
- The Joy-Control buttons read Port 2 (top: the joystick port, player 1) and Port 1 (the
  mouse port, player 2), the Amiga port each pad is read from.

### Menu and files
- Window, screen and About titles say "AmiMasterGear 1.1" and credit Juan Antonio Gómez
  Gálvez and z00p.
- The Insert and Frozen requesters open in the Cartridges and Frozen drawers beside the
  program when the drawers named in the prefs don't exist.
- A frozen game that can't be saved or loaded now gives a message ("Frozen file not saved!",
  "Frozen file not loaded!"); v0.8 ignored the error.
- PadTest.sms and PadTest.gg, our own pad test cartridges: each box fills while the console
  sees that input held.
