#!/bin/bash
GAMEDIR="/storage/user/Roms/PORTS/dbzbt3"
exec > "$GAMEDIR/log.txt" 2>&1
echo "=== DBZ Budokai Tenkaichi 3 launch $(date) ==="

export PLUMOS_ROOT="${PLUMOS_ROOT:-/storage/plumos-rk3566/frontend}"
export BT3_LAUNCHER="$(readlink -f -- "$0" 2>/dev/null || echo "$0")"
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

if [ -d "/opt/system/Tools/PortMaster/" ]; then
    controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
    controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
    controlfolder="$XDG_DATA_HOME/PortMaster"
else
    controlfolder="/roms/ports/PortMaster"
fi
if [ -f "$controlfolder/control.txt" ]; then
    source "$controlfolder/control.txt"
    [ -f "${controlfolder}/mod_${CFW_NAME:-}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
    command -v get_controls >/dev/null 2>&1 && get_controls
fi

[ -n "${directory:-}" ] && [ -d "/${directory}/ports/dbzbt3" ] && GAMEDIR="/${directory}/ports/dbzbt3"
cd "$GAMEDIR" || exit 1
chmod +x "$GAMEDIR/bt3.aarch64" "$GAMEDIR/bt3-install.aarch64" "$GAMEDIR/bt3-progress.aarch64" 2>/dev/null || true

ORIG_CPU_GOV=""
ORIG_GPU_GOV=""
restore_all() {
    rm -f /tmp/dbzbt3-asound.conf
    if [ -n "$ORIG_CPU_GOV" ]; then
        for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
            [ -w "$g" ] && echo "$ORIG_CPU_GOV" > "$g" 2>/dev/null || true
        done
        echo "[dbzbt3] restored cpu=$ORIG_CPU_GOV"
        ORIG_CPU_GOV=""
    fi
    if [ -n "$ORIG_GPU_GOV" ] && [ -w /sys/class/devfreq/fde60000.gpu/governor ]; then
        echo "$ORIG_GPU_GOV" > /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null || true
        echo "[dbzbt3] restored gpu=$ORIG_GPU_GOV"
        ORIG_GPU_GOV=""
    fi
}
trap 'restore_all' EXIT INT TERM

[ -r /sys/devices/system/cpu/cpufreq/policy0/scaling_governor ] && ORIG_CPU_GOV="$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_governor 2>/dev/null)"
[ -r /sys/class/devfreq/fde60000.gpu/governor ] && ORIG_GPU_GOV="$(cat /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null)"
for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [ -w "$g" ] && echo performance > "$g" 2>/dev/null || true
done
[ -w /sys/class/devfreq/fde60000.gpu/governor ] && echo performance > /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null || true
echo "[dbzbt3] gov cpu=${ORIG_CPU_GOV}->performance gpu=${ORIG_GPU_GOV}->performance"

if [ ! -f "$GAMEDIR/gamedata/.installed" ]; then
    echo "[dbzbt3] ERROR: gamedata/.installed missing"
    exit 1
fi

[ -f "$GAMEDIR/bt3_settings.txt" ] || cp "$GAMEDIR/bt3_settings.default.txt" "$GAMEDIR/bt3_settings.txt"
mkdir -p "$GAMEDIR/saves" "$GAMEDIR/textures" "$GAMEDIR/stages" "$GAMEDIR/songs" "$GAMEDIR/gamedata/mods"

cat > /tmp/dbzbt3-asound.conf <<'ASOUND'
</usr/share/alsa/alsa.conf>
ctl.!default { type hw card 0 }
pcm.bt3_softvol {
    type softvol
    slave.pcm "plughw:0,0"
    control { name "Soft Volume Master" card 0 }
    min_dB -90.0
    max_dB 0.0
    resolution 256
}
pcm.plumos_output { type plug slave.pcm "bt3_softvol" }
pcm.!default { type plug slave.pcm "bt3_softvol" }
ASOUND
export ALSA_CONFIG_PATH=/tmp/dbzbt3-asound.conf
export AUDIODEV=plumos_output
export ALSOFT_DRIVERS=alsa

export HOME="$GAMEDIR"
export LD_LIBRARY_PATH="${PLUMOS_ROOT}/lib/rgb10max3:${GAMEDIR}/libs.aarch64${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
export SDL3SHIM_SDL2_VIDEODRIVER="kmsdrm"
export SDL3SHIM_SDL2_AUDIODRIVER="alsa"
export SDL_VIDEODRIVER="sdl2"
export SDL_AUDIODRIVER="sdl2"
if [ -n "${sdl_controllerconfig:-}" ] && [ "${#sdl_controllerconfig}" -lt 100000 ]; then
    export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
fi

echo "LD_LIBRARY_PATH=$LD_LIBRARY_PATH"
echo "LD_PRELOAD=${LD_PRELOAD:-}"
echo "GPTOKEYB=${GPTOKEYB:-unset} GPTOKEYB2=${GPTOKEYB2:-unset}"

if [ -n "${GPTOKEYB2:-}" ]; then
    $GPTOKEYB2 "bt3.aarch64" -c "$GAMEDIR/bt3.ini" >/dev/null 2>&1 &
elif [ -n "${GPTOKEYB:-}" ]; then
    $GPTOKEYB "bt3.aarch64" >/dev/null 2>&1 &
fi

command -v pm_platform_helper >/dev/null 2>&1 && pm_platform_helper "$GAMEDIR/bt3.aarch64" >/dev/null
./bt3.aarch64 &
game=$!
sleep 1
for t in /proc/$game/task/*; do renice -n -10 -p "${t##*/}" >/dev/null 2>&1 || true; done
wait "$game"
rc=$?
echo "=== DBZ Budokai Tenkaichi 3 exit rc=$rc ==="
restore_all
command -v pm_finish >/dev/null 2>&1 && pm_finish
exit $rc
