#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob
SRC="/home/mint/Downloads/PS1_Games"
STAGE="$HOME/plumos/ps1_stage"
DST="/storage/user/Roms/PS"
MODE="${1:-all}"
CORES=$(nproc)
NP=$(( CORES >= 4 ? 2 : 1 ))
RUN="nice -n 15"; command -v ionice >/dev/null && RUN="ionice -c 3 $RUN"

if [ "$MODE" != "--push-only" ]; then
  rm -rf "$STAGE/work" "$STAGE/tmp" && mkdir -p "$STAGE/work" "$STAGE/tmp" "$STAGE/chd"
  find "$STAGE/chd" -type f -empty -delete
  for zip in "$SRC"/*.zip; do
    base=$(basename "$zip" .zip); out="$STAGE/chd/${base}.chd"
    if [ -s "$out" ]; then
      echo "=== Verifying $base ==="
      if $RUN chdman verify -i "$out"; then continue; fi
      echo "Corrupt CHD, reconverting: $base"; rm -f "$out"
    fi
    echo "=== Extracting $base ==="
    mkdir -p "$STAGE/work/$base"
    $RUN unzip -q "$zip" -d "$STAGE/work/$base"
    cue=$(find "$STAGE/work/$base" -maxdepth 2 -type f -iname "*.cue" | head -n1)
    [ -n "$cue" ] || { echo "No .cue in $zip"; exit 1; }
    echo "=== Converting $base (-np $NP) ==="
    (cd "$(dirname "$cue")" && $RUN chdman createcd -np "$NP" -i "$(basename "$cue")" -o "$STAGE/tmp/${base}.chd")
    mv "$STAGE/tmp/${base}.chd" "$out"
    rm -rf "$STAGE/work/$base"
  done
fi
if [ "$MODE" != "--convert-only" ]; then
  sudo adb get-state >/dev/null
  sudo adb shell "mkdir -p '$DST' && df -h /storage/user"
  for chd in "$STAGE/chd"/*.chd; do
    echo "=== Pushing $(basename "$chd") ==="
    sudo adb push "$chd" "$DST/$(basename "$chd")"
  done
  sudo adb shell "sync && ls -lh '$DST'"
  rm -rf "$STAGE"
  echo "Done! Run START -> UI Settings -> Refresh TOP on your ARC-D."
fi
