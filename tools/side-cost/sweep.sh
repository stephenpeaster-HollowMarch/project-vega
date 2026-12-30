#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == */build/bridge.?????? && -f "$d/stage/sword_sweep.ogv" && ! -e "$d/src/sweep_probe.gd" ]] || exit 2
test ! -e "$d/stage/guarded.gdshader"
grep -q 'res://src/main.gd' "$d/src/main.tscn"
backup=$(mktemp "$d/build/entry.XXXXXX")
cp "$d/src/main.tscn" "$backup"
cp "$d/stage/sword_edge.gdshader" "$backup.shader"
trap 'mv "$backup.shader" "$d/stage/sword_edge.gdshader"; mv "$backup" "$d/src/main.tscn"; unlink "$d/src/sweep_probe.gd"; unlink "$d/stage/guarded.gdshader"' EXIT
cp tools/side-cost/sweep.gd "$d/src/sweep_probe.gd"
cp tools/bridge3d/sword_edge.gdshader "$d/stage/guarded.gdshader"
git show 892c51f:tools/bridge3d/sword_edge.gdshader >"$d/stage/sword_edge.gdshader"
sed 's@src/main.gd@src/sweep_probe.gd@' "$backup" >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/sweep-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/sweep-export.log"; then exit 1; fi
