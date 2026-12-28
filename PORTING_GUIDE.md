# RG ARC-D Porting & Modding Playbook (plumOS-RK3566)

A reference for PortMaster ports, Doom mods, and custom engines on Anbernic RG ARC-D.

---

## 1. Hardware & OS Guardrails
- **SoC & RAM:** Rockchip RK3566 (Quad Cortex-A55 @ 1.8 GHz, Mali-G52 GPU @ 800 MHz, 2 GB LPDDR4).
- **Display Rotation:** Physical 480x640 portrait panel rotated 90° via `PLUMOS_ROOT/lib/rgb10max3/libSDL2-2.0.so.0` + `librga.so.2`. Always export `PLUMOS_ROOT` and preserve `rgb10max3/libSDL2`.
- **GLIBC Cap:** `plumOS` uses **GLIBC 2.36**. Never link binaries requiring `GLIBC_2.38+`. If newer symbols appear (e.g. `fmod@GLIBC_2.38`), wrap down using `-Wl,--wrap=` and `dlvsym` to `GLIBC_2.17`.
- **LD_PRELOAD Rule:** Never overwrite `export LD_PRELOAD="..."`. Always append:
  `export LD_PRELOAD="<libs>${LD_PRELOAD:+:$LD_PRELOAD}"`
  to preserve `libplumos-drm-share.so` and `exec-guard`.
- **OpenAL / ALSA Bypass:** OpenAL apps (`love`, `gzdoom`, `NecroDancer`) deadlock on `plumos_hotplug`. Route `/tmp/<game>-asound.conf` via `softvol` to `plughw:0,0` with `ALSA_CONFIG_PATH`, `AUDIODEV=plumos_output`, and `ALSOFT_DRIVERS=alsa` (see `ports/doomengines/Doom Engines.sh`).

---

## 2. RG ARC-D 10-Button Mapping (`gptokeyb`)
The ARC-D has **0 analog sticks**, 6 face buttons, and 4 shoulders.
`retrogame_joypad` maps to `gptokeyb` as:
- D-Pad: `up`, `down`, `left`, `right` (Movement / Menus)
- Bottom row: `a` (b1 - Use/Confirm), `b` (b0 - Attack/Cancel), `r3` (b12 - C button)
- Top row: `x` (b2 - Alt-Attack/Map), `y` (b3 - Jump), `l3` (b11 - Z button / Crouch)
- Shoulders: `l1` (b4), `r1` (b5 - Strafe L/R or Brake/Gas)
- Triggers: `l2` (b6), `r2` (b7 - Look Down/Up or Cam L/R)
- Center: `back` (b8 - Select), `start` (b9 - Start)
- Exit: `F + START` (`BTN_MODE + BTN_START` -> `plumos-pm-exit-chord`)

### Fast-Reboot Race Condition Fix
When games start fast from Linux RAM cache, they can outrun `gptokeyb`'s `/dev/uinput` creation. Add this wait loop in port launch scripts between `gptokeyb &` and the executable:
`i=0; while [ "$i" -lt 15 ]; do grep -qs "Fake Keyboard" /sys/class/input/event*/device/name 2>/dev/null && break; sleep 0.1 2>/dev/null || { sleep 1; break; }; i=$((i+1)); done`

---

## 3. How to Add Any Mod to `Doom Engines`
Path: `/storage/user/Roms/PORTS/doomengines/`. Use GZDoom 4.14.2 (default via `radio.txt=2`) or 4.11.3; avoid `crispydoom` (crashes on `pygame.libs`/`libdbus`).

1. Put `.pk3`, `.wad`, or `.zip` files in `ports/doomengines/mods/` (filenames lowercase!).
2. Base IWADs in `iwads/`: `freedoom1.wad`, `freedoom2.wad`, `doom19s.wad` (Shareware blocks `-file` mods—use `freedoom1/2.wad` unless adding `doom.wad`/`doom2.wad`).
3. Create `doomfiles/<Category>/<Name>.doom`:
```ini
ENGINE=gzdoom_4.14.2/gzdoom
IWAD=iwads/freedoom2.wad
MOD=mods/your_mod.pk3
INI=configs/gzdoom/your_mod.ini
-- end --

---

## 3. How to Add Any Mod to `Doom Engines`
Path: `/storage/user/Roms/PORTS/doomengines/`. Engines: GZDoom 4.14.2, 4.11.3, Crispy Doom 7.0.0.

1. Put `.pk3`, `.wad`, or `.zip` files in `ports/doomengines/mods/` (filenames lowercase!).
2. Base IWADs in `iwads/`: `freedoom1.wad`, `freedoom2.wad`, `doom19s.wad` (or add `doom.wad` / `doom2.wad`).
3. Create `doomfiles/<Category>/<Name>.doom`:
   ENGINE=gzdoom_4.14.2/gzdoom
   IWAD=iwads/freedoom2.wad
   MOD=mods/your_mod.pk3
   INI=configs/gzdoom/your_mod.ini
   -- end --
4. Auto-Aim & Mali Tuning in `.ini` (always copy `configs/gzdoom/gzdoom.ini` so `640x480` + `gl_bloom=false` stay intact; stick to `ondemand`-friendly mods):
   - Classic Doom (no vertical look): `autoaim=35` in `gzdoom.ini`.
   - Modern Freelook (manual look on L2/R2): `autoaim=0` and `cl_doautoaim=false` in `<your_mod>.ini`.

---

## 4. Packaging & Staging Rules
1. Stage in user-owned folders (`~/plumos/`).
2. Throttle mechanical HDD: `nice -n 15` / `ionice -c 3`.
3. Keep pastes compact; NEVER pass `\r` progress-bar flags (`rsync --info=progress2`, `pv`, `curl -#`, `dd status=progress`) inside `cb` so `co` stays clean (default shell is `fish`; `cb` runs via `bash`).
4. Pack directories into `.tar` archives before pushing over ADB.

### 3.1 Verified Mod Installs
- Mod payloads (`*.pk3`, `*.wad`) are gitignored; only `.doom` descriptors and per-mod `.ini` files are committed.

## Verified Port: Touhou 6 (EoSD)
- Built from `Anti-Anti-Anit/th06-arm64` (`TH_LANG TH_JP`, GLES 2.0) on CachyOS `aarch64-linux-gnu-gcc 16.2.0` linking `plumOS` SDL2/image/ttf/asound with `-Wl,--allow-shlib-undefined` and `ports/touhou6/glibc_compat.c` (`--wrap=atan2f,fmodf,__isoc23_strtol` -> `GLIBC_2.17`). Avoid `set -u` when sourcing PortMaster `control.txt`.

## Verified Port: DBZ Budokai Tenkaichi 3 (`tenkaichi-r36`)
- Prebuilt `aarch64` binary (`GLIBC <= 2.27`) with `libSDL3.so.0` (`sdl2-backend`); place `${PLUMOS_ROOT}/lib/rgb10max3` before `libs.aarch64` in `LD_LIBRARY_PATH`, leave `LD_PRELOAD` untouched, avoid `set -u`, use `ALSA softvol`, and lock CPU+GPU (`fde60000.gpu`) to `performance` with `EXIT`/`INT`/`TERM` restore (no `zram` needed on 2 GB ARC-D). Note: `plumOS` has no `armhf ld-linux`.

## Verified Port: GTA: Vice City (`reVC-sdl2`)
- Use `mrxenginner/reVC` (`miami` branch) rather than `Hezkore/hez-gta-re3` because it keeps `src/skel/sdl2/sdl2.cpp`.
- Cross-compile using an arch-independent header symlink dir (`~/plumos/vc-inc`: `SDL2`, `AL`, `GLES2`, `EGL`, `KHR`, `mpg123.h`) — never pass `-DOPENGL_INCLUDE_DIR=/usr/include` to `aarch64-linux-gnu-g++`, or x86_64 `bits/wordsize.h` shrinks `uintptr_t` to 32-bit!
- Pass `CMAKE_PROJECT_INCLUDE` (not `CMAKE_TOOLCHAIN_FILE`) for `IMPORTED` `.so` targets, omit `/usr/lib:/usr/lib/aarch64-linux-gnu` from runtime `LD_LIBRARY_PATH` (so Mali `emulator/lib/libEGL.so.1` wins over Debian Mesa), disable `USE_TXD_CDIMAGE` on GLES (saves `1.2G` and fixes FBO readback texture corruption), set explicit 24-bit depth / `RGBA8`, call `ControlsManager.InitDefaultControlConfigJoyPad(16)` after direct `SDL_JoystickOpen`, and wrap `GLIBC 2.38+`/`2.43` + `-static-libstdc++` via `ports/vc/glibc_compat.c`.
- **plumOS updates:** Queue with `plumos-system-update request <pkg>` only and reboot via `power-request` + `kill -USR1 1` (never call `apply-pending` live before reboot, or `init` rolls back with `frontend readiness was not confirmed before reboot`).
