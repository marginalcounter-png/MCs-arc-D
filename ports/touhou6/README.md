# Touhou 6: Embodiment of Scarlet Devil (東方紅魔郷)

Native ARM64 port built from `Anti-Anti-Anit/th06-arm64` (`TH_LANG TH_JP`, OpenGL ES 2.0 `WebGL.cpp` backend, `640x480` native).

## Build Notes (`GLIBC <= 2.36`)
- Cross-compiled on CachyOS (`aarch64-linux-gnu-gcc 16.2.0` / `glibc 2.44`) against `plumOS`'s `/usr/lib/aarch64-linux-gnu/{libSDL2-2.0.so.0,libSDL2_image-2.0.so.0,libSDL2_ttf-2.0.so.0,libasound.so.2}`.
- Linked with `-Wl,--allow-shlib-undefined -Wl,--wrap=atan2f -Wl,--wrap=fmodf -Wl,--wrap=__isoc23_strtol` + `glibc_compat.c` (`dlvsym(..., "GLIBC_2.17")`) and `-ldl`.
- Verified max versions: `libc` `GLIBC_2.34`, `libm` `GLIBC_2.27`, `libstdc++` `GLIBCXX_3.4.29`.

## Required Assets (user-supplied, NOT in Git)
Place in `/storage/user/Roms/PORTS/touhou6/`:
- `th06` (built binary, `chmod 755`)
- `紅魔郷{CM,ED,IN,MD,ST,TL}.DAT` (verified working from `KOUMA_102F.ISO`)
- `bgm/th06_01.wav`–`th06_17.wav` (auto-detected on first launch; leave `東方紅魔郷.cfg` absent so it generates `WAV` + fullscreen + `frameskip=0`)
- `msgothic.ttc` (`NotoSansCJK-Regular.ttc`, JP face at `index=0`)
- `libs/hacksdl.so` (stops `SDL_GameController` double-firing alongside `gptokeyb`)
- `touhou6.gptk`

Launcher: `/storage/user/Roms/PORTS/Touhou 6.sh` (must NOT use `set -u` because PortMaster `control.txt` references unset vars; opens `touhou6/log.txt` on line 3).

## Controls (`touhou6.gptk`, Saturn 6-button)
- D-Pad: Move | `B`/`C`: Shoot/Confirm (`Z`) | `X`: Bomb (`X`)
- `A`/`Z`/`L1`/`R1`: Focus (`LShift`) | `Y`: Skip (`Ctrl`)
- `START`: Pause/Menu (`Esc`) | `SELECT`: Enter | `L2`/`R2`: `Q`/`S` | `F + START`: Exit
