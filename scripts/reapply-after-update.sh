#!/usr/bin/env bash
set -euo pipefail
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
F=/storage/plumos-rk3566/frontend
D="$F/emulator/standalone/mupen64plus-gliden64"

mkdir -p ~/plumos
aarch64-linux-gnu-gcc -std=gnu99 -O2 -Wall -shared -fPIC -o ~/plumos/mupen64plus-input-sdl.so "$REPO_DIR/src/walk_proxy.c" -ldl
aarch64-linux-gnu-nm -D ~/plumos/mupen64plus-input-sdl.so | grep -qE "GLIBC_2\.(3[789]|4)" && { echo "GLIBC > 2.36 detected!"; exit 1; }
sudo adb shell "grep -q PLUMOS_N64_WALK_PCT $D/mupen64plus-input-sdl.so || cp $D/mupen64plus-input-sdl.so $D/mupen64plus-input-sdl-orig.so"
sudo adb push ~/plumos/mupen64plus-input-sdl.so "$D/mupen64plus-input-sdl.so"
sudo adb push "$REPO_DIR/scripts/plumos-random-launch" "$F/bin/plumos-random-launch"
sudo adb shell "chmod 755 $F/bin/plumos-random-launch $D/mupen64plus-input-sdl*.so && mkdir -p /storage/user/Roms/RANDOM && : > '/storage/user/Roms/RANDOM/Random Game.rnd' && : > $F/cores/random_libretro.so"

sudo adb shell '
F=/storage/plumos-rk3566/frontend; R=$F/bin/plumos-retroarch-launch
grep -q -- "--system random" "$R" || { cp "$R" "$R.bak"
  { head -n 2 "$R"; echo "case \" \$* \" in *\" --system random \"*) exec \"\${PLUMOS_ROOT:-$F}/bin/plumos-random-launch\" ;; esac"; tail -n +3 "$R"; } > "$R.tmp" && mv "$R.tmp" "$R" && chmod 755 "$R"; }
grep -q "/tmp/retroarch" "$R" || { grep -q -- "--system random" "$R" || cp "$R" "$R.bak"; sed -i "s|RUNTIME_ROOT/retroarch\"|RUNTIME_ROOT/retroarch\" /tmp/retroarch|" "$R"; }
CFG=$F/config/retroarch/retroarch-rk3566.cfg; [ -f "$CFG" ] && { [ -f "$CFG.bak" ] || cp "$CFG" "$CFG.bak"; sed -i "s|^cache_directory = \"/run/plumos/cache/retroarch\"|cache_directory = \"/tmp/retroarch\"|" "$CFG"; }
$F/bin/plumos-python -c "import json,pathlib; p=pathlib.Path(\"$F/config/frontend/systems.json\"); d=json.loads(p.read_text()); next(x for x in d[\"systems\"] if x[\"id\"]==\"n64\")[\"default_launch_profile\"]=\"standalone:mupen64plus-gliden64\"; d[\"systems\"]=[x for x in d[\"systems\"] if x.get(\"id\")!=\"random\"]; d[\"systems\"].insert(0,{\"id\":\"random\",\"display_name\":\"Random Game\",\"short_name\":\"Random\",\"sort_order\":1,\"hardware\":\"app\",\"enabled\":True,\"pinned\":True,\"directory_aliases\":[{\"name\":\"RANDOM\",\"source\":\"plumos\",\"priority\":10}],\"extensions\":[\"rnd\"],\"artwork\":{\"lookup\":[]},\"launch_profiles\":[\"retroarch:random\"],\"default_launch_profile\":\"retroarch:random\",\"default_cpu_policy\":\"ondemand\",\"scraper\":{\"enabled\":False,\"reason\":\"disabled\"}}); p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+\"\n\")"
'

sudo adb shell '
F=/storage/plumos-rk3566/frontend
$F/bin/plumos-python -c "import json,pathlib; p=pathlib.Path(\"$F/config/frontend/apps.json\"); d=json.loads(p.read_text()); d[\"apps\"]=[x for x in d[\"apps\"] if x.get(\"id\")!=\"random_game\"]; d[\"apps\"].insert(0,{\"id\":\"random_game\",\"display_name\":\"Random Game\",\"kind\":\"tool\",\"launch_profile\":\"shell:\$PLUMOS_ROOT/bin/plumos-random-launch\",\"visible\":True,\"menu\":\"apps\"}); p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+\"\n\")"
$F/bin/plumos-python -c "import json,pathlib; p=pathlib.Path(\"$F/config/frontend/settings.json\"); d=json.loads(p.read_text()); d.update({\"show_empty_systems\":False,\"show_favorites_on_top\":True,\"show_recent_on_top\":True}); p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+\"\n\")"
'

aarch64-linux-gnu-gcc -std=gnu99 -O2 -Wall -o ~/plumos/plumos-pm-exit-chord "$REPO_DIR/src/pm_exit_chord.c"
aarch64-linux-gnu-nm -D ~/plumos/plumos-pm-exit-chord | grep -qE "GLIBC_2\.(3[789]|4)" && { echo "GLIBC > 2.36 detected!"; exit 1; }
sudo adb push ~/plumos/plumos-pm-exit-chord "$F/bin/plumos-pm-exit-chord"
sudo adb shell '
F=/storage/plumos-rk3566/frontend; L=$F/bin/plumos-portmaster-port-launch
chmod 755 $F/bin/plumos-pm-exit-chord; grep -q "plumos-pm-exit-chord" "$L" || cp "$L" "$L.bak"
$F/bin/plumos-python - << "PY"
import pathlib, sys
p = pathlib.Path("/storage/plumos-rk3566/frontend/bin/plumos-portmaster-port-launch")
t = p.read_text()
if "plumos-pm-exit-chord" not in t:
    if "cleanup_done=1\n" in t and "wait \"$child\"\n" in t:
        t = t.replace("cleanup_done=1\n", "cleanup_done=1\n  [ -n \"${chord_pid:-}\" ] && kill -TERM \"$chord_pid\" 2>/dev/null || true\n", 1)
        t = t.replace("wait \"$child\"\n", "[ -x \"${PLUMOS_ROOT}/bin/plumos-pm-exit-chord\" ] && { \"${PLUMOS_ROOT}/bin/plumos-pm-exit-chord\" \"$$\" \"$child\" </dev/null >/dev/null 2>&1 & chord_pid=$!; }\nwait \"$child\"\n", 1)
        p.write_text(t)
    else:
        print("WARN: port-launch anchors changed; inspect manually", file=sys.stderr)
PY
'

sudo adb shell "grep -q 'bind_target=' $F/apps/portmaster/adapter/shims/mount || cp $F/apps/portmaster/adapter/shims/mount $F/apps/portmaster/adapter/shims/mount.bak; grep -q 'index(m,s)' $F/bin/plumos-portmaster-mount-cleanup || cp $F/bin/plumos-portmaster-mount-cleanup $F/bin/plumos-portmaster-mount-cleanup.bak"
sudo adb pull "$F/apps/portmaster/adapter/shims/mount" ~/plumos/pm-mount-shim
sudo adb pull "$F/bin/plumos-portmaster-mount-cleanup" ~/plumos/pm-mount-cleanup
sudo chown "$USER:$USER" ~/plumos/pm-mount-shim ~/plumos/pm-mount-cleanup
python3 "$REPO_DIR/scripts/patch-portmaster-mounts.py" ~/plumos/pm-mount-shim ~/plumos/pm-mount-cleanup
sudo adb push ~/plumos/pm-mount-shim "$F/apps/portmaster/adapter/shims/mount"
sudo adb push ~/plumos/pm-mount-cleanup "$F/bin/plumos-portmaster-mount-cleanup"
sudo adb shell "chmod 755 $F/apps/portmaster/adapter/shims/mount $F/bin/plumos-portmaster-mount-cleanup && sh -n $F/apps/portmaster/adapter/shims/mount $F/bin/plumos-portmaster-mount-cleanup && sync && echo 'Re-applied cleanly! Reboot handheld + run Refresh TOP.'"
