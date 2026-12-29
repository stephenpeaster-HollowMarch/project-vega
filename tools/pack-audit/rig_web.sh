#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -d "$d/stage" ]] || exit 2
test ! -e "$d/src/rig_web.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/rig_web.gd"' EXIT
cp tools/pack-audit/rig_web.gd "$d/src/"
sed 's@src/main.gd@src/rig_web.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/rig-export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d/rig-export.log"; then exit 1; fi
