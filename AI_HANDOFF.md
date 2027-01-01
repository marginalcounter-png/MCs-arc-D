> **AI Assistant & Host PC Note (CachyOS):** Managed from MC's **CachyOS (`x86_64`)** desktop (`i5-3470` w/o AVX2, `RX 550 2 GB`, 1080p 120 Hz, **`niri 26.12` Wayland + `Noctalia 5.8.0-1`**, `fish` default shell, Alacritty). Helpers: **`cb`/`co`** (`/usr/local/bin/`) — never use `\r` progress bars inside `cb`, and use `fish` syntax (`$status`) for direct commands. Full desktop config & TODOs stay private in `MCs-cachyos`: **ask MC to run `cachy` in terminal and paste (`Ctrl+V`)**.

# AI Handoff — MC's RG ARC-D

Read this file first before suggesting commands. Host PC is **CachyOS** (`x86_64`, **`niri 26.12` Wayland + Noctalia `5.8.0-1`** + `fish` + Alacritty, English UI + `fcitx5-mozc`, Btrfs + Limine/Snapper, 465 GB HDD).

## Pending TODO — Remove Once Completed
- **Missing boxart/screenshots (~327 on ARC-D, mostly WS/WSC WonderWitch `(Unl)` homebrew like `Artisan`, `3D Othello`, plus small NES/GBC/GBA/PCE/MSX gaps):** Neither `libretro-thumbnails` nor ScreenScraper had them. Next step: grab covers/screenshots from alternate sources (LaunchBox DB, MobyGames, GameFAQs, web search, or running the ROMs for captures), push originals to `/storage/user/Images/<system_id>/` (and Pegasus `media/`), **then delete this TODO section and `git push`.**
- **Touhou 6 (*Embodiment of Scarlet Devil* / 東方紅魔郷 v1.02h, `RG ARC-D`):** Supply original v1.02h `.DAT` assets (`東方紅魔郷.exe` SHA-256 `9f76483c46256804792399296619c1274363c31cd8f1775fafb55106fb852245`), WAV BGM, and `msgothic.ttc`. Check **PortMaster Discord** beta port first (verify `glibc <= 2.34` and adapt launcher for plumOS); otherwise cross-compile `GensokyoClub/th06` (`portable`) or `Anti-Anti-Anit/th06-arm64` (`aarch64`, `glibc <= 2.34`, `gl4es` or `-DUSE_GLES=ON`) into `/storage/user/Roms/PORTS/touhou6/` with `gptokeyb` Fake Keyboard (`B`=Z, `X`=X, `A`/`L1`/`R1`=LShift, `Y`=Ctrl, `START`=Esc). Avoid `box86`+Wine, `CNTianQi233/th06-sdl2` (32-bit only), and `cardanawandra/th06` (Mali broken).

## Hardware & OS State
- **Device:** Anbernic RG ARC-D (RK3566, 2 GB RAM, 640x480 IPS, 6 face buttons + D-pad, no analog sticks).
- **Internal eMMC (`mmcblk0`):** Wiped with zeros (`dd if=/dev/zero`). Do not instruct wiping again. Unbrickable via Rockchip Maskrom (`2207:...` on `DC` port) if SD fails.
- **Active OS:** `plumOS-RK3566 v0.2.7` (`runtime_healthy`, updated `0.2.5 -> 0.2.6 -> 0.2.7`; adds `RA: YABANJIN` Saturn core and DraStic dual-screen orientation fix; `random`, `randomvideo`, and `n64` standalone hooks preserved in `systems.json`) on `TF1` (`mmcblk1`, ~74.4 GB free on `/storage/user`). `TF2` is empty.
  - OS/runtime root: `/storage/plumos-rk3566/frontend` (`GLIBC 2.36`, Python at `bin/plumos-python`).
  - User data root: `/storage/user` (`Roms/`, `BIOS/`, `updates/`).
- **USB / ADB Rules:**
  - Connect USB-A to USB-C data cable to **`DC`** port (not `OTG`).
  - Under booted `plumOS` (`2207:0006`): use **plain `sudo adb`** (do **NOT** use `ADB_LIBUSB=1`, which hangs `adb push` under `plumOS`; `ADB_LIBUSB=1` was only for Android Recovery).
  - Avoid cheap `5136:4678` USB SD reader (drops writes). Use `DC` ADB (`tar` + `adb push` for multi-file folders).

## Active Library (22 ROM/Port Systems + 2 Built-ins + Random Game)
- Populated `Roms/` folders: `FC`, `SFC`, `GB`, `GBC`, `GBA`, `MD`, `MS`, `GG`, `THIRTYTWOX`, `PCE`, `SGX`, `N64` (uncompressed `.z64`), `SATURN` (`.chd`), `PS` (`.chd`), `NGP`, `NGPC`, `WS`, `WSC`, `LYNX` (`.lnx` in `.zip`), `MSX` (uncompressed `.rom`), `CPS3` (`redearth.zip` via `retroarch:fbneo`), `PORTS` (`Lode Runner Online.sh`, `Crypt of the NecroDancer.sh`, `Carmageddon.sh`, `Carmageddon - Splat Pack.sh`, `Doom Engines.sh`), `RANDOM` (`Random Game.rnd`), plus built-ins `2048` and `Mr.Boom`.
- Intentionally removed: `JAGUAR`, `VECTREX`, `PS2`.

## Custom Modifications & Backups
1. **N64 (`SA: MUPEN64PLUS-GLIDEN64`):** Default profile in `systems.json` + `core-overrides.json` (`system_overrides` sets `cpu_policy: "performance"` -> verified `1.8 GHz`). All other consoles stay `ondemand`.
2. **N64 `R2` Walk Modifier (`src/walk_proxy.c`):** Compiled proxy `mupen64plus-input-sdl.so` (keep `GLIBC <= 2.36`, no `atoi()`/`__isoc23_strtol`). Wraps `mupen64plus-input-sdl-orig.so`, reads `retrogame_joypad` (`event3`) `BTN_TR2` (`R2`) via `EVIOCGKEY`, scales stick X/Y to 50%. `L2` remains `Z`.
3. **Random Game (`scripts/plumos-random-launch`):** Hooked at line 3 of `bin/plumos-retroarch-launch` (`--system random`), registered at `sort_order: 1` in `systems.json` and top of `apps.json`. Reads `core-overrides.json`, updates `state/frontend/recent.json` with the real picked game before `execv`.
4. **Known `plumOS` Quirks Already Handled:**
   - `retroarch-rk3566.cfg` has `cache_directory = "/run/plumos/cache/retroarch"` (non-existent; `plumOS` uses `/run/plumos-353m`). Fixed `cache_directory = "/tmp/retroarch"` in `retroarch-rk3566.cfg` (`.bak` saved) + `/tmp/retroarch` auto-created in `plumos-retroarch-launch` so `.zip`-extracting cores (`gpsp`, etc.) work across reboots (MSX remains unzipped as `.rom`).
   - `mednafen_lynx_libretro.so` / `handy_libretro.so` only accept `lnx|o` inside `.zip` (fixed via `scripts/fix-lynx.py`).
   - `blueMSX` uses `MSX2+ - C-BIOS` globally (`Metal Gear (Japan).opt` uses `MSX2+ - European` + `Konami`; `MOONSOUND.rom` removed from `config.ini`; `\` converted to `/`; ROM `0x1322` patched `0x2A -> 0xC9`).
   - `plumos-controller-ui` is **intentionally unpatched** (hardcodes `Favorites`/`Recent` at end of TOP and no TOP wrap). Do not binary-patch it.
   - `.bak` backups exist on device for modified `.json`, launch scripts, and `mupen64plus-input-sdl-orig.so`.

## `plumOS` Update & Mandatory Backup Policy (`v0.2.5+`)
- **Mandatory Pre-Update Backup Policy:** ALWAYS back up the entire system BEFORE any OS update (`bash ~/mcs-arc-d/scripts/backup-system.sh`, or `--both` to also mirror to `/storage/user/backups/`). Primary backup MUST live off-device on the host PC (`~/plumos/backups/`); never write backups to `/storage` (`mmcblk1p4`, ~2.1 GB free).
- **In-place vs. full image:** ONLY use `plumos-rk3566-runtime-X.Y.Z.tar.gz` (+ `.sha256`). **NEVER flash `plumOS-RK3566-vX.Y.Z.img.gz`** unless wiping the card (`img.gz` erases `/storage/user` and all mods).
- **Files overwritten by runtime updates:** `mupen64plus-input-sdl.so`, `systems.json`, `apps.json`, `plumos-retroarch-launch`, `plumos-portmaster-port-launch`, `apps/portmaster/adapter/shims/mount`, and `bin/plumos-portmaster-mount-cleanup` (incremental updates like `v0.2.5` only replace files in `META/manifest.json`—inspect `tar -tzf` and `manifest.json` before re-applying).
- **Update Steps:**
  1. Over `DC`, confirm `grep 'frontend' /proc/mounts` has 1 line and `plumos-storage-health status` is clean, then run `bash ~/mcs-arc-d/scripts/backup-system.sh`.
  2. Verify `sha256sum -c` on the host PC, `rm -f /storage/user/updates/plumos-rk3566-runtime-*.tar.gz`, push new `.tar.gz`, verify remote `sha256sum`, `sync`.
  3. Either unplug `DC` -> `START -> System Settings -> System Update` -> reboot, OR queue via `plumos-system-update request <pkg>` **only** (never live `apply-pending` before reboot, or `init` rolls back!) and trigger clean reboot (`printf 'reboot\n' > /run/plumos-353m/power-request && kill -USR1 1`) -> check `Information`.
  4. Inspect new upstream scripts (`port-launch`, `shims/mount`, `mount-cleanup`, `retroarch-launch`, `settings.json`, `core-overrides.json`) before re-applying.
  5. Run `bash ~/mcs-arc-d/scripts/reapply-after-update.sh`, check for `WARN`, run `Refresh TOP`, and test N64, `Random Game`, Saturn, and PortMaster (`F + START` + clean `Shutdown`).

## Pre-Installed BIOS Inventory (`/storage/user/BIOS`)
- Already present on handheld: `saturn_bios.bin`, `dc/dc_boot.bin`, `dc/dc_flash.bin`, `scph5500.bin`, `scph5501.bin`, `scph5502.bin`, `bios_CD_E.bin`, `bios_CD_J.bin`, `bios_CD_U.bin`, `syscard3.pce`, `gba_bios.bin`, `gb_bios.bin`, `gbc_bios.bin`, `sgb_bios.bin`, `lynxboot.img`, `bios.gg`, `7800 BIOS (U).rom`, `tos.img`, `Machines/`, `Databases/`.

## CachyOS Host PC Layout (`/home/mc`)
- **Desktop & Shell:** **`niri 26.12` (Wayland) + Noctalia `5.8.0-1` + `ly@tty2` + Nautilus**, `fish` default shell, Alacritty (`Ctrl+Shift+C/V`), English UI (`LANG=en_US.UTF-8`), `fcitx5-mozc` (`Ctrl+Space`), `Scroll_Lock` mouse-hand toggle, `Super+W` bidirectional smart merge.
  - `cb` / `co` in `/usr/local/bin/` (auto `wl-clipboard` on Wayland / `xclip` on X11): `cb` executes clipboard via `bash /tmp/cb.in 2>&1 | tee /tmp/cb.out`; `co` strips overwritten `\r` ticks, prints `lines (bytes)`, and warns if `>20KB`.
- **`/home/mc/mcs-arc-d` (`~/mcs-arc-d`):** Local clone of this repo (`origin` -> `marginalcounter-png/MCs-arc-D`, `gh` authenticated).
- **`/home/mc/plumos/backups/` (`~/plumos/backups/`, `29G` verified Dec 24, 2026):** `plumos-backup-20261224-135654.tar.gz` (`4.2G`, `60,109` entries, `326` BIOS extracted, `60` saves) + `plumos-user-roms-media-20261224-140835.tar` (`25G`, `20,477` entries, all 23 other consoles + `Images`/`Videos`/`.config`, `bk2.err` `0` bytes).
- **CLI Tools Installed:** `adb` (`android-tools 37.0.1`), `gh` (`github-cli 2.108.0`), `wl-clipboard`, `xclip`, `git`, `python3`, `zip`, `unzip`, `smartmontools` `aarch64-linux-gnu-gcc`, `cmake`, `ninja`, `unshield`, `mame-tools` (`chdman`), `bchunk` (remember CachyOS ships `glibc 2.44` > plumOS `GLIBC 2.36`).
- **External Backup (`backup0`):** No longer available (`Ricochet`, `Vectrex`, and `Jaguar` lost; `Saturn` and all 23 ARC-D consoles are safe inside `~/plumos/backups/`).
- **Private PC Config Repo (`MCs-cachyos`):** Cloned at `~/MCs-cachyos` (`marginalcounter-png/MCs-cachyos`). Holds active `niri`/Wayland state, updated TODO list, and `AI_PROMPT.md`.

## PlayStation Setup (`PS`)
- **Folder & Format:** `/storage/user/Roms/PS/` (`PS` priority 10 in `systems.json`; `.chd` converted from Redump `.bin/.cue` via `scripts/push-ps1-chd.sh` using HDD-safe `ionice -c 3 nice -n 15 -np 2` and `--convert-only`/`--push-only`).
- **Default Emulator & BIOS:** `retroarch:pcsx_rearmed` (`ondemand` CPU; `scph5500.bin`, `scph5501.bin`, `scph5502.bin` in `/storage/user/BIOS`).
- **Per-Game Overrides:** `Tetris - The Grand Master (PSX).chd` (ZN-2 arcade conversion v1.3 with CD-DA) uses `retroarch:swanstation_malisx2` (pcsx_rearmed hangs on its VSync wait loop). All other PS1 games remain on default `pcsx_rearmed`.

## Sega Saturn Setup (`SATURN`)
- **Folder & Format:** `/storage/user/Roms/SATURN/` (`.chd` converted from Redump `.bin/.cue` via `chdman createcd`; supported extensions: `ccd, cue, chd, iso, m3u, bin`).
- **Default Emulator:** `standalone:yabasanshiro-pirry` (NOT legacy `standalone:yabasanshiro`).
- **BIOS & Tuning:** `plumos-yabasanshiro-pirry-launch` automatically passes `-b /storage/user/BIOS/saturn_bios.bin`, runs with `-nf` (no frameskip), `Resolution: 3`, `Aspect rate: 1`, `show fps: 1`, and DMC floor `1056000000` Hz. Defaults to `ondemand` CPU policy (can set `performance` via `SELECT` on Saturn tile if heavy 3D dips).

## Strict AI Guardrails (Avoid Past AI Mistakes)
1. **`systems.json` Folder Lookup:** `plumOS` does NOT use `rom_dir`/`dir` keys. Always pick the lowest-`priority` entry in `directory_aliases` (e.g., `SATURN`, `N64`, `FC`), never fall back blindly to lowercase `id`. Also check `core-overrides.json` `system_overrides` before assuming defaults.
2. **Verify Local Paths First:** Never guess subfolder names, extensions (`.zip`/`.7z`/`.chd`), or game titles inside `Minerva_Myrient` without checking first.
3. **Clipboard (`cb`/`co`) & Output Hygiene:** User runs blocks via `cb` (`bash /tmp/cb.in`) and copies output via `co` (`wl-copy`, strips `\r`, prints `lines (bytes)`, warns `>20KB`). Keep pastes compact and NEVER run `\r` progress-bar flags (`rsync --info=progress2`, `pv`, `curl -#`, `dd status=progress`) inside `cb` (use quiet `cp`, `rsync --stats`, or redirect progress logs). Direct terminal commands run in `fish` (`$status`, not `$?`).
4. **Root Ownership & Cross-GLIBC:** `sudo adb pull` creates `root`-owned files; use `chown` or stage in user-owned `~/plumos/`. Host cross-compiler ships **`GLIBC 2.44`** — always check built `aarch64` binaries with `aarch64-linux-gnu-nm -D` so they stay `GLIBC <= 2.36`.
5. **Note on `Magic Knight Rayearth (Japan) (4M)`:** `(4M)` is the Sega revision code, not a 4MB RAM cart requirement (`yabasanshiro-pirry` passes `-r 3` anyway).

## Hardware Clocks & Standalone Controls (Verified)
- **CPU:** Dynamic `ondemand` for all non-N64 systems; N64 (`standalone:mupen64plus-gliden64`) defaults to `performance` (locked 1.8 GHz), restored to `ondemand` on exit.
- **GPU:** Mali-G52 runs at max 800 MHz (`/sys/class/devfreq/fde60000.gpu`).
- **RAM (DDR Controller):** `sclk_ddrc` is hardware-fixed at 1,056 MHz (`1056000000` Hz) permanently at boot by Rockchip miniloader on RG ARC-D (verified across in-game and main menu).
- **N64 Frame Rate vs Saturn:** N64 Zelda titles run at an engine-level 20 FPS by design. GLideN64 shaders persist on the SD card in `$data/cache` across reboots (`EnableShadersStorage=True`).
- **Standalone Emulator Menu/Exit on RG ARC:** Uses the physical **`F`** (`FN`) button (`BTN_MODE` / event3). Standalone emulators (`yabasanshiro-pirry`, `PPSSPP`, `DraStic`) do not use `SELECT + START` chords because the hardware has a dedicated `F` key.

## PortMaster Setup (`PORTS`)
- **Initialized:** `plumos-portmaster-runtime prepare` (`2026.06.23-0015`); `state/portmaster/libs/` holds `mono-6.12.0.122-aarch64.squashfs` (unpacked on demand into `state/portmaster/runtime-cache/` via `adapter/shims/mount`).
- **Active Ports (`/storage/user/Roms/PORTS`):** `Lode Runner Online.sh`, `Crypt of the NecroDancer.sh`, `Carmageddon.sh`, `Carmageddon - Splat Pack.sh`, `Doom Engines.sh` (Mach-O ARM64 via machismo GOG build, direct `softvol` ALSA routing bypass, `rgb10max3/libSDL2` RGA rotation) (`PortsMaster-MV`, `aarch64` only; `PORT_32BIT=Y` `armhf` ports are unsupported on `plumOS-RK3566`).
- **Random Game:** Updated `scripts/plumos-random-launch` to include `ports` via `plumos-portmaster-port-launch`.
- **PortMaster Exit (`src/pm_exit_chord.c`):** Compiled binary `/storage/plumos-rk3566/frontend/bin/plumos-pm-exit-chord` hooked into `bin/plumos-portmaster-port-launch` (`.bak` saved). Watches `retrogame_joypad` (`event3`) for **`F + START`** (`BTN_MODE + BTN_START`) and exits the port process group cleanly (`SIGTERM` -> `SIGKILL`, `PR_SET_PDEATHSIG` stops helper on normal exit).
- **Doom Engines (`ports/doomengines/`):** Defaults to `GZDoom 4.14.2` (`radio.txt=2`, ~60 FPS on `freedoom1/2`, `doom19s`; `crispydoom` avoids `pygame.libs`/`libdbus` crash). Uses `softvol` ALSA OpenAL bypass, `main.lua` splash skip, `Fake Keyboard` wait, FAT32 2-step lowercase `mv`, and Mali-tuned `gzdoom.ini` (`640x480`, `gl_bloom=false`, `autoaim=35`). Playbook in `PORTING_GUIDE.md`.
- **Carmageddon & Splat Pack (`ports/carmageddon/`, `/storage/user/Roms/PORTS/{carmageddon,carmasplat}`):** `dethrace-labs` ARM64 (`SDL_DYNAMIC`, `fmod_wrap.c` `GLIBC<=2.34`, GOG `CARMA` & `CARSPLAT` `DATA`+`MUSIC`). `dethrace-arc-d.patch` skips keyboard name/save prompts (`CARMA 1..8`); launchers wait for `gptokeyb` `Fake Keyboard`.
- **RG ARC-D Port Controls (`gptokeyb` maps `C=r3`, `Z=l3`; `F+START` exits all ports):**
  - *Doom Engines (`arc-d.gptk`):* D-Pad Move/Turn, `L1/R1` Strafe, `L2/R2` Look Down/Up (`Ins/PgUp`), `B` Fire, `A` Use, `X` Alt-Fire/Kick, `Y` Jump, `Z` (`l3`) Crouch, `C` (`r3`) Next Weapon, `SELECT` Map, `START` Menu.
  - *Carmageddon & Splat Pack:* D-Pad L/R Steer/Menus (`numpad4`/`6`), U/D Zoom/Menus, `R1` Gas, `L1` Brake, `B` Handbrake, `A` Confirm, `Y` Repair, `X` Map, `C` Cockpit, `Z` Recover, `L2`/`R2` Cam L/R, `SELECT`/`START` `esc`.
  - *Lode Runner Online:* Native SDL2 gamepad + `gptokeyb2` mouse (`R2`/`C` left-click, `L1` right-click).
  - *NecroDancer:* Native SDL2 GameController bindings (`640x480` in `userconfig.json`).
- **PortMaster Mount Cleanup Fix (`scripts/patch-portmaster-mounts.py`):** Patched `apps/portmaster/adapter/shims/mount` and `bin/plumos-portmaster-mount-cleanup` (`.bak` saved) so PortMaster `bind_directories` mounts under `state/portmaster/{home,data/upstream}` (and `\040` space-escaped paths in `/proc/self/mountinfo`) unmount on port exit instead of holding `/storage/plumos-rk3566/frontend` busy and cancelling `Shutdown`/`Reboot`.

## PortMaster Porting, Audio Routing & Display Rotation Notes

### 1. RG ARC-D KMSDRM RGA Rotation
- The RG ARC-D display is physically a portrait panel (480x640) mounted horizontally.
- Standard KMSDRM outputs 90° sideways.
- Use plumOS's rotated SDL2: `/storage/plumos-rk3566/frontend/lib/rgb10max3/libSDL2-2.0.so.0`.
- **Mandatory Variable**: `rgb10max3/libSDL2` formats its RGA path using `%s/lib/rgb10max3/librga.so.2` from `PLUMOS_ROOT`. Always export:
  `export PLUMOS_ROOT="/storage/plumos-rk3566/frontend"`
  prior to launching, otherwise RGA initialization fails and DRM page flips can hang in `[D] __flush_work`.

### 2. OpenAL / ALSA Hotplug Deadlock Bypass
- plumOS defaults ALSA to `libasound_module_pcm_plumos_hotplug.so`.
- On low-latency OpenAL ports, buffer underruns during startup reset the hardware PCM to `PREPARED`, while `plumos_hotplug` retains a full buffer (`avail=0`), entering an infinite `wait() -> 1 -> avail() -> 0` polling loop (silent audio and frozen beat clocks).
- For affected ports, generate a temporary `/tmp/<game>-asound.conf` routing directly to `plughw:0,0` via `softvol`:
  Route `pcm.plumos_output` and `pcm.!default` through `type softvol` to `slave.pcm "plughw:0,0"` controlling `Soft Volume Master` on card 0.
  Set `export ALSA_CONFIG_PATH=/tmp/<game>-asound.conf`, `export AUDIODEV=plumos_output`, and clean up the file on exit. Hardware volume buttons still work.

### 3. Mach-O / Machismo Ports on SD Cards
- macOS `.pkg` extractions place game assets in `*.app/Contents/Resources/data`. Because FAT32/exFAT cannot store symlinks, ensure asset paths match the hardcoded relative resource paths in the binary.
- Disable redundant `gptokeyb` if the game supports SDL2 gamepads natively; `plumos-pm-exit-chord` (`F + START`) handles exit chord detection independently.

## Doom Engines Mod Library (Installed)
- **Removed (Dec 27, 2026):** `HDoom Techdemo 11` (incomplete) and `Grezzo 2 v2.5` (mediocre performance), along with the scoped `# grezzo2-perf` hook in `Doom Engines.sh`. `main.lua`, `arc-d.gptk`, `radio.txt`, base `gzdoom.ini`, and `saves/doom.freedoom.phase2` left untouched.

## Custom Media, Boxart & Random Video (Added Dec 23, 2026)
- **Artwork (`/storage/user/Images/<system_id>/`):** Pushed **10,023 untouched original PNGs** (`3.65 GB`, incl. 127 screenshot fallbacks; `~85.0 GB` still free on `/storage/user`). View full-size boxart cards via **`X` (`Gallery`)** inside any game list.
- **Timezone & GG Cleanup:** `settings.json` set to **`America/Bogota`**; unpatched `GG Aleste 3` removed (`364` GG games).
- **`mpv 0.35.1` (`arm64` Bookworm, `GLIBC 2.36`):** Self-contained bundle (`211.2 MB`, `224` libs + `libOpenCL.so.1`) at `/storage/plumos-rk3566/frontend/apps/mpv/` (`ext4`), `--vo=drm --drm-connector=DSI-1 --video-rotate=90 --ao=alsa --audio-device=alsa/plumos_output`.
- **`Random Video` (System #2, `sort_order: 2`) & `Ports → Videos`:**
  - `videos_app` (`/storage/user/Roms/PORTS/videos/videos_app`, `GLIBC <= 2.34`) renders an `SDL2`+`SDL2_ttf` file browser over `/storage/user/Videos/` (or jumps straight to shuffled infinite playback with `--random`), forwarding `retrogame_joypad` evdev controls via `/tmp/mpv.sock` JSON IPC (`A` pause, D-pad L/R ±10s, `L2/R2` ±60s, `L1/R1` prev/next, D-pad U/D or `Z/C` vol, `Y` OSD, `B/SELECT/F+START` exit).
  - Hooked in `systems.json` (`randomvideo`, `sort_order: 2`), `plumos-retroarch-launch` (line 4), and excluded from `plumos-random-launch`. Run `scripts/restore-random-video-hook.sh` if a plumOS runtime update resets those files.
  - **South Park (Dec 26, 2026):** Pushed `S05` (`14`) + `S06` (`17`) — Seasons `1–6` now on ARC-D (`79.8 GB` free on `/storage/user`).
  - **South Park (Dec 27, 2026):** Pushed `S07` (`15`, `424M`) + `S08` (`14`, `407M`) — Seasons `1–8` now on ARC-D (`77.0G` free on `/storage/user`).

## Touhou 6 Setup (`PORTS/Touhou 6.sh`)
- **Installed (Dec 27, 2026):** Native ARM64 build from `Anti-Anti-Anit/th06-arm64` (`TH_LANG TH_JP`, OpenGL ES 2.0 `WebGL.cpp` backend, `640x480` native), verified working on RG ARC-D.
- **GLIBC <= 2.36:** Relinked with `ports/touhou6/glibc_compat.c` wrapping `atan2f`, `fmodf`, and `__isoc23_strtol` to `GLIBC_2.17` (max `libc` `GLIBC_2.34`, `libm` `GLIBC_2.27`, `libstdc++` `GLIBCXX_3.4.29`).
- **Assets & Layout:** `/storage/user/Roms/PORTS/touhou6/` holds `th06`, `紅魔郷{CM,ED,IN,MD,ST,TL}.DAT` (from `KOUMA_102F.ISO`), `bgm/th06_01..17.wav`, `msgothic.ttc` (`NotoSansCJK-Regular.ttc` index 0), `libs/hacksdl.so`, and `touhou6.gptk`. Do NOT use `set -u` in `Touhou 6.sh`.

## DBZ Budokai Tenkaichi 3 (`PORTS/DBZ Budokai Tenkaichi 3.sh`)
- **Installed & Verified (Dec 27, 2026):** `impressivestay6355-cmyk/tenkaichi-r36` (`v1.10`, native `aarch64`, `GLIBC <= 2.27`, OpenGL ES 3) unpacked from Redump `SLUS-21678` (`gamedata/` `2.8G`, 13 files, `layout=afs`; `assets/bt3.iso` deleted, `/storage/user` `~77.8G` free).
- **Performance & Config:** `aspect_milli=1333` + `menus_43=1` (native `4:3`), `fx_off=56`, `frameskip=0`, `rgb10max3` before `libs.aarch64`, `ALSA softvol`, scoped CPU+GPU `performance` governor restored on exit (no `zram`). `log.txt`: `60 FPS` menus, `29.8–30.0 FPS` (`99–102%`) fights.
- **Opening Audio:** `gamedata/disc/DATA/ZS3USOP.ADX` swapped to user-supplied vocal track (`48000 Hz` stereo CRI ADX, `4,496,000` samples / `93.667s` via `ffmpeg -c:a adpcm_adx`); original saved at `dbzbt3/ZS3USOP.ADX.orig`.

## Saturn Update (`v0.2.6` `RA: YABANJIN` + 4 New `.chd`s)
- **`RA: YABANJIN`:** Available via **`SELECT -> CORES -> RA: YABANJIN`** (natively accepts `/storage/user/BIOS/saturn_bios.bin`, `mpr-17933.bin` NA/EU). `standalone:yabasanshiro-pirry` remains default.
- **Added Dec 27, 2026 (ready to test):** `Burning Rangers (Japan).chd` (`273M`), `Cyberbots - Fullmetal Madness (Japan) (2M).chd` (`342M`), `Dennou Senki - Virtual On - Cyber Troopers (Japan).chd` (`234M`), `Metal Slug - Super Vehicle-001 (Japan) (Rev A).chd` (`322M`, 1 MB RAM cart). `7` Saturn `.chd`s total.

## GTA: Vice City (`PORTS/Vice City.sh` -> `vc/reVC`)
- **Installed & Verified (Dec 27, 2026):** Native ARM64 `mrxenginner/reVC` (`miami` branch, has `src/skel/sdl2/sdl2.cpp`), OpenGL ES 3.2, full original PC assets + all 1,221 radio/audio files (`~1.5G`), `ALSA softvol`, `rgb10max3/libSDL2`, scoped CPU+GPU `performance` governor restored on exit.
- **Patches & files (`ports/vc/`):** `Vice City.sh`, `glibc_compat.c` (`--wrap=sqrtf,acosf,asinf,atan2f,log10f,__isoc23_strtol,__isoc23_strtoul,__isoc23_sscanf` + `-static-libstdc++`, `GLIBC <= 2.36`), `librw-arcd.patch` (GLES 3.1/2.0 profile priority, `RGBA8` + 24-bit depth + 8-bit stencil + skip 1x MSAA, `<4px` DXT bounds guard), `revc-arcd.patch` (direct `retrogame_joypad` open + `InitDefaultControlConfigJoyPad(16)`, menu-only `DPAD_*` buttons, `USE_TXD_CDIMAGE` disabled to avoid broken Mali-G52 FBO readback into `txd.img` & save `1.2G`, `PLUMOS_ARCD_V3=1` Saturn `R1`/`R2` chord layer).
- **`v3` Saturn Controls (`PLUMOS_ARCD_V3=1`):** `D-Pad` Move/Steer · `B` Sprint/Gas/Zoom- · `A` Jump/Brake/Zoom+ · `Y` Fire/Drive-By · `X` Enter/Exit Car · `Z`/`C` Weapon-/+ & Look L/R (`Z+C` Look Behind) · `L1` Lock-On/Handbrake · `L2` Phone/Radio · `SELECT` Cycle Cam · `START` Pause/Map · **Hold `R1`** Right Stick (`+L2`=`L3` Crouch/Horn, `+X`=`R3` Look Back/Sub-Mission) · **Hold `R2`** 50% Half-Analog Tilt · `F + START` Exit.

## Artwork Status (Dec 27, 2026)
- **`Images/ports/`:** Added covers for `BattleShip JP` (*Super Smash Bros. JP* N64), `Vice City`, `DBZ Budokai Tenkaichi 3`, `Carmageddon` & `Carmageddon - Splat Pack` (1997 PC box), `Crypt of the NecroDancer` (from `PORTS/necrodancer/cover.png`), `Doom Engines`, `Lode Runner Online`, and `Touhou 6` (`enwiki File:Th06cover.jpg`).
- **`Images/saturn/`:** `7/7` exact Japanese `Named_Boxarts`. Also added `cps3/redearth`, `supergrafx/1941`, `megadrive/Comix Zone`, `gba/Astro Boy` & `Worms World Party`, and `nes/Micro Machines`.
- **`favorites.json` / `recent.json`:** Backfilled existing on-disk thumbnails (`favorites.json` `15/15`; `recent.json` all games except `Videos`/`Random Video` utility items). Run `Refresh TOP` to clear stale `NecroDancer.sh`.

## TODO / Watchlist
- Add **`Dynamite Deka` (Japan, Sega Saturn `.chd`)** (+ Japanese box art) to `SATURN/` (test on `SA: YABASANSHIRO-PIRRY`, `RA: YABANJIN` as backup).
- Hide FPS metrics by default on `yabasanshiro` (`SA: YABASANSHIRO-PIRRY`).
- **`bodriodroid/ZGIRLSLOADER`** (*Skullgirls 2nd Encore* native ARM64 C/C++ + SDL2 recreation, reads extracted PC `.gfs` files incl. JP voices): Check status later once it matures past its current WIP/half-playable state. (Backup option: native Linux x86_64 *Skullgirls* via `Box64` + `gl4es` + 2D Backgrounds.)
- Test **`RA: YABANJIN`** + the 4 new Saturn `.chd`s (*Burning Rangers*, *Cyberbots*, *Virtual On*, *Metal Slug Rev A*).

## Verified Test Notes (Dec 27, 2026)
- **Saturn:** *Burning Rangers (Japan)* runs ~59–60 fps (brief 57–58 dips) and *Metal Slug (Japan) (Rev A)* works on `SA: YABASANSHIRO-PIRRY`. *Cyberbots (Japan) (2M)* freezes at FMV/mode transitions on PIRRY, but runs cleanly on **`RA: YABANJIN`** (`14,433` frames pushed, `24` dropped).
- **Crypt of the NecroDancer:** If it closes cleanly right after the "restore last session" prompt (even when picking No), rename stale `PORTS/necrodancer/userdata/Library/Application Support/NecroDancer/saves/fallback.necrosave` to `.bak`.
