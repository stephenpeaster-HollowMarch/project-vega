#!/usr/bin/env bash
set -eu
d=$1
test -f "$d/stage/sword.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"' EXIT
cp tools/sword-cost/probe.gd "$d/src/sword_probe.gd"
sed 's@src/main.gd@src/sword_probe.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/sword-export.log" 2>&1
if grep -E 'SCRIPT ERROR|^ERROR' "$d/sword-export.log"; then exit 1; fi
