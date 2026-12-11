# AmiMasterGear

**AmiMasterGear 2.3, community version** (12 December 2026). Download: the LhA archive on the [Releases](https://github.com/z00p/AmiMasterGear/releases) page.

AmiMasterGear is a Sega Master System and Game Gear emulator for AGA Amigas and Picasso96
graphics boards, in 68020 assembly, by Juan Antonio Gómez Gálvez and z00p. It plays `.sms` and
`.gg` cartridge images with sound, battery saves, save states (frozen games in older versions) and CD32 pads. While
a game runs it takes over the machine.

No games are included. Bring cartridge images you may legally have.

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
Graphics' RAM item for what it saves. What changed is in [CHANGES.md](CHANGES.md).

## Running it

The release archive holds the AmiMasterGear drawer: the three programs, `AGA` (Juan's AGA
display), `RTG` (Picasso96) and `RTG AHI` (RTG with the sound through AHI), a sample `AmiMasterGear.config` for RTG, a Cartridges drawer (where
Insert opens, with the pad test cartridges PadTest.sms and PadTest.gg), a States drawer,
`ReadMe.txt`, `AmiMasterGear.guide`, `CHANGES.txt` and `NOTICE.txt`. The manual is
[docs/package/ReadMe.txt](docs/package/ReadMe.txt): requirements, keys and pads, saves and
the limits.

AGA needs an AGA Amiga with a 68020 or better and AmigaOS 3.0 or later. RTG needs a
PiStorm-class accelerator with Picasso96 and a 16-bit screen mode; on a PiStorm the HDMI rate
(50 or 60 Hz) is set at boot in Emu68's config.txt. RTG AHI also wants AHI 4.x or later with a
driver (Emu68's HDMI audio driver on a PiStorm); without it it plays on Paula. Tested on an A1200 with a PiStorm and in
WinUAE. Not supported: the FM sound unit and the PAL Master System II's 240-line
picture.

## Building

- Assembler: [vasm](http://sun.hasenbraten.de/vasm/), the 68k Motorola-syntax version
  (`vasmm68k_mot`, tested with 2.0f). Put it at `tools/vasmm68k_mot.exe`, have it on the
  PATH, or set `VASM`.
- `sh build.sh rel23` builds the three 2.3 programs, `build/rel23/AGA`, `build/rel23/RTG` and
  `build/rel23/RTGAHI` (released as `RTG AHI`); `sh build.sh rel22`, `rel21` and `rel20` the
  2.2, 2.1 and 2.0 programs byte for byte (`build/rel22/`, `build/rel21/`, `build/rel20/`).
  `sh build.sh rtg` builds the RTG program as a test build (its name, number and date in the
  titles; `BUILDNAME=` names it); `sh build.sh rtgahi` the RTG AHI program, `sh build.sh aga22`
  the AGA program the same way.
- `sh build.sh rel` builds the 1.3 program, `build/rel/AmiMasterGear`;
  `sh build.sh rel12` and `sh build.sh rel11` the 1.2 and 1.1 release programs byte for byte
  (`build/rel12/`, `build/rel11/`). The
  switches each sets are listed in `build.sh`.
- `sh build.sh` with no switches builds Juan's v0.8 unchanged.
- The vasm line, for reference, run inside `src/`:
  `vasmm68k_mot -devpac -nocase -m68020 -Fhunkexe -nosym -maxerrors=0 -DAMG_...=1 -o AmiMasterGear AmiMasterGear_Main.asm`
- `python tools/padtest_sms.py` builds PadTest.sms and PadTest.gg (needs
  [sjasmplus](https://github.com/z00m128/sjasmplus); set `SJASMPLUS` or have it on the PATH).
- `python tools/make_release.py` builds the three programs and the pad tests and stages the release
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
| `src/AmgAhi.asm`, `src/AmgAhiChip.asm` | 2.3: the RTG AHI program's sound: the AHI wiring and the SN76489 |
| `src/ahi/` | the AHI sound module (ahi-framework, MIT: `src/ahi/LICENSE`) |
| `src/AmgRtgMode.asm`, `src/rtgmode.s` | the RTG screen mode choice and its kit (MIT) |
| `src/AmgMenu.asm`, `src/rtgmenu.s` | the big RTG menu and its kit (MIT) |
| `src/AutoTest.asm` | test builds only (`-DAUTOTEST=1`), never in a release |
| `docs/package/` | the ReadMe and sample config that go in the archive |
| `release/icons/` | the program's icon |
| `tools/` | the pad test cartridge, the big menu's logo and the release staging |

The first commit is Juan's v0.8 source as he gave it; then versions 1.1, 1.2, 1.3, 2.0, 2.1, 2.2 and 2.3.

## Credit

- **AmiMasterGear:** Juan Antonio Gómez Gálvez (GUS Entertainment) and z00p (versions 1.1 to 2.3).
- **Icons and graphics** in Juan's original: Multivac.
- **CD32 pad read:** Afrotechmods / FAmiga.
- **RTG menu kit, Pixel font, RTG mode kit and AHI sound module:** z00p (MIT).
- **Thanks** (Juan's): Zener and Sandman.
- Juan's original was made with Devpac III (HiSoft) and GadToolsBox (Jaba Development).

## Licence

AmiMasterGear is freeware by Juan Antonio Gómez Gálvez. Versions 1.1 to 2.3, by z00p, are a community
update made and published with his permission. The CD32 pad read, the RTG menu and mode kits and the AHI sound module are
under the MIT licence.
See [NOTICE.md](NOTICE.md).

## Trademarks

Sega Master System and Game Gear are trademarks of Sega. This project is not affiliated with
or endorsed by Sega.

## Reporting problems

Open an issue with the game, the program (AGA, RTG or RTG AHI), the Joy-Control setting, and your machine: CPU or accelerator, or
emulator.
