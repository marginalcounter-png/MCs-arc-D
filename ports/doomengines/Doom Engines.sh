#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

# Variables
GAMEDIR="/$directory/ports/doomengines"

GZDOOM1="$GAMEDIR/configs/gzdoom/gzdoom.ini"
GZDOOM2="$GAMEDIR/configs/gzdoom/heretic.ini"
GZDOOM3="$GAMEDIR/configs/gzdoom/hexen.ini"
GZDOOM4="$GAMEDIR/configs/gzdoom/strife.ini"
CRISPY1="$GAMEDIR/configs/crispy-doom/crispy-doom.cfg"
CRISPY2="$GAMEDIR/configs/crispy-doom/crispy-heretic.cfg"
CRISPY3="$GAMEDIR/configs/crispy-doom/crispy-hexen.cfg"
CRISPY4="$GAMEDIR/configs/crispy-doom/crispy-strife.cfg"

# CD and set permissions
cd $GAMEDIR
exec > "$GAMEDIR/log.txt" 2>&1
$ESUDO chmod +xwr -R $GAMEDIR/*

# Exports
cat > /tmp/doomengines-asound.conf <<'ASOUND'
</usr/share/alsa/alsa.conf>
ctl.!default { type hw card 0 }
pcm.doom_softvol {
    type softvol
    slave.pcm "plughw:0,0"
    control { name "Soft Volume Master" card 0 }
    min_dB -90.0
    max_dB 0.0
    resolution 256
}
pcm.plumos_output { type plug slave.pcm "doom_softvol" }
pcm.!default { type plug slave.pcm "doom_softvol" }
ASOUND
export ALSA_CONFIG_PATH=/tmp/doomengines-asound.conf
export AUDIODEV=plumos_output
export ALSOFT_DRIVERS=alsa
trap 'rm -f /tmp/doomengines-asound.conf' EXIT
export LD_LIBRARY_PATH="$GAMEDIR/libs/lovelibs:$LD_LIBRARY_PATH"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
export XDG_DATA_HOME="$GAMEDIR/configs"
export TEXTINPUTINTERACTIVE="Y"        # enables interactive text input mode
export TEXTINPUTNOAUTOCAPITALS="Y"     # disables automatic capitalisation of first letter of words in interactive text input mode
export TEXTINPUTADDEXTRASYMBOLS="Y"    # enables additional symbols for interactive text input

# Convert all files in iwads and mods folders to lowercase
for folder in "$GAMEDIR/iwads" "$GAMEDIR/mods"; do
    if [ -d "$folder" ]; then
        find "$folder" -type f | while read -r file; do
            lowercase_file=$(echo "$file" | tr "[:upper:]" "[:lower:]")
            if [ "$file" != "$lowercase_file" ] && [ ! "$file" -ef "$lowercase_file" ]; then
                mv "$file" "${file}.tmp_lc" && mv "${file}.tmp_lc" "$lowercase_file"
            fi
        done
    fi
done

# Run launcher
chmod +xr ./love
$GPTOKEYB "love" &
./love .

[ -f selected_game.txt ] || { pm_finish; exit 0; }
# Read line from selected_game.txt
while IFS= read -r line; do
    if [ -z "$FILE" ]; then
        FILE="$line"  # First line is FILE
    else
        ENGINE="$line" # Second line is ENGINE
    fi
done < selected_game.txt

# Cleanup launcher
if [ -f selected_game.txt ]; then
    export LD_LIBRARY_PATH="$GAMEDIR/libs:$LD_LIBRARY_PATH"
    rm -rf selected_game.txt
    pm_finish
else
    exit
fi

# Modify resolution in config files
gzdoom_configs="$GAMEDIR"/configs/gzdoom/*.ini
for config in $gzdoom_configs; do
    sed -i "s/^vid_defheight=[0-9]\+/vid_defheight=$DISPLAY_HEIGHT/" "$config"
    sed -i "s/^vid_defwidth=[0-9]\+/vid_defwidth=$DISPLAY_WIDTH/" "$config"
done

crispy_configs="$CRISPY1 $CRISPY2 $CRISPY3 $CRISPY4"
for config in $crispy_configs; do
    sed -i "s/^window_height=[0-9]\+/window_height=$DISPLAY_HEIGHT/" "$config"
    sed -i "s/^window_width=[0-9]\+/window_width=$DISPLAY_WIDTH/" "$config"
done

# If Exit chosen from launcher, quit
if [ "$FILE" = "Exit" ]; then
    exit
fi

# Function to convert a string to lowercase
to_lower() {
    echo "$1" | tr '[:upper:]' '[:lower:]'
}

# Build arguments
if [ -n "$FILE" ]; then
    dos2unix "$FILE" >/dev/null 2>&1
    TMP=$IFS
    while IFS== read -r key value; do
        case "$key" in
            ENGINE)
                ENGINE="$value"
                ;;
            IWAD)
                ARGS="$ARGS -iwad $GAMEDIR/$(to_lower "$value")"
                IWAD=$(to_lower "$value")
                ;;
            MOD)
                ARGS="$ARGS -file $GAMEDIR/$(to_lower "$value")"
                ;;
            DIFF)
                ARGS="$ARGS +set skill $value"
                ;;
            MAP)
                ARGS="$ARGS +map $value"
                ;;
            INI)
                INI=$(to_lower "$value")
        esac
    done < "$FILE"
    IFS=$TMP
fi

# Normalize $ENGINE and $INI
ENGINE_BASE="$(basename "$ENGINE")"
IWAD_BASE=$(basename "$IWAD")

# Switch the engine based on the IWAD selected or default if no ENGINE key provided
if [ "$ENGINE_BASE" = "crispydoom" ]; then
    case "$IWAD_BASE" in
        "heretic.wad") ENGINE="crispy/crispyheretic" ;;
        "hexen.wad") ENGINE="crispy/crispyhexen" ;;
        "strife1.wad") ENGINE="crispy/crispystrife" ;;
        *) ENGINE="crispy/crispydoom" ;;
    esac
elif [ "$ENGINE" = "gzdoom" ]; then
    ENGINE="gzdoom_4.14.2/$ENGINE"
fi

# Switch INI if it's empty
if [ -z "$INI" ] && [ "$ENGINE_BASE" = "gzdoom" ]; then
    INI="configs/gzdoom/$ENGINE_BASE.ini"
fi

# Add supplemental arguments for gzdoom
if [ "$ENGINE_BASE" = "gzdoom" ]; then
    ARGS="$ARGS -config $INI +gl_es 1 +vid_preferbackend 3 +cl_capfps 0 +vid_fps 0"
fi

# Determine analog sticks available and start gptokeyb
$GPTOKEYB "$ENGINE_BASE" -c "configs/arc-d.gptk" &
i=0; while [ "$i" -lt 15 ]; do grep -qs "Fake Keyboard" /sys/class/input/event*/device/name 2>/dev/null && break; sleep 0.1 2>/dev/null || { sleep 1; break; }; i=$((i+1)); done 

# Disable gamepad
export LD_PRELOAD="$GAMEDIR/libs/hacksdl.so${LD_PRELOAD:+:$LD_PRELOAD}"
export HACKSDL_NO_GAMECONTROLLER=1
export HACKSDL_VERBOSE=0

# Run the game
echo "[LOG]: Running ${ENGINE} with args: ${ARGS}"
pm_platform_helper "$GAMEDIR/engines/$ENGINE" > /dev/null
# grezzo2-perf: lock CPU+GPU to performance only for Grezzo 2, restore on exit
ORIG_CPU_GOV=""
ORIG_GPU_GOV=""
restore_govs() {
    if [ -n "$ORIG_CPU_GOV" ]; then
        for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
            [ -w "$g" ] && echo "$ORIG_CPU_GOV" > "$g" 2>/dev/null || true
        done
        echo "[LOG]: grezzo2-perf restored cpu=$ORIG_CPU_GOV"
        ORIG_CPU_GOV=""
    fi
    if [ -n "$ORIG_GPU_GOV" ] && [ -w /sys/class/devfreq/fde60000.gpu/governor ]; then
        echo "$ORIG_GPU_GOV" > /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null || true
        echo "[LOG]: grezzo2-perf restored gpu=$ORIG_GPU_GOV"
        ORIG_GPU_GOV=""
    fi
}
case "$INI" in
    *grezzo2.ini*)
        [ -r /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor ] && ORIG_CPU_GOV="$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)"
        [ -r /sys/class/devfreq/fde60000.gpu/governor ] && ORIG_GPU_GOV="$(cat /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null)"
        trap 'restore_govs' EXIT INT TERM
        for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
            [ -w "$g" ] && echo performance > "$g" 2>/dev/null || true
        done
        [ -w /sys/class/devfreq/fde60000.gpu/governor ] && echo performance > /sys/class/devfreq/fde60000.gpu/governor 2>/dev/null || true
        ARGS="$ARGS +cl_capfps 1"
        echo "[LOG]: grezzo2-perf enabled (cpu=${ORIG_CPU_GOV}->performance gpu=${ORIG_GPU_GOV}->performance)"
        ;;
esac
./engines/$ENGINE $ARGS
restore_govs

# Cleanup
pm_finish