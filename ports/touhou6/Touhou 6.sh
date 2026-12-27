#!/bin/bash
GAMEDIR="/storage/user/Roms/PORTS/touhou6"
exec > "$GAMEDIR/log.txt" 2>&1
echo "=== Touhou 6 launch $(date) ==="

export PLUMOS_ROOT="${PLUMOS_ROOT:-/storage/plumos-rk3566/frontend}"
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
echo "controlfolder=$controlfolder exists=$([ -f "$controlfolder/control.txt" ] && echo yes || echo no)"
if [ -f "$controlfolder/control.txt" ]; then
    source "$controlfolder/control.txt"
    [ -f "${controlfolder}/mod_${CFW_NAME:-}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
    command -v get_controls >/dev/null 2>&1 && get_controls
fi

[ -n "${directory:-}" ] && [ -d "/${directory}/ports/touhou6" ] && GAMEDIR="/${directory}/ports/touhou6"
cd "$GAMEDIR" || exit 1
echo "GAMEDIR=$GAMEDIR GPTOKEYB=${GPTOKEYB:-unset}"

cat > /tmp/touhou6-asound.conf <<'ASOUND'
</usr/share/alsa/alsa.conf>
ctl.!default { type hw card 0 }
pcm.th06_softvol {
    type softvol
    slave.pcm "plughw:0,0"
    control { name "Soft Volume Master" card 0 }
    min_dB -90.0
    max_dB 0.0
    resolution 256
}
pcm.plumos_output { type plug slave.pcm "th06_softvol" }
pcm.!default { type plug slave.pcm "th06_softvol" }
ASOUND
export ALSA_CONFIG_PATH=/tmp/touhou6-asound.conf
export AUDIODEV=plumos_output
export ALSOFT_DRIVERS=alsa
trap 'rm -f /tmp/touhou6-asound.conf' EXIT

export HOME="$GAMEDIR"
export LD_LIBRARY_PATH="${PLUMOS_ROOT}/lib/rgb10max3:${GAMEDIR}/libs${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
export SDL_VIDEODRIVER="kmsdrm"
export SDL_AUDIODRIVER="alsa"
export SDL_GAMECONTROLLERCONFIG="${sdl_controllerconfig:-}"

chmod +x "$GAMEDIR/th06"
if [ -n "${GPTOKEYB:-}" ]; then
    $GPTOKEYB "th06" -c "$GAMEDIR/touhou6.gptk" &
    i=0
    while [ "$i" -lt 15 ]; do
        grep -qs "Fake Keyboard" /sys/class/input/event*/device/name 2>/dev/null && break
        sleep 0.1 2>/dev/null || { sleep 1; break; }
        i=$((i + 1))
    done
fi

if [ -f "$GAMEDIR/libs/hacksdl.so" ]; then
    export LD_PRELOAD="$GAMEDIR/libs/hacksdl.so${LD_PRELOAD:+:$LD_PRELOAD}"
    export HACKSDL_NO_GAMECONTROLLER=1
    export HACKSDL_VERBOSE=0
fi

command -v pm_platform_helper >/dev/null 2>&1 && pm_platform_helper "$GAMEDIR/th06" >/dev/null
echo "Running ./th06 LD_PRELOAD=${LD_PRELOAD:-}"
./th06
rc=$?
echo "=== Touhou 6 exit rc=$rc ==="
command -v pm_finish >/dev/null 2>&1 && pm_finish
exit $rc
