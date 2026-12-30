#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
d=$(mktemp -d "$PWD/build/soldiers.XXXXXX")
echo "$d"
mkdir -p "$d/stage" "$d/build/web"
touch "$d/build/.gdignore"
git archive c0fc58d project.godot export_presets.cfg src/main.tscn | tar -x -C "$d"
git archive c0fc58d:tools/bridge3d allies.png allies_cheer.png crowd.gdshader crowd_body.gdshaderinc light.gdshaderinc | tar -x -C "$d/stage"
sed -i '/save_records = true/d' "$d/src/main.tscn"
cp tools/soldier-cost/probe.gd.inc "$d/src/main.gd"
git show c0fc58d:tools/bridge3d/bridge.gd | sed -n '/^func surface()/,/^ return st$/p; /^func soldier_quad(/,/^ return st.commit()/p' >> "$d/src/main.gd"
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" soldiers | tee "$d/build/results.jsonl"
