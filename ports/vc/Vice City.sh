#!/bin/bash
GAMEDIR="/storage/user/Roms/PORTS/vc"
exec > "$GAMEDIR/log.txt" 2>&1
echo "=== GTA: Vice City (reVC) launch $(date) ==="

export PLUMOS_ROOT="${PLUMOS_ROOT:-/storage/plumos-rk3566/frontend}"
cd "$GAMEDIR" || exit 1
chmod +x "$GAMEDIR/reVC" 2>/dev/null || true

ORIG_CPU_GOV=""
ORIG_GPU_GOV=""
restore_all() {
    rm -f /tmp/vc-asound.conf
    if [ -n "$ORIG_CPU_GOV" ]; then
        for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
            [ -w "$g" ] && echo "$ORIG_CPU_GOV" > "$g" 2>/dev/null || true
        done
        echo "[vc] restored cpu=$ORIG_CPU_GOV"
        ORIG_CPU_GOV=""
    fi
    if [ -n "$ORIG_GPU_GOV" ] && [ -w /sys/class/devfreq/fde60000.gpu/governor ]; then
        echo "$ORIG_GPU_GOV" > /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null || true
        echo "[vc] restored gpu=$ORIG_GPU_GOV"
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
echo "[vc] gov cpu=${ORIG_CPU_GOV}->performance gpu=${ORIG_GPU_GOV}->performance"

cat > /tmp/vc-asound.conf <<'ASOUND'
</usr/share/alsa/alsa.conf>
ctl.!default { type hw card 0 }
pcm.vc_softvol {
    type softvol
    slave.pcm "plughw:0,0"
    control { name "Soft Volume Master" card 0 }
    min_dB -90.0
    max_dB 0.0
    resolution 256
}
pcm.plumos_output { type plug slave.pcm "vc_softvol" }
pcm.!default { type plug slave.pcm "vc_softvol" }
ASOUND
export ALSA_CONFIG_PATH=/tmp/vc-asound.conf
export AUDIODEV=plumos_output
export ALSOFT_DRIVERS=alsa

export HOME="$GAMEDIR"
export XDG_DATA_HOME="$GAMEDIR"
export LD_LIBRARY_PATH="${PLUMOS_ROOT}/lib/rgb10max3${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
export SDL_VIDEODRIVER="kmsdrm"
export SDL_AUDIODRIVER="alsa"
export SDL_GAMECONTROLLERCONFIG="190000004b4800000111000000010000,retrogame_joypad,platform:Linux,a:b0,b:b1,x:b2,y:b3,back:b8,start:b9,guide:b10,leftshoulder:b4,rightshoulder:b5,leftstick:b11,rightstick:b12,dpup:b13,dpdown:b14,dpleft:b15,dpright:b16,lefttrigger:b6,righttrigger:b7,"
export PLUMOS_ARCD_V3=1

echo "LD_LIBRARY_PATH=$LD_LIBRARY_PATH"
echo "LD_PRELOAD=${LD_PRELOAD:-}"

./reVC
rc=$?
echo "=== GTA: Vice City exit rc=$rc ==="
restore_all
exit $rc
