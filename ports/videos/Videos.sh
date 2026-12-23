#!/bin/bash
set -u
export PLUMOS_ROOT="${PLUMOS_ROOT:-/storage/plumos-rk3566/frontend}"
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH}:${PLUMOS_ROOT}/apps/nextcommander/lib"
export FONTCONFIG_FILE="/storage/user/Roms/PORTS/videos/fonts.conf"
export MPV_APP="${PLUMOS_ROOT}/apps/mpv"
export MPV_ROTATE="90"
mkdir -p /storage/user/Videos
chmod +x /storage/user/Roms/PORTS/videos/videos_app
exec /storage/user/Roms/PORTS/videos/videos_app "$@"
