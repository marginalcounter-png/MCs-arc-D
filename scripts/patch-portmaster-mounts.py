#!/usr/bin/env python3
import pathlib, sys
shim_p, clean_p = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
s = shim_p.read_text()
ins = '''bind_target=""
case "${1:-}" in
  --bind|-B) [ "$#" -eq 3 ] && bind_target="$3" ;;
  -o) [ "${2:-}" = bind ] && [ "$#" -eq 4 ] && bind_target="$4" ;;
esac
if [ -n "$bind_target" ]; then
  "$MOUNT_BIN" "$@"
  rt="$(readlink -f "$bind_target" 2>/dev/null || printf '%s' "${bind_target%/}")"
  rs="$(readlink -f "$STATE_ROOT" 2>/dev/null || printf '%s' "$STATE_ROOT")"
  rd="$(readlink -f "$DATA_ROOT" 2>/dev/null || printf '%s' "$DATA_ROOT")"
  case "$rt" in
    "${rs}/home/"*|"${rd}/upstream/"*|"${STATE_ROOT}/home/"*|"${DATA_ROOT}/upstream/"*)
      if [ -n "$MOUNTS_FILE" ]; then mkdir -p "$(dirname "$MOUNTS_FILE")"; printf '%s\n' "$rt" >> "$MOUNTS_FILE"; fi ;;
  esac
  exit 0
fi

'''
if "bind_target=" not in s:
    if 'source_path="${1:-}"' in s:
        shim_p.write_text(s.replace('source_path="${1:-}"', ins + 'source_path="${1:-}"', 1))
    else:
        print("WARN: shims/mount anchor changed upstream; inspect manually", file=sys.stderr)
c = clean_p.read_text()
scan = r'''awk -v s="${STATE_ROOT}/home/" -v d="${DATA_ROOT}/upstream/" -v pm="${PM_DIR}" '{ m=$5; gsub(/\\040/, " ", m); if ((index(m,s)==1 || index(m,d)==1) && m!=pm && index(m,pm"/")!=1) print m }' "$MOUNTINFO" 2>/dev/null >> "$work_file" || true''' + "\n"
if "index(m,s)" not in c:
    if 'done\n\nallowed_target()' in c:
        c = c.replace('done\n\nallowed_target()', 'done\n' + scan + '\nallowed_target()', 1)
    else:
        print("WARN: mount-cleanup scan anchor changed; inspect manually", file=sys.stderr)
if '"${DATA_ROOT}/upstream/"*' not in c:
    if '    "${STATE_ROOT}/home/"*) return 0 ;;' in c:
        c = c.replace('    "${STATE_ROOT}/home/"*) return 0 ;;', '    "${PM_DIR}"|"${PM_DIR}/"*) return 1 ;;\n    "${STATE_ROOT}/home/"*|"${DATA_ROOT}/upstream/"*) return 0 ;;', 1)
    else:
        print("WARN: allowed_target anchor changed; inspect manually", file=sys.stderr)
old_is = "'tolower($5) == tolower(path) { found=1 } END { exit !found }'"
new_is = r"""'{ m=$5; gsub(/\\040/, " ", m); if (tolower(m) == tolower(path)) { found=1; exit } } END { exit !found }'"""
if "\\040" not in c:
    if old_is in c:
        c = c.replace(old_is, new_is, 1)
    else:
        print("WARN: is_mounted anchor changed; inspect manually", file=sys.stderr)
clean_p.write_text(c)
