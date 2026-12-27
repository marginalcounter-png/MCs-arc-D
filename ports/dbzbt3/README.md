# Dragon Ball Z: Budokai Tenkaichi 3 (Native ARM64 Port)

Built on `impressivestay6355-cmyk/tenkaichi-r36` (`v1.10`, `GLIBC <= 2.27`, OpenGL ES 3 Vita-derived renderer, native `4:3`).

## Setup (assets user-supplied, NOT in Git)
1. Extract `dbzbt3/` from `tenkaichi-r36` release `dbzbt3.zip` into `/storage/user/Roms/PORTS/dbzbt3/`.
2. Copy `DBZ Budokai Tenkaichi 3.sh` to `/storage/user/Roms/PORTS/` (`chmod 755`) and `bt3_settings.txt` into `dbzbt3/`.
3. Place USA Redump disc (`SLUS-21678`, `(USA) (En,Ja)`) as `dbzbt3/assets/bt3.iso` and unpack with `./bt3-install.aarch64 assets/bt3.iso gamedata`. Delete `assets/bt3.iso` afterwards (`gamedata/` is `2.8G`, 13 files, `layout=afs`).

## `plumOS` Adaptations
- No `set -u` (PortMaster `control.txt` references unset vars); opens `dbzbt3/log.txt` on line 3.
- `LD_LIBRARY_PATH` puts `${PLUMOS_ROOT}/lib/rgb10max3` before `libs.aarch64` so `libSDL3.so.0` (`sdl2-backend`) uses `plumOS`'s rotated `libSDL2`. `LD_PRELOAD` left untouched.
- `ALSA softvol` (`plumos_output`) for hardware volume keys.
- Scoped CPU (`policy0`) + GPU (`fde60000.gpu`) `performance` governor lock during play, restored (`ondemand` / `simple_ondemand`) on `EXIT`/`INT`/`TERM`. Skipped stock `zram`/RAM-clock tweaks (`plumOS` has 2 GB RAM, `~1912 MB` free).
- Native `4:3`: `aspect_milli=1333`, `menus_43=1`, `fx_off=56`, `frameskip=0`, `smooth_2d=1`.
- Verified performance (`log.txt`): locked `60 FPS` menus, locked `29.8–30.0 FPS` (`99–102%` speed) in fights with `0` frame skips.

## Controls & Notes
- D-pad natively moves in fights, menus, and transforms (`direction + R3`); `L3` (`Z`) does 1-press clash spins; hold `SELECT` 1.5s for in-game settings overlay.
- Optional opening audio swap: `gamedata/disc/DATA/ZS3USOP.ADX` is standalone CRI ADX (`enc=3`, `48000 Hz`, stereo, `4,496,000` samples / `93.667s`); `ffmpeg -c:a adpcm_adx` encodes it cleanly. Keep `ZS3USOP.ADX.orig` outside `gamedata/`.
