#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
d=$(mktemp -d "$PWD/build/stance.XXXXXX")
echo "$d"
mkdir -p "$d/stage" "$d/build/web"
touch "$d/build/.gdignore"
git archive 4c464cf project.godot export_presets.cfg src/main.tscn | tar -x -C "$d"
git archive 4c464cf:tools/bridge3d signs.gd signs.gdshader vega_{stance,run}.{png,json} | tar -x -C "$d/stage"
sed -i '/save_records = true/d' "$d/src/main.tscn"
cp tools/stance-cost/probe.gd.inc "$d/src/main.gd"
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --check-only -s src/main.gd
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
node tools/sheet-upload/run.cjs "$d/build/web" stance | tee "$d/build/results.jsonl"
