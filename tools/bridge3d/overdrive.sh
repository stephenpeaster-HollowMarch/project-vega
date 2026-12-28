#!/usr/bin/env bash
# Disposable stage only. Never replace the playable preview.
set -eu
cd "$(dirname "$0")/../.."
d=$(bash tools/bridge3d/prepare.sh)
cp tools/bridge3d/{sustained,overdrive}.gd "$d/stage/"
sed -i 's@res://src/main.gd@res://stage/overdrive.gd@;s/save_records = true/save_records = false/' "$d/src/main.tscn"
godot --headless --path "$d" --import >"$d/import.log" 2>&1
godot --headless --path "$d" --export-release Web >"$d/export.log" 2>&1
echo "$d" >&2
timeout 180 node tools/bridge3d/overdrive.cjs "$d/build/web"
