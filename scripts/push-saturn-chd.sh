#!/usr/bin/env bash
set -euo pipefail
SRC="/home/mint/Downloads/Minerva_Myrient/Redump/Sega - Saturn"
STAGE="$HOME/plumos/saturn_stage"
DST="/storage/user/Roms/SATURN"

command -v chdman >/dev/null && command -v unzip >/dev/null || { sudo apt-get update && sudo apt-get install -y mame-tools unzip; }
unset ADB_LIBUSB
sudo adb kill-server 2>/dev/null || true
sudo adb start-server && sudo adb get-state >/dev/null
sudo adb shell "df -h /storage/user && ls -lh /storage/user/BIOS/saturn_bios.bin"

rm -rf "$STAGE" && mkdir -p "$STAGE/work" "$STAGE/chd"
shopt -s nullglob
for zip in "$SRC"/*.zip; do
  base=$(basename "$zip" .zip)
  echo "=== Extracting $base ==="
  unzip -q "$zip" -d "$STAGE/work/$base"
  cue=$(find "$STAGE/work/$base" -maxdepth 2 -type f -iname "*.cue" | head -n1)
  [ -n "$cue" ] || { echo "No .cue in $zip"; exit 1; }
  echo "=== Creating ${base}.chd ==="
  (cd "$(dirname "$cue")" && chdman createcd -i "$(basename "$cue")" -o "$STAGE/chd/${base}.chd")
  rm -rf "$STAGE/work/$base"
done

sudo adb shell "mkdir -p '$DST'"
for chd in "$STAGE/chd"/*.chd; do
  echo "=== Pushing $(basename "$chd") ==="
  sudo adb push "$chd" "$DST/$(basename "$chd")"
done
sudo adb shell "sync && ls -lh '$DST'"
rm -rf "$STAGE"
echo "Done! Run START -> UI Settings -> Refresh TOP on your ARC-D."
