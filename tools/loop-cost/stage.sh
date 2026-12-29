#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -d "$d/stage" ]] || exit 2
test ! -e "$d/src/loop_probe.gd"
test -f "$d/src/sound.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/loop_probe.gd"' EXIT
cp tools/loop-cost/probe.gd "$d/src/loop_probe.gd"
sed 's@src/main.gd@src/loop_probe.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/loop-export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d/loop-export.log"; then exit 1; fi
