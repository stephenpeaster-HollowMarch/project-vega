#!/usr/bin/env bash
set -euo pipefail
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/troops.png" ]] || exit 2
cmp src/main.tscn "$d/src/main.tscn"
cmp tools/bridge3d/crowd.gdshader "$d/stage/crowd.gdshader"
probe=$d/src/crowd_check.gd
legacy=$d/stage/legacy.gdshader
[[ ! -e "$probe" && ! -e "$legacy" ]]
trap 'cp src/main.tscn "$d/src/main.tscn"; rm -f "$probe" "$legacy"' EXIT
# Keep current shared lighting. Restore only the historical recolor operation.
python3 - "$legacy" <<'PY'
from pathlib import Path
import subprocess, sys
old = subprocess.check_output(['git', 'show', 'bb7a52e32570f324357853426225952b2fad75fe:tools/bridge3d/crowd.gdshader'], text=True)
base = Path('tools/bridge3d/crowd.gdshader').read_text()
anchor = ' vec4 c = texture(sheet, UV);'
assert base.count(anchor) == 1 and 'uniform float swarm;' not in base
block = old[old.index(' if (swarm >'):old.index(' if (friendly) c.rgb')]
assert 'plated' in block
Path(sys.argv[1]).write_text(base.replace('uniform bool friendly;', 'uniform bool friendly;\nuniform float swarm;').replace(anchor, anchor+'\n'+block))
PY
cp tools/crowd-cost/check.gd "$probe"
sed 's@src/main.gd@src/crowd_check.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/crowd-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/crowd-export.log"; then exit 1; fi
