#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/lamps.gd" ]] || exit 2
test ! -e "$d/src/weapon_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/weapon_check.gd"' EXIT
cp tools/weapon-cost/check.gd "$d/src/weapon_check.gd"
sed 's@src/main.gd@src/weapon_check.gd@' src/main.tscn >"$d/src/main.tscn"
timeout 45 godot --headless --path "$d" >"$d/weapon-check.log" 2>&1
grep "CPU fixture" "$d/weapon-check.log"
godot --headless --path "$d" --export-release Web >"$d/weapon-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/weapon-export.log"; then exit 1; fi
