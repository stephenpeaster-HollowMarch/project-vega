#!/usr/bin/env bash
set -eu
d=$(realpath "$1")
[[ "$d" == "$PWD"/build/bridge.* && -f "$d/stage/troops.png" ]] || exit 2
test ! -e "$d/src/boss_check.gd"
cmp src/main.tscn "$d/src/main.tscn"
trap 'cp src/main.tscn "$d/src/main.tscn"; unlink "$d/src/boss_check.gd"' EXIT
cp tools/boss-memory/check.gd "$d/src/boss_check.gd"
sed 's@src/main.gd@src/boss_check.gd@' src/main.tscn >"$d/src/main.tscn"
godot --headless --path "$d" --export-release Web >"$d/boss-export.log" 2>&1
if grep -E '^ERROR|SCRIPT ERROR' "$d/boss-export.log"; then exit 1; fi
