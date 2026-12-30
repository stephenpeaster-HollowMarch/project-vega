#!/usr/bin/env bash
set -euo pipefail
source_stage=$1
out=$2
mkdir "$out"
mkdir "$out/build"
d=$(mktemp -d "$out/build/bridge.XXXXXX")
cp -r "$source_stage"/{src,assets,stage,.godot,project.godot,export_presets.cfg} "$d/"
mkdir -p "$d/build/web"
touch "$d/build/.gdignore" "$d/warm-probe"
git archive 4dbc273 tools/wave-pack | tar -x -C "$out"
sed -e 's/index.{pck,wasm,js}/index.{wasm,js}/' -e '/^# Refresh the entry/i python3 tools/hive-warm/patch.py "$d"' tools/control-cost/export.sh >"$out/export.sh"
sed "s@tools/control-cost/export.sh@$out/export.sh@" tools/music-ready/boundary.sh >"$out/build.sh"
bash "$out/build.sh" "$d" "$out" retain
