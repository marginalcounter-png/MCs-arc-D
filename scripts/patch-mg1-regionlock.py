#!/usr/bin/env python3
"""Bypass Konami's Japanese BASVER1 region lock in Metal Gear (Japan).rom (MSX2)."""
import shutil, sys

path = sys.argv[1] if len(sys.argv) > 1 else "Metal Gear (Japan).rom"
shutil.copy2(path, path + ".orig")
with open(path, "r+b") as f:
    d = f.read()
    pos = d.find(b"\x2A\x2B\x00\x7D\xE6\xF7\xC2\x00\x00")
    if pos == -1:
        pos = d.find(b"\xE6\xF7\xC2\x00\x00")
        if pos != -1: pos -= 4
    if pos == -1:
        raise SystemExit("Region lock pattern not found.")
    print(f"Patching 0x{pos:X} (0x{d[pos]:02X} -> 0xC9 RET)")
    f.seek(pos); f.write(b"\xC9")
