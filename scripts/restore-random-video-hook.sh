#!/usr/bin/env bash
set -e
echo "Re-applying Random Video (sort_order=2) hook on booted RG ARC-D (DC port)..."
sudo adb shell '
mkdir -p /storage/user/Roms/RANDOMVIDEO /storage/user/Videos
: > "/storage/user/Roms/RANDOMVIDEO/Random Video.rnd"
SJ=/storage/plumos-rk3566/frontend/config/frontend/systems.json
RL=/storage/plumos-rk3566/frontend/bin/plumos-retroarch-launch
RN=/storage/plumos-rk3566/frontend/bin/plumos-random-launch
[ -f "$SJ.bak" ] || cp -p "$SJ" "$SJ.bak"
[ -f "$RL.bak" ] || cp -p "$RL" "$RL.bak"
[ -f "$RN.bak" ] || cp -p "$RN" "$RN.bak"
/storage/plumos-rk3566/frontend/bin/plumos-python -c "
import json
from pathlib import Path
p = Path(\"/storage/plumos-rk3566/frontend/config/frontend/systems.json\")
d = json.loads(p.read_text())
if not any(s.get(\"id\") == \"randomvideo\" for s in d[\"systems\"]):
    d[\"systems\"].insert(1, {
        \"id\": \"randomvideo\", \"display_name\": \"Random Video\", \"short_name\": \"RandVid\",
        \"sort_order\": 2, \"hardware\": \"app\", \"enabled\": True, \"pinned\": True,
        \"directory_aliases\": [{\"name\": \"RANDOMVIDEO\", \"source\": \"plumos\", \"priority\": 10}],
        \"extensions\": [\"rnd\"], \"artwork\": {\"lookup\": []},
        \"launch_profiles\": [\"retroarch:random\"], \"default_launch_profile\": \"retroarch:random\",
        \"default_cpu_policy\": \"ondemand\", \"scraper\": {\"enabled\": False, \"reason\": \"disabled\"}
    })
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + \"\n\")
rl = Path(\"/storage/plumos-rk3566/frontend/bin/plumos-retroarch-launch\")
t = rl.read_text()
hook = \"case \\\" \$* \\\" in *\\\" --system randomvideo \\\"*) exec \\\"\${PLUMOS_ROOT:-/storage/plumos-rk3566/frontend}/bin/plumos-portmaster-port-launch\\\" \\\"\${PLUMOS_SDCARD_ROOT:-/storage/user}/Roms/PORTS/Videos.sh\\\" --random ;; esac\"
anchor = \"case \\\" \$* \\\" in *\\\" --system random \\\"*) exec \\\"\${PLUMOS_ROOT:-/storage/plumos-rk3566/frontend}/bin/plumos-random-launch\\\" ;; esac\"
if \"--system randomvideo\" not in t and anchor in t:
    rl.write_text(t.replace(anchor, anchor + \"\n\" + hook, 1))
rn = Path(\"/storage/plumos-rk3566/frontend/bin/plumos-random-launch\")
rt = rn.read_text()
if \"randomvideo\" not in rt:
    rn.write_text(rt.replace(\"\\\"random\\\"}\", \"\\\"random\\\", \\\"randomvideo\\\"}\", 1))
"
'
