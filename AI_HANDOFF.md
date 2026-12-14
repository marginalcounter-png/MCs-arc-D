# AI Handoff — MC's RG ARC-D

Read this file first before suggesting commands. Host PC is **Linux Mint** (`x86_64` with `gcc-aarch64-linux-gnu` installed).

## Hardware & OS State
- **Device:** Anbernic RG ARC-D (RK3566, 2 GB RAM, 640x480 IPS, 6 face buttons + D-pad, no analog sticks).
- **Internal eMMC (`mmcblk0`):** Wiped with zeros (`dd if=/dev/zero`). Do not instruct wiping again. Unbrickable via Rockchip Maskrom (`2207:...` on `DC` port) if SD fails.
- **Active OS:** `plumOS-RK3566 v0.2.4` on `TF1` (`mmcblk1`). `TF2` is empty.
  - OS/runtime root: `/storage/plumos-rk3566/frontend` (`GLIBC 2.36`, Python at `bin/plumos-python`).
  - User data root: `/storage/user` (`Roms/`, `BIOS/`, `updates/`).
- **USB / ADB Rules:**
  - Connect USB-A to USB-C data cable to **`DC`** port (not `OTG`).
  - Under booted `plumOS` (`2207:0006`): use **plain `sudo adb`** (do **NOT** use `ADB_LIBUSB=1`, which hangs `adb push` under `plumOS`; `ADB_LIBUSB=1` was only for Android Recovery).
  - Avoid cheap `5136:4678` USB SD reader (drops writes). Use `DC` ADB (`tar` + `adb push` for multi-file folders).

## Active Library (18 ROM Consoles + 2 Built-ins + Random Game)
- Populated `Roms/` folders: `FC`, `SFC`, `GB`, `GBC`, `GBA`, `MD`, `MS`, `GG`, `THIRTYTWOX`, `PCE`, `SGX`, `N64` (uncompressed `.z64`), `NGP`, `NGPC`, `WS`, `WSC`, `LYNX` (`.lnx` in `.zip`), `MSX` (uncompressed `.rom`), `RANDOM` (`Random Game.rnd`), plus built-ins `2048` and `Mr.Boom`.
- Intentionally removed: `JAGUAR`, `VECTREX`, `PS2`.

## Custom Modifications & Backups
1. **N64 (`SA: MUPEN64PLUS-GLIDEN64`):** Default profile in `systems.json` + `core-overrides.json` (`system_overrides` sets `cpu_policy: "performance"` -> verified `1.8 GHz`). All other consoles stay `ondemand`.
2. **N64 `R2` Walk Modifier (`src/walk_proxy.c`):** Compiled proxy `mupen64plus-input-sdl.so` (keep `GLIBC <= 2.36`, no `atoi()`/`__isoc23_strtol`). Wraps `mupen64plus-input-sdl-orig.so`, reads `retrogame_joypad` (`event3`) `BTN_TR2` (`R2`) via `EVIOCGKEY`, scales stick X/Y to 50%. `L2` remains `Z`.
3. **Random Game (`scripts/plumos-random-launch`):** Hooked at line 3 of `bin/plumos-retroarch-launch` (`--system random`), registered at `sort_order: 1` in `systems.json` and top of `apps.json`. Reads `core-overrides.json`, updates `state/frontend/recent.json` with the real picked game before `execv`.
4. **Known `plumOS` Quirks Already Handled:**
   - `retroarch-rk3566.cfg` has `cache_directory = "/run/plumos/cache/retroarch"` (non-existent; `plumOS` uses `/run/plumos-353m`). MSX was unzipped to `.rom` to bypass this.
   - `mednafen_lynx_libretro.so` / `handy_libretro.so` only accept `lnx|o` inside `.zip` (fixed via `scripts/fix-lynx.py`).
   - `blueMSX` uses `MSX2+ - C-BIOS` globally (`Metal Gear (Japan).opt` uses `MSX2+ - European` + `Konami`; `MOONSOUND.rom` removed from `config.ini`; `\` converted to `/`; ROM `0x1322` patched `0x2A -> 0xC9`).
   - `plumos-controller-ui` is **intentionally unpatched** (hardcodes `Favorites`/`Recent` at end of TOP and no TOP wrap). Do not binary-patch it.
   - `.bak` backups exist on device for modified `.json`, launch scripts, and `mupen64plus-input-sdl-orig.so`.

## After Any Future `plumOS` Update (`v0.2.5+`)
Runtime updates overwrite `mupen64plus-input-sdl.so`, `systems.json`, `apps.json`, and `plumos-retroarch-launch`. Run `scripts/reapply-after-update.sh` after updating.
