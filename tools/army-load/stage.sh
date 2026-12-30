#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/troops.png" ]] || exit 2
test ! -e "$d/src/army_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/army_check.gd"' EXIT
cp tools/army-load/check.gd "$d/src/army_check.gd"
sed 's@src/main.gd@src/army_check.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/army-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/army-export.log"; then exit 1; fi
