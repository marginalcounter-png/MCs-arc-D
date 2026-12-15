#!/usr/bin/env bash
set -euo pipefail
BK_DIR="$HOME/plumos/backups"; mkdir -p "$BK_DIR"
OUT="$BK_DIR/plumos-backup-$(date +%Y%m%d-%H%M%S).tar.gz"; TMP="$OUT.tmp"
trap 'rm -f "$TMP"' EXIT
[ "$(df -Pm "$BK_DIR" | awk 'NR==2{print $4}')" -ge 5000 ] || { echo "Need >=5GB free on Mint"; exit 1; }
sudo adb get-state >/dev/null
[ "$(sudo adb shell "grep -c 'frontend' /proc/mounts || true" | tr -d '\r')" = "1" ] || { echo "Extra mount on frontend!"; exit 1; }
echo "Streaming backup to $OUT..."
if command -v pv >/dev/null; then
  sudo adb exec-out "tar -cf - -C / flash storage/plumos-rk3566/system storage/plumos-rk3566/provision storage/plumos-rk3566/frontend storage/user/BIOS storage/user/Roms/PORTS 2>/run/plumos-353m/bk.err" | pv -fpterb -N "Stream" | gzip -1 > "$TMP"
else
  sudo adb exec-out "tar -cf - -C / flash storage/plumos-rk3566/system storage/plumos-rk3566/provision storage/plumos-rk3566/frontend storage/user/BIOS storage/user/Roms/PORTS 2>/run/plumos-353m/bk.err" | gzip -1 > "$TMP"
fi
ERR=$(sudo adb shell "cat /run/plumos-353m/bk.err 2>/dev/null || true; rm -f /run/plumos-353m/bk.err" | tr -d '\r')
[ -z "$ERR" ] || echo "tar note: $ERR"
echo "Verifying archive integrity..."
if command -v pv >/dev/null; then
  pv -fpterb -N "Verify gz" "$TMP" | gzip -t
  pv -fpterb -N "Verify tar" "$TMP" | tar -tzf - >/dev/null
else
  gzip -t "$TMP" && tar -tzf "$TMP" >/dev/null
fi
mv "$TMP" "$OUT"; trap - EXIT
if [ "${1:-}" = "--both" ]; then
  echo "Mirroring to /storage/user/backups/..."
  sudo adb shell "mkdir -p /storage/user/backups"
  sudo adb push "$OUT" "/storage/user/backups/$(basename "$OUT")"
  sudo adb shell "sync"
fi
echo "Backup complete!"
ls -lh "$OUT"
