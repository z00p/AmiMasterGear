# AmiMasterGear

**AmiMasterGear 3.3.1, community version** (1 January 2027). Download: the LhA archive on the [Releases](https://github.com/z00p/AmiMasterGear/releases) page.

AmiMasterGear is a Sega Master System, Game Gear and ColecoVision emulator for AGA Amigas and
Picasso96 graphics boards, in 68020 assembly, by Juan Antonio Gómez Gálvez and z00p. It plays
`.sms`, `.gg` and `.col` cartridge images with sound, battery saves, save states (frozen games in
older versions) and CD32 pads. While a game runs it takes over the machine.

No games are included, and neither is the ColecoVision BIOS. Bring cartridge images you may
legally have.

## History

Juan began AmiMasterGear in 1997 and made it freeware; his sources are version 0.8 (12
December 1999). In 2026 he gave them to the community. This is a community update, released
with his permission. Version 1.1 keeps his program and menu and fixes what kept games from
running: cartridges of any size, the Codemasters mapper, bank switching as newer homebrew
does it, two banks of cartridge RAM, the TMS9918 text mode, the sound chip, full-brightness
Master System colours and the CD32 pad. Version 1.2 adds the Master System II and Game Gear's
224-line picture (Micro Machines). Version 1.3 makes the noise channel start cleanly on a real
Amiga and fixes a crash after picking a cartridge with a very long file name. Version 2.0 adds the RTG
program: the game on a Picasso96 screen for PiStorm-class machines, a big 1080p menu, Arnold's
seven scanline settings and double buffering. Version 2.1 lets the RTG program play in a screen mode of
the user's choice, draws the TMS9918 picture modes on RTG (Black Sea Treasure Hunters), adds a Display
menu, tidies the big menu and fixes the menu's submenu ticks and the Game Gear / Master System selector
in both programs. Version 2.2 runs the console's own frame timing, takes the console and region from
the cartridge, draws the Master System's border in the game's backdrop colour (Black Border off by
default), renames frozen games to save states and fixes Back to the Future Part III, Wolfchild, Gunstar
Heroes on AGA, Sushi Nights and the noise after a menu visit. Version 2.3 adds a third program, RTG AHI, which
plays the sound through AHI (over a PiStorm's HDMI, for one) with the sound chip modelled in full and the Game
Gear's stereo, fixes the RTG programs' short stall about every 1.4 seconds on a PiStorm, and labels Save
Graphics' RAM item for what it saves; 2.3.1 fixes a hang in RTG AHI with AHI's own Paula modes. Version 2.4
adds a Sound menu to both programs, where AHI is a choice beside Paula (Paula is the default), so RTG AHI is
no longer needed; it also opens Insert's requester in the program's drawer when the drawer it remembers has
gone, and fixes the TMS9918 Graphic II picture on AGA. Version 2.5 widens the RTG program's big menu to
fill a widescreen mode, with the labels in each group at the left (`Menu = 4:3` in the config keeps the old
layout). Version 3.0 adds the ColecoVision: its BIOS from the user's own copy (`coleco.rom`), the Super Game
Module (more RAM and an AY-3-8910 sound chip, fitted by default), MegaCart cartridges over 32 KB, both
controllers' keypads on the keyboard and CD32 pads, and save states. Version 3.1 makes ColecoVision games much faster on a
68030, plays the Super Game Module from both speakers on Paula and checks a save state before loading it. Version 3.2 gives the Z80's
block instructions and interrupts the time they take on the console, so games keep in step with a real one. Version 3.3 does the
same for the moment a game reads the video chip, sets the scroll or switches a memory bank, and puts the AGA picture
(at 60 Hz) and the AGA menu in the middle of the screen. Version 3.3.1 fixes a black screen in the RTG
program with version 2.0 of Emu68's graphics driver. What changed is in [CHANGES.md](CHANGES.md).

## Running it

The release archive holds the AmiMasterGear drawer: the two programs, `AGA` (Juan's AGA
display) and `RTG` (Picasso96), a sample `AmiMasterGear.config` for RTG, a Cartridges drawer (where
Insert opens, with the pad test cartridges PadTest.sms and PadTest.gg), a States drawer,
`ReadMe.txt`, `AmiMasterGear.guide`, `CHANGES.txt` and `NOTICE.txt`. The manual is
[docs/package/ReadMe.txt](docs/package/ReadMe.txt): requirements, keys and pads, saves and
the limits.

AGA needs an AGA Amiga with a 68020 or better and AmigaOS 3.0 or later. RTG needs a
PiStorm-class accelerator with Picasso96 and a 16-bit screen mode; on a PiStorm the HDMI rate
(50 or 60 Hz) is set at boot in Emu68's config.txt. ColecoVision games need the console's 8 KB BIOS,
not included, as `coleco.rom` in the drawer (or a path in the config). Sound through AHI (Sound menu, both programs)
wants a 68040 or better and AHI 4.x or later with a driver (Emu68's HDMI audio driver on a PiStorm);
Paula is the default. Tested on an A1200 with a PiStorm and in WinUAE. Not supported: the FM sound
unit, the PAL Master System II's 240-line picture, and the ColecoVision's Super Action and roller
controllers.

## Building

- Assembler: [vasm](http://sun.hasenbraten.de/vasm/), the 68k Motorola-syntax version
  (`vasmm68k_mot`, tested with 2.0f). Put it at `tools/vasmm68k_mot.exe`, have it on the
  PATH, or set `VASM`.
- `sh build.sh rel331` builds the two 3.3.1 programs, `build/rel331/AGA` and `build/rel331/RTG`;
  `sh build.sh rel33` the 3.3 programs byte for byte (`build/rel33/`),
  `sh build.sh rel32` the 3.2 programs byte for byte (`build/rel32/`),
  `sh build.sh rel31` the 3.1 programs byte for byte (`build/rel31/`),
  `sh build.sh rel30` the 3.0 programs byte for byte (`build/rel30/`), `sh build.sh rel25` and `rel24` the 2.5 and 2.4 programs byte for byte (`build/rel25/`,
  `build/rel24/`).
  `sh build.sh rel231` and `rel23` build the 2.3.1 and 2.3 AGA and RTG programs byte for byte
  (`build/rel231/`, `build/rel23/`); their RTG AHI program (`RTGAHI`) now carries the newer AHI
  module, so 2.3's and 2.3.1's RTG AHI build byte for byte from tags v2.3 and v2.3.1.
  `sh build.sh rel22`, `rel21` and `rel20` build the 2.2, 2.1 and 2.0 programs byte for byte
  (`build/rel22/`, `build/rel21/`, `build/rel20/`).
  `sh build.sh snd` builds both programs as test builds (their name, number and date in the
  titles; `BUILDNAME=` names them), `sh build.sh coleco` the same with the ColecoVision; `sh build.sh rtg`, `rtgahi` and `aga22` build the older
  test programs the same way.
- `sh build.sh rel` builds the 1.3 program, `build/rel/AmiMasterGear`;
  `sh build.sh rel12` and `sh build.sh rel11` the 1.2 and 1.1 release programs byte for byte
  (`build/rel12/`, `build/rel11/`). The switches each one sets are listed in `build.sh`.
- `sh build.sh` with no switches builds Juan's v0.8 unchanged.
- The vasm line, for reference, run inside `src/`:
  `vasmm68k_mot -devpac -nocase -m68020 -Fhunkexe -nosym -maxerrors=0 -DAMG_...=1 -o AmiMasterGear AmiMasterGear_Main.asm`
- `python tools/padtest_sms.py` builds PadTest.sms and PadTest.gg (needs
  [sjasmplus](https://github.com/z00m128/sjasmplus); set `SJASMPLUS` or have it on the PATH).
- `python tools/make_release.py` builds the programs and the pad tests and stages the release
  drawer in `build/release/` (needs Pillow for the drawer and text icons). The archive is
  made with the Amiga's own `lha`.

## Layout

| Path | What |
|---|---|
| `src/AmiMasterGear_Main.asm` | Juan's emulator: Z80, VDP, sound, pads, the main loop |
| `src/AmiMasterGear_Menu.asm` | Juan's menu, loader, saves and prefs |
| `src/GadToolsBox/` | the menu's GadToolsBox source and generated code |
| `src/data/` | Juan's graphics (logo, panel, font, pad pictures) and noise sample |
| `src/Amg10.asm` | the community changes, each behind its own `AMG_` switch |
| `src/AmgRtg.asm`, `src/AmgRtgCfg.asm` | the RTG program's game screen and its settings |
| `src/AmgRtgTms.asm` | the TMS9918 picture modes on RTG |
| `src/AmgFrame.asm`, `src/AmgHdr.asm` | 2.2: the console's frame timing; settings from the cartridge |
| `src/AmgStack.asm`, `src/AmgRdAhead.asm` | 2.2: the Z80 stack through the banks; the VDP's read-ahead buffer |
| `src/AmgAgaLine.asm`, `src/AmgAgaBlank.asm`, `src/AmgAgaLcol.asm` | 2.2: the AGA picture's timing, display-off lines, left column and border |
| `src/AmgRtgHsl.asm`, `src/AmgBorder2.asm` | 2.2: RTG scroll and sprite patterns per line; the border in the backdrop colour |
| `src/AmgStates.asm`, `src/AmgFznAddr.asm`, `src/AmgNoiseVisit.asm` | 2.2: save states and Load State fixes; the noise after a menu visit |
| `src/AmgAhi.asm`, `src/AmgAhiChip.asm` | sound through AHI (2.3's RTG AHI, 2.4's Sound menu): the AHI wiring and the SN76489 |
| `src/AmgSndMenu.asm` | 2.4: the Sound menu, Pick AHI Mode..., the AGA warning, Insert's drawer check |
| `src/ahi/` | the AHI sound module (ahi-framework, MIT: `src/ahi/LICENSE`) |
| `src/AmgRtgMode.asm`, `src/rtgmode.s` | the RTG screen mode choice and its kit (MIT) |
| `src/AmgMenu.asm`, `src/rtgmenu.s` | the big RTG menu and its kit (MIT); 2.5: the whole-width layout |
| `src/AmgColeco.asm`, `src/AmgSt5.asm` | 3.0: the ColecoVision (BIOS, RAM, MegaCart, keypads, states); the fifth-sprite flag line by line |
| `src/AmgSgm.asm`, `src/AmgAy.asm` | 3.0: the Super Game Module and its AY-3-8910 |
| `src/AmgCvFast.asm`, `src/AmgCvSpr.asm`, `src/AmgCvFold.asm` | 3.1: the ColecoVision's background, sprites and RAM mirror, faster |
| `src/AmgAyFast.asm`, `src/AmgIdle.asm` | 3.1: the AY-3-8910, faster; a game's waiting loops in one step |
| `src/AmgFznCon.asm` | 3.1: Load State's checks |
| `src/AmgZtime.asm`, `src/AmgZtMac.asm` | 3.2: the Z80's block instructions at the console's cycles |
| `src/AmgIoEnd.asm`, `src/AmgMapCyc.asm`, `src/AmgOutEnd.asm` | 3.3: port reads, bank switches and scroll writes at the console's cycle |
| `src/AmgVPos.asm` | 3.3: the AGA picture's place at 60 Hz, and the strip above it |
| `src/AmgMenuPos.asm` | 3.3: the AGA menu in the middle of the screen |
| `src/AutoTest.asm` | test builds only (`-DAUTOTEST=1`), never in a release |
| `docs/package/` | the ReadMe and sample config that go in the archive |
| `release/icons/` | the program's icon |
| `tools/` | the pad test cartridge, the big menu's logo and the release staging |

The first commit is Juan's v0.8 source as he gave it; then versions 1.1, 1.2, 1.3, 2.0, 2.1, 2.2, 2.3, 2.3.1, 2.4, 2.5, 3.0, 3.1, 3.2, 3.3 and 3.3.1.

## Credit

- **AmiMasterGear:** Juan Antonio Gómez Gálvez (GUS Entertainment) and z00p (versions 1.1 to 3.3.1).
- **Icons and graphics** in Juan's original: Multivac.
- **CD32 pad read:** Afrotechmods / FAmiga.
- **RTG menu kit, Pixel font, RTG mode kit and AHI sound module:** z00p (MIT).
- **AY-3-8910:** the model follows MAME's (its levels and envelope).
- **Thanks** (Juan's): Zener and Sandman.
- Juan's original was made with Devpac III (HiSoft) and GadToolsBox (Jaba Development).

## Licence

AmiMasterGear is freeware by Juan Antonio Gómez Gálvez. Versions 1.1 to 3.3.1, by z00p, are a community
update made and published with his permission. The CD32 pad read, the RTG menu and mode kits and the AHI sound module are
under the MIT licence.
See [NOTICE.md](NOTICE.md).

## Trademarks

Sega Master System and Game Gear are trademarks of Sega. ColecoVision is a trademark of its
owner. This project is not affiliated with or endorsed by Sega or the owner of ColecoVision.

## Reporting problems

Open an issue with the game, the program (AGA or RTG), the Sound Output and Joy-Control settings, and your
machine: CPU or accelerator, or emulator.
