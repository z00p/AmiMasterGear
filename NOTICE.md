# Notice

- **AmiMasterGear** is by Juan Antonio Gómez Gálvez and z00p. It is freeware by Juan Antonio Gómez Gálvez (GUS Entertainment). Version 3.3.1, by z00p, is a community update, made and published with his permission: Juan gave his sources to the community to use as they want.
- **Icons and graphics** in Juan's original: Multivac.
- **CD32 pad read** (in `src/Amg10.asm`, `AmgCd32read`): z00p's ReadCD32Pads with FAmiga's changes by Afrotechmods, under the MIT licence below.
- **RTG menu kit** (`src/rtgmenu.s`, `src/rtgmenu_data.s`) and the **Pixel font** (`src/data/rmfont_*.bin`): z00p, under the same MIT licence (`src/rtgmenu.LICENSE`). The big menu's logo and pad pictures are those of Juan's original, redrawn at the menu's resolution.
- **RTG mode kit** (`src/rtgmode.s`, `src/rtgmode_data.s`, the screen mode choice): z00p's rtg-framework, under the same MIT licence.
- **AHI sound module** (`src/ahi/`: `sndahi.s`, `sndmode.s`, `sndthaw.s`; sound through AHI, from the Sound menu): z00p's ahi-framework, under the same MIT licence (`src/ahi/LICENSE`).
- **AY-3-8910** (the Super Game Module's sound chip, `src/AmgAy.asm`): z00p's code, after MAME's model of the chip (its level table and envelope).
- **Sega Master System** and **Game Gear** are trademarks of Sega. **ColecoVision** is a trademark of its owner. This project is not affiliated with or endorsed by Sega or the owner of ColecoVision.
- **Games** and the **ColecoVision BIOS** are not included. They are copyright of their owners. PadTest.sms and PadTest.gg are our own test cartridges (`tools/padtest_sms.py`).

## MIT licence (the CD32 pad read, the RTG menu and mode kits and the AHI sound module)

```
MIT License

Copyright (c) 2026 z00p

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

FAmiga's changes to the routine come with no conditions.
