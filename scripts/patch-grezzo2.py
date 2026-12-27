#!/usr/bin/env python3
"""Build GZDoom 4.14.2-compatible Grezzo 2 v2.5 mod folder for RG ARC-D.

Usage:
  python3 scripts/patch-grezzo2.py ~/Downloads/grezzo-2-win.zip "~/Downloads/GREZZO 2 - MOBILE.apk" /tmp/grezzo2
"""
import io
import re
import sys
import zipfile
from pathlib import Path

DATA_KEEP = [
    "fonts.wad",
    "LUCE3.pk3",
    "FootPrints.pk3",
    "CUSTOMDOOM.wad",
    "SBrightmaps.pk3",
    "TEXTURESREPLACER.wad",
    "DDash.pk3",
    "MUSICAMORTE.pk3",
    "MIRINI.pk3",
    "NEWGREZZOSPRITES.pk3",
    "annuncer.pk3",
    "ENDOOM.wad",
    "NEWWEAPONS.pk3",
    "footsteps_zan.pk3",
    "AMBIENTSOUNDSACAZZO.pk3",
    "SynthPal.wad",
]

SHIM_ZSCRIPT = '''version "4.10"

class CustomMonsterInvasionSpot : Actor
{
    Default
    {
        +NOBLOCKMAP;
        +NOGRAVITY;
    }
}

class CustomPickupInvasionSpot : Actor
{
    Default
    {
        +NOBLOCKMAP;
        +NOGRAVITY;
    }
}

class CustomWeaponInvasionSpot : Actor
{
    Default
    {
        +NOBLOCKMAP;
        +NOGRAVITY;
    }
}

class WeakDoomMonsterSpot : CustomMonsterInvasionSpot {}
class PowerfulDoomMonsterSpot : CustomMonsterInvasionSpot {}
class VeryPowerfulDoomMonsterSpot : CustomMonsterInvasionSpot {}
class AnyDoomMonsterSpot : CustomMonsterInvasionSpot {}
class RuneGiver : PowerupGiver {}
'''

BAD_PROP_RE = re.compile(
    r"(?im)^.*(?:\bPlayer\.(?:MvType|GroundAcceleration|GroundFriction|"
    r"AirAcceleration|CpmAirAcceleration|CpmMaxForwardAngleRad|JumpDelay|"
    r"CrouchScale|CrouchChangeSpeed|SecondJumpZ)\b|\+CPMAIRCONTROL|\-CPMAIRCONTROL).*$"
)
MOVE_RE = re.compile(
    r"^(\s*Player\.(?:ForwardMove|SideMove)\s+)([^,\s]+)\s*,\s*([^,\s]+)(?:\s*,\s*[^,\s]+)+\s*$",
    re.I,
)


def patch_decorate(txt: str, label: str) -> str:
    out, in_blk = [], False
    n_cmt = n_mov = 0
    for line in txt.splitlines():
        was_in_blk = in_blk
        active, i = [], 0
        while i < len(line):
            if not in_blk and line[i:i + 2] == "//":
                break
            if not in_blk and line[i:i + 2] == "/*":
                in_blk = True
                i += 2
                continue
            if in_blk and line[i:i + 2] == "*/":
                in_blk = False
                i += 2
                continue
            if not in_blk:
                active.append(line[i])
            i += 1
        active_code = "".join(active)
        if not was_in_blk and not line.lstrip().startswith("//"):
            if BAD_PROP_RE.match(active_code):
                out.append("// [gzdoom] " + line)
                n_cmt += 1
                continue
            m = MOVE_RE.match(active_code)
            if m:
                out.append(f"{m.group(1)}{m.group(2)}, {m.group(3)}")
                n_mov += 1
                continue
        out.append(line)
    print(f"  {label}: {n_cmt} Q-Zandronum lines commented, {n_mov} moves trimmed")
    return "\n".join(out) + "\n"


def patch_menudef(txt: str) -> str:
    lines = txt.splitlines()
    start = next(i for i, l in enumerate(lines) if l.strip() == "OptionMenu GrezzoBrowser")
    end = next(i for i, l in enumerate(lines) if l.strip().startswith('AddOptionMenu "OptionsMenu"'))
    stub = [
        "OptionMenu GrezzoBrowser",
        "{",
        '\tTitle "$MNU_MULTI"',
        '\tStaticText "Multiplayer browser disabled on ARC-D", 1',
        "}",
        "",
    ]
    print(f"  MENUDEF.txt: replaced lines {start + 1}..{end} with GrezzoBrowser stub")
    return "\n".join(lines[:start] + stub + lines[end:]) + "\n"


def main() -> None:
    if len(sys.argv) != 4:
        sys.exit(__doc__.strip())
    win_zip, apk_path, out_dir = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    out_dir.mkdir(parents=True, exist_ok=True)
    prefix = "GREZZO 2 - 2026/"

    # 1. Tiny Skulltag shim
    with zipfile.ZipFile(out_dir / "skulltag_shim.pk3", "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("ZSCRIPT.zs", SHIM_ZSCRIPT)
    print("Built skulltag_shim.pk3")

    # 2. Extract mobile helper pk3
    with zipfile.ZipFile(apk_path) as apk:
        (out_dir / "grezzo2_movil.pk3").write_bytes(
            apk.read("assets/grezzo_paquetes/grezzo2_movil.pk3")
        )
    print("Extracted grezzo2_movil.pk3")

    # 3. Extract & patch PC assets
    with zipfile.ZipFile(win_zip) as wz:
        (out_dir / "freedoom2_g2.wad").write_bytes(wz.read(prefix + "freedoom2.wad"))
        for fname in DATA_KEEP:
            (out_dir / fname.lower()).write_bytes(wz.read(f"{prefix}DATA/{fname}"))
        print(f"Extracted freedoom2_g2.wad + {len(DATA_KEEP)} DATA files")

        # Patch SKULLTAGCONTENTWORKING.pk3
        st_raw = wz.read(prefix + "DATA/SKULLTAGCONTENTWORKING.pk3")
        hits_rail = hits_ann = 0
        with zipfile.ZipFile(io.BytesIO(st_raw)) as zin, zipfile.ZipFile(
            out_dir / "skulltagcontentworking.pk3", "w"
        ) as zout:
            for item in zin.infolist():
                data = zin.read(item.filename)
                low = item.filename.lower()
                if low == "actors/skulltagweapons.txt":
                    txt, n = re.subn(r"\bA_CheckRailReload\b", "", data.decode("utf-8", "replace"))
                    hits_rail += n
                    data = txt.encode("utf-8")
                elif low == "actors/skulltagrunes.txt":
                    txt, n = re.subn(
                        r"(?im)^\s*Inventory\.PickupAnnouncerEntry\b.*$",
                        "",
                        data.decode("utf-8", "replace"),
                    )
                    hits_ann += n
                    data = txt.encode("utf-8")
                zout.writestr(item, data)
        print(f"Patched skulltagcontentworking.pk3 (rail x{hits_rail}, announcer x{hits_ann})")

        # Patch grezzo2.pk3
        g2_raw = wz.read(prefix + "grezzo2.pk3")
        with zipfile.ZipFile(io.BytesIO(g2_raw)) as zin, zipfile.ZipFile(
            out_dir / "grezzo2.pk3", "w"
        ) as zout:
            for item in zin.infolist():
                data = zin.read(item.filename)
                if item.filename in ("DECORATE.armi", "actors/PLAYER"):
                    txt = patch_decorate(
                        data.decode("utf-8", "replace").replace("\r\n", "\n"),
                        item.filename,
                    )
                    data = txt.encode("utf-8")
                elif item.filename == "MENUDEF.txt":
                    txt = patch_menudef(data.decode("utf-8", "replace").replace("\r\n", "\n"))
                    data = txt.encode("utf-8")
                zout.writestr(item, data)
        print("Patched grezzo2.pk3")

    print(f"Done -> {out_dir} ({sum(1 for _ in out_dir.iterdir())} files)")


if __name__ == "__main__":
    main()
