#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
root=$(mktemp -d "$PWD/build/combat.XXXXXX")
echo "$root"
mkdir "$root/build"
git archive "${1:-4c464cf}" assets src tests project.godot export_presets.cfg tools/bridge3d | tar -x -C "$root"
bash "$root/tools/bridge3d/prepare.sh" >"$root/path"
d=$(tail -1 "$root/path")
godot --headless --path "$d" --import >"$root/import.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$root/import.log"; then exit 1; fi
