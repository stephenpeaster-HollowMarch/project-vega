#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/lamps.gd" ]] || exit 2
test ! -e "$d/src/lamp_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/lamp_check.gd"' EXIT
cp tools/lamp-cost/check.gd "$d/src/lamp_check.gd"
sed 's@src/main.gd@src/lamp_check.gd@' src/main.tscn >"$d/src/main.tscn"
timeout 45 godot --headless --path "$d" >"$d/mesh.log" 2>&1
grep "CPU mesh" "$d/mesh.log"
godot --headless --path "$d" --export-release Web >"$d/lamp-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/lamp-export.log"; then exit 1; fi
