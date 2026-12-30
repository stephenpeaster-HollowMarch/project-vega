#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
d=$(mktemp -d "$PWD/build/overdrive.XXXXXX")
echo "$d"
mkdir -p "$d/stage" "$d/build/web"
touch "$d/build/.gdignore"
git archive c0fc58d project.godot export_presets.cfg src/main.tscn src/tall.gd src/ready_call.gd "assets/ui/*unleash*.png" | tar -x -C "$d"
git archive c0fc58d:tools/bridge3d surge.gd surge.gdshader surge.png | tar -x -C "$d/stage"
sed -i '/save_records = true/d' "$d/src/main.tscn"
cp tools/overdrive-cost/probe.gd.inc "$d/src/main.gd"
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" overdrive | tee "$d/build/results.jsonl"
