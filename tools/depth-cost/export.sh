#!/usr/bin/env bash
set -eu
d=$(tail -1 build/depth/stage-path)
[[ "$d" == "$PWD"/build/depth/build/bridge.?????? ]] || exit 2
cp tools/depth-cost/probe.gd.inc "$d/src/probe.gd"
sed -i 's|res://src/main.gd|res://src/probe.gd|; /save_records = true/d' "$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >build/depth/export.log 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' build/depth/export.log; then exit 1; fi
