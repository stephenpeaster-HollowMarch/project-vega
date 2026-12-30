#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/sword-cost
mkdir -p "$d"
mkdir -p "$d/stage" "$d/build/web"
touch "$d/build/.gdignore"
git archive c0fc58d project.godot export_presets.cfg src | tar -x -C "$d"
git archive c0fc58d:tools/bridge3d sword.gd sword.json sword.gdshader sword_edge.gdshader light.gdshaderinc 'sword_*.ogv' | tar -x -C "$d/stage"
cp tools/boss-film-cost/probe.gd.inc "$d/src/main.gd"
sed -i '/save_records = true/d' "$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/build/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/build/export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d"/build/*.log; then exit 1; fi
