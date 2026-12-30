# Timber & Twine

A small Jai game built on [PXL](../pxl). Fill a nine-cell shelf with wooden
pieces to earn a row toward a customer order. The first beam already lines
up with the gap: press **Space** to start, then **Space** again to drop it.

The first three orders are a birdhouse (two rows), a footstool (three) and
a bookcase (four). Only full rows disappear. Each row above drops one
space for every cleared row below it. Each delivery awards 300 points
and speeds up the workshop. Extra completed rows carry over.
Each placement earns 5 points, plus 100 times the square of the rows
cleared. Consecutive scoring placements add 25 points per extra link.
The shift ends when a new piece can't fit. Play again to beat your best.

## Build from this directory

Keep `pxl/` and `pxl_sample_game/` side by side. Use a full Jai installation
with `jai` on PATH. The build uses the sibling checkout's modules, SDL3,
web host and game notices. The sample includes its own font at
`resources/fonts/APL333.ttf`.
Run `jai build_respack.jai` in `../pxl` to build the optimized Respack tool.
For desktop debugging, also run `jai build.jai` in `../pxl` to build the host.
Rebuild the tools when the framework or Jai compiler changes.

### Build scripts

Run these commands from the sample game root. **Build the assets first**,
then choose desktop or web. After a code change, rerun just the target
build. Desktop debug runs reload original asset edits while playing.

| Command | Purpose and output |
| --- | --- |
| `jai build_assets.jai` | Rebuilds changed audio, font and sprite inputs into `build/assets/` and packs the result into `build/res.pak`. |
| `jai build_desktop.jai` | Compiles `src/main.jai` into `build/desktop/game.dll` or `build/desktop/game.so` and stages notices. The debug host reads `build/assets/` directly. |
| `jai build_desktop.jai - reload` | Recompiles only the game library during play. Requires an existing desktop build and leaves mounted resources untouched. |
| `jai build_desktop.jai - release` | Builds the optimized game and runtime as `build/desktop-release/workshop.exe` or `build/desktop-release/workshop` and stages SDL3, `res.pak` and notices. |
| `jai build_desktop.jai - release-test` | Builds an optimized game library in `build/desktop-release-test/` for the matching optimized PXL host. |
| `jai build_web.jai` | Builds the optimized WASM64 game in `build/web/` and creates `build/web.zip` for portal upload. Requires Python 3. |

Both builds load `../pxl/build_scripts/game.jai`. PXL configures the compiler,
stages the pack and runtime files, and packages the web build. The game
owns its asset recipes in `build_assets.jai`. Run `jai src/test.jai -quiet` to check the
puzzle simulation independently of the game builds.

The asset build reports progress and total elapsed time. Use
`jai build_assets.jai -quiet - --quiet` to suppress progress and compiler output.
Use `jai build_assets.jai - explain` for cache decisions or
`jai build_assets.jai - clean` to force fresh generation. The build owns and
prunes `build/assets/`.

### Desktop release

After building assets, run `jai build_desktop.jai - release`, then launch
`.\build\desktop-release\workshop.exe` on Windows or
`./build/desktop-release/workshop` on Linux. This runs independently of
the debug host and game library. Rebuild the release after changing code
or rebuilding assets.

### Debugging an optimized build

Run `jai build.jai - release-test` in `../pxl` once to build the
optimized host. From the sample directory, run `jai build_assets.jai` and
`jai build_desktop.jai - release-test`. Launch with:

- Linux: `../pxl/build/desktop-release-test/pxl ./build/desktop-release-test/game.so`
- Windows: `..\pxl\build\desktop-release-test\pxl.exe .\build\desktop-release-test\game.dll`

Code and asset edits reload automatically. For a manual library rebuild use
`jai build_desktop.jai - reload-release`. Confirm any fix in the standalone
release, which loads packed assets and combines the game and runtime.

### Automated control

Launch `../pxl/build/pxl --paused ./build/desktop/game.so` or use the
matching `release-test` paths above. On Windows use `pxl.exe` and
`game.dll`. In another terminal, from this directory:

```sh
../pxl/build/tools/pxl_ctrl --batch <<'END'
wait_assets --group 1
update_step
game reset 12345
key_tap LEFT
update_step 2
key_tap SPACE
frame_step 2
game observe
events
screenshot --out workshop.png
END
```

The first update leaves the loading screen. `game reset [seed]` starts
play, `game board` returns the grid and `game score` returns a number.
`game observe` includes the board, pieces, position, mode, orders and
score. Placing a piece emits `piece_placed` with rows cleared and score.
Send `resume` to return to keyboard, mouse and controller play, or `quit`
to close the game. `--script FILE` accepts the same lines on both platforms.

### Desktop debug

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

Keep SDL3 beside the host in `../pxl/build`. For a packed `--no-reload`
run, copy `build/res.pak` beside `game.dll` or `game.so` first.

### Live editing

In either host build, save a `.jai` file to recompile
the game library. Keep `jai` on the host's PATH. Press **Shift-F1** for help,
**Shift-F5** to toggle automatic compilation, or **Shift-~** for the log.
Compiler errors appear in the terminal. Fix the error and save again.

The host keeps the board, score, timers and playback when `Game_State` is
compatible. Changing its layout or bumping `game.state_version` resets the game
to the title screen. With automatic compilation off, run
`jai build_desktop.jai - reload` for debug or `jai build_desktop.jai - reload-release`
for optimized builds to rebuild just the library. Pass
`--no-reload` before the library path to disable all watchers.

Edit a source PNG, WAV, `workshop.sp` or the font in `resources/` to trigger
`jai build_assets.jai` automatically. The host keeps the current game
and assets on a failed build. The `assets_reloaded` callback logs changes.

### Browser (WASM64 and WebGL 1)

The web build uses Python 3 (`py -3` on Windows, `python3` on Linux) to
create `build/web.zip`. Upload this ZIP to the portal as an HTML5 game.
It contains `index.html` at the archive root. Use `build/web/` for local testing.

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

- [src/main.jai](src/main.jai) owns the PXL callbacks, async asset loading, input,
  timing, audio and saved score. The same code runs on desktop and web.
- [src/puzzle.jai](src/puzzle.jai) handles the seven tetrominoes (I, O, T, S, Z, J, L), wall and
  floor adjustments, shadow position, compaction, orders and scoring.
- [src/paint.jai](src/paint.jai) draws the workshop, controls, orders, pieces and
  wood chips with `PXL.Draw.sprite`. Text and progress indicators stay dynamic.
- [resources/workshop.sp](resources/workshop.sp) packs the PNGs in
  [resources/sprites/](resources/sprites/) into one atlas. To replace a sprite,
  keep the filename and dimensions and save the PNG while playing.
- [resources/sounds/](resources/sounds/) contains the looping waltz and five
  sound effects. Each WAV is copied unchanged to the root of `build/assets/`.

Keep the contents of `build/desktop-release/` or `build/web/` together, including
`THIRD_PARTY_NOTICES.txt`. These builds are for internal testing. The asset tool,
intermediate files and other PXL test resources aren't required to play.
The splash uses BadCastle branding; review permissions before redistribution.
