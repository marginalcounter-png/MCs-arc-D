#!/bin/bash
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
if [ -d "/opt/system/Tools/PortMaster/" ]; then controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then controlfolder="$XDG_DATA_HOME/PortMaster"
else controlfolder="/roms/ports/PortMaster"; fi
source "$controlfolder/control.txt"
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls
GAMEDIR="/$directory/ports/carmageddon"
cd "$GAMEDIR" || exit 1
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1
chmod +x "$GAMEDIR/dethrace"
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
[ -d "DATA" ] || { pm_message "Missing DATA in $GAMEDIR"; sleep 5; exit 1; }
$GPTOKEYB "dethrace" -c "./dethrace.gptk" &
i=0; while [ "$i" -lt 15 ]; do grep -qs "Fake Keyboard" /sys/class/input/event*/device/name 2>/dev/null && break; sleep 0.1 2>/dev/null || { sleep 1; break; }; i=$((i+1)); done
pm_platform_helper "$GAMEDIR/dethrace"
./dethrace --full-screen -hires
pm_finish
