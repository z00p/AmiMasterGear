AmiMasterGear @VERSION@
=================

A Sega Master System and Game Gear emulator for AGA Amigas and
Picasso96 graphics boards, in 68020 assembly, by Juan Antonio Gomez
Galvez and z00p. From 3.0 it also plays ColecoVision games.

Juan began AmiMasterGear in 1997 and made it freeware. In 2026 he gave
his sources (version 0.8) to the community. This community version,
@VERSION@, is built from them and published with his permission.

Version @VERSION@, 1 January 2027. New in 3.3.1: RTG games no longer stop
on a black screen with version 2.0 of Emu68's graphics driver
(VideoCore.card). The AGA program plays as in 3.3.

In 3.3, games read the video chip, set the scroll and switch memory
banks at the same moment as on the console, so split screens and status
bars stay steady. In the AGA program the picture is in the middle of a
60 Hz screen, and the dark grey band some displays showed above it has
gone. The AGA menu is in the middle too (at 50 Hz with an AGA Workbench
it stays at the top). 3.2 gave copying and searching memory, and a few
other things the console's Z80 processor does, the time they take on
the real machine. 3.1 made ColecoVision games run much faster, played
the Super Game Module from both speakers on Paula and made Load State
check the file first (see "Save states"). 3.0 brought ColecoVision
games, with the Super Game Module and MegaCart cartridges (see
"ColecoVision"). 2.5 made the RTG program's big menu fill the whole
width of a widescreen mode, with the labels in each group starting at
the left ("Menu = 4:3" in the config brings back the old layout). 2.4
brought a Sound menu in both programs, with AHI as a choice beside
Paula (the default), which replaced the separate RTG AHI program, and a
fix for the TMS9918 Graphic II picture on AGA. 2.3.1 fixed a hang in
RTG AHI with AHI's own Paula modes. 2.3 brought sound through AHI (over
a PiStorm's HDMI, for one), with the sound chip modelled in full and
the Game Gear's stereo, and fixed a short stall about every 1.4 seconds
in the RTG programs on a PiStorm. 2.2 brought the console's own frame
timing, the console and region taken from the cartridge, the Master
System's border in the game's backdrop colour, save states (called
frozen games before), and fixes for Back to the Future Part III,
Wolfchild, Gunstar Heroes on AGA, Sushi Nights and the noise after a
menu visit. 2.1 brought a choice of screen mode for the RTG program,
the TMS9918 picture modes on RTG and a Display menu. 2.0 brought the
RTG program, which shows the game on a Picasso96 screen (PiStorm), with
a big 1080p menu, scanlines and double buffering.

Two programs, one drawer:

  AGA      Juan's AGA display, as in 1.x. Any AGA Amiga with a 68020
           or better; a 68030/50 is enough.
  RTG      the game on a Picasso96 screen, with the big menu. PiStorm-
           class machines with Picasso96 (see "The RTG program").

Both play the sound on Paula, or through AHI if you choose it in the
Sound menu (see "The Sound menu").

Upgrading from 1.x: the old program is called AmiMasterGear. Unpacking
@VERSION@ over it leaves it in the drawer; delete it (and its icon) or
keep it. Shell scripts that start AmiMasterGear need the new names.
Upgrading from 2.x: unpacking over it can replace AmiMasterGear.config
with the sample (Scanlines Off); keep a copy of yours first. A 2.x
config works as it is (no RtgMode line: Automatic), and so does a
prefs file from 2.1 to 2.3.1 (see "Save states" and the Black Border
note in "The menu"). With an older prefs file the sound starts on
Paula. From 2.5 the big menu fills a widescreen mode's whole width;
add "Menu = 4:3" to your config if you prefer the old layout. A 2.x
config needs no ColecoVision lines: without them the defaults in the
sample config apply.
Upgrading from 2.3 or 2.3.1: RTG AHI is no longer in the package.
Unpacking over it leaves the old RTG AHI in the drawer; delete it (and
its icon) or keep it. To play through AHI in RTG, choose Sound > Sound
Output > AHI and Save Prefs.

While a game runs, AmiMasterGear takes over the machine (both programs).
Esc goes back to the menu.

No games are included. You need cartridge images (.sms, .gg and .col
files) of your own: copies you may legally have, for example dumps of
cartridges you own, or homebrew games whose authors allow it.


Requirements
------------
- An AGA Amiga (A1200, A4000 or an AGA FPGA core) with AmigaOS 3.0 or
  later. Without a 68020 or AGA the program says "MC68020+ and AGA
  required!".
- A 68020 or better. Tested on an A1200 with a PiStorm and in WinUAE.
  A 68030/50 runs every Master System and Game Gear game we measured
  at full speed, NTSC and PAL, with room to spare (Micro Machines, the
  slowest: 128% of full speed on NTSC, 156% on PAL); some ColecoVision
  games are slower (see "ColecoVision"). Measured in WinUAE set up to
  match a real Blizzard 030/50, not on a real 030.
- asl.library (part of AmigaOS).
- The RTG program: a PiStorm-class accelerator with Picasso96 and a
  16-bit screen mode. Tested on an A1200 with a PiStorm (Emu68) on
  HDMI, and in WinUAE (uaegfx). Without a usable Picasso96 mode it
  runs as the AGA program.
- Optional, for sound through AHI: a 68040 or better and AHI 4.x or
  later (ahi.device) with a driver, such as Emu68's HDMI audio driver
  on a PiStorm. Without them the programs play on Paula.


Installation
------------
Copy the AmiMasterGear drawer anywhere and keep the files together.
The drawer holds:

  AGA                  the AGA program
  RTG                  the RTG program
  AmiMasterGear.config the RTG program's settings (see "The RTG
                       program"); the big menu writes to it
  Cartridges           the Insert requester opens here: put your .sms
                       and .gg files in it, or browse to them anywhere.
                       PadTest.sms and PadTest.gg are in it.
  States               Load State and Save State open here
  ReadMe.txt           this text (AmiMasterGear.guide is the same)
  CHANGES.txt          what changed from version 0.8
  NOTICE.txt           credits, licences and trademarks

Save Prefs (Project menu) writes S:AmiMasterGear.prefs. A prefs file
saved by version 0.8 still works, but it keeps 0.8's settings: PAL
screen, Realtime Palette Refresh off. Delete S:AmiMasterGear.prefs to
start from the @VERSION@ defaults, then Save Prefs again.


Playing a game
--------------
Double-click AGA or RTG. In the menu choose Insert (or Insert
Cartridge in the Cartridges menu), pick a cartridge, then Power ON.
A .sms file runs as a Master System, a .gg file as a Game Gear.

  Esc or Help    back to the menu
  Continue       carries on with the game
  Power ON       starts the cartridge again
  Exit / Quit    leaves the program

The screen is NTSC (60 Hz) by default, as most games and the Game Gear
are. PAL (50 Hz) is the other Screen choice in the menu.

Games that switch to the taller 224-line picture of the Master System
II and Game Gear (Micro Machines, Micro Machines 2) get it: the picture
grows upwards, its bottom edge stays where the usual 192 lines end.


Keyboard
--------
The keyboard always works, whatever the Joy-Control setting.

  Cursor keys              up, down, left, right
  Space or Left Alt        button 1
  Left Shift or Left Amiga button 2
  Del                      Pause (Master System)
  Return                   Start (Game Gear)
  Esc or Help              back to the menu


Joysticks and pads
------------------
Joy-Control in the menu sets how each pad is read. The top button,
Port 2, is the joystick port (player 1); Port 1 is the mouse port
(player 2, Master System only). A CD32 pad in Port 1: set Port 1 to
CD32 Joypad (or KTRL CD32+) and player 2 is on. A joystick in Port 1:
set it to Amiga JoyStick and tick JoyStick 2 ON in the Options menu.
Without a prefs file Port 2 is set to CD32 Joypad. With a joystick,
pick Amiga JoyStick (on CD32 Joypad a plain joystick moves but does
not fire), then Save Prefs to keep it.

  Amiga JoyStick   directions, fire = button 1, second fire =
                   button 2. Pause and Start from the keyboard.
  Keyboard Only    the keyboard alone.
  CD32 Joypad      a CD32 pad (a KTRL CD32, or a PlayStation pad on a
                   CD32 adapter):
                     Red       button 1
                     Blue      button 2
                     Green     Pause
                     Yellow    Start (Game Gear)
                     Play      Pause, and Start on the Game Gear
                     Shoulders back to the menu
  KTRL CD32+       the same buttons read in a slower way, for the KTRL
                   CD32+ and a Mega Multi adapter in CD32 mode. Here the
                   right (forward) shoulder is Pause and Start (on a
                   Mega Multi that is the pad's C button: the adapter
                   never sends Start) and only the left shoulder goes
                   back to the menu.

Pause gives one pause per press, as the console's button does.

The pad test: PadTest.sms (Master System) or PadTest.gg (Game Gear), in
the Cartridges drawer. Insert it like a game. Each box fills while the
console sees that input held. The left column is player 1 (port 2),
the right column player 2 (port 1, Master System only). PAUSE lights
for half a second per press and NMIS counts the presses (in hex).
START is Game Gear only. The bottom line on the Master System shows
the raw ports (FF = nothing held).


Battery saves
-------------
Games with battery RAM keep it in a .sav file beside the cartridge,
with the cartridge's name (Game.sms, Game.sav). By default the file is
loaded when the cartridge goes in (Auto-Load Battery), and when you
leave a game whose battery RAM has changed the program asks before it
writes the file (Ask for Save Battery). Load, Save and Clear
RAM-Battery are in the Cartridges menu. Cartridges with two banks of
battery RAM (Shining Force: The Sword of Hajya) keep both: their file is
32 KB, other games' 16 KB.


Save states
-----------
Save State (Cartridges menu) writes the whole state of the running
game to a .state file; Load State brings it back. Older versions
called them frozen games: their .Frozen files load the same way. The
requester opens in the States drawer (or in a Frozen drawer from an
older version, if there is no States drawer). Until 2.2 the requester
opened in the AmiMasterGear drawer itself, so older saves are most
likely there (Parent in the requester). If the file can't be written
or read, the program says so ("Save state not saved!" / "Save state
not loaded!").

From 2.2, Load State puts the video chip's address back where it was
saved. Before, a state saved while a game was loading graphics came
back with its first tiles overwritten (Gunstar Heroes' sky). It also
restores the Z80's flag tables properly: 0.8 could leave later
arithmetic wrong until you quit.

From 3.1, Load State checks the file before it touches the running
game, and says why if it can't load it:

  State of another console!     a ColecoVision state while System shows
                                Master System or Game Gear, or the
                                other way round. Insert the game the
                                state belongs to first.
  State needs ColecoSGM = 1!    the game was using the Super Game
                                Module, and the config has it off.
  Save state is incomplete!     the file is cut off.

You can also insert a ColecoVision game and load its state without
choosing Power ON (3.0 ran it as a Master System game). States from
older versions still load.


ColecoVision
------------
From 3.0 both programs also play ColecoVision cartridges. The
ColecoVision has the same Z80, video chip and sound chip as the Master
System.

The BIOS: the console's 8 KB BIOS is needed and is not included. Put
your copy in the AmiMasterGear drawer as coleco.rom. To keep it
somewhere else, give its path in AmiMasterGear.config
("ColecoBIOS = Work:BIOS/coleco.rom") or as a BIOS= ToolType on the
icon (the ToolType wins). Without it the program says "ColecoVision
BIOS not found!" and the game screen stays black; Esc goes back to the
menu.

Cartridges: a .col file runs as a ColecoVision. So does a .rom or .bin
file that starts like a ColecoVision cartridge and has no Sega header.
The System row in the menu then shows ColecoVision; you can also set it
by hand. MegaCart cartridges (over 32 KB) work; the largest we tried is
512 KB.

The Super Game Module: the SGM is an add-on with 32 KB more RAM and a
second sound chip (an AY-3-8910). Many new games need it, and it is
fitted by default: games that don't use it never switch it on and run
as on a plain console. "ColecoSGM = 0" in AmiMasterGear.config takes
it away, for a console without it; most games that need it then show
their own "requires the Super Game Module" screen.

Sound: the console's sound chip plays on Paula as for the Master
System. With the SGM's chip in use, its three tones, noise and
envelope are mixed with the console's noise and third tone and played
from both speakers; the console's first tone stays on the left and its
second on the right. Through AHI everything goes into AHI's mix.

Keypads: the console's controllers have a 12-key keypad (0-9, * and
#) as well as two fire buttons. Many games use the keypad to start or
pick a skill level.

  Top row 1 to 0            keypad 1 keys 1-9, 0
  - and =                   keypad 1 * and #
  Numeric pad 0-9           keypad 1 (or keypad 2, see below)
  Numeric pad * and .       * and #
  Space or Left Alt         left fire
  Left Shift or Left Amiga  right fire

"ColecoNumpad = 2" in the config puts the numeric pad on player 2's
keypad; the top row stays player 1's.

A joystick's fire button is the left fire, a second fire button the
right. On a CD32 pad red and blue are the two fire buttons, and green,
yellow, Play and the forward (right) shoulder are keypad keys 1, 2, *
and #. "ColecoPadKeys" in the config changes them: four characters, in
the order green, yellow, Play, forward shoulder, each 0-9, * or #, or
- to keep that button's usual job (for example "ColecoPadKeys = 34-#").
A pad in port 1 works player 2's keypad. The left shoulder goes back
to the menu.

Save states work for ColecoVision games too, with the SGM's RAM and
sound chip.

Speed: on a PiStorm the games tried so far play at full speed. On a
68030/50 (AGA program, measured in WinUAE) most of the games measured
now do too: Galaxian went from 75% in 3.0 to about 127%, Alcazar from
88% to 120%, Knightmare SGM from 66% to 170%. The busiest are still too
slow there: Uridium SGM about 66%, Zanac SGM about 85% in places.

Not supported: the Super Action controller, the roller controller
(trackball), the steering wheel (Expansion Module 2), the Atari 2600
adapter (Expansion Module 1) and the ADAM computer. Sega's SG-1000,
which has the same chips, is not supported either.


The menu
--------
From version 0.8, unchanged: the Screen, GFX Refresh and SPR Refresh
choices (frame skip), Speed, V.Lines, Country Code, Black Border, the
cheat mode (Do Poke and Find Poke), Save Graphics, and XPK packing for
saves. In the RTG program Black Border, Show fps., Video Emulation and
Screen mode on exit are in the Display menu, and the big menu leaves
out SPR Refresh (see "The RTG program"). Realtime Palette Refresh
(Options, Video Emulation) is on by default in @VERSION@: games that
change colours partway down the screen show it (the GG Aleste II
title). Sprites Priorities (Options, Video Emulation) is on by default
from 1.2: where sprites overlap, the one the console shows wins, so the
cars and boats in Micro Machines have their colours. Turning it off
draws a little faster but mixes the colours of overlapping sprites.
Background Priorities (same menu) is on by default from 1.2 too:
background marked "in front" covers the sprites, as on the console
(Defenders of Oasis' dialogue boxes). Upgrading: prefs saved by 0.8 or
1.1 get both options switched on when loaded (the rest is kept); Save
Prefs keeps them. Prefs saved by 1.2 keep your choice.

From 2.1: the ticks in Screen mode on exit and Country Code show the
choice picked (since 0.8 they landed one item early and piled up). The
Game Gear / Master System selector starts at the choice saved with Save
Prefs (0.8 always started it at Game Gear); Insert still sets it from
the file's extension.

From 2.2: V.Lines is Auto by default, and the Z80 gets the console's
real frame: 262 lines at 60 Hz and 313 at 50 Hz, 228 cycles a line,
one frame interrupt a frame and the console's V counter. Screen picks
the console: Screen PAL is the 50 Hz Master System, Screen NTSC the
60 Hz one. The Game Gear is always the 60 Hz console (there was no
50 Hz Game Gear). Games that time themselves against the frame now run
as on the console (Back to the Future Part III needs the 50 Hz console
and locks up on the 60 Hz one, as on a real NTSC machine). Insert sets
Screen PAL for it when Cartridges > Auto-Detect Settings is ticked;
that PAL is the game's, not yours: Save Prefs keeps your own Screen,
and the next cartridge you Insert gets it back. A Screen you pick by
hand stays yours. V.Lines is a selector like Speed beside it: Auto,
or 289 for the 0.8 frame (289 lines' worth of Z80 time at 215 cycles a
line, as 2.1). It takes effect at Power ON and Continue, and Save Prefs
keeps it. Prefs saved by earlier versions (V.Lines 289) load as Auto.
Speed Fast doesn't keep to the console's frame: when the Amiga falls
behind, it gives the Z80 extra lines that the console doesn't have.

Also from 2.2: the Z80's stack is read through the cartridge's banks
like any other memory, and a push onto ROM is lost, as on the console.
In Back to the Future Part III the horse now shows (0.8 read the stack
from the wrong memory when a game pointed it into ROM).

Also from 2.2: the video chip's read-ahead buffer, as on the console.
When a game sets the chip up to read video memory, the chip fetches
the first byte straight away and moves the address on; each read
returns the byte fetched before it, and writes fill the buffer too.
Wolfchild (Game Gear): the title logo now shows properly (0.8 drew it
one byte out of place, as red and white blobs).

Also from 2.2, the AGA program: the picture is taken where the
console's visible lines end (line 168 on the Game Gear, 192 on the
Master System) instead of line 193, and a game that moves the sprite
table in the middle of the picture gets each part of the screen drawn
from its own table, as on the console. Gunstar Heroes now looks right
on AGA (0.8 mixed in the next frame's sprites, dropped the player and
garbled the status bar and the weapon icons). RTG already drew every
line as the console does.

Also from 2.2, the AGA program: lines the game draws with its display
switched off show the backdrop colour, as on RTG (Sushi Nights' title
no longer shows half built).

Also from 2.2: Cartridges > Auto-Detect Settings (ticked by default,
kept by Save Prefs). At Insert the console and Country Code come from
the cartridge: Black Sea Treasure Hunters (.gg) runs as the Master
System game it is, Sukeban Deka II as Japanese. Untick it to choose
them yourself.

Also from 2.2: Black Border (Display menu, Amiga-B) is off by default.
On a Master System the border round the picture, and the column some
games blank at the left edge, are the game's backdrop colour, as on a
TV, line by line, on both the AGA and the RTG screen (Space Harrier's
border turns green at the horizon). Tick it for a black border. A
prefs file saved by an older version loads with Black Border off
once; Save Prefs keeps your choice from then on. The Game Gear is
always black round its window (its screen shows nothing outside it).

Also from 2.2: after a visit to the menu (Esc and Continue, a new
Power ON or Load State) the noise channel plays the game's own noise
again. 2.0 and 2.1 played a duller, louder hiss until the game changed
its noise type (Out Run's engine and skids).

Also from 2.2: Project > Save Graphics' requester opens in a Battery
drawer next to the program if you make one, else in the program's own
drawer. Battery saves (.sav) are not affected: they stay next to the
cartridge.

From 2.3: Project > Save Graphics' third item is called RAM as Binary,
which is what it saves: the cartridge RAM and the console RAM, 32 KB,
as a binary file. Since 0.8 it was called VRAM as IFF. VRAM as Binary
below it saves the video memory.

From 2.4: the Sound menu (see "The Sound menu"). And if the drawer
the Insert requester remembers has gone (a folder deleted since the
prefs were saved, say), the requester opens in the program's own
drawer instead of the list of volumes. A GAMES=<folder> ToolType in
the program's icon names another folder for that.


The RTG program
---------------
RTG draws the game itself onto a 16-bit Picasso96 screen and leaves
the scaling to the display, so every console pixel is the same size.
It plays the same games as AGA, with the same menu, keys, pads, saves
and prefs (S:AmiMasterGear.prefs is shared). The game's speed comes
from the Amiga's timer, at the console's own rate (59.92 Hz NTSC,
49.70 Hz PAL), never from the display.

The menu: 1920x1080 when the graphics board has that mode, else
1280x720: Juan's menu drawn large, in a pixel font, with the logo and
the pad pictures redrawn. Without either mode it opens at 640x270 or
640x256 ("Menu = Classic" in the config asks for that one).

From 2.5 the big menu fills the whole width of the screen. The boxes
get wider, but the text, the logo and the pad pictures keep their size
and shape and sit in the middle of their boxes. Labels start at the
left of their group: System: and V.Lines line up under ROM:, as Screen
Options' labels do. The values stay centred. "Menu = 4:3" in the
config gives the old layout: a 4:3 area in the middle with dark sides.

The big menu's Screen Options has Screen, GFX Refresh, Scanlines (Off
or On) and Style. SPR Refresh is not shown there: its setting is kept
in the prefs and the classic menu shows it. Cartridge's fourth row,
System, is the Game Gear / Master System choice. Changing Scanlines or
Style writes AmiMasterGear.config at once; Save Prefs works as before
for everything else.

The Display menu (big and classic menu): RTG mode, then Black Border
(Amiga-B), Show fps., Video Emulation and Screen mode on exit.

RTG mode: Display > RTG mode > Pick mode... opens the screen mode
requester with the modes the program can use (16-bit, at least
256x224); Automatic goes back to the Screen setting. The choice goes
into AmiMasterGear.config at once (RtgMode) and is used from the next
Power ON. The picture goes in the middle of the mode at the largest
whole-number scale that fits. A mode the board no longer has is passed
over; a mode that won't open gives Automatic for the rest of the run,
and the menu's title says so. The menu keeps its own size. If the
config can't be written (write-protected, locked, or over 16 KB) a
message says so.

The display's refresh rate: on a PiStorm the HDMI output mode (50 or
60 Hz) is set at boot in Emu68's config.txt, not by the program. A
game at a different rate from the display has frames dropped (NTSC on
50 Hz: one in six) or shown twice (PAL on 60 Hz). 60 Hz output suits
NTSC games and is the one to pick with Buffering = Double (see Known
differences).

Settings: in AmiMasterGear.config in the program's drawer (plain text,
"Key = Value" a line, any case; a missing line means the default), or
as ToolTypes in the RTG icon, which win over the file for that icon.

  Config line        ToolType        Values (default first)
  Screen             RTGSCREEN=      Sharp, Bigger
  RtgMode            RTGMODE=        Auto, <width>x<height>, $<ModeID>
  Scanlines          SCANLINES=      Off, On
  ScanlineStyle      SCANLINESTYLE=  50, 25, 75, blendlight, blend,
                                     blendstrong
  Buffering          BUFFERING=      Double, Single
  Menu               -               Classic, 4:3 (no line: the big
                                     menu across the whole width)
  -                  AHIMODE=        Off, Auto, <mode ID> (both
                                     programs; see "The Sound menu")

Screen: Sharp opens 960x540, exactly half of 1080p, with the Master
System at 2x and the Game Gear at 3x, so a 1080p display shows square
pixels. Bigger opens the mode the picture fills best and lets the
graphics board scale it: more of the display filled, a little softer.

Scanlines: the same seven settings as Arnold (Amstrad CPC emulator):
Off, Hard 25%, Hard 50%, Hard 75%, Blended light, Blended, Blended
strong. Hard darkens the lower half of each game line's screen rows by
25, 50 or 75%; Blended mixes the line with the one below first (softer).
The style is kept while Scanlines is Off. They show when the picture is
drawn at 2x or more (Sharp; Game Gear also in Bigger). Hard costs 2-5%
of a frame, Blended 7-11% (measured in WinUAE). "Scanlines = blend" (one
of the style words) also works, as in Arnold: On in that style.

Buffering: Double draws each frame out of sight and shows it in the
display's vertical blank, so fast scrolling does not tear. Single draws
straight to the screen: no missed blanks, but a tear can show in fast
movement.

From 2.3: on a PiStorm A1200 the RTG program no longer stalls for
55-72 ms about every 1.4 seconds. The pads and keyboard are read once
a chipset frame; that read now waits while the picture is flipped in
the display's blank and runs straight after it (up to about 5 ms
later). Before, the two met every 1.4 seconds and the flip missed 3
or 4 blanks.


The Sound menu
--------------
From 2.4 the AGA and the RTG program both have a Sound menu, after
Options, and AHI is a choice in both. (2.3 had a separate RTG AHI
program for that.)

  Sound Output  Paula: the Amiga's own sound chip. The default.
                AHI: through AHI, on an AHI sound card or the
                PiStorm's HDMI audio. Greyed below a 68040 (on a
                68030 the game can't spare the time).
  AHI Mode      the first line shows the mode in use, for example
                "AHI: UAE :16 bit HIFI Stereo++", or "AHI default".
                Pick AHI Mode... opens AHI's mode requester; picking
                a mode also sets Sound Output to AHI, and Cancel
                changes nothing. Automatic uses AHI Prefs' default
                mode. Greyed while Sound Output is Paula.

Changes take effect at the next Power ON or Continue. Save Prefs
keeps them (an older prefs file loads as Paula).

Tip: on a PiStorm's HDMI audio, the low latency mode plays more
smoothly.

AHI on the AGA screen is untested. With the PiStorm's HDMI sound
(Emu68 HDMI modes) it's only heard if the AGA picture also goes out
through that HDMI; other AHI drivers (WinUAE, sound cards) play as
normal. With an Emu68 HDMI mode the AGA program says so in a requester
when you choose AHI or pick the mode, and while AHI is the choice the
menu title reads "Sound: AHI (AGA: heard only with the AGA picture on
the PiStorm HDMI)".

AHIMODE=OFF|AUTO|<mode ID> (a ToolType of the program's icon, or a
word on the Shell line) wins over the saved setting for that run; a
choice in the menu replaces it until you quit. OFF is Paula, AUTO is
AHI with AHI Prefs' default mode, $001F0012 (or 0x001F0012) is AHI
with that mode; a mode that is gone gives the saved one, then the
default. From a Shell: RTG AHIMODE=OFF

After a game that should have used AHI, the menu's title bar says
what the sound played on:

  Sound: AHI: <mode name>
  Sound: Paula (no ahi.device)
  Sound: Paula (the AHI mode didn't open)
  Sound: Paula (AHI stopped, Paula took over)
  Sound: Paula (AHI mode too slow: pick a low latency mode)
  Sound: Paula (AHI needs a 68040 or 68060)
  Sound: Paula (an AHI Paula mode: Paula plays direct)


Sound through AHI
-----------------
With Sound Output on AHI, the program plays the console's sound chip
(the SN76489) itself, modelled as the Mesen emulator models it: the
three tones and the noise channel with its shift register (white and
periodic noise), the chip's 2 dB volume steps, each write to the chip
at its place in the frame, mixed in 16-bit stereo at 48 kHz, each
channel smoothed over each output sample, through Mesen's output
filter. The Game Gear's stereo works: each channel left, right or
both, as the game sets it (Gunstar Heroes); the Master System plays
every channel in the middle. On Paula the tones are square waves and
the noise comes from samples, with the channels fixed to the left or
right speaker.

AHI's own Paula modes (paula.audio) play on Paula direct, which is
what those modes would do anyway (from 2.3.1).

Measured on an A1200 with a PiStorm in 2.3, on RTG: the sound within
0.7 dB of Mesen's in every frequency band, and the sound mixing about
1.7 to 1.9% of a frame.


Not supported
-------------
- The FM sound unit (YM2413).
- The 240-line picture of the PAL Master System II (no game we tested
  uses it).
- Light gun, paddle, 3-D glasses, the Game Gear link cable.
- Cartridges over 4 MB.
- The RTG program: no screen surround or LCD blend yet.


Tried on real hardware
----------------------
On an A1200 with a PiStorm, AGA screen, sound from Paula: the 224-line
picture (Micro Machines on the Master System and Game Gear, Micro
Machines 2 on the Game Gear, NTSC and PAL), the sprite colours and the
background priority (Micro Machines, Defenders of Oasis, Sonic, Shinobi,
Wonder Boy III), Alex Kidd, Columns, GG Aleste II, the Help page, Pause
from the Del key, battery saves (Shining Force, Defenders of Oasis),
frozen games, Black Sea Treasure Hunters, CD32 pads in both ports (a
KTRL CD32 and a PlayStation pad on a CD32 adapter, with PadTest), the
drums in Jumping Jack'son, and prefs from 1.1 getting both priority
options switched on. Not tried on hardware: the Port 2 default without
a prefs file (WinUAE only). 1.3: Jumping Jack'son's bass recorded by
line-in from the A1200 with the noise fix, and the 1.3 candidate run
there. The long-name fix was tested in WinUAE (a second Insert after a
69-character name).

No real 68030 was to hand: its speed is the WinUAE measurement only.

2.0, the RTG program, on an A1200 with a PiStorm (Emu68), HDMI 1080p60:
Micro Machines NTSC and PAL with Buffering = Double (no tearing), Sonic
with Scanlines On, Hard 50%, the big menu, and the scanline settings
kept in the config. At 1080p50: the frame timing logged with Single
and with Double (Micro Machines).

2.1, RTG, same machine at 1080p60: Black Sea Treasure Hunters in the
TMS modes and in a mode picked with Pick mode..., the Display menu and
its ticks, the big menu, Silver Valley (.sms), GG Aleste 3 (.gg),
Scanlines and Style kept across a restart, the System choice kept by
Save Prefs, Sonic. AGA: the 2.1 titles and About.

2.2, both programs, same machine (RTG at 1080p60, AGA on the native
output), with the test builds the release was made from: the border in
Power Strike II, Shinobi World, Phantasy Star, Micro Machines and
Space Harrier, with Black Border on and off; the Game Gear black round
its window (Gunstar Heroes); Save State and Load State in each drawer;
a battery save loaded from next to the cartridge (Sushi Nights); Out
Run's noise after a menu visit; on AGA, Micro Machines at 50 Hz with
Black Border off (titles, a boat race, the Qualified screen); the RTG
border at 1280x720, 1920x1200 and Automatic, with scanlines; settings
from the cartridge (Black Sea Treasure Hunters, Wolfchild, GG Aleste
3, Sukeban Deka II, Back to the Future Part III at 50 Hz, Sonic at 60
and 50 Hz, V.Lines Auto and 289); Back to the Future Part III's horse
and title, Wolfchild's logo, Gunstar Heroes on AGA. In WinUAE only: a
2.1 prefs file loading with Black Border off once, a game writing its
battery save, loading a .Frozen file from 2.1.

2.3, same machine at 1080p60, with Emu68's HDMI audio driver at 48 kHz
for AHI: the RTG AHI program's sound recorded from the HDMI in 30
seconds of Gunstar Heroes, Out Run, Sonic and Streets of Rage 2
(clean, within 0.7 dB of Mesen in every band, the Game Gear's stereo
as Mesen's, mixing 1.7-1.9% of a frame), and the stall fix in the RTG
program (Sonic, Gunstar Heroes, Out Run: 22-23 stalls in 30 seconds
before, none after) and in RTG AHI (Gunstar Heroes: none).
Then the release programs played on the same A1200: RTG AHI with Out
Run, Sonic, Gunstar Heroes and Streets of Rage 2 (sound through the
HDMI, Esc and Continue), RTG and AGA with Sonic and Out Run, and the
Save Graphics and About menus.

2.3.1, same machine: RTG AHI with AHIMODE=$00020009 (Paula 8 bit
stereo), Out Run with sound from Paula, Esc and Continue several
times (2.3 hung at the first Continue); RTG AHI from its icon with
the HDMI audio driver, R-Type, Esc and Continue.

2.4, same machine, with the Sound menu test builds the release was
made from: the Sound menu in both programs, Paula and AHI, Sonic
through Emu68's HDMI audio on RTG, AHI and its mode kept by Save Prefs
across a restart, Pick AHI Mode... on the classic and the big menu,
the AGA warning requester, AGA with AHI's Paula 14 bit mode, and a
long mode name shown in full in the AHI Mode submenu. The Graphic II
fix was tested in WinUAE. Not tried on hardware: AHI heard on the AGA
screen, and Insert when the drawer it remembers has gone.

2.5, same machine at 1080p, with test build 252 (RTG), which the
release was made from: the whole-width menu with the labels at the
left, the longest AHI mode name ("Emu68 HDMI:HiFi 24 bit stereo 48 kHz
(low latency)") in full in the AHI Mode submenu, and Alex Kidd through
AHI and back to the menu, the title bar saying "Sound: AHI: Emu68
HDMI:16 bit stereo 48 kHz (low latency)". In WinUAE only: the menu at
1280x720 and "Menu = 4:3".

3.0, same machine, with test builds 257 (AGA) and 258 (RTG), which
the release was made from: Donkey Kong Junior at normal speed on both
programs; King's Valley (Super Game Module) on AGA with its sound on
Paula, and on RTG through Emu68's HDMI audio at 16 bit, 48 kHz; Spy
Hunter on RTG with clean screen edges; a KTRL CD32 pad's green button
as keypad key 1, starting the game. The Super Game Module's sound on
Paula was compared by ear with MAME's. In WinUAE only: the
ColecoVision test set (74 games) against MAME and Mesen, and the
68030 speeds.

3.1, same machine, with the release programs: Knightmare SGM with its
sound on Paula from both speakers, Operation Wolf and Uridium. On a PC
only: 198 cartridges against 3.0, the save state changes and the 68030
speeds.

3.2, on a PC only: 171 cartridges compared with the Mesen emulator,
frame by frame, and in WinUAE the menu and Sonic (AGA and RTG), Donkey
Kong (AGA), GG Aleste 3 and Smurf Rescue (RTG).

3.3, on the A1200 with a PiStorm, with the test builds the release was
made from. RTG: Power Strike II, Astro Force, Out Run and Gunstar
Heroes. AGA: Sonic, R-Type, R-Type SGM (ColecoVision) and GG Shinobi
II. On a PC: 171 cartridges compared with the Mesen emulator, frame by
frame.

3.3.1, on the A1200 with a PiStorm (Emu68 26.0, VideoCore.card 2.0), with
the test build the release was made from: Wonder Boy III on RTG, which
stopped in 3.3, on Paula and AHI, and Esc and Continue. In WinUAE: Sonic
and a Game Gear game, with a stand-in for that driver.


Known differences
-----------------
- Sprite collisions in the Master System's own picture mode are still
  reported as version 0.8 did (a flag that changes on each read), not
  from the sprites.
- AGA: an occasional one-frame black flicker during play was seen on
  an A1200 in 1.2 (Micro Machines); not seen since, cause never
  found.
- RTG, Buffering = Double with the display at 50 Hz: about 4% of frames
  miss the display's blank and show a frame late, a small judder. At
  60 Hz it is clean. Workaround: Buffering = Single, or 60 Hz output.
- Not modelled: the 8-sprites-a-line limit (all sprites are drawn),
  the video memory window and register 1 changed partway down the
  screen (Micro Machines' top rows, The New Zealand Story's score at
  60 Hz), register 0 changed partway down the screen.
- Border: a backdrop change in the bottom border's own lines is not
  shown; the AGA program takes the backdrop register once a frame.
- ColecoVision: a 64 KB Boxxle image that has its header in the first
  bank, not the last as a MegaCart does, does not start. The Super
  Action controller and the roller controller are not supported.
- ColecoVision on a 68030/50: the busiest Super Game Module games run
  below full speed (Uridium SGM about 66%, Zanac SGM about 85% in
  places).


Credits
-------
- Juan Antonio Gomez Galvez: AmiMasterGear, the program and emulation.
- z00p: the community version @VERSION@, the RTG program and big menu
  (pixel font, menu kit and RTG mode kit), the AHI sound module.
- Multivac: icons and graphics in Juan's original.
- Afrotechmods / FAmiga: the CD32 pad read.
- Juan's thanks: Zener and Sandman.
- Juan's original was made with Devpac III (HiSoft) and GadToolsBox
  (Jaba Development).


Licence
-------
AmiMasterGear is freeware by Juan Antonio Gomez Galvez. Version
@VERSION@, by z00p, is a community update, made and published with his
permission. The CD32 pad read, the menu kit, the RTG mode kit and the
AHI sound module are under the MIT licence (NOTICE.txt). It comes with
no warranty.

Sega Master System and Game Gear are trademarks of Sega. ColecoVision
is a trademark of its owner. This project is not affiliated with or
endorsed by Sega or the owner of ColecoVision. Games are not included;
they are copyright of their owners.


Source and problems
-------------------
The source is at https://github.com/z00p/AmiMasterGear. Please report
problems there (Issues) with the game, the program (AGA or RTG), the
Sound Output and Joy-Control settings, your machine (CPU or
accelerator, or emulator) and what you saw.
