# Timber & Twine

A small Jai game built on [PXL](../pxl). Fill a nine-cell shelf with wooden
pieces to earn a row toward a customer order. The first beam already lines
up with the gap: press **Space** to start, then **Space** again to drop it.

The first three orders are a birdhouse (two rows), a footstool (three) and
a bookcase (four). Each delivery sweeps the lowest remaining row, awards
300 points and speeds up the workshop. Extra completed rows carry over.
Each placement earns 5 points, plus 100 times the square of the rows
cleared. Consecutive scoring placements add 25 points per extra link.
The shift ends when a new piece can't fit. Play again to beat your best.

## Build from this directory

Keep `pxl/` and `pxl_sample_game/` side by side. Use a full Jai installation
with `jai` on PATH. The build uses the sibling checkout's modules, SDL3,
web host and game notices. The sample includes its own font at
`resources/fonts/APL333.ttf`.
For desktop, run `jai build.jai` once in `../pxl` to build the host.
Rebuild it when the framework or Jai compiler changes. The sample builds
its own game library and pack. Web builds are independent of the desktop
host. Run the two sample builds sequentially because they share the asset
tool and cache.

**Windows x64** (PowerShell, with the Windows SDK and MSVC tools):

```powershell
jai build_desktop.jai -quiet
..\pxl\build\pxl.exe .\build\desktop\game.dll
```

**Linux x64** (Vulkan and ALSA):

```sh
jai build_desktop.jai -quiet
../pxl/build/pxl ./build/desktop/game.so
```

Keep `game.dll` or `game.so` and `workshop.pak` together. SDL3 stays
beside the host in `../pxl/build`.

While playing in a desktop debug build, save a `.jai` file to recompile
the game library. Keep `jai` on the host's PATH. Press **Shift-F1** for help,
**Shift-F5** to toggle automatic compilation, or **Shift-~** for the log.
Compiler errors appear in the terminal. Fix the error and save again.

The host keeps the board, score, timers and playback when `Game_State` is
compatible. Changing its layout or bumping `game.state_version` resets the game
to the title screen. With automatic compilation off, run
`jai build_desktop.jai - reload` to rebuild just the library. Pass
`--no-reload` before the library path to disable both watchers. For asset
changes, stop the game and run the full build.

**Browser** (WASM64 and WebGL 1):

```powershell
jai build_web.jai -quiet
py -3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

On Linux replace `py -3` with `python3`. Open <http://127.0.0.1:8000/>
in a Memory64-capable browser. Use a click, tap or key to enable audio.
Landscape orientation works best on phones. Serve `.wasm` as
`application/wasm`. Keep the URL origin stable for browser saves.

## Controls

| Action | Keyboard | Gamepad | Mouse / touch |
| --- | --- | --- | --- |
| Start, resume, replay | Space / Enter | South / Start | Green button |
| Slide | Left / Right | D-pad or left stick | Left / Right |
| Rotate clockwise | Up / X | South / Up | Turn |
| Lower faster | Hold Down | Hold Down | Hold Down |
| Drop and lock | Space | East | Drop |
| Pause | P / Escape | Start | Pause |
| Toggle sound | M | Back | Mute / Unmute |
| Toggle fullscreen | F | | |
| Quit | Q | | Close window or tab |

## Read the example

- [main.jai](main.jai) owns the PXL callbacks, async asset loading, input,
  timing, audio and saved score. The same code runs on desktop and web.
- [puzzle.jai](puzzle.jai) handles the seven tetrominoes (I, O, T, S, Z, J, L), wall and
  floor adjustments, shadow position, compaction, orders and scoring.
  Run `jai test.jai -quiet` for the standalone simulation checks.
- [paint.jai](paint.jai) draws the room, twilight view, controls, commission
  illustrations, beveled pieces and wood chips using PXL shapes and text.
- [assets.jai](assets.jai) composes a looping 28.8-second waltz and five
  effects as PCM, then uses Respack's Jai API to build an APL333 distance
  field font and `workshop.pak`. Edit the score here and rebuild. Sound
  generation checks the source timestamp; Respack caches the font. Delete
  `build/assets/` to force fresh generation after changing font settings.
- [build_common.jai](build_common.jai) builds and runs the host asset tool,
  then compiles the game against `../pxl/modules`. The web build stages
  PXL's browser scripts including the BadCastle splash, alongside the
  sample's own [index.html](index.html). No SDL calls or game logic in JS.

Keep the contents of `build/desktop/` or `build/web/` together, including
`THIRD_PARTY_NOTICES.txt`. These builds are for internal testing. The asset tool,
intermediate files and other PXL test resources aren't required to play.
The splash uses BadCastle branding; review permissions before redistribution.
