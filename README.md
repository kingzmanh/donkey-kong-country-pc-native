# Donkey Kong Country — PC native

Donkey Kong Country (Super NES, 1994, USA version 1.0) running as a Windows program.
The game's own 65816 code is translated to C ahead of time by our recompiler (`tools/recomp.py`) and compiled into `dkc1.exe`; the console hardware (graphics, sound, DMA, timers) comes from the LakeSnes core.
No game data is included: you supply your own ROM.

| | |
|---|---|
| ![Title screen](docs/title.png) | ![One player, contest or team](docs/team.png) |
| ![Kongo Jungle map](docs/map.png) | ![Jungle Hijinxs](docs/jungle.png) |

Features: the original game, unchanged; two players on one PC or online (LAN and Radmin VPN, games found automatically); any controller SDL2 knows, chosen per player; exact-pitch sound; fullscreen.

## Install

Run `DKC-PC-Native-Setup.exe`. It asks for your own Donkey Kong Country (USA) version 1.0 ROM (`.sfc`, or `.smc` with a copier header), checks it and copies it into the game folder. Nothing else is needed.

Without the installer: put the ROM next to `dkc1.exe` as `Donkey Kong Country (USA).sfc` and start it. If the ROM is missing, the game asks you to pick the file.

The installer is built with Inno Setup: `ISCC installer\dkc1.iss`.

## Play

| SNES   | Keyboard    | Controller (by position) |
| ------ | ----------- | ------------------------ |
| D-pad  | arrows      | D-pad or left stick      |
| B / A  | Z / X       | bottom / right           |
| Y / X  | A / S       | left / top               |
| L / R  | D / C       | shoulders                |
| Start  | Enter       | Start                    |
| Select | Right Shift | Back                     |

| Key | Does |
|---|---|
| Alt+Enter | Fullscreen |
| F1 | Reset (off while online) |
| F2 | Console DAC filter on / off |
| Esc | Quit |

Saves go to `dkc1.srm` next to the exe, settings to `settings.ini`.
`dkc1.log` records the controllers found, the online status and sound statistics.

## Controllers

Each player picks a device in the **Controllers** menu at the top of the game window (Player 1 / Player 2):

- **Automatic** (the default): player 1 uses the keyboard plus the first free controller, player 2 the next free controller. With one controller it is player 1's; with two, each player gets one.
- **Keyboard**, or **Controller N** by name. Two controllers of the same model are listed as Controller 1 and Controller 2, so both players can use the same kind.
- A device belongs to one player: picking it for one player puts the other back on Automatic.
- A controller keeps its number until it is unplugged; controllers can be plugged in or out while playing.
- Online there is one player on each PC, so both choices control your own player.

Any controller SDL2 recognises works: Xbox, PlayStation, Switch Pro and the pads in its mapping list.

For two players on one PC, pick a 2-player mode on the game's own file-select screen, the same as on a Super NES.

## Online co-op

Online play is the game's own 2-player Team mode with the second player on another PC. Every PC needs the game with its own ROM.

1. One person opens the **Multiplayer** menu in the game window and picks **Host a game**. The dialog shows this PC's address (the Radmin VPN one when Radmin is running) with a Copy button, the port and the input delay. Windows may ask to allow the game through the firewall: allow it.
2. The other picks **Multiplayer > Join a game**. Games hosted on the same network or the same Radmin VPN network appear in the list by themselves and fill in the address; you can also type any address.
3. The game restarts on both PCs. The host is player 1 and keeps playing until the partner connects; the partner then receives the host's exact game state, so joining in the middle of a game works. Pick the 2-player Team mode on the file-select screen.

**Multiplayer > Leave and play offline** returns to a normal game. `Host Online.bat` and `Join Online.bat` open the same two dialogs before the game starts.

- Only the controls travel over the network (lockstep): both PCs run the whole game, so it plays at full quality. The input delay (3 frames, about 50 ms, by default) hides the network delay; both sides use the host's value.
- Every 2 seconds both PCs compare a hash of the game's memory; a difference shows as DESYNC in the window title.
- The partner's own save file is never overwritten.
- If the connection drops, both sides keep playing alone and the host waits for a new partner.
- A waiting host announces itself by UDP broadcast (port 7847) on every network adapter. The game connection is TCP port 7845 (changeable in the Host dialog); over the internet without Radmin VPN the host must forward it.

Command line: `dkc1.exe --host [PORT]`, `dkc1.exe --join IP[:PORT]`, `--delay N`, `--mp host|join` (dialog first).

## Build

Needs an MSYS2 MINGW64 shell and your ROM as `..\Donkey Kong Country (USA).sfc` (the folder above this one).

```
pacman -S --needed make mingw-w64-x86_64-gcc mingw-w64-x86_64-SDL2 python
make gen      # runs the recompiler on your ROM: writes gen/
make -j8
```

The generated C in `gen/` is made from the ROM, so it is not in this repository.
After you play, `coverage/play_*.txt` lists any code the interpreter had to run; `make gen && make -j8` folds it into the next build.

## How it is put together

| Part | What it is |
|---|---|
| `tools/recomp.py` | 65816 machine code to C (`gen/bank_XX.c`): parses the opcode bodies out of LakeSnes `cpu.c` and specialises each one for its address, operand bytes and M/X flag state |
| `third_party/LakeSnes` | The console: PPU, APU/S-DSP, DMA, timers, cartridge (MIT licence) |
| `src/main.c` | Window, timing, saves, settings, the recompiled-code dispatcher, headless test modes |
| `src/audio.c` | Sound output: Hermite resampler, console DAC filter |
| `src/controls.c` | Keyboard and controllers, per-player choice |
| `src/netplay.c`, `src/lan.c` | Online lockstep, finding games on the network |
| `src/mpmenu.c`, `res/dkc1.rc` | The Multiplayer and Controllers menus, Host and Join dialogs |
| `installer/dkc1.iss` | The Windows installer |

- Every memory access of the recompiled code still goes through the SNES bus, so cycle timing is identical to the interpreter.
- Code is found by tracing from the interrupt vectors, from `jmp/jsr (abs,x)` jump tables, and from the runtime coverage files in `coverage/`.
- `gen/bank_XX.c` holds one function per 1 KiB of address space. Each one switches on `(pc, m, x)` and then runs native C with gotos until it hits a call, return, indirect jump, interrupt or frame edge.
- LakeSnes `cpu_runOpcode` has one added hook (`cpu_execHook`). Code that was not recompiled, or code running from RAM, falls back to the interpreter and is logged to `coverage/` so the next build covers it.

## Sound

`src/audio.c` replaces LakeSnes' `dsp_getSamples`. That function copies a fixed 534-sample window each frame with nearest-neighbour picking, and the LakeSnes frontend drops whole blocks when its queue fills. Our resampler reads each S-DSP sample exactly once and interpolates with 4-point Hermite. `--audio-old` switches back to the old method for comparison.

- **Clock.** LakeSnes derived the APU rate from 1364 x 262 x 60 master cycles per second. `third_party/LakeSnes/snes/snes.c` now uses the real NTSC master clock (21,477,272.7 Hz). Measured S-DSP output is 533.249 samples per video frame, the hardware figure.
- **Pacing.** With a sound device, the audio clock sets the game's speed: a frame runs whenever less than 50 ms is queued. There is no pitch correction, so pitch is exact. Without a device, a 60.0988 Hz timer paces it.
- **Console DAC filter** (on by default; F2 toggles it, `--no-console-filter` turns it off). The console's DAC runs at 32 kHz with no oversampling, so a real console has a zero-order-hold treble droop: -1.4 dB at 10 kHz and -3.4 dB at 15 kHz. A 7-tap fit matches it within 0.13 dB.

Compared with emulator cores (`tools/lr_audio.c`, a headless libretro host running the Snes9x and bsnes cores on the same ROM, first 10 s from power-on, no input):

| recording                     | SNR vs Snes9x (median) | energy above 16 kHz |
| ----------------------------- | ---------------------- | ------------------- |
| ours, raw S-DSP (32040 Hz)    | 46.5 dB                | -                   |
| ours, output, console filter  | 35.5 dB                | -63.2 dB            |
| ours, output, no filter       | 35.5 dB                | -62.5 dB            |
| bsnes core output             | 21.7 dB                | -43.8 dB            |

## Testing

Everything here runs with no window on screen.

```
dkc1.exe --verify N        # interpreter and recompiled build in lockstep, full machine state compared every frame
dkc1.exe --bench N         # autoplay bot, prints speed and recompiled share
dkc1.exe --trace N         # bot on the interpreter, records coverage
dkc1.exe --test-controls   # two virtual gamepads of the same model: each reaches the port of the player it is chosen for
dkc1.exe --nettest host 17845 1800     # with: --nettest join 127.0.0.1:17845 1800 - two bots in lockstep
dkc1.exe --find-hosts 2 --loopback     # lists the announced games
dkc1.exe --mp-selftest --loopback      # creates the Host and Join dialogs unseen and reads back what they filled in
dkc1.exe --host 17846 --hidden-test 1500   # real play mode with the window hidden (with: --join 127.0.0.1:17846 --hidden-test 900)
dkc1.exe --hidden-test 300 --virtual-pads 2   # prints the menu bar and picks a controller through the real menu path
dkc1.exe --sprites N       # bot run; every 60 frames saves build/shots_full/ (used for the screenshots and the icon)
dkc1.exe --import FILE     # checks a ROM and copies it next to the exe (the installer's step)
```

`dkc1.exe --bot` and `--interp` open the window with the bot playing, or on the pure interpreter.

The exe icon (`res/dkc1.ico`) is Donkey Kong from the game's own "One player" screen.

## Credits

The console core is [LakeSnes](https://github.com/angelo-wf/LakeSnes) by angelo_wf and contributors (MIT licence, in `third_party/LakeSnes`, with a recompiled-code hook and the APU clock change described above). Window, sound device and controllers use SDL2.
