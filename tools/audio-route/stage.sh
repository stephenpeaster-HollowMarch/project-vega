#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/assets/arcade/gold.png" ]] || exit 2
test ! -e "$d/src/route_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/route_check.gd"' EXIT
cp tools/audio-route/check.gd "$d/src/route_check.gd"
sed 's@src/main.gd@src/route_check.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/route-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/route-export.log"; then exit 1; fi
