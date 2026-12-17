# MC's ARC-D

Configs, ports, scripts, and docs for an **Anbernic RG ARC-D** running **plumOS-RK3566 v0.2.5** from Linux Mint.

## Setup Summary
- **OS:** `plumOS-RK3566 v0.2.5` on 128 GB TF1 SD (`/storage/user` FAT32; `/storage/plumos-rk3566/frontend`); eMMC wiped.
- **N64:** `mupen64plus-gliden64` (`performance` 1.8 GHz), `L2` = Z, `R2` 50% stick proxy (`src/walk_proxy.c`). Other systems stay `ondemand`.
- **Saturn & PS1:** Redump `.chd` sets via `yabasanshiro-pirry` and `pcsx_rearmed` / `swanstation`.
- **PortMaster (`ports/`):** *Lode Runner*, *NecroDancer* (Mach-O + `softvol` + RGA), *Carmageddon* & *Splat Pack* (`dethrace-labs`), *Doom Engines* (`GZDoom 4.14.2` + `softvol`). **`F + START`** exit (`src/pm_exit_chord.c`) + mount cleanup.
- **Random, Lynx, MSX:** `plumos-random-launch` (22 systems); Lynx `.lnx` in `.zip`; MSX `.rom`s + *Metal Gear* patch.

## Repo Layout
- `AI_HANDOFF.md` & `PORTING_GUIDE.md` — AI context & porting/Doom playbook.
- `ports/` — Custom launchers, patches & configs (`carmageddon/`, `doomengines/`).
- `src/`, `scripts/`, `configs/` — C shims, backup/update tools (`reapply-after-update.sh`), ROM fixes & snapshots.
