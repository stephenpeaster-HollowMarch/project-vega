#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/assets/arcade/nyx_idle.ogv" ]] || exit 2
test ! -e "$d/src/select_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/select_check.gd"' EXIT
cp tools/select-cost/check.gd "$d/src/select_check.gd"
sed 's@src/main.gd@src/select_check.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/select-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/select-export.log"; then exit 1; fi
