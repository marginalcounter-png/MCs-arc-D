import os, struct, zipfile
lynx_dir = "/storage/user/Roms/LYNX"
done = skip = err = 0
for fn in sorted(os.listdir(lynx_dir)):
    if not fn.lower().endswith(".zip"): continue
    zp = os.path.join(lynx_dir, fn)
    try:
        with zipfile.ZipFile(zp, "r") as zin:
            names = [i.filename for i in zin.infolist() if not i.is_dir()]
            if not names or names[0].lower().endswith(".lnx"): skip += 1; continue
            inner, raw = names[0], zin.read(names[0])
        if raw[:4] == b"LYNX": out_data = raw
        else:
            t = os.path.splitext(fn)[0].encode("ascii", "replace")[:31].ljust(32, b"\0")
            out_data = struct.pack("<4sHHH32s16sB5s", b"LYNX", len(raw)>>8, 0, 1, t, b"Atari".ljust(16, b"\0"), 0, b"\0"*5) + raw
        out_name, tmp = os.path.splitext(inner)[0] + ".lnx", zp + ".tmp"
        with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_DEFLATED) as zout: zout.writestr(out_name, out_data)
        with zipfile.ZipFile(tmp, "r") as zchk: assert len(zchk.read(out_name)) == len(out_data)
        os.replace(tmp, zp); done += 1
    except Exception as e: print("ERR:", fn, e); err += 1
os.sync(); print(f"Lynx converted: {done}, skipped: {skip}, errors: {err}")
