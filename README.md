# MC's ARC-D

Custom configuration, scripts, and maintenance documentation for an **Anbernic RG ARC-D** running **plumOS-RK3566 v0.2.4** from a Linux Mint host.

## Setup Summary
- **OS & Storage:** `plumOS-RK3566` (`v0.2.4`) on a 128 GB microSD in `TF1` (`/storage/user` ~111 GB FAT32; `/storage/plumos-rk3566/frontend` OS runtime). Internal 32 GB Android eMMC (`mmcblk0`) zero-wiped so Rockchip BootROM boots `TF1` directly.
- **N64 Tuning (`src/walk_proxy.c`):** Defaulted N64 to standalone `mupen64plus-gliden64` with `performance` governor (`1.8 GHz`), `L2` = `Z` trigger, and a custom `evdev` proxy `.so` that scales D-pad analog stick X/Y to 50% while holding `R2`. All other systems remain on `ondemand`.
- **Random Game (`scripts/plumos-random-launch`):** Top-menu tile `#1` (`A, A` to launch) and `START -> Apps -> Random Game`. Picks from the 18 active ROM consoles, respects `core-overrides.json`, removes `Random Game` from `recent.json`, and records the actual picked game in `Recent`.
- **UI Tweaks (`configs/settings.json`):** Empty systems hidden; `Favorites` and `Recent` pinned on the TOP menu (`plumos-controller-ui` left unpatched for stability).
- **Atari Lynx (`scripts/fix-lynx.py`):** All 76 `.zip` ROMs converted from raw `.lyx` to 64-byte `LYNX`-headered `.lnx` inside `.zip` to match `mednafen_lynx_libretro.so` (`lnx|o`).
- **MSX / MSX2:** Unzipped to `.rom`, defaulted to `RA: bluemsx` (`MSX2+ - C-BIOS`), Windows `\` paths in `BIOS/Machines/**/config.ini` converted to `/`, and `Metal Gear (Japan).rom` patched past its `BASVER1` region lock (`scripts/patch-mg1-regionlock.py`).

## Repo Layout
- `AI_HANDOFF.md` — Concise context doc for AI Studio instances (via URL Context).
- `src/walk_proxy.c` — Mupen64Plus SDL input proxy (`R2` 50% walk modifier).
- `scripts/plumos-random-launch` — Random game launcher + `recent.json` sync.
- `scripts/reapply-after-update.sh` — Re-applies mods after any `plumOS` update.
- `scripts/fix-lynx.py` & `scripts/patch-mg1-regionlock.py` — ROM format/region fixes.
- `configs/` — Clean snapshots of UI, core overrides, and `blueMSX` options.
